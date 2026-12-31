#!/usr/bin/env python3
"""line.py: one short screen showing the line for heavy programs (Godot, Blender, films).

Read-only. It looks at /proc and at the notes tools/heavy.sh keeps in /dev/shm/gameboy-queue.
It never kills, signals, locks or writes anything, and scans no disk folder.

  tools/line.sh                 one screen
  tools/line.sh --windows       also ask Windows how much memory is free (up to 5 seconds)
  tools/line.sh --json          the same facts as JSON
  tools/line.sh --watch 30      print again every 30 seconds until Ctrl+C
Doc: docs/research/2026-12-31/sprint/line-view.md
"""
import json
import os
import re
import subprocess
import sys
import time

QUEUE = os.environ.get("HEAVY_QUEUE_DIR", "/dev/shm/gameboy-queue")
HOME = os.path.expanduser("~")
TICK = os.sysconf("SC_CLK_TCK")
PAGE_MB = os.sysconf("SC_PAGE_SIZE") / 1048576.0
# Display limits only (not gameplay): when a pressure number is called calm, busy or stalled.
MEM_BUSY, MEM_STALLED = 3.0, 10.0   # tools/heavy.sh starts nothing above 10
IO_BUSY, IO_STALLED = 10.0, 25.0
RESERVE_MB = 1000                   # the reserve tools/heavy.sh keeps
ASKS = [("a film or still drawn by the processor", 4200), ("several test files", 3100),
        ("an import", 2500), ("one test file", 2400)]   # from tools/heavy.sh, 31 Dec 2026


def read(path):
    try:
        with open(path, "rb") as f:
            return f.read().decode("utf-8", "replace")
    except OSError:
        return ""


def boot_time():
    m = re.search(r"^btime (\d+)", read("/proc/stat"), re.M)
    return int(m.group(1)) if m else 0


def processes():
    """pid -> {ppid, start (clock ticks since boot), rss_mb, args}. Processes that vanish are skipped."""
    out = {}
    try:
        names = os.listdir("/proc")
    except OSError:
        return out
    for n in names:
        if not n.isdigit():
            continue
        stat = read("/proc/%s/stat" % n)
        if not stat or ")" not in stat:
            continue
        f = stat[stat.rindex(")") + 2:].split()
        if len(f) < 22 or f[0] == "Z":
            continue
        args = [a for a in read("/proc/%s/cmdline" % n).split("\0") if a]
        if not args:
            continue
        try:
            rss = int(f[21]) * PAGE_MB
        except ValueError:
            rss = 0
        out[int(n)] = {"ppid": int(f[1]), "start": f[19], "rss_mb": rss, "args": args}
    return out


def folder_name(path):
    """A short name for the project copy a path belongs to."""
    if not path:
        return "unknown"
    path = path.replace("\\", "/")
    m = re.search(r"/gameboy-work/([^/ ]+)", path)
    if m:
        return m.group(1)
    m = re.search(r"/\.cache/gameboy-(?:capture-)?mirror-([^/ ]+)", path)
    if m:
        return m.group(1) + " (its film copy)"
    if re.search(r"/\.cache/gameboy-capture-mirror", path):
        return "main (its film copy)"
    if re.search(r"/Projects/gameboy(/|$| )", path):
        return "main"
    return path if len(path) < 40 else "..." + path[-37:]


def path_of(args):
    for i, a in enumerate(args):
        if a == "--path" and i + 1 < len(args):
            return args[i + 1]
    return ""


def kind(cmd, what=""):
    """What a command is, in plain words. `what` is the label tools/heavy.sh wrote, when there is one."""
    c = cmd
    if what == "film_graphics_card":
        return "film on the graphics card"
    if "verify.sh" in c or what in ("verify", "all_tests"):
        return "full check (every test)"
    if "validate_content" in c:
        return "content check"
    if "test.sh" in c or "GdUnitCmdTool" in c:
        n = c.count("res://") if "test.sh" in c else c.count(" -a ")
        return "test run (%d files or folders)" % n if n > 1 else "test run (one file or folder)"
    if "pipeline.sh" in c:
        return "model pipeline (Blender, then import)"
    if "blender" in c.lower():
        return "Blender"
    if "godot.sh import" in c or " --import" in c or "make_icons.sh" in c:
        return "import"
    if "anim/sheet" in c or "face_sheet" in c or "style_compare" in c:
        return "sheet of still pictures"
    if "screenshot.sh" in c:
        return "still picture"
    if what == "film" or re.search(r"capture_clip|move_strip|move_frames|move_video|cloth_film|menu_film|capture_watch|fx_bench|(move|ult)\.sh .* watch", c):
        return "film"
    if "balance_sim" in c:
        return "balance simulation"
    m = re.search(r"--script (\S+)", c)
    if m:
        return "Godot script " + m.group(1).split("/")[-1]
    if "Godot_v4" in c or "godot.sh" in c:
        return "Godot (other)"
    return "other"


def short(cmd, n=70):
    cmd = re.sub(r"\S*/(Godot_v4\S*)", "godot", cmd)
    cmd = cmd.replace(HOME, "~")
    return cmd if len(cmd) <= n else cmd[:n - 3] + "..."


def pressure(path, busy, stalled):
    m = re.search(r"^some avg10=([\d.]+) avg60=([\d.]+)", read(path), re.M)
    if not m:
        return {"avg10": None, "avg60": None, "verdict": "unknown"}
    a = float(m.group(1))
    return {"avg10": a, "avg60": float(m.group(2)),
            "verdict": "stalled" if a > stalled else "busy" if a > busy else "calm"}


def windows_free():
    try:
        r = subprocess.run(["powershell.exe", "-NoProfile", "-Command",
                            "[int]((Get-CimInstance Win32_OperatingSystem).FreePhysicalMemory/1024)"],
                           stdin=subprocess.DEVNULL, capture_output=True, text=True, timeout=5)
        d = re.sub(r"\D", "", r.stdout)
        return int(d) if d else None
    except (OSError, subprocess.SubprocessError):
        return None


def listdir(path):
    try:
        return sorted(os.listdir(path))
    except OSError:
        return []


def snapshot(ask_windows=False):
    now = time.time()
    boot = boot_time()
    procs = processes()
    kids = {}
    for pid, p in procs.items():
        kids.setdefault(p["ppid"], []).append(pid)

    def tree(pid):
        seen, todo = [], [pid]
        while todo:
            x = todo.pop()
            if x in procs and x not in seen:
                seen.append(x)
                todo.extend(kids.get(x, []))
        return seen

    def minutes_alive(pid):
        try:
            return max(0, int((now - (boot + int(procs[pid]["start"]) / TICK)) / 60))
        except (KeyError, ValueError):
            return None

    mem = {}
    for line in read("/proc/meminfo").splitlines():
        k, _, v = line.partition(":")
        if k in ("MemTotal", "MemAvailable", "SwapFree", "SwapTotal"):
            mem[k] = int(v.split()[0]) // 1024

    # RUNNING: the notes heavy.sh writes when it starts a job: jobs/<pid>.<start>.<pool>.job
    running, owners, inside = [], set(), set()
    for name in listdir(QUEUE + "/jobs"):
        if not name.endswith(".job"):
            continue
        parts = name.split(".")
        if len(parts) < 4 or not parts[0].isdigit():
            continue
        pid, start, pool = int(parts[0]), parts[1], parts[2]
        text = read("%s/jobs/%s" % (QUEUE, name)).strip()
        m = re.match(r"(\d+) (\d+) (\S+) in (.*?): (.*)", text, re.S)
        owner = int(m.group(1)) if m else None
        job_alive = pid in procs and procs[pid]["start"] == start
        owner_alive = owner in procs and procs[owner]["start"] == m.group(2) if m else False
        if not job_alive and not owner_alive:
            continue   # a note left by a job that ended
        if owner_alive:
            owners.add(owner)
        members = tree(pid) if job_alive else []
        inside.update(members)
        peak = read("%s/jobs/%s" % (QUEUE, name[:-4] + ".peak")).split()
        cmd = m.group(5) if m else ""
        running.append({
            "folder": folder_name(m.group(4) if m else ""), "kind": kind(cmd, m.group(3) if m else ""),
            "minutes": minutes_alive(pid) if job_alive else None,
            "mb_now": int(sum(procs[x]["rss_mb"] for x in members)),
            "peak_mb": int(peak[0]) if peak and peak[0].isdigit() else None,
            "pool": {"wsl": "Linux memory", "win": "Windows memory", "both": "both"}.get(pool, pool),
            "pid": pid, "command": short(cmd), "ending": not job_alive})

    # Heavy programs nobody queued: a Godot or Blender that is not inside a job above.
    for pid, p in procs.items():
        exe = os.path.basename(p["args"][0])
        if pid in inside or not (exe.startswith("Godot_v4") or exe.startswith("blender")):
            continue
        cmd = " ".join(p["args"])
        where = path_of(p["args"])
        if not where:
            try:
                where = os.readlink("/proc/%d/cwd" % pid)
            except OSError:
                where = ""
        running.append({"folder": folder_name(where), "kind": kind(cmd) + ", started outside the guard",
                        "minutes": minutes_alive(pid), "mb_now": int(p["rss_mb"]), "peak_mb": None,
                        "pool": "Linux memory", "pid": pid, "command": short(cmd), "ending": False})
    running.sort(key=lambda j: -(j["minutes"] or 0))

    # WAITING: every heavy.sh that has not started its job yet.
    notes = {}     # pid -> (since, MB it needs): it found too little Linux memory
    for n in listdir(QUEUE + "/needs"):
        f = n.split(".")
        if len(f) == 4 and f[1].isdigit():
            notes[int(f[1])] = (int(f[0]), f[2], f[3])
    tickets = {}   # pid -> (since, which line): it waits for its turn in a folder or for the film place
    for q in listdir(QUEUE):
        if not q.endswith(".lock.q"):
            continue
        for n in listdir("%s/%s" % (QUEUE, q)):
            f = n.split(".")
            if len(f) == 3 and f[1].isdigit():
                tickets[int(f[1])] = (int(f[0]), f[2], q)
    waiting = []
    for pid, p in procs.items():
        a = p["args"]
        i = next((k for k, x in enumerate(a[:2]) if os.path.basename(x) == "heavy.sh"), None)
        if i is None or (i == 1 and os.path.basename(a[0]) not in ("bash", "sh")):
            continue
        if pid in owners or len(a) <= i + 1 or a[i + 1] in ("--who", "--plan"):
            continue
        parent = procs.get(p["ppid"])
        if parent and parent["args"] == a:
            continue   # a short-lived copy heavy.sh makes of itself while it works something out
        cmd = " ".join(a[i + 1:])
        try:
            cwd = os.readlink("/proc/%d/cwd" % pid)
        except OSError:
            cwd = ""
        since, why = None, "about to start, or waits for Windows memory, a big game to close, or its turn to start (the guard keeps no note of which)"
        if pid in tickets and tickets[pid][1] == p["start"]:
            since = tickets[pid][0]
            why = ("the one film place on the graphics card is taken" if "graphics_card" in tickets[pid][2]
                   else "another job of its own folder runs first")
        if pid in notes and notes[pid][1] == p["start"]:
            since = min(since, notes[pid][0]) if since else notes[pid][0]
            if pid not in tickets:
                why = "too little Linux memory: needs %s + %d MB" % (notes[pid][2], RESERVE_MB)
        mins = int((now - since) / 60) if since else minutes_alive(pid)
        waiting.append({"folder": folder_name(path_of(a) or cwd), "kind": kind(cmd), "minutes": mins,
                        "why": why, "pid": pid, "command": short(cmd)})
    waiting.sort(key=lambda j: -(j["minutes"] or 0))

    snap = {"time": time.strftime("%H:%M:%S"), "wsl_available_mb": mem.get("MemAvailable"),
            "wsl_total_mb": mem.get("MemTotal"), "swap_free_mb": mem.get("SwapFree"),
            "windows_free_mb": windows_free() if ask_windows else None,
            "memory_pressure": pressure("/proc/pressure/memory", MEM_BUSY, MEM_STALLED),
            "disk_stall": pressure("/proc/pressure/io", IO_BUSY, IO_STALLED),
            "running": running, "waiting": waiting}
    snap["advice"] = advice(snap)
    return snap


def advice(s):
    mem_v, io_v = s["memory_pressure"]["verdict"], s["disk_stall"]["verdict"]
    n = len(s["waiting"])
    short_of_memory = sum(1 for w in s["waiting"] if w["why"].startswith("too little Linux memory"))
    if mem_v == "stalled":
        return "memory is short (pressure above 10): the guard starts nothing now. Start no new Godot work."
    if io_v == "stalled":
        return "disk stalled: start no new Godot work, it would only slow the %d running and %d waiting jobs." % (len(s["running"]), n)
    room = (s["wsl_available_mb"] or 0) - RESERVE_MB
    if short_of_memory:
        return "%d jobs already wait for Linux memory: a new Godot job goes behind them. Give helpers work that needs no Godot." % short_of_memory
    fits = next((name for name, mb in ASKS if room >= mb), None)
    if fits is None:
        return "no room: %d MB available on Linux, the smallest Godot job needs 2400 + 1000." % (s["wsl_available_mb"] or 0)
    tail = " Disk is busy, so it will be slow." if io_v == "busy" else ""
    if n:
        return "room for %s, but %d jobs wait for another reason (see above).%s" % (fits, n, tail)
    return "room for %s (%d MB available on Linux).%s" % (fits, s["wsl_available_mb"] or 0, tail)


def show(s):
    def p(x):
        return "%.0f" % x if x is not None else "?"
    out = ["Heavy-program line at %s" % s["time"]]
    win = "" if s["windows_free_mb"] is None else ", Windows %d MB free" % s["windows_free_mb"]
    out.append("Memory: Linux %s of %s MB available, swap %s MB free%s" % (
        s["wsl_available_mb"], s["wsl_total_mb"], s["swap_free_mb"], win))
    mp, io = s["memory_pressure"], s["disk_stall"]
    out.append("Memory pressure: %s (%s%% of the last 10 s lost waiting for memory, %s%% over a minute)" % (mp["verdict"], p(mp["avg10"]), p(mp["avg60"])))
    out.append("Disk stall:      %s (%s%% of the last 10 s lost waiting for the disk, %s%% over a minute)" % (io["verdict"], p(io["avg10"]), p(io["avg60"])))
    out.append("")
    out.append("RUNNING (%d)" % len(s["running"]))
    for j in s["running"] or []:
        mins = "ending" if j["ending"] else "%s min" % ("?" if j["minutes"] is None else j["minutes"])
        peak = "" if not j["peak_mb"] else ", peak %d" % j["peak_mb"]
        out.append("  %-22s %-38s %7s  %5d MB now%s" % (j["folder"][:22], j["kind"][:38], mins, j["mb_now"], peak))
    if not s["running"]:
        out.append("  nothing")
    out.append("")
    out.append("WAITING (%d), longest first" % len(s["waiting"]))
    for j in s["waiting"]:
        out.append("  %-22s %-38s %3s min  %s" % (j["folder"][:22], j["kind"][:38], "?" if j["minutes"] is None else j["minutes"], j["why"]))
    if not s["waiting"]:
        out.append("  nobody")
    out.append("")
    out.append("Advice: " + s["advice"])
    return "\n".join(out)


def main(argv):
    as_json, ask_windows, watch = "--json" in argv, "--windows" in argv, 0
    if "-h" in argv or "--help" in argv:
        print(__doc__.strip())
        return 0
    if "--watch" in argv:
        try:
            watch = max(1, int(argv[argv.index("--watch") + 1]))
        except (IndexError, ValueError):
            print("usage: tools/line.sh [--windows] [--json] [--watch <seconds>]", file=sys.stderr)
            return 2
    try:
        while True:
            s = snapshot(ask_windows)
            print(json.dumps(s, indent=1) if as_json else show(s), flush=True)
            if not watch:
                return 0
            time.sleep(watch)
            print("")
    except KeyboardInterrupt:
        return 0


if __name__ == "__main__":
    sys.exit(main(sys.argv[1:]))
