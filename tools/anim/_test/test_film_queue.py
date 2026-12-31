#!/usr/bin/env python3
"""The queue (tools/heavy.sh) sends the watch films to the graphics card, and brings a film's copy of the project up to date before the
film takes the one film place. Run: python3 tools/anim/_test/test_film_queue.py (no Godot is started; needs Windows beside WSL and
skips without it)."""
import os
import shutil
import subprocess
import tempfile
import unittest

ROOT = os.path.abspath(os.path.join(os.path.dirname(__file__), "../../.."))
HEAVY = os.path.join(ROOT, "tools", "heavy.sh")


@unittest.skipUnless(shutil.which("powershell.exe"), "needs Windows beside WSL")
class FilmQueue(unittest.TestCase):
    def plan(self, *words, **extra):
        env = dict(os.environ, GODOT_BIN="/x/Godot_v4.8-stable_linux.x86_64")
        for name in ("CAPTURE_GPU", "HEAVY_MB", "HEAVY_POOL", "HEAVY_ALONE", "BLENDER_BIN"):
            env.pop(name, None)
        env.update(extra)
        box = tempfile.TemporaryDirectory()   # a waiting line of its own, never the real one
        self.addCleanup(box.cleanup)
        env["HEAVY_QUEUE_DIR"] = box.name
        return subprocess.run([HEAVY, "--plan", *words], cwd=ROOT, env=env, capture_output=True, text=True).stdout

    def test_the_watch_films_go_to_the_graphics_card_and_a_build_does_not(self):
        for words in (("tools/capture_watch.sh", "30", "--watch=/x.json"), ("tools/ult/ult.sh", "alice", "watch"), ("tools/anim/move.sh", "alice", "watch", "basic")):
            self.assertIn("pool=win needs=2100+1000", self.plan(*words), words)
        self.assertIn("pool=wsl", self.plan("tools/anim/move.sh", "alice", "build", "pipeline/alice/forms/X.form.md", "--from", "watch"))

    def test_the_linux_blender_needs_linux_memory_only(self):
        linux = "/x/blender-linux/blender"
        windows = "/mnt/f/DevTools/Blender/blender.exe"
        wrapper = ("tools/blender/run_blender.sh", "x.py")
        pipeline = ("tools/pipeline.sh", "prep", "alice")
        self.assertIn("pool=wsl needs=1700+1000 MB alone_in_folder=1", self.plan(linux, "-b"))
        self.assertIn("pool=wsl needs=1700+1000", self.plan(linux, "-b", GODOT_BIN="/x/Godot.exe"))
        # any program that is there stands in for the Linux Blender that BLENDER_BIN names
        self.assertIn("pool=wsl needs=1700+1000", self.plan(*wrapper, BLENDER_BIN="/bin/true"))
        self.assertIn("pool=wsl needs=2500+1000", self.plan(*pipeline, BLENDER_BIN="/bin/true"))
        for words, extra in (((windows, "-b"), {}), ((windows, "-b"), {"BLENDER_BIN": "/bin/true"}), (wrapper, {}),
                             (wrapper, {"BLENDER_BIN": windows}), (wrapper, {"BLENDER_BIN": "/x/not/there"})):
            self.assertIn("pool=both needs=2000+1000", self.plan(*words, **extra), (words, extra))
        self.assertIn("pool=both needs=2000+1000 MB (on Windows; 2500+1000 MB on Linux)", self.plan(*pipeline))
        self.assertIn("pool=both", self.plan(*pipeline, BLENDER_BIN="/bin/true", GODOT_BIN="/x/Godot.exe"))
        self.assertIn("pool=both", self.plan(linux, "-b", HEAVY_POOL="both"))

    def test_the_copy_is_made_before_the_film_takes_its_place(self):
        """A stand-in project: its copy step and its film each note whether the one film place (a lock file) is taken at that moment."""
        with tempfile.TemporaryDirectory() as box:
            here, queue = os.path.join(box, "proj"), os.path.join(box, "queue")
            os.makedirs(os.path.join(here, "tools"))
            note = 'if flock -n "$HEAVY_QUEUE_DIR/folder_graphics_card.lock" true; then p=free; else p=taken; fi; echo "%s card=${CAPTURE_GPU:-} place=$p" >> "$NOTES"\n'
            for name, word in (("capture_mirror.sh", "copy"), ("move_strip.sh", "film")):
                with open(os.path.join(here, "tools", name), "w") as f:
                    f.write("#!/usr/bin/env bash\n" + note % word)
                os.chmod(f.name, 0o755)
            env = dict(os.environ, HEAVY_QUEUE_DIR=queue, HEAVY_LOG_DIR=box, NOTES=os.path.join(box, "notes.txt"), HEAVY_MB="1", HEAVY_WAIT="20",
                       GIT_CEILING_DIRECTORIES=box)
            for name in ("CAPTURE_GPU", "CAPTURE_MIRROR", "HEAVY_SINCE", "HEAVY_POOL", "HEAVY_ALONE", "HEAVY_MAX"):
                env.pop(name, None)
            done = subprocess.run([HEAVY, "tools/move_strip.sh", "/x.png"], cwd=here, env=env, capture_output=True, text=True)
            if done.returncode == 75:
                self.skipTest("the PC is busy: " + done.stdout.strip())
            self.assertEqual(done.returncode, 0, done.stdout + done.stderr)
            with open(env["NOTES"]) as f:
                self.assertEqual(f.read().split("\n")[:2], ["copy card=1 place=free", "film card=1 place=taken"])
            with open(os.path.join(box, "gameboy-heavy-peaks.tsv")) as f:
                self.assertIn("film_graphics_card", f.read())


if __name__ == "__main__":
    unittest.main()
