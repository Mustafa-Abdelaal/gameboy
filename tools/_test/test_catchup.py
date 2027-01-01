#!/usr/bin/env python3
"""tools/worktree.sh catchup. Run: python3 -I tools/_test/test_catchup.py (seconds, no Godot).
Each test copies the script into a throwaway repo, which the script then takes for the main folder, and points WORKTREES beside it.
CATCHUP_TEST_DIR=<folder> says where the throwaway repos are made."""
import os
import shutil
import subprocess
import tempfile
import unittest

ROOT = os.path.abspath(os.path.join(os.path.dirname(__file__), "../.."))
SCRIPT = os.path.join(ROOT, "tools", "worktree.sh")


class Catchup(unittest.TestCase):
    def setUp(self):
        where = os.environ.get("CATCHUP_TEST_DIR")
        if where:
            os.makedirs(where, exist_ok=True)
        temp = tempfile.TemporaryDirectory(dir=where)
        self.addCleanup(temp.cleanup)
        box = os.path.realpath(temp.name)
        self.main = os.path.join(box, "main")
        self.folder = os.path.join(box, "work", "helper-9")
        self.env = {k: v for k, v in os.environ.items() if not k.startswith("GIT_")}
        self.env.update(HOME=box, WORKTREES=os.path.join(box, "work"), GIT_CONFIG_NOSYSTEM="1",
                        GIT_AUTHOR_NAME="t", GIT_AUTHOR_EMAIL="t@t", GIT_COMMITTER_NAME="t", GIT_COMMITTER_EMAIL="t@t")
        for sub in ("tools", ".claude", "inbox"):
            os.makedirs(os.path.join(self.main, sub))
        shutil.copy(SCRIPT, os.path.join(self.main, "tools", "worktree.sh"))
        self.git(self.main, "init", "-q", "-b", "main")
        self.git(self.main, "config", "core.filemode", "false")  # as the real repo has it
        self.write(self.main, ".claude/keep", "x")
        self.write(self.main, ".gitignore", "inbox/\nreports/\n")
        self.write(self.main, "a.txt", "one\n")
        self.commit(self.main)
        self.git(self.main, "worktree", "add", "-q", "-b", "work/helper-9", self.folder, "main")

    def git(self, where, *args):
        return subprocess.run(["git", "-C", where, *args], env=self.env, check=True, capture_output=True, text=True).stdout

    def write(self, where, name, text):
        with open(os.path.join(where, name), "w") as f:
            f.write(text)

    def read(self, where, name):
        with open(os.path.join(where, name)) as f:
            return f.read()

    def commit(self, where):
        self.git(where, "add", "--all")
        self.git(where, "commit", "-q", "-m", "c")

    def catchup(self, name="helper-9"):
        done = subprocess.run(["bash", os.path.join(self.main, "tools", "worktree.sh"), "catchup", name],
                              env=self.env, capture_output=True, text=True)
        print(f"\n[{self.id().split('.')[-1]}] exit {done.returncode}\n{done.stdout}{done.stderr}", end="")
        return done

    def state(self):
        return (self.git(self.folder, "rev-parse", "HEAD"), self.git(self.folder, "status", "--porcelain"),
                self.read(self.folder, "a.txt"))

    def test_behind_and_clean_takes_main_in(self):
        self.write(self.folder, "mine.txt", "mine\n")
        self.commit(self.folder)
        self.write(self.main, "a.txt", "two\n")
        self.commit(self.main)
        done = self.catchup()
        self.assertEqual(done.returncode, 0)
        self.assertIn("CAUGHT UP " + self.folder, done.stdout)
        self.assertIn("import", done.stdout)
        self.assertEqual(self.state()[1:], ("", "two\n"))
        self.git(self.folder, "merge-base", "--is-ancestor", "main", "HEAD")
        self.assertTrue(os.path.exists(os.path.join(self.folder, "mine.txt")))

    def test_clash_changes_nothing(self):
        self.write(self.folder, "a.txt", "helper\n")
        self.commit(self.folder)
        self.write(self.main, "a.txt", "main\n")
        self.commit(self.main)
        before = self.state()
        done = self.catchup()
        self.assertEqual(done.returncode, 1)
        self.assertIn("a.txt", done.stdout)
        self.assertEqual(self.state(), before)
        self.assertEqual(before[1], "")

    def test_uncommitted_changes_are_refused(self):
        self.write(self.main, "new.txt", "n\n")
        self.commit(self.main)
        self.write(self.folder, "a.txt", "unsaved\n")
        before = self.state()
        done = self.catchup()
        self.assertEqual(done.returncode, 1)
        self.assertIn("a.txt", done.stdout)
        self.assertEqual(self.state(), before)

    def test_untracked_file_in_the_way_changes_nothing(self):
        self.write(self.main, "new.txt", "main's\n")
        self.commit(self.main)
        self.write(self.folder, "new.txt", "helper's\n")
        before = self.state()
        done = self.catchup()
        self.assertEqual(done.returncode, 1)
        self.assertEqual(self.state(), before)
        self.assertEqual(self.read(self.folder, "new.txt"), "helper's\n")

    def test_nothing_to_do(self):
        before = self.state()
        done = self.catchup()
        self.assertEqual(done.returncode, 0)
        self.assertIn("NOTHING TO DO", done.stdout)
        self.assertEqual(self.state(), before)

    def test_missing_folder(self):
        done = self.catchup("helper-8")
        self.assertEqual(done.returncode, 1)
        self.assertIn("no folder", done.stdout)


if __name__ == "__main__":
    unittest.main()
