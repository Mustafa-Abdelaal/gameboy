#!/usr/bin/env python3
"""The guard (tools/heavy.sh) and its waiting line. Run: python3 tools/_test/test_heavy.py (about 2 minutes).
No Godot, no Blender, and never the real line: every test has a line of its own in a temporary folder, its jobs are `date` and `true`,
and the memory numbers, Windows and the list of running programs are stand-ins."""
import os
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
        self.free_memory(12000)
        self.env = {k: v for k, v in os.environ.items()
                    if not k.startswith(("HEAVY_", "CAPTURE_")) and k not in ("GODOT_BIN", "BLENDER_BIN")}
        self.env.update(HOME=self.box, PATH=stand_ins + ":" + os.environ["PATH"], HEAVY_QUEUE_DIR=self.queue, HEAVY_LOG_DIR=self.box,
                        HEAVY_MEMINFO=self.meminfo, HEAVY_PRESSURE=calm, HEAVY_POOL="wsl", HEAVY_WAIT="100", GIT_CEILING_DIRECTORIES=self.box)

    def free_memory(self, mb):
        with open(self.meminfo + ".new", "w") as f:
            f.write("MemAvailable: %d kB\nSwapFree: 4000000 kB\n" % (mb * 1024))
        os.replace(self.meminfo + ".new", self.meminfo)

    def heavy(self, *words, here=None, **extra):
        return subprocess.run([HEAVY, *words], cwd=here or self.main, env=dict(self.env, **extra), capture_output=True, text=True, timeout=120)

    def start(self, *words, here=None, **extra):
        job = subprocess.Popen([HEAVY, *words], cwd=here or self.main, env=dict(self.env, **extra), stdout=subprocess.DEVNULL, stderr=subprocess.DEVNULL)
        self.addCleanup(lambda: job.poll() is None and (job.terminate(), job.wait()))
        return job


class FullCheck(Guard):
    FULL = (("tools/verify.sh",), ("tools/test.sh",), ("bash", "-c", "tools/verify.sh > /x.log 2>&1"), ("bash", "-c", "cd . && tools/test.sh 2>&1 | tail"),
            ("bash", "-c", "tools/test.sh; echo done"), ("bash", "-c", "tools/test.sh\necho done"))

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

    def test_a_work_folder_may_run_chosen_tests(self):
        for words in (("tools/test.sh", "res://tests/unit/a.gd"), ("tools/test.sh", "tests/unit/a.gd"), ("bash", "-c", "tools/test.sh res://tests/unit 2>&1"),
                      ("tools/godot.sh", "import"), ("bash", "my_test.sh"), ("true",)):
            self.assertEqual(self.heavy("--plan", *words, here=self.helper).returncode, 0, words)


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
