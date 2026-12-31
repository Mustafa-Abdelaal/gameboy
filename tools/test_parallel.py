#!/usr/bin/env python3
"""Runs every GdUnit4 test file in a few Godot processes at once (called by tools/test.sh).

Usage: tools/test.sh                      run everything
       tools/test_parallel.py --dry-run   only print which files go in which part (no Godot)
       TEST_PARTS=2 tools/test.sh         force the number of parts

Each part gets its own report folder and its own user:// folder. The files in SOLO rewrite
committed files while they run, so they run alone after the others. The run fails if any part
fails, crashes or times out, or if any test file or test case has no result.
See docs/testing.md, "Running the tests in parts".
"""
import json
import os
import re
import shutil
import signal
import subprocess
import sys
import threading
import time
import xml.etree.ElementTree as ET
from pathlib import Path

ROOT = Path(__file__).resolve().parent.parent
WORK = ROOT / "reports" / "parallel"  # git-ignored
TIMINGS = WORK / "timings.json"

# Test files that write to a committed file and put it back. Anything loading that file at the
# same moment would read the test's value, so these never run beside another process.
SOLO = {
    "res://tests/integration/test_content_registry.gd",  # content/moves/ashbrand_basic.tres
    "res://tests/integration/test_tuning_panel.gd",  # content/presentation/feedback.tres
}
MAX_PARTS = 4
DEFAULT_SECONDS = 5.0  # a file with no measured time yet
# Peak memory of all parts added together, by number of parts, until a run has measured it. One
# process holds about 7 GB of loaded assets by the end; splitting mostly divides that up.
DEFAULT_TOTAL_MB = {1: 7000, 2: 7000, 3: 8000, 4: 9000}
WINDOWS_RESERVE_MB = 1500
WSL_RESERVE_MB = 3000
PART_TIMEOUT = int(os.environ.get("TEST_PART_TIMEOUT", "1700"))  # under verify.sh's 1800


def discover():
    """{res:// path: set of test case names} for every test file."""
    suites = {}
    for path in sorted((ROOT / "tests").rglob("*.gd")):
        text = path.read_text(encoding="utf-8", errors="replace")
        is_suite = re.search(r"^extends GdUnitTestSuite\b", text, re.M)
        if not (is_suite or path.name.startswith("test_")):
            continue
        cases = set(re.findall(r"^(?:static )?func (test_\w*)", text, re.M))
        suites["res://" + path.relative_to(ROOT).as_posix()] = cases
    return suites


def load_timings():
    try:
        return json.loads(TIMINGS.read_text())
    except (OSError, ValueError):
        return {}


def split(files, seconds, count):
    """Longest first, each into the part that is shortest so far."""
    parts = [[0.0, []] for _ in range(count)]
    for f in sorted(files, key=lambda f: (-seconds.get(f, DEFAULT_SECONDS), f)):
        part = min(parts, key=lambda p: p[0])
        part[0] += seconds.get(f, DEFAULT_SECONDS)
        part[1].append(f)
    return [(total, sorted(names)) for total, names in parts if names]


def godot_is_windows():
    return os.environ.get("GODOT_BIN", "").lower().endswith(".exe")


def powershell(command):
    try:
        out = subprocess.run(["powershell.exe", "-NoProfile", "-Command", command],
                             capture_output=True, text=True, timeout=60)
        return out.stdout.replace("\r", "").strip()
    except (OSError, subprocess.TimeoutExpired):
        return ""


def wsl_available_mb():
    for line in Path("/proc/meminfo").read_text().splitlines():
        if line.startswith("MemAvailable:"):
            return int(line.split()[1]) // 1024
    return 0


def part_count(total_mb):
    """How many parts the free memory allows (1 to MAX_PARTS), and why."""
    spare = wsl_available_mb() - WSL_RESERVE_MB
    note = f"WSL spare {spare} MB"
    budget = spare
    if godot_is_windows():
        # Godot.exe uses Windows memory; WSL only has to keep its own reserve.
        free = powershell("(Get-CimInstance Win32_OperatingSystem).FreePhysicalMemory")
        windows = int(free) // 1024 - WINDOWS_RESERVE_MB if free.isdigit() else 0
        budget = windows if spare > 0 else 0
        note += f", Windows spare {windows} MB"
    most = min(MAX_PARTS, os.cpu_count() or 1)
    # A split that needs no more than the single process would is always allowed.
    budget = max(budget, total_mb[1]) if spare > 0 else 0
    # More parts never need less than fewer parts did: a first guess for 3 must not undercut what was measured for 2.
    need = {n: max(mb for m, mb in total_mb.items() if m <= n) for n in total_mb}
    count = next((n for n in range(most, 1, -1) if need[n] <= budget), 1)
    if os.environ.get("TEST_PARTS"):
        count = max(1, int(os.environ["TEST_PARTS"]))
        note += ", set by TEST_PARTS"
    return count, note


def windows_processes(marker):
    """[(pid, peak working set in MB, command line)] of the Godot processes of this run."""
    out = powershell(
        "Get-CimInstance Win32_Process -Filter \"Name like 'Godot%'\" | "
        f"Where-Object {{ $_.CommandLine -like '*{marker}*' }} | "
        "ForEach-Object { \"$($_.ProcessId)|$($_.PeakWorkingSetSize)|$($_.CommandLine)\" }")
    rows = []
    for line in out.splitlines():
        pid, peak, command = line.split("|", 2)
        rows.append((int(pid), int(peak or 0) // 1024, command))
    return rows


def linux_processes(marker):
    rows = []
    for proc in Path("/proc").glob("[0-9]*"):
        try:
            command = (proc / "cmdline").read_bytes().replace(b"\0", b" ").decode(errors="replace")
            if marker not in command:
                continue
            peak = re.search(r"VmHWM:\s+(\d+)", (proc / "status").read_text())
        except OSError:
            continue
        rows.append((int(proc.name), int(peak.group(1)) // 1024 if peak else 0, command))
    return rows


def real_user_dir():
    name = re.search(r'^config/name="(.*)"', (ROOT / "project.godot").read_text(), re.M).group(1)
    if godot_is_windows():
        appdata = powershell("$env:APPDATA")
        if not appdata:
            return None, name
        base = subprocess.run(["wslpath", "-u", appdata], capture_output=True, text=True).stdout.strip()
        return Path(base) / "Godot" / "app_userdata" / name, name
    base = Path(os.environ.get("XDG_DATA_HOME", Path.home() / ".local" / "share"))
    return base / "godot" / "app_userdata" / name, name


class Part:
    def __init__(self, run_dir, label, files, user_source, project_name):
        self.label, self.files = label, files
        self.dir = run_dir / f"part_{label}"
        self.log = self.dir / "godot.log"
        self.data = self.dir / "appdata"  # this part's user:// lives in here
        folder = "Godot" if godot_is_windows() else "godot"
        user = self.data / folder / "app_userdata" / project_name
        user.mkdir(parents=True)
        # Start from a copy of the real settings and saves, as a single run would see them.
        if user_source and user_source.is_dir():
            for item in user_source.iterdir():
                if item.is_file():
                    shutil.copy2(item, user / item.name)
                elif item.name == "animation_overlay":
                    shutil.copytree(item, user / item.name)
        self.user = user
        self.code = None
        self.timed_out = False
        self.seconds = 0.0

    def start(self):
        env = dict(os.environ)
        if godot_is_windows():
            env["APPDATA"] = str(self.data)
            env["WSLENV"] = ":".join(filter(None, [env.get("WSLENV"), "APPDATA/p"]))
        else:
            env["XDG_DATA_HOME"] = str(self.data)
        report = "res://" + self.dir.relative_to(ROOT).as_posix()
        command = [str(ROOT / "tools" / "godot.sh"), "headless", "-s", "res://addons/gdUnit4/bin/GdUnitCmdTool.gd",
                   "--ignoreHeadlessMode", "-c", "-rd", report, "-rc", "1"]
        for f in self.files:
            command += ["-a", f]
        self.started = time.time()
        with open(self.log, "wb") as log:
            self.process = subprocess.Popen(command, stdout=log, stderr=subprocess.STDOUT, env=env,
                                            stdin=subprocess.DEVNULL, start_new_session=True)

    def poll(self):
        if self.code is None and self.process.poll() is not None:
            self.code = self.process.returncode
            self.seconds = time.time() - self.started
        return self.code is not None


class Run:
    def __init__(self):
        self.id = f"run_{int(time.time())}_{os.getpid()}"
        self.dir = WORK / self.id
        self.parts = []
        self.peaks = {}

    def processes(self):
        find = windows_processes if godot_is_windows() else linux_processes
        return find(f"reports/parallel/{self.id}/")

    def measure(self):
        for _pid, peak, command in self.processes():
            label = re.search(rf"{self.id}/part_(\w+)", command).group(1)
            self.peaks[label] = max(peak, self.peaks.get(label, 0))

    def kill(self, parts):
        """Stops only the Godot processes this run started."""
        alive = [p for p in parts if p.code is None and hasattr(p, "process")]
        if not alive:
            return
        if godot_is_windows():  # stopping the WSL side does not always stop Godot.exe
            for pid, _peak, command in self.processes():
                if any(f"{self.id}/part_{p.label} " in command + " " for p in alive):
                    subprocess.run(["taskkill.exe", "/PID", str(pid), "/F"], capture_output=True)
        for p in alive:
            try:
                os.killpg(p.process.pid, signal.SIGKILL)
            except OSError:
                pass

    def wait(self, parts):
        stop = threading.Event()

        def sample():
            while not stop.wait(8):
                self.measure()

        sampler = threading.Thread(target=sample, daemon=True)
        sampler.start()
        while not all([p.poll() for p in parts]):
            late = [p for p in parts if p.code is None and time.time() - p.started > PART_TIMEOUT]
            if late:
                for p in late:
                    p.timed_out = True
                self.kill(late)
            time.sleep(1)
        stop.set()
        sampler.join()


def read_results(part, suites):
    """Returns ({file: seconds}, set of (file, case), [failure texts], counts)."""
    seconds, ran, failures = {}, set(), []
    counts = dict.fromkeys(["cases", "errors", "failures", "flaky", "skipped", "orphans"], 0)
    text = re.sub(r"\x1b\[[0-9;]*m|\r", "", part.log.read_text(encoding="utf-8", errors="replace"))
    orphans = re.findall(r"^Overall Summary:.*?(\d+) orphans", text, re.M)
    counts["orphans"] = int(orphans[-1]) if orphans else 0
    found = list(part.dir.glob("report_*/results.xml"))
    if not found:
        failures.append(f"part {part.label}: no result file (crashed or stopped early)")
        return seconds, ran, failures, counts
    try:
        tree = ET.parse(found[0])
    except ET.ParseError as error:
        failures.append(f"part {part.label}: unreadable result file ({error})")
        return seconds, ran, failures, counts
    for suite in tree.getroot().iter("testsuite"):
        name = f"res://{suite.get('package')}/{suite.get('name')}.gd"
        total = 0.0
        for case in suite.iter("testcase"):
            counts["cases"] += 1
            total += float(case.get("time") or 0)
            base = re.match(r"\w+", case.get("name")).group(0)
            ran.add((name, base))
            for child in case:
                if child.tag in ("failure", "error"):
                    counts["failures" if child.tag == "failure" else "errors"] += 1
                    message = " ".join((child.text or "").split())
                    failures.append(f"{name} :: {case.get('name')}\n    {child.get('message')}\n    {message[:300]}")
                elif child.tag == "skipped":
                    counts["skipped"] += 1
        seconds[name] = max(total, float(suite.get("time") or 0))
        counts["flaky"] += int(suite.get("flaky") or 0)
    return seconds, ran, failures, counts


def main():
    suites = discover()
    timings = load_timings()
    seconds = timings.get("seconds", {})
    measured = {int(n): mb for n, mb in timings.get("total_mb", {}).items()}
    count, why = part_count({**DEFAULT_TOTAL_MB, **measured})
    parts = split([f for f in suites if f not in SOLO], seconds, count)
    solo = sorted(f for f in SOLO if f in suites)
    cases = sum(len(c) for c in suites.values())
    print(f"{len(suites)} test files, {cases} test functions, {len(parts)} parts ({why})")
    if not cases:  # zero tests is never a pass
        print("tools/test.sh: no tests found under tests/. Nothing was run.", file=sys.stderr)
        return 3

    if "--dry-run" in sys.argv:
        for label, (total, files) in enumerate(parts, 1):
            print(f"\npart {label}: {len(files)} files, about {total:.0f} s")
            for f in files:
                print(f"  {seconds.get(f, DEFAULT_SECONDS):6.1f}  {f}")
        print(f"\nalone, afterwards: {len(solo)} files")
        for f in solo:
            print(f"  {seconds.get(f, DEFAULT_SECONDS):6.1f}  {f}")
        return 0

    run = Run()
    started = time.time()
    source, project_name = real_user_dir()
    WORK.mkdir(parents=True, exist_ok=True)
    (WORK / ".gdignore").touch()  # keep Godot's import away from the report files
    for old in sorted(WORK.glob("run_*"), key=lambda p: p.stat().st_mtime)[:-3]:
        if time.time() - old.stat().st_mtime > 2 * 3600:  # never one another session is still using
            shutil.rmtree(old, ignore_errors=True)
    run.parts = [Part(run.dir, str(i), files, source, project_name) for i, (_t, files) in enumerate(parts, 1)]
    alone = Part(run.dir, "solo", solo, source, project_name) if solo else None

    def stop(signum, _frame):
        run.kill(run.parts + ([alone] if alone else []))
        sys.exit(128 + signum)

    signal.signal(signal.SIGTERM, stop)
    signal.signal(signal.SIGINT, stop)
    try:
        for part in run.parts:
            part.start()
        run.wait(run.parts)
        if alone:
            alone.start()
            run.wait([alone])
            run.parts.append(alone)
    finally:
        run.kill(run.parts + ([alone] if alone else []))

    problems, failures, ran, new_seconds, codes = [], [], set(), {}, []
    totals = {}
    for part in run.parts:
        part_seconds, part_ran, part_failures, counts = read_results(part, suites)
        new_seconds.update(part_seconds)
        ran |= part_ran
        failures += part_failures
        for key, value in counts.items():
            totals[key] = totals.get(key, 0) + value
        codes.append(part.code)
        peak = run.peaks.get(part.label)
        print(f"part {part.label}: {len(part.files)} files, {counts['cases']} cases, {part.seconds:.0f} s, "
              f"peak {peak or '?'} MB, exit code {part.code}")
        if not (part.user / "logs").is_dir():
            problems.append(f"part {part.label}: Godot did not use its own user:// folder ({part.user})")
        if part.timed_out:
            problems.append(f"part {part.label}: timed out after {PART_TIMEOUT} s")
        if part.code != 0:
            problems.append(f"part {part.label}: exit code {part.code}, log {part.log}")

    # Completeness: every test file and every test function found on disk has a result.
    for name, wanted in suites.items():
        missing = sorted(c for c in wanted if (name, c) not in ran)
        if wanted and name not in new_seconds:
            problems.append(f"missing test file: {name} ({len(wanted)} test functions)")
        elif missing:
            problems.append(f"missing test cases in {name}: {', '.join(missing)}")

    # Memory of the parts that ran side by side; kept as it was after a broken run.
    peaks = [v for k, v in run.peaks.items() if k != "solo"]
    if len(peaks) == len(parts) and all(c in (0, 100, 101) for c in codes):
        measured[len(parts)] = sum(peaks)
    TIMINGS.write_text(json.dumps({
        "seconds": {**{f: s for f, s in seconds.items() if f in suites},
                    **{f: round(s, 2) for f, s in new_seconds.items()}},
        "total_mb": measured,
    }, indent=1, sort_keys=True))

    print("\nSlowest files:")
    for name, spent in sorted(new_seconds.items(), key=lambda i: -i[1])[:8]:
        print(f"  {spent:6.1f} s  {name}")
    if failures:
        print(f"\nFailures ({len(failures)}):")
        for failure in failures[:40]:
            print("  " + failure)
    if problems:
        print("\nProblems:")
        for problem in problems[:40]:
            print("  " + problem)
        for part in run.parts:
            if part.code != 0 and not failures:
                text = re.sub(r"\x1b\[[0-9;]*m|\r", "", part.log.read_text(errors="replace"))
                print(f"---- last lines of part {part.label} ----")
                print("\n".join(line[:300] for line in text.splitlines()[-15:]))

    code = 0
    if problems or failures:
        code = next((c for c in (100, 105, 101) if c in codes), 1)
    print(f"\nOverall Summary: {totals['cases']} test cases | {totals['errors']} errors | "
          f"{totals['failures']} failures | {totals['flaky']} flaky | {totals['skipped']} skipped | "
          f"{totals['orphans']} orphans |")
    print(f"Executed test suites: ({len(new_seconds)}/{len(suites)}) in {time.time() - started:.0f} s, "
          f"reports and logs in {run.dir}")
    print(f"tools/test.sh: GdUnit4 exit code {code}")
    return code


if __name__ == "__main__":
    sys.exit(main())
