#!/usr/bin/env python3
"""The guard (tools/heavy.sh) and its waiting line. Run: python3 tools/_test/test_heavy.py (about 2 minutes).
No Godot, no Blender, and never the real line: every test has a line of its own in a temporary folder, its jobs are `date` and `true`,
and the memory numbers, Windows and the list of running programs are stand-ins."""
import os
import signal
import subprocess
import tempfile
import time
import unittest

ROOT = os.path.abspath(os.path.join(os.path.dirname(__file__), "../.."))
HEAVY = os.environ.get("HEAVY_UNDER_TEST", os.path.join(ROOT, "tools", "heavy.sh"))
LINUX_GODOT = "/x/Godot_v4.8-stable_linux.x86_64"


class Guard(unittest.TestCase):
    def setUp(self):
        self.temp = tempfile.TemporaryDirectory(ignore_cleanup_errors=True)
        self.addCleanup(self.temp.cleanup)
        self.box = os.path.realpath(self.temp.name)
        self.helper = os.path.join(self.box, "gameboy-work", "helper-9")
        self.main = os.path.join(self.box, "main")
        self.queue = os.path.join(self.box, "queue")
        self.meminfo = os.path.join(self.box, "meminfo")
        stand_ins = os.path.join(self.box, "bin")
        for folder in (self.helper, self.main, stand_ins):
            os.makedirs(folder)
        for name, answer in (("powershell.exe", "echo 20000"), ("tasklist.exe", "true"), ("ps", "true"),
                             ("free", "echo 'Mem: 16000 0 0 0 0 0'")):
            with open(os.path.join(stand_ins, name), "w") as f:
                f.write("#!/usr/bin/env bash\n" + answer + "\n")
            os.chmod(f.name, 0o755)
        calm = os.path.join(self.box, "pressure")
        with open(calm, "w") as f:
            f.write("some avg10=0.00 avg60=0.00 avg300=0.00 total=0\n")
        self.disk = os.path.join(self.box, "disk")
        self.disk_stall(0)
        self.free_memory(12000)
        self.env = {k: v for k, v in os.environ.items()
                    if not k.startswith(("HEAVY_", "CAPTURE_")) and k not in ("GODOT_BIN", "BLENDER_BIN")}
        self.env.update(HOME=self.box, PATH=stand_ins + ":" + os.environ["PATH"], HEAVY_QUEUE_DIR=self.queue, HEAVY_LOG_DIR=self.box,
                        HEAVY_MEMINFO=self.meminfo, HEAVY_PRESSURE=calm, HEAVY_IO_PRESSURE=self.disk, HEAVY_POOL="wsl", HEAVY_WAIT="100", GIT_CEILING_DIRECTORIES=self.box)

    def free_memory(self, mb):
        with open(self.meminfo + ".new", "w") as f:
            f.write("MemAvailable: %d kB\nSwapFree: 4000000 kB\n" % (mb * 1024))
        os.replace(self.meminfo + ".new", self.meminfo)

    def disk_stall(self, percent):
        with open(self.disk + ".new", "w") as f:
            f.write("some avg10=%d.50 avg60=0.00 avg300=0.00 total=0\nfull avg10=0.00 avg60=0.00 avg300=0.00 total=0\n" % percent)
        os.replace(self.disk + ".new", self.disk)

    def stand_in(self, name, lines):
        with open(os.path.join(self.box, "bin", name + ".new"), "w") as f:
            f.write("#!/usr/bin/env bash\n" + lines + "\n")
        os.chmod(f.name, 0o755)
        os.replace(f.name, os.path.join(self.box, "bin", name))

    def a_job_that_runs(self, pool="wsl"):
        """A job of this line that has started and goes on: a sleeping program, and the note heavy.sh writes about a running job.
        The note names this test as the job's heavy.sh: the watchdog throws away notes of which both are gone."""
        def started_at(pid):
            with open("/proc/%d/stat" % pid) as f:
                return f.read().rsplit(") ", 1)[1].split()[19]
        job = subprocess.Popen(["sleep", "300"])
        self.addCleanup(lambda: (job.kill(), job.wait()))
        os.makedirs(os.path.join(self.queue, "jobs"), exist_ok=True)
        with open(os.path.join(self.queue, "jobs", "%d.%s.%s.job" % (job.pid, started_at(job.pid), pool)), "w") as f:
            f.write("%d %s other in /x: sleep 300\n" % (os.getpid(), started_at(os.getpid())))
        return job

    def heavy(self, *words, here=None, **extra):
        return subprocess.run([HEAVY, *words], cwd=here or self.main, env=dict(self.env, **extra), capture_output=True, text=True, timeout=120)

    def start(self, *words, here=None, **extra):
        job = subprocess.Popen([HEAVY, *words], cwd=here or self.main, env=dict(self.env, **extra), stdout=subprocess.DEVNULL, stderr=subprocess.DEVNULL)
        self.addCleanup(lambda: job.poll() is None and (job.terminate(), job.wait()))
        return job


class FullCheck(Guard):
    FULL = (("tools/verify.sh",), ("tools/test.sh",), ("bash", "-c", "tools/verify.sh > /x.log 2>&1"), ("bash", "-c", "cd . && tools/test.sh 2>&1 | tail"),
            ("bash", "-c", "tools/test.sh; echo done"), ("bash", "-c", "tools/test.sh\necho done"),
            ("bash", "-c", "bash -c 'tools/test.sh'"), ("bash", "-c", "'tools/test.sh' | tail"), ("python3", "tools/test_parallel.py"),
            ("tools/test.sh", "res://tests"), ("tools/test.sh", "res://tests/"), ("tools/test.sh", "tests"), ("tools/test.sh", "tests/"),
            ("tools/test.sh", "res://tests/unit", "res://tests"), ("bash", "-c", "tools/test.sh 'res://tests' 2>&1"))

    def test_a_work_folder_may_not_run_the_full_check(self):
        for words in self.FULL:
            done = self.heavy(*words, here=self.helper)
            self.assertEqual(done.returncode, 77, words)
            self.assertIn("REFUSED: no full check in a helper's work folder", done.stderr)
            self.assertEqual(done.stderr.count("\n"), 1, "the message is one line")
        self.assertFalse(os.path.exists(os.path.join(self.queue, "needs")), "a refused job never stood in line")

    def test_the_main_folder_may(self):
        for words in self.FULL:
            done = self.heavy("--plan", *words)
            self.assertEqual(done.returncode, 0, done.stderr)
            self.assertIn("full_test_run=1", done.stdout)
            self.assertIn("needs=5500+1000", self.heavy("--plan", *words, GODOT_BIN=LINUX_GODOT, HEAVY_POOL="").stdout, words)

    def test_a_work_folder_may_run_chosen_tests(self):
        for words in (("tools/test.sh", "res://tests/unit/a.gd"), ("tools/test.sh", "tests/unit/a.gd"), ("bash", "-c", "tools/test.sh res://tests/unit 2>&1"),
                      ("tools/godot.sh", "import"), ("bash", "my_test.sh"), ("true",),
                      ("bash", "-c", "tools/test.sh \"res://tests/unit/a.gd\""), ("bash", "-c", "tools/test.sh 'res://tests/unit/a.gd'"),
                      ("bash", "-c", "\"tools/test.sh\" \"res://tests/unit/a.gd\"")):
            self.assertEqual(self.heavy("--plan", *words, here=self.helper).returncode, 0, words)

    def test_a_path_without_res_counts_as_chosen_files(self):
        for mb, words in ((2400, ("tools/test.sh", "tests/unit/a.gd")), (2400, ("bash", "-c", "tools/test.sh './tests/unit/a.gd'")),
                          (2400, ("tools/test.sh", self.helper + "/tests/unit/a.gd")), (3100, ("tools/test.sh", "tests/unit/a.gd", "tests/unit/b.gd"))):
            out = self.heavy("--plan", *words, here=self.helper, GODOT_BIN=LINUX_GODOT, HEAVY_POOL="").stdout
            self.assertIn("needs=%d+1000 MB alone_in_folder=1 full_test_run=0" % mb, out, words)


class Asks(Guard):
    """What each kind of job asks for (docs/research/2026-12-31/workflow-audit.md, "Right-sized memory asks")."""

    def asks(self, needs, *words, **extra):
        self.env.pop("HEAVY_POOL", None)
        out = self.heavy("--plan", *words, **extra).stdout
        self.assertTrue(out.startswith(needs + " alone"), (words, extra, out))

    def test_on_the_linux_godot(self):
        blender = "/x/blender-linux/blender"
        sheet = ("tools/anim/sheet.sh", "assets/a/a_model.tscn", "assets/a/a_imported.res", "Slash", "/x.png")
        for mb, words in ((5500, ("tools/verify.sh",)), (5500, ("tools/test.sh",)), (2400, ("tools/test.sh", "res://tests/a.gd")),
                          (2400, ("tools/test.sh", "res://tests/integration/test_battle_scene.gd")), (3100, ("tools/test.sh", "res://a.gd", "res://b.gd")),
                          (2800, ("tools/godot.sh", "headless", "--script", "res://tools/validate_content.gd")), (2500, ("tools/godot.sh", "import")),
                          (1700, (blender, "-b", "--python", "x.py")), (4200, sheet), (3000, ("bash", "my_job.sh")),
                          (3000, ("bash", "-c", blender + " -b x; tools/godot.sh import")), (3000, ("tools/anim/move.sh", "alice", "build", "x.form.md")),
                          (3100, ("bash", "-c", "tools/godot.sh import && tools/test.sh res://a.gd res://b.gd"))):
            self.asks("pool=wsl needs=%d+1000 MB" % mb, *words, GODOT_BIN=LINUX_GODOT)

    def test_what_running_programs_still_grow_is_not_counted_as_free(self):
        godot = "1024000 Godot_v4.8-stab " + LINUX_GODOT + " --path /x --headless "   # each holds 1000 MB now
        for full_size, words in ((2400, "-s Tool.gd -a res://a.gd"), (3100, "-s Tool.gd -a res://a.gd -a res://b.gd"), (2500, "--import"),
                                 (2700, "-s Tool.gd -c -rd /r -rc 1 -a a.gd -a b.gd"), (2800, "--script res://tools/validate_content.gd")):
            with open(os.path.join(self.box, "bin", "ps"), "w") as f:
                f.write("#!/usr/bin/env bash\necho '%s'\n" % (godot + words))
            self.assertIn("WSL %d MB" % (12000 - full_size + 1000), self.heavy("--plan", "true").stdout, words)

    def test_while_a_big_game_runs(self):
        with open(os.path.join(self.box, "bin", "tasklist.exe"), "w") as f:
            f.write("#!/usr/bin/env bash\necho '\"BigGame.exe\",\"1\"'\n")
        games = os.path.join(self.box, "games.txt")
        with open(games, "w") as f:
            f.write("BigGame\n")
        content = ("tools/godot.sh", "headless", "--script", "res://tools/validate_content.gd")
        for may, words in ((True, ("tools/test.sh", "res://tests/a.gd")), (True, content), (False, ("tools/godot.sh", "import")),
                           (False, ("python3", "tools/pipeline/toon_setup.py")), (False, ("tools/test.sh", "res://a.gd", "res://b.gd")), (False, ("bash", "my_job.sh"))):
            out = self.heavy("--plan", *words, GODOT_BIN=LINUX_GODOT, HEAVY_GAMES_FILE=games).stdout
            self.assertIn("this may start, one at a time" if may else "this waits until it is closed", out, words)
        # the same rule where a job really starts
        self.assertEqual(self.heavy("true", HEAVY_GAMES_FILE=games, HEAVY_MB="2800", HEAVY_WAIT="1").returncode, 0)
        for extra, words in (({"HEAVY_MB": "2801"}, ("true",)), ({}, ("echo", "godot.sh import"))):
            done = self.heavy(*words, HEAVY_GAMES_FILE=games, HEAVY_WAIT="1", **extra)
            self.assertEqual(done.returncode, 75, words)
            self.assertIn("big game (BigGame)", done.stdout)

    def test_without_the_linux_godot(self):
        for needs, words in (("pool=win needs=7000+1000 MB", ("tools/verify.sh",)), ("pool=win needs=2500+1000 MB", ("tools/test.sh", "res://tests/a.gd")),
                             ("pool=both needs=2500+1000 MB", ("tools/godot.sh", "import")), ("pool=both needs=3000+1000 MB", ("bash", "my_job.sh")),
                             ("pool=both needs=2000+1000 MB", ("/mnt/f/DevTools/Blender/blender.exe", "-b")),
                             ("pool=wsl needs=4200+1000 MB", ("tools/anim/sheet.sh", "a.tscn", "a_imported.res", "Slash", "/x.png"))):
            self.asks(needs, *words)


class SilentWindows(Guard):
    """Windows programs that never answer. They also refuse the polite stop, and leave a part of themselves behind."""
    SILENT = "trap '' TERM\necho asked >> %s\nsleep 40\necho 20000"

    def setUp(self):
        super().setUp()
        self.asked = os.path.join(self.box, "asked")

    def times_asked(self):
        if not os.path.exists(self.asked):
            return 0
        with open(self.asked) as f:
            return f.read().count("asked")

    def test_the_question_is_cut_off_and_the_first_job_still_starts(self):
        self.stand_in("powershell.exe", self.SILENT % self.asked)
        began = time.time()
        done = self.heavy("true")
        self.assertEqual(done.returncode, 0, done.stdout + done.stderr)
        self.assertGreater(time.time() - began, 7.5, "Windows gets its 8 seconds")
        self.assertLess(time.time() - began, 20)
        # what is left of the silent program does not keep the lock
        self.assertEqual(subprocess.run(["flock", "-n", os.path.join(self.queue, "start.lock"), "true"]).returncode, 0)

    def test_no_answer_is_not_read_as_plenty(self):
        self.stand_in("powershell.exe", self.SILENT % self.asked)
        self.a_job_that_runs()
        for pool, words in (("wsl", "Linux jobs run one at a time"), ("win", "Windows does not say how much memory is free")):
            done = self.heavy("true", HEAVY_POOL=pool, HEAVY_WAIT="1", HEAVY_WIN_LIMIT="1")
            self.assertEqual(done.returncode, 75, pool)
            self.assertIn(words, done.stdout)

    def test_a_silent_list_of_programs_keeps_the_last_answer(self):
        self.stand_in("tasklist.exe", self.SILENT % self.asked)
        games = os.path.join(self.box, "games.txt")
        with open(games, "w") as f:
            f.write("BigGame\n")
        for before, code in (("", 0), ("BigGame", 75)):
            os.makedirs(self.queue, exist_ok=True)
            with open(os.path.join(self.queue, "game"), "w") as f:
                f.write("%d %s\n" % (time.time() - 60, before))
            done = self.heavy("true", HEAVY_GAMES_FILE=games, HEAVY_MB="2900", HEAVY_WAIT="1", HEAVY_WIN_LIMIT="1")
            self.assertEqual(done.returncode, code, before + done.stdout)
        self.assertEqual(self.times_asked(), 2)

    def test_an_answer_is_used_again_for_five_seconds(self):
        self.stand_in("powershell.exe", "echo asked >> %s\necho 4321" % self.asked)
        for _ in range(2):
            self.assertIn("Windows 4321 MB", self.heavy("--plan", "true").stdout)
        self.assertEqual(self.times_asked(), 1)
        time.sleep(5)
        self.heavy("--plan", "true")
        self.assertEqual(self.times_asked(), 2)
        # "not known" too, counted from the end of the question; and a job that starts makes the next one ask anew
        self.stand_in("powershell.exe", self.SILENT % self.asked)
        time.sleep(5)
        for _ in range(2):
            self.heavy("--plan", "true", HEAVY_WIN_LIMIT="2")
        self.assertEqual(self.times_asked(), 3)
        self.stand_in("powershell.exe", "echo asked >> %s\necho 4321" % self.asked)
        self.heavy("true")
        self.heavy("--plan", "true")
        self.assertEqual(self.times_asked(), 4)


class StalledDisk(Guard):
    def test_it_holds_a_second_job_and_never_the_only_one(self):
        self.disk_stall(95)
        self.assertEqual(self.heavy("true", HEAVY_WAIT="1").returncode, 0, "nothing else runs")
        for pool in ("win", "wsl"):   # the job that runs; a film on Windows loads the disk as well
            job = self.a_job_that_runs(pool)
            done = self.heavy("true", HEAVY_WAIT="1")
            self.assertEqual(done.returncode, 75, pool)
            self.assertIn("the disk cannot keep up", done.stdout)
            job.kill()
            job.wait()
            self.assertEqual(self.heavy("true", HEAVY_WAIT="1").returncode, 0, "the other job has ended")

    def test_a_disk_that_is_only_busy_holds_nobody(self):
        self.a_job_that_runs()
        self.disk_stall(80)
        self.assertEqual(self.heavy("true", HEAVY_WAIT="1").returncode, 0)
        self.assertEqual(self.heavy("true", HEAVY_WAIT="1", HEAVY_IO_MAX="70").returncode, 75)


class PeaksList(Guard):
    """The list of what each job used, which also says what the command was."""
    FIRST = "time\tkind\tfolder\tbudget_mb\tpeak_mb\tlowest_available_mb\texit\tpool"
    ROW = "2026-12-29 10:00:00\tother\t/x\t2000\t1500\t4000\t0\twsl"

    def after(self, before, *words):
        path = os.path.join(self.box, "gameboy-heavy-peaks.tsv")
        if before is not None:
            with open(path, "w") as f:
                f.write(before)
        self.assertEqual(self.heavy(*words).returncode, 0)
        with open(path) as f:
            return f.read().split("\n")

    def test_the_command_is_written_down_and_old_lines_stay_as_they_were(self):
        now = self.FIRST + "\tasked\twaited_s"
        row_now = self.ROW + "\t2026-12-29 09:59:00\t60"
        for before in (None, self.FIRST + "\n" + self.ROW + "\n", now + "\n" + self.ROW + "\n" + row_now + "\n", now + "\tcommand\n" + row_now + "\n"):
            lines = self.after(before, "bash", "-c", "true\ttab\necho second line")
            self.assertEqual(lines[0], now + "\tcommand")
            if before:
                self.assertEqual(lines[1:-2], before.split("\n")[1:-1])
            last = lines[-2].split("\t")
            self.assertEqual(len(last), 11)
            self.assertEqual((last[1], last[6], last[7], last[10]), ("other", "0", "wsl", "bash -c true tab echo second line"))

    def test_a_job_that_gives_up_is_written_down_with_the_time_it_waited(self):
        other = os.path.join(self.box, "other")
        os.makedirs(other)
        lock = os.path.join(self.queue, "folder" + self.main.replace("/", "_") + ".lock")
        for reason, here, words in (("memory", other, "WSL has 2000 MB free"), ("folder", self.main, "another heavy job runs in"), ("start", other, "others are starting")):
            self.free_memory(2000 if reason == "memory" else 12000)
            held = {"folder": lock, "start": os.path.join(self.queue, "start.lock")}.get(reason)
            holder = held and subprocess.Popen(["flock", held, "sleep", "300"], start_new_session=True)
            time.sleep(0.5)
            try:
                done = self.heavy("echo", reason, here=here, HEAVY_WAIT="2")
            finally:
                if holder:
                    os.killpg(holder.pid, signal.SIGKILL)
                    holder.wait()
            self.assertEqual(done.returncode, 75, reason)
            self.assertIn("BUSY: " + words, done.stdout)
            with open(os.path.join(self.box, "gameboy-heavy-peaks.tsv")) as f:
                last = f.read().split("\n")[-2].split("\t")
            self.assertEqual((len(last), last[2], last[4:8], last[10]), (11, here, ["-", "-", "75", "wsl"], "echo " + reason))
            self.assertIn(int(last[9]), range(2, 20), reason)


class OldBigJob(Guard):
    """Turns of 20 seconds instead of 5 minutes. A turn with an even number holds younger jobs back, the next one lets them past."""
    HOLD = 20

    def setUp(self):
        super().setUp()
        self.env.update(HEAVY_FAIR="1", HEAVY_HOLD=str(self.HOLD), HEAVY_ALONE="0")

    def old_big_job(self, name, needs):
        """It has waited 100 seconds already. Every job has a folder of its own, so that only memory decides who goes first."""
        here = os.path.join(self.box, name)
        os.makedirs(here)
        return self.start("bash", "-c", "date +%s > started", here=here, HEAVY_MB=str(needs), HEAVY_SINCE=str(int(time.time()) - 100))

    def started(self, name, wait):
        """The second at which this job started, or None when it did not within `wait` seconds."""
        path, end = os.path.join(self.box, name, "started"), time.time() + wait
        while time.time() < end:
            if os.path.exists(path) and os.path.getsize(path):
                with open(path) as f:
                    return int(f.read())
            time.sleep(0.2)
        return None

    def small_job(self, name):
        here = os.path.join(self.box, name)
        os.makedirs(here)
        self.start("bash", "-c", "date +%s > started", here=here, HEAVY_MB="1000")

    def wait_for_a_holding_turn(self):
        while int(time.time()) // self.HOLD % 2 or time.time() % self.HOLD > 2:
            time.sleep(0.2)

    def notes(self):
        return os.listdir(os.path.join(self.queue, "needs"))

    def test_it_holds_younger_jobs_for_one_turn_keeps_its_place_and_goes_when_it_fits(self):
        self.free_memory(5000)
        big = self.old_big_job("big", 8000)
        # a second old job, so that the two together do not hold the line without a break either
        self.old_big_job("big2", 7000)
        time.sleep(2)
        self.assertEqual(len(self.notes()), 2)
        self.wait_for_a_holding_turn()
        turn = int(time.time()) // self.HOLD
        self.small_job("small")
        at = self.started("small", 2.5 * self.HOLD)
        self.assertIsNotNone(at, "the small job fits and must get past the big ones")
        self.assertEqual(at // self.HOLD, turn + 1, "held back in the holding turn, past the big ones in the very next one")
        self.assertIsNone(self.started("big", 0.5))
        self.assertEqual(len(self.notes()), 2, "the big jobs keep their places")
        self.assertIsNone(big.poll())
        self.free_memory(9500)
        self.assertIsNotNone(self.started("big", 30), "it starts as soon as its memory is there")

    def test_in_a_holding_turn_memory_that_comes_free_goes_to_the_old_job_first(self):
        self.free_memory(5000)
        self.wait_for_a_holding_turn()
        self.old_big_job("big", 8000)
        time.sleep(1)
        self.small_job("small")
        time.sleep(1)
        self.free_memory(9500)
        big, small = self.started("big", 40), self.started("small", 40)
        self.assertIsNotNone(big)
        self.assertIsNotNone(small)
        self.assertLessEqual(big, small)


if __name__ == "__main__":
    unittest.main()
