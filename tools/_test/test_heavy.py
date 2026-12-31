#!/usr/bin/env python3
"""The guard (tools/heavy.sh) and its waiting line. Run: python3 tools/_test/test_heavy.py (about 1 minute).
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


if __name__ == "__main__":
    unittest.main()
