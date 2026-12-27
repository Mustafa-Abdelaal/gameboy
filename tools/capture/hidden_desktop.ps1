# Runs one Windows program on a second Windows desktop that is never shown, waits for it, and leaves nothing behind.
# Used by tools/lib_capture.sh to film with the real graphics card (CAPTURE_GPU=1). Usage:
#   powershell.exe -NoProfile -ExecutionPolicy Bypass -File hidden_desktop.ps1 <job file>
# The job file (UTF-8, one entry per line): exe=, dir=, appdata= (private user folder, optional), max=<seconds>, then arg= for each argument. It is deleted once read.
# The program writes to this script's own output, and this script ends with the program's exit code (124 = ran too long,
# 125 = the caller went away, 126 = could not start).
# The program sits in a job object: Windows ends it when this script ends, however that happens. Closing this script's input ends it too.
# It never calls SwitchDesktop, so the owner's screen, keyboard and mouse stay where they are.
param([Parameter(Mandatory = $true)][string]$JobFile)
$ErrorActionPreference = 'Stop'
Add-Type -TypeDefinition @'
using System;
using System.ComponentModel;
using System.IO;
using System.Runtime.InteropServices;
using System.Text;
using System.Threading;

public static class HiddenDesktop {
  [StructLayout(LayoutKind.Sequential, CharSet = CharSet.Unicode)]
  struct STARTUPINFO {
    public int cb; public string lpReserved; public string lpDesktop; public string lpTitle;
    public int dwX, dwY, dwXSize, dwYSize, dwXCountChars, dwYCountChars, dwFillAttribute, dwFlags;
    public short wShowWindow, cbReserved2; public IntPtr lpReserved2, hStdInput, hStdOutput, hStdError;
  }
  [StructLayout(LayoutKind.Sequential)] struct PROCESS_INFORMATION { public IntPtr hProcess, hThread; public int pid, tid; }
  [StructLayout(LayoutKind.Sequential)] struct BASIC_LIMITS {
    public long PerProcessUserTimeLimit, PerJobUserTimeLimit; public uint LimitFlags; public UIntPtr MinWorkingSet, MaxWorkingSet;
    public uint ActiveProcessLimit; public UIntPtr Affinity; public uint PriorityClass, SchedulingClass;
  }
  [StructLayout(LayoutKind.Sequential)] struct EXTENDED_LIMITS {
    public BASIC_LIMITS Basic; public ulong r1, r2, r3, r4, r5, r6;
    public UIntPtr ProcessMemoryLimit, JobMemoryLimit, PeakProcessMemoryUsed, PeakJobMemoryUsed;
  }
  [StructLayout(LayoutKind.Sequential)] struct MEMORY_COUNTERS {
    public uint cb, PageFaultCount; public UIntPtr PeakWorkingSet, WorkingSet, r1, r2, r3, r4, Pagefile, PeakPagefile;
  }
  [DllImport("user32.dll", CharSet = CharSet.Unicode, SetLastError = true)]
  static extern IntPtr CreateDesktopW(string name, IntPtr device, IntPtr devmode, uint flags, uint access, IntPtr security);
  [DllImport("user32.dll")] static extern bool CloseDesktop(IntPtr desktop);
  [DllImport("kernel32.dll", CharSet = CharSet.Unicode, SetLastError = true)]
  static extern bool CreateProcessW(string app, StringBuilder line, IntPtr pa, IntPtr ta, bool inherit, uint flags, IntPtr env,
    string dir, ref STARTUPINFO si, out PROCESS_INFORMATION pi);
  [DllImport("kernel32.dll", CharSet = CharSet.Unicode, SetLastError = true)] static extern IntPtr CreateJobObjectW(IntPtr sec, string name);
  [DllImport("kernel32.dll", SetLastError = true)] static extern bool SetInformationJobObject(IntPtr job, int kind, ref EXTENDED_LIMITS info, int size);
  [DllImport("kernel32.dll", SetLastError = true)] static extern bool AssignProcessToJobObject(IntPtr job, IntPtr process);
  [DllImport("kernel32.dll")] static extern bool TerminateJobObject(IntPtr job, uint code);
  [DllImport("kernel32.dll")] static extern bool TerminateProcess(IntPtr process, uint code);
  [DllImport("kernel32.dll")] static extern uint ResumeThread(IntPtr thread);
  [DllImport("kernel32.dll")] static extern uint WaitForSingleObject(IntPtr handle, uint ms);
  [DllImport("kernel32.dll")] static extern bool GetExitCodeProcess(IntPtr process, out uint code);
  [DllImport("kernel32.dll")] static extern bool CloseHandle(IntPtr handle);
  [DllImport("kernel32.dll")] static extern IntPtr GetStdHandle(int which);
  [DllImport("kernel32.dll")] static extern bool SetHandleInformation(IntPtr handle, uint mask, uint flags);
  [DllImport("kernel32.dll")] static extern uint SetErrorMode(uint mode);
  [DllImport("kernel32.dll")] static extern bool K32GetProcessMemoryInfo(IntPtr process, ref MEMORY_COUNTERS info, uint size);

  const uint GENERIC_ALL = 0x10000000, SUSPENDED = 0x4, BELOW_NORMAL = 0x4000, NO_CONSOLE_WINDOW = 0x08000000;

  public static uint Run(string exe, string line, string dir, int seconds) {
    // a crash must not put an error box anywhere (the program inherits this)
    SetErrorMode(0x1 | 0x2 | 0x8000);
    string name = "gameboy_capture_" + System.Diagnostics.Process.GetCurrentProcess().Id;
    IntPtr desktop = CreateDesktopW(name, IntPtr.Zero, IntPtr.Zero, 0, GENERIC_ALL, IntPtr.Zero);
    if (desktop == IntPtr.Zero) throw new Win32Exception();
    IntPtr job = CreateJobObjectW(IntPtr.Zero, null);
    var pi = new PROCESS_INFORMATION();
    try {
      var limits = new EXTENDED_LIMITS();
      limits.Basic.LimitFlags = 0x2000 | 0x400;  // the program dies with this job; no crash box
      if (!SetInformationJobObject(job, 9, ref limits, Marshal.SizeOf(limits))) throw new Win32Exception();
      var si = new STARTUPINFO();
      si.cb = Marshal.SizeOf(typeof(STARTUPINFO));
      si.lpDesktop = "WinSta0\\" + name;
      si.dwFlags = 0x100;  // use the handles below: the program writes straight to our output
      si.hStdOutput = GetStdHandle(-11); si.hStdError = GetStdHandle(-12);
      SetHandleInformation(si.hStdOutput, 1, 1); SetHandleInformation(si.hStdError, 1, 1);
      if (!CreateProcessW(exe, new StringBuilder(line), IntPtr.Zero, IntPtr.Zero, true, SUSPENDED | BELOW_NORMAL | NO_CONSOLE_WINDOW,
          IntPtr.Zero, dir, ref si, out pi)) throw new Win32Exception();
      // still suspended: it runs nothing until it is inside the job
      if (!AssignProcessToJobObject(job, pi.hProcess)) { int e = Marshal.GetLastWin32Error(); TerminateProcess(pi.hProcess, 126); throw new Win32Exception(e); }
      bool gone = false;
      var watch = new Thread(() => {
        var input = Console.OpenStandardInput(); var one = new byte[64];
        try { while (input.Read(one, 0, one.Length) > 0) { } } catch (IOException) { }
        gone = true;
      });
      watch.IsBackground = true; watch.Start();
      var clock = System.Diagnostics.Stopwatch.StartNew();
      ResumeThread(pi.hThread);
      uint code = 0; bool stopped = false;
      while (WaitForSingleObject(pi.hProcess, 200) != 0) {
        if (gone) { code = 125; stopped = true; break; }
        if (clock.Elapsed.TotalSeconds > seconds) { code = 124; stopped = true; break; }
      }
      if (stopped) { TerminateJobObject(job, code); WaitForSingleObject(pi.hProcess, 10000); }
      else GetExitCodeProcess(pi.hProcess, out code);
      var memory = new MEMORY_COUNTERS(); memory.cb = (uint)Marshal.SizeOf(memory);
      K32GetProcessMemoryInfo(pi.hProcess, ref memory, memory.cb);
      Console.Error.WriteLine("hidden desktop: process {0} ended with {1} after {2:0.0} s, at most {3} MB in memory ({4} MB asked for)", pi.pid, code,
        clock.Elapsed.TotalSeconds, memory.PeakWorkingSet.ToUInt64() / 1048576, memory.PeakPagefile.ToUInt64() / 1048576);
      return code;
    } finally {
      if (pi.hThread != IntPtr.Zero) CloseHandle(pi.hThread);
      if (pi.hProcess != IntPtr.Zero) CloseHandle(pi.hProcess);
      CloseHandle(job);
      CloseDesktop(desktop);
    }
  }

  // The way Windows programs split their command line into arguments (CommandLineToArgvW).
  public static string Quote(string arg) {
    if (arg.Length > 0 && arg.IndexOfAny(new[] { ' ', '\t', '"' }) < 0) return arg;
    var text = new StringBuilder("\""); int slashes = 0;
    foreach (char c in arg) {
      if (c == '\\') { slashes++; continue; }
      text.Append('\\', c == '"' ? slashes * 2 + 1 : slashes); slashes = 0; text.Append(c);
    }
    return text.Append('\\', slashes * 2).Append('"').ToString();
  }
}
'@
$job = @{ max = '900'; dir = $null; appdata = '' }
$words = New-Object System.Collections.Generic.List[string]
foreach ($row in [IO.File]::ReadAllLines($JobFile, [Text.Encoding]::UTF8)) {
  $cut = $row.IndexOf('=')
  if ($cut -lt 1) { continue }
  $key = $row.Substring(0, $cut); $value = $row.Substring($cut + 1)
  if ($key -eq 'arg') { $words.Add([HiddenDesktop]::Quote($value)) } else { $job[$key] = $value }
}
Remove-Item -LiteralPath $JobFile
if ($job.appdata) { $env:APPDATA = $job.appdata; $env:LOCALAPPDATA = $job.appdata }
$line = ([HiddenDesktop]::Quote($job.exe) + ' ' + ($words -join ' ')).Trim()
try { $code = [HiddenDesktop]::Run($job.exe, $line, $job.dir, [int]$job.max) }
catch { [Console]::Error.WriteLine("hidden desktop: could not run $($job.exe): $($_.Exception.Message)"); exit 126 }
exit [BitConverter]::ToInt32([BitConverter]::GetBytes([uint32]$code), 0)
