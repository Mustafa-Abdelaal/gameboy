#!/usr/bin/env python3
"""A filled move form to a move in the game, with one command (run it through tools/anim/move.sh):

  tools/anim/move.sh <id> build pipeline/<id>/forms/<Name>.form.md [--from STEP] [--pick BEAT=CLIP]

The steps: form, find, plan, try, keep, skin, hit, reindex, wire, validate, watch. It stops at the first line that needs you and
ends with one line: PASS, or `STOP <step>: ... Next: ...`, or WAIT. Do that one thing and run the same command again.
What is only a sum it corrects by itself (a line AUTO); the form stays as you wrote it, the numbers are in pipeline/<id>/recipes/<Name>.auto.json.
A step whose input did not change is skipped (SKIP), with what it said last time.

  --from STEP     do this step and all after it again. `--from plan` also writes the plan's files again (a hand-changed one is kept in work/before_plan).
  --pick 2=3      beat 2 of `find` plays its clip 3; 2=recipe: a recipe. Remembered for the next runs.
  --new-version   only for the one who wrote a new version of the form: the count of fix rounds starts at 0 again.

What it remembers is in pipeline/<id>/work/build/<Name>/: state.json, log.txt (all that the steps printed), round_<n>/ (the files of each round).
"""
import argparse
import contextlib
import hashlib
import io
import json
import os
import re
import shutil
import subprocess
import sys
import time
import traceback

sys.path.insert(0, os.path.dirname(os.path.abspath(__file__)))
import corrections  # noqa: E402
import find_clip as fc  # noqa: E402
import move  # noqa: E402
import move_checks  # noqa: E402
import plan_move as pm  # noqa: E402
import watch_move  # noqa: E402
import wire_move as wm  # noqa: E402

ROOT = move.ROOT
STEPS = ("form", "find", "plan", "try", "keep", "skin", "hit", "reindex", "wire", "validate", "watch")
ROUNDS = 3                  # fix rounds per form
AUTO = {"try": 3, "hit": 2, "watch": 3}    # how often it may correct sums by itself after this step; each time after `watch` is one more film
LIMIT_S = 480               # no new step starts when it would end later than this: whoever runs it has 10 minutes per command
PATIENCE_S, LOOK_S = 240, 15    # how long to wait for free memory, and how often to look
USUAL_S = {"find": 90, "try": 110, "keep": 25, "hit": 25, "reindex": 45, "validate": 45, "watch": 120}    # the steps that start Godot
HIT_NEAR_S = 0.03           # a blow this near to the form's time is good
# Clips with a wrong name or a broken pose (real-clips.md, "Do not use"): never taken unless the form names them
WRONG_CLIPS = {"gintoki": ("HSR_Resheath", "HSR_Guard_Push", "HSR_Idle_Welt")}
READY_MADE = {"gintoki": ("basic", "light", "heavy")}    # kinds with a join in gintoki-formulas.md
AGAIN = "then run the same command again"
QUIET = ("What the body does", "If the pictures look right", "To let `find`", "Put it back with", "Next:", "Saved in", "KEPT ", "To make the game", "Took ", "SAME ")


class Halt(Exception):
    """The run ends here. line: the last line that is printed."""

    def __init__(self, line, code=1):
        super().__init__(line)
        self.line, self.code = line, code


class Again(Exception):
    """A step found faults that are only sums. rows, parts: the corrections (corrections.py); the run goes on from `find` with them."""

    def __init__(self, step, rows=(), parts=(), moment=""):
        super().__init__(step)
        self.step, self.rows, self.parts, self.moment = step, list(rows), list(parts), moment


def halt(step, said, then=None, code=1):
    """-> Halt with the one line `STOP <step>: what. Next: one action`"""
    said = re.sub(r"^STOP\s+", "", " ".join(said.split()))
    if then is None:
        what, sign, todo = said.partition("Next:") if "Next:" in said else said.partition("Fix:")
        said, then = (what, todo) if sign else (said, "stop and report this line")
        if sign == "Fix:":
            then = then.rstrip(". ") + ", " + AGAIN
    return Halt("STOP %s: %s. Next: %s." % (step, said.rstrip(" .:"), then.strip().rstrip(".")), code)


def sha(*texts):
    return hashlib.sha256("\0".join(texts).encode("utf-8")).hexdigest()


# ---------------------------------------------------------------- the skin

def skin_with(text, cid, moment, clip):
    """The skin's text with this move's clip in it; no other line changes. moment: basic, light or heavy. clip: custom/<Name>"""
    new = wm.dict_set(text, "move_anims", "%s_%s" % (cid, moment), '[&"%s"]' % clip)
    if moment == "basic":
        line = 'anim_attack = &"%s"' % clip
        if re.search(r"^anim_attack = ", new, re.M):
            new = re.sub(r"^anim_attack = .*$", lambda _: line, new, count=1, flags=re.M)
        else:
            new = re.sub(r"^move_anims = \{", lambda _: line + "\nmove_anims = {", new, count=1, flags=re.M)
    strange = [x for x in other_lines(text, new) if not x.startswith(('&"%s_%s": ' % (cid, moment), "anim_attack = " if moment == "basic" else "\0", "move_anims = {", "}"))]
    if strange:
        raise move.Stop("the skin file is written in a way this command cannot change safely (%s). Next: report this line; nothing was written" % strange[0].strip())
    return new


def other_lines(old, new):
    """The lines that are in only one of the two texts; the comma at the end of a line does not count."""
    a, b = [x.rstrip(",") for x in old.splitlines()], [x.rstrip(",") for x in new.splitlines()]
    out = []
    for one, two in ((a, b), (b, a)):
        left = list(two)
        for x in one:
            if x in left:
                left.remove(x)
            else:
                out.append(x)
    return out


# ---------------------------------------------------------------- the hit time

def stops_of(text):
    """The seconds detect_hits.sh printed."""
    return [float(x) for x in re.findall(r"^\s*hit at (\d+\.\d+) s", text, re.M)]


def opens_itself(rows):
    """Is there a `vanish` row between the strike row and the first hit? Then the cut opens by itself."""
    hits = [int(c[0]) for c in rows["C"] if c[3] in ("release", "hit", "give")]
    all_beats = fc.beats(rows)
    strikes = [b["b"] for b in all_beats if hits and b["verb"] == "strike" and b["b"] <= hits[0]]
    return bool(strikes) and any(b["verb"] == "vanish" and strikes[-1] <= b["a"] < hits[0] for b in all_beats)


def hit_sums(planned, stops, parts, spans, all_beats, contact):
    """Compares the blow in the clip with the form's hit. planned, stops: seconds of the clip. spans: like move_checks.rough_spans.
    contact: the form's frame of the hit. -> (words, None or (part number from 0, its old "to", its new "to"))"""
    if not stops:
        return "planned %.2f s, no stop of a limb found in the clip: report it" % planned, None
    there = min(stops, key=lambda t: abs(t - planned))
    late = there - planned    # above 0: the blow comes later than planned
    words = "planned %.2f s, measured %.2f s" % (planned, there)
    if abs(late) <= HIT_NEAR_S + 1e-6:
        return words + ": good", None
    words += ", %.2f s too %s" % (abs(late), "late" if late > 0 else "early")
    change, why = gather_change(late, parts, spans, all_beats, contact)
    return words + why, change


def gather_change(late, parts, spans, all_beats, contact):
    """The part of the `gather` row before the hit gets so much shorter that the blow comes `late` seconds sooner.
    -> (None or (part number from 0, its old "to", its new "to"), why not)"""
    before = [b for b in all_beats if b["verb"] == "gather" and b["b"] <= contact]
    if not before:
        return None, "; no gather row, so nothing to change: report both times"
    end = (before[-1]["b"] - all_beats[0]["a"]) / 60.0
    at = next((i for i, s in enumerate(spans) if end <= s[2] + 0.001), None)
    if at is None or "to" not in parts[at]:
        return None, "; the gather part has no \"to\" to change: report both times"
    old = float(parts[at]["to"])
    new = round(old - late * float(parts[at].get("speed", 1)), 3)
    if new <= float(parts[at].get("from", 0)):
        return None, "; the gather part is too short to change: report both times"
    return (at, old, new), ""


# ---------------------------------------------------------------- the clips

def not_mine(line, cid, heroes):
    """Is this line of the content check about another hero's file? Then it is no reason to stop here. heroes: all character ids."""
    named = [h for h in heroes if re.search(r"(?<![a-z0-9])%s(?![a-z0-9])" % re.escape(h), line.replace("_", " "))]
    return bool(named) and cid not in named


def choose(found, cid, picks, failed, several=lambda g: None):
    """Step `find`: which clip each beat plays. found: the groups of find_clip.answers. picks: {beat: clip id or "recipe"} the user chose.
    failed: ids that `bring` could not fetch. -> ({beat number: number for plan}, [ids to bring], [lines])"""
    numbers, fetch, lines = {}, [], []
    for n, g in enumerate(found, 1):
        name = label(g)
        mine = picks.get(name)
        if mine == "recipe":
            numbers[n] = "recipe"
            continue
        if g["use"] != "clip" or not g["found"] or (mine is None and several(g)):    # an idle, a recipe, a hidden hero; or `plan` says what is wrong
            continue
        there = [k for k, c in enumerate(g["found"], 1) if c["there"]]
        said = [b["pose"] for b in g["beats"]]
        wrong = [x for x in WRONG_CLIPS.get(cid, ()) if not any(x in s for s in said)]
        good = [k for k in there if g["found"][k - 1]["id"] not in failed and not any(x in g["found"][k - 1]["id"] for x in wrong)]
        if mine:
            good = [k for k in there if g["found"][k - 1]["id"] == mine and mine not in failed]
        if there and not good:
            lost = [c["id"] for c in g["found"] if c["id"] in failed]
            raise halt("find", "%s: %s" % (name, "needs import: " + ", ".join(lost) if lost else "no clip fits"), "stop and report this line")
        if not there:
            continue
        k = good[0]
        if k != there[0]:
            numbers[n] = k
        c = g["found"][k - 1]
        lines.append("beat %d %s: %s" % (n, name, c["clip"] or c["id"]))
        if not c["clip"]:
            fetch.append(c["source"])
    return numbers, list(dict.fromkeys(fetch)), lines


def label(g):
    return ", ".join(b["label"] for b in g["beats"])


# ---------------------------------------------------------------- what is remembered

class State:
    """What earlier runs did: the marks of the steps that are done, the picks, the count of fix rounds."""

    def __init__(self, folder):
        self.path = os.path.join(folder, "state.json")
        self.data = {"done": {}, "said": {}, "picks": {}, "failed": [], "rounds": 0, "seen": None, "planned": {}, "auto": {}, "root": ROOT}
        if os.path.isfile(self.path):
            self.data.update(move.read_json(self.path))
        if self.data["root"] != ROOT:    # a copy of the project: the pictures of the old steps are not here
            self.data.update(done={}, root=ROOT)

    def save(self):
        os.makedirs(os.path.dirname(self.path), exist_ok=True)
        with open(self.path + ".new", "w", encoding="utf-8") as f:
            json.dump(self.data, f, indent=1)
        os.replace(self.path + ".new", self.path)

    def count(self, now):
        """A fix round is a change of the form, the join file or a pick after a run that got as far as `try`. now: the mark of these inputs.
        -> True when this run starts a new round. Halt when all rounds are used up."""
        seen = self.data["seen"]
        if seen is None or seen == now:
            return False
        if self.data["rounds"] >= ROUNDS:
            raise halt("rounds", "all %d fix rounds of this form are used and something was changed again; nothing was built" % ROUNDS,
                       "stop and report what the last run printed" + ("; the last version that was kept is still in the game" if self.data["done"].get("keep") else ""))
        self.data["rounds"] += 1
        self.data.update(seen=now, auto={})
        return True


# ---------------------------------------------------------------- the run

class Build:
    def __init__(self, cid, path, start=None, picks=None, new_version=False):
        self.cid, self.path, self.name = cid, path, move.form_name(path)
        self.folder = os.path.join(ROOT, "pipeline", cid, "work", "build", self.name)
        self.state = State(self.folder)
        self.data = self.state.data
        self.began, self.start, self.new_picks = time.time(), start, picks or {}
        self.pictures, self.words, self.head, self.rows = [], {}, {}, {}
        self.step, self.record, self.block = "form", {"rows": [], "parts": [], "moment": ""}, ""
        if new_version:
            self.data.update(rounds=0, seen=None, auto={})
        for step in STEPS[STEPS.index(start):] if start else ():
            self.data["done"].pop(step, None)
        if start in ("form", "find"):
            self.data["failed"] = []
        if start in STEPS[:3]:
            self.data["planned"] = {}

    # ---- small helpers
    def log(self, step, text):
        os.makedirs(self.folder, exist_ok=True)
        with open(os.path.join(self.folder, "log.txt"), "a", encoding="utf-8") as f:
            f.write("== %s %s\n%s\n" % (time.strftime("%Y-%m-%d %H:%M:%S"), step, text.rstrip()))

    def left(self):
        return LIMIT_S - (time.time() - self.began)

    def heavy(self, step, work, *args):
        """Runs something that starts Godot -> (what it returned, its printed lines). Waits for memory; stops in time."""
        if self.left() < USUAL_S[step]:
            raise Halt("WAIT time: this command stops after %d minutes at most, and `%s` would take longer. All steps before it are saved. Next: run the same command again."
                       % (LIMIT_S // 60, step), 3)
        print("... %s (usually up to %d s)" % (step, USUAL_S[step]), flush=True)
        until = time.time() + min(PATIENCE_S, max(0.0, self.left() - USUAL_S[step]))
        told = False
        while True:
            said = io.StringIO()
            try:
                with contextlib.redirect_stdout(said):
                    move.check_memory()
                    code = work(*args)
                return code, said.getvalue().splitlines()
            except move.WaitMemory as e:
                if time.time() >= until:
                    raise Halt(move.stop_line(step, e), 3)
                if not told:
                    print("    waiting for free memory, %d minutes at most" % (max(1, round((until - time.time()) / 60))), flush=True)
                told = True
                time.sleep(LOOK_S)
            finally:
                self.log(step, said.getvalue())

    def done(self, step, mark, words, lines=()):
        self.data["done"][step], self.data["said"][step] = mark, {"words": words, "lines": list(lines), "pictures": list(self.pictures)}
        self.tell("PASS", step, words, lines)
        self.state.save()

    def skip(self, step, mark):
        """True when this step already ran on the same input; its old lines are shown again."""
        if self.data["done"].get(step) != mark:
            return False
        said = self.data["said"].get(step, {"words": "", "lines": [], "pictures": []})
        self.pictures += [p for p in said["pictures"] if p not in self.pictures]
        self.tell("SKIP", step, "nothing changed since it passed. " + said["words"], [x for x in said["lines"] if not x.startswith(("WROTE", "REPLACED"))])
        return True

    def refit(self):
        """The corrections of earlier runs that still fit the form are kept; the writer's new word wins over the others."""
        self.record = corrections.load(self.cid, self.name)
        fits = corrections.apply(self.block, self.record["rows"])[1]
        if len(fits) < len(self.record["rows"]):
            self.record["rows"] = fits
            corrections.save(self.cid, self.name, self.record)

    def auto(self):
        """The mark of the corrections; "" while there are none."""
        return json.dumps([self.record["rows"], self.record["parts"]], sort_keys=True) if self.record["rows"] or self.record["parts"] else ""

    def may(self, step):
        """May this step's sums be corrected without the reader once more?"""
        return self.data["auto"].get(step, 0) < AUTO[step]

    def correct(self, again):
        """Writes the corrections down and prints them. The form and the count of fix rounds stay as they are."""
        self.data["auto"][again.step] = self.data["auto"].get(again.step, 0) + 1
        said = corrections.lines(again.rows + again.parts)
        print("\n".join("    " + x for x in said), flush=True)
        self.log(again.step, "\n".join(said))
        self.record["rows"] = corrections.add_rows(self.record["rows"], again.rows)
        self.record["moment"] = again.moment or self.record["moment"]
        join, by_plan = os.path.relpath(self.join_file(), ROOT), False
        if again.parts:
            text = wm.read(join)
            by_plan = sha(text) == self.data["planned"].get(join)
            if by_plan:
                self.record["parts"] = corrections.add_parts(self.record["parts"], again.parts)
            else:        # somebody changed the join by hand: that one stays, only these numbers change
                wm.put(join, pm.move_text(corrections.apply_parts(json.loads(text), again.parts)[0]["parts"]))
        corrections.save(self.cid, self.name, self.record)
        self.data["seen"], self.pictures = self.inputs(), []
        if hasattr(self, "numbers"):
            del self.numbers
        self.state.save()

    def tell(self, word, step, words, lines=()):
        if word in ("PASS", "SKIP"):
            lines = [move.no_task(x) for x in lines]
        self.words[step] = words
        print("%s  %s: %s" % (word, step, words))
        for x in lines:
            print("    " + x.strip().replace(ROOT + "/", ""))
        sys.stdout.flush()

    def look(self, lines):
        """What the reader needs of a step's output, and the pictures in it."""
        out, poses = [], False
        for x in lines:
            shot = re.search(r"(/\S+\.png)", x)
            if shot:
                self.pictures.append(shot[1])
                continue
            poses = x.startswith("What the body does") or (poses and x.startswith("  "))
            if x.strip() and not poses and not x.startswith(QUIET) and not x.startswith("STOP"):
                out.append(x)
        return out

    def read(self, path):
        return wm.read(path) if wm.exists(path) else ""

    def sources(self):
        """The join file and the recipes of this move -> [paths]. [] when there is no plan yet."""
        if not self.exists_plan():
            return []
        return [f for f in move.load_move(self.cid, self.name)[1] if f.endswith(".json")]

    def exists_plan(self):
        return os.path.isfile(self.join_file()) or bool(move.recipe_path(self.cid, self.name))

    def join_file(self):
        return os.path.join(ROOT, "pipeline", self.cid, "recipes", self.name + ".move.json")

    def inputs(self):
        """The mark of everything a fix round may change"""
        files = self.sources()
        return sha(self.text, json.dumps(self.data["picks"], sort_keys=True), move.fingerprint(files) if files else "")

    def body_mark(self):
        """The mark of what the clip is made from and checked against. The M and F rows (camera and face) are not in it: they never touch the clip."""
        files = [f for f in move.load_move(self.cid, self.name)[1] if not f.endswith("_anims.res")]    # that library changes with every keep
        rows = {k: v for k, v in self.rows.items() if k not in "MF"}
        return sha(json.dumps([self.head, rows], sort_keys=True), move.fingerprint(files))

    def kept(self):
        """Is the clip in the hero's own library?"""
        path = os.path.join(ROOT, "assets/characters", self.cid, self.cid + "_anims.res")
        if not os.path.isfile(path):
            return False
        with open(path, "rb") as f:
            return (len(self.name) + 1).to_bytes(4, "little") + self.name.encode() + b"\0" in f.read()

    def fix_stop(self, step, line, more=""):
        """The stop after a fault that a fix round can repair."""
        used = self.data["rounds"]
        if used >= ROUNDS:
            has = "the last version that was kept stays in the game" if self.data["done"].get("keep") else "no version passed"
            return halt(step, "%s (all %d fix rounds are used; %s)" % (line.rstrip(". "), ROUNDS, has), "stop and report the lines above; the files of each round are in %s/round_*" % os.path.relpath(self.folder, ROOT))
        return halt(step, line, "do that one change, %s%s. It is fix round %d of %d" % (more, AGAIN, used + 1, ROUNDS))

    # ---- the steps
    def do_form(self):
        self.head, self.rows, lines = move.load_form(self.cid, self.path)
        with open(self.path, encoding="utf-8") as f:
            self.text = f.read()
        self.block = move.check_form.forms(self.path)[0]
        self.refit()
        fails = [x for x in lines if x.startswith("FAIL")]
        if not fails:
            weapon, entries = self.head.get("WEAPON") or "none", move.other_entries(self.cid, self.name)
            lines += fc.gestures(self.rows, self.cid, self.head["SENTENCE"], weapon, entries)
            fails = [x for x in lines if x.startswith("FAIL")]
        self.log("form", "\n".join(lines))
        if not fails:
            entries = move.other_entries(self.cid, self.name)
            lost = [(b["label"], fc.unknown_clip({"beats": [b]}, self.cid, entries)) for b in fc.beats(self.rows)]
            fails = ["FAIL  %s: %s" % x for x in lost if x[1]]
        if fails:
            print("\n".join("    " + x for x in fails))
            raise halt("form", fails[0], "report the FAIL lines; the form's writer fixes the form")
        self.kind = self.head["KIND"]
        self.moment = "light" if self.kind == "followup" else self.kind
        if self.kind == "ultimate":
            raise halt("form", "KIND is ultimate, and `build` makes no ultimates", "use the skill animate-ultimate")
        self.playable = wm.exists("content/characters/%s.tres" % self.cid) and any(
            f.startswith(self.cid + "_") for f in os.listdir(os.path.join(ROOT, "content/moves")))
        self.tell("PASS", "form", "no FAIL line", [x for x in lines if x.startswith(("WARN", "What the viewer"))])

    def find_groups(self):
        return fc.answers(self.rows, self.cid, move.other_entries(self.cid, self.name), self.head["WEAPON"])

    def take_picks(self):
        """--pick 2=3 is remembered as the clip's name: its number in the list can change."""
        if not self.new_picks:
            return
        found = self.find_groups()
        for n, k in self.new_picks.items():
            if not 1 <= n <= len(found) or k != "recipe" and not 1 <= k <= len(found[n - 1]["found"]):
                raise halt("find", "--pick %s=%s names a beat or a clip that is not in the list" % (n, k), "run tools/anim/move.sh %s find %s and take the numbers from there" % (self.cid, self.path))
            self.data["picks"][label(found[n - 1])] = k if k == "recipe" else found[n - 1]["found"][k - 1]["id"]

    def find_mark(self):
        return sha(self.text + self.auto(), json.dumps([self.data["picks"], self.data["failed"]], sort_keys=True))

    def do_find(self):
        self.plan_mark = self.find_mark()
        if self.exists_plan() and self.skip("find", self.plan_mark):
            return
        if self.kind in READY_MADE.get(self.cid, ()) and not self.exists_plan() and not any(fc.named_clip(b) for b in fc.beats(self.rows)):
            raise halt("find", "no A row names a clip, and %s has a ready-made join for a %s" % (self.cid, self.kind),
                       "copy that join from .claude/skills/animate-moves/references/gintoki-formulas.md into %s, %s" % (os.path.relpath(self.join_file(), ROOT), AGAIN))
        entries = move.other_entries(self.cid, self.name)
        for _ in range(6):    # each round either brings all it needs or strikes a clip off the list
            self.numbers, fetch, lines = choose(self.find_groups(), self.cid, self.data["picks"], self.data["failed"], lambda g: fc.several(g, self.cid, entries))
            if not fetch:
                break
            self.bring(fetch)
        else:
            raise halt("find", "clips are still missing after six tries: " + ", ".join(fetch), "stop and report this line")
        lines += ["could not be fetched, so not used: " + x for x in self.data["failed"]]
        self.plan_mark = self.find_mark()
        self.done("find", self.plan_mark, "a clip or a recipe for every beat", lines)

    def bring(self, ids):
        for some in [ids] + ([[x] for x in ids] if len(ids) > 1 else []):
            some = [x for x in some if fc.brought_name(x) not in fc.own_clips(self.cid)[1]]
            if not some:
                continue
            try:
                print("    fetching " + ", ".join(some))
                self.heavy("find", move.do_bring, self.cid, some)
            except move.Stop as e:    # one clip can spoil the others of its run, so they get a turn alone
                self.log("find", str(e))
                if len(some) == 1:
                    self.data["failed"].append(some[0])
                    self.state.save()

    def planned(self, numbers):
        """What `plan` would write now -> (code, lines, {path: text}). Writes nothing."""
        files, real = {}, pm.refresh

        def collect(cid, path, text, dry=False):
            files[path] = text
            return "PLANNED " + os.path.basename(path)
        pm.refresh = collect
        try:
            code, lines = pm.plan(self.cid, self.name, self.head, self.rows, numbers, move.other_entries(self.cid, self.name), True)
        finally:
            pm.refresh = real
        if self.record["parts"] and self.join_file() in files:
            joined, fits = corrections.apply_parts(json.loads(files[self.join_file()]), self.record["parts"])
            if len(fits) < len(self.record["parts"]):    # the plan is another one now
                self.record["parts"] = fits
                corrections.save(self.cid, self.name, self.record)
            files[self.join_file()] = pm.move_text(joined["parts"])
        return code, lines, files

    def rows_mark(self):
        return sha(json.dumps(self.rows.get("A", []), sort_keys=True))

    def stale(self):
        """Why the join file must be planned again: the A rows changed since it was planned, or nobody noted which form it came from. Else None.
        A ready-made join that was copied by hand has no plan to follow."""
        if not os.path.isfile(self.join_file()) or self.kind in READY_MADE.get(self.cid, ()) and not any(fc.named_clip(b) for b in fc.beats(self.rows)):
            return None
        was = self.data.get("form_rows")
        if was == self.rows_mark():
            return None
        return "the form's A rows changed since it was planned" if was else "there is no record of which form it came from"

    def do_plan(self):
        why = self.stale()
        if not why and self.exists_plan() and self.skip("plan", self.plan_mark):
            return
        if not hasattr(self, "numbers"):    # find was skipped
            self.numbers = choose(self.find_groups(), self.cid, self.data["picks"], self.data["failed"])[0]
        code, lines, files = self.planned(self.numbers)
        self.log("plan", "\n".join(lines))
        if code:
            print("\n".join("    " + x for x in lines[1:]))
            raise halt("plan", re.sub(r"^STOP\s+plan \w+: ", "", lines[0]))
        new = {os.path.relpath(p, ROOT): sha(t) for p, t in files.items()}
        differs = [p for p, t in files.items() if os.path.isfile(p) and wm.read(p) != t]
        by_hand = bool(differs) and not why and self.start not in STEPS[:3]
        if by_hand and (new == self.data["planned"] or not self.data["planned"]):    # same form and same plan as last time
            said = ["KEPT   %s: it differs from the plan (changed by hand, or older than the plan). `--from plan` writes the plan's version." % os.path.relpath(p, ROOT) for p in differs]
            for p, t in files.items():
                if not os.path.isfile(p):
                    said.append(pm.refresh(self.cid, p, t))
        else:
            said = [pm.refresh(self.cid, p, t) for p, t in files.items()]
        self.data["planned"], self.data["form_rows"] = new, self.rows_mark()
        if why and differs:
            said.append("NOTE  planned again because %s. Planning again is no fix round." % why)
        notes = [x for x in lines if x.startswith(("NOTE", "WARN", "KEPT")) or x.startswith("  length")]
        self.done("plan", self.plan_mark, "the join file and its recipes are there", [x for x in said if not x.startswith("SAME")] + notes)

    def beats_play(self):
        """-> which clip plays in each beat, for the report"""
        return ", ".join(dict.fromkeys(p["clip"] for p in move.load_move(self.cid, self.name)[0]["parts"]))

    def do_try(self):
        self.mark = self.body_mark()
        self.data["seen"] = self.inputs()
        self.state.save()
        if self.skip("try", self.mark):
            return
        copy = os.path.join(self.folder, "round_%d" % self.data["rounds"])
        shutil.rmtree(copy, ignore_errors=True)
        os.makedirs(copy)
        for f in self.sources() + [self.path]:
            shutil.copy(f, copy)
        work = os.path.join(ROOT, "pipeline", self.cid, "work", "try", self.name)
        os.makedirs(work, exist_ok=True)
        code, lines = self.heavy("try", move.do_try, self.cid, self.name, "light" if self.kind == "buff" else self.moment, work, self.kind)
        said = self.look(lines)
        if code:
            print("\n".join("    " + x for x in said))
            for p in self.pictures:
                print("    PICTURE " + p)
            fix = next((x.strip() for x in said if x.strip().startswith("FIX")), None)
            if not fix:
                raise halt("try", next((x for x in said if x.startswith("FAIL")), "it failed without a FIX line"), "stop and report the lines above")
            if self.may("try"):
                joined = move.load_move(self.cid, self.name)[0]["parts"]
                sums = [c for x in said if x.strip().startswith("FIX") for c in corrections.part_changes(x, joined, self.why(x))]
                once = {(c["part"], c["key"]): c for c in reversed(sums)}    # two lines about one number: the first counts, the next try tells the rest
                if once and corrections.apply_parts({"parts": joined}, list(once.values()))[1]:
                    raise Again("try", parts=[once[k] for k in sorted(once)])
            raise self.fix_stop("try", fix)
        length = next((re.search(r"Length (\S+) s", x)[1] for x in lines if re.search(r"Length \S+ s", x)), "?")
        self.done("try", self.mark, "%s s long, %s" % (length, self.beats_play()), said)

    def why(self, line):
        """The fault of a FIX line, without what to do about it"""
        return re.sub(r"^FIX\s+", "", line.strip()).partition("Fix:")[0].strip(" .")

    def do_keep(self):
        if self.kept() and self.skip("keep", self.mark):
            return
        work = os.path.join(ROOT, "pipeline", self.cid, "work", "try", self.name)
        try:
            code, lines = self.heavy("keep", move.do_keep, self.cid, self.name, work)
        except move.Stop as e:
            if "try" not in str(e) or not self.data["done"].pop("try", None):
                raise
            print("    the last try is no longer valid, so it runs again")    # the clip library or the project folder changed
            self.do_try()
            code, lines = self.heavy("keep", move.do_keep, self.cid, self.name, work)
        if code:
            print("\n".join("    " + x for x in lines))
            raise halt("keep", next((x for x in lines if x.startswith("STOP")), "the clip was not saved"))
        self.done("keep", self.mark, "custom/%s is in the hero's own clips" % self.name, [x for x in lines if x.startswith("MADE")])

    def do_skin(self):
        path, clip = "content/skins/%s_default.tres" % self.cid, "custom/" + self.name
        if not wm.exists(path):
            raise halt("skin", "there is no " + path, "stop and report this line")
        if wm.is_repeat(self.head):    # move_anims is the first use's; `wire` writes repeat_move_anims
            self.tell("SKIP", "skin", "a repeat look: wire puts %s into the skin" % clip)
            return
        old = wm.read(path)
        new = skin_with(old, self.cid, self.moment, clip)
        if new == old:
            self.tell("SKIP", "skin", "it already plays " + clip)
            return
        copy = "pipeline/%s/work/build/%s/skin_before.tres" % (self.cid, self.name)
        wm.put(copy, old)
        wm.put(path, new)
        self.tell("PASS", "skin", "%s (as it was: %s)" % (path, copy), ["was: " + x for x in other_lines(old, new) if x not in new] + ["now: " + x for x in other_lines(old, new) if x in new])

    def do_hit(self):
        if self.skip("hit", self.mark):
            return
        note = move.hit_note(self.cid, self.name)
        found = re.match(r"HIT TIME  planned (\d+\.\d+) s", note[0]) if note else None
        if not note:
            return self.done("hit", self.mark, "the form has no hit")
        if not found or opens_itself(self.rows):
            why = re.search(r"\((.*?)\)", note[0]) if not found else None
            seconds = re.search(r"(\d+\.\d+) s", note[0])[1]
            return self.done("hit", self.mark, "hit time from the form, %s s (%s)" % (seconds, why[1] if why else "a vanish row stands before the hit: the cut opens by itself"))
        planned = float(found[1])
        stops = self.heavy("hit", self.detect)[0]
        parts = move.load_move(self.cid, self.name)[0]
        recipes = move.load_move(self.cid, self.name)[2]
        spans = move_checks.rough_spans(parts["parts"], {c: float(move.read_json(p).get("length", 0)) for c, p in recipes.items()}, parts.get("blend", 0.15)) or []
        contact = next(int(c[0]) for kind in ("release", "hit", "give") for c in self.rows["C"] if c[3] == kind)
        words, change = hit_sums(planned, stops, parts["parts"], spans, fc.beats(self.rows), contact)
        if change and self.film_measures(contact):
            words, change = words + "; the film measures when the blow arrives", None
        if change and not self.may("hit"):
            words, change = words + "; corrected %d times, no more: report both times" % AUTO["hit"], None
        if change:
            self.log("hit", words)
            raise Again("hit", parts=[self.gather_part(change, "hit time " + words)])
        self.done("hit", self.mark, "hit time " + words)

    def gather_part(self, change, why):
        at, old, new = change
        return {"part": at + 1, "clip": move.load_move(self.cid, self.name)[0]["parts"][at]["clip"], "key": "to", "old": old, "new": new, "why": why}

    def film_measures(self, contact):
        """Does `watch` see when this blow arrives, better than a stop of a limb says it? Yes when it already set the moment, or when the strike row
        names its seconds of the clip (then they lie exactly on the row) and he hits with a blade or a limb from the front."""
        if self.record["moment"] == "film":
            return True
        hit = next((h for h in watch_move.blows(self.rows, float) if h["frame"] == contact), None)
        strike = next((a for a in self.rows["A"] if a[1] == "strike" and int(a[0].split(">")[0]) <= contact <= int(a[0].split(">")[1])), None)
        return bool(hit and (hit["planned"] is None or hit["planned"] >= 0) and strike and corrections.PIECE.match(strike[-1].strip()))

    def sums_of_the_film(self):
        """-> Again with every fault of the last film that is only a sum, or None"""
        rows, parts = [], []
        for x in watch_move.LAST:
            if x["ok"] is not False:
                continue
            rows += [c for c in x.get("auto", ()) if not any(c["row"] == r["row"] and c["cell"] == r["cell"] for r in rows)]
            if x.get("late") and not x.get("auto") and not parts:    # the row names no seconds, so the part before the blow gets longer or shorter
                move_, _, recipes = move.load_move(self.cid, self.name)
                spans = move_checks.rough_spans(move_["parts"], {c: float(move.read_json(p).get("length", 0)) for c, p in recipes.items()}, move_.get("blend", 0.15)) or []
                change = gather_change(x["late"] / 60, move_["parts"], spans, fc.beats(self.rows), int(x["row"].split("|")[1]))[0]
                parts = [self.gather_part(change, "the film shows the blow %d frames too %s" % (abs(x["late"]), "late" if x["late"] > 0 else "early"))] if change else []
        if len(rows) > 1 and corrections.refused(self.cid, self.name, corrections.block(self.cid, self.path), rows, getattr(self, "numbers", None), self.path):
            rows = next(x["auto"] for x in watch_move.LAST if x["ok"] is False and x.get("auto"))    # not all at once: the first alone was tried
        return Again("watch", rows, parts, "film" if parts else "") if rows or parts else None

    def detect(self):
        hero = "assets/characters/%s/%s" % (self.cid, self.cid)
        p = subprocess.run([os.path.join(ROOT, "tools/anim/detect_hits.sh"), hero + "_model.tscn", "custom/" + self.name, "--lib=%s_anims.res" % hero],
                           cwd=ROOT, capture_output=True, text=True, errors="replace", timeout=600)
        print(p.stdout + p.stderr)
        if "hit at" not in p.stdout and "no hit found" not in p.stdout:
            raise move.Stop("the hit time could not be measured: %s" % " | ".join((p.stdout + p.stderr).splitlines()[-3:]))
        return stops_of(p.stdout)

    def do_reindex(self):
        index = "tools/anim/index/own_%s.json" % self.cid
        if '"%s/custom/%s"' % (self.cid, self.name) in self.read(index) and self.skip("reindex", self.mark):
            return
        self.heavy("reindex", move.do_reindex, self.cid)
        self.done("reindex", self.mark, "`find` knows custom/%s now" % self.name)

    def do_wire(self):
        try:
            with contextlib.redirect_stdout(io.StringIO()) as more:
                code, lines = wm.wire(self.cid, self.path)
            lines += more.getvalue().splitlines()
        except (wm.Stop, KeyError, IndexError, ValueError, OSError) as e:
            raise halt("wire", "%s: %s" % (type(e).__name__, e), None, 2)
        self.log("wire", "\n".join(lines))
        if code:
            print("\n".join("    " + x for x in lines if x.startswith(("FAIL", "WARN"))))
            raise halt("wire", next((x for x in lines if x.startswith("STOP")), lines[0]))
        self.no_code = [x for x in lines if "NOT IN THE GAME YET" in x]
        self.tell("PASS", "wire", next(x for x in lines if x.startswith("Rows:")), self.no_code + [x for x in lines if x.startswith(("WARN", "NOTE", "Missing", "Props", "CHANGED"))])

    def wired(self):
        """The texts `wire` and `skin` write"""
        slot = "%s_%s" % (self.cid, self.moment)
        repeat = wm.is_repeat(self.head)
        skin = self.read("content/skins/%s_default.tres" % self.cid)
        dicts = ("repeat_move_anims", "repeat_timelines") if repeat else ("move_anims", "timelines")
        own = [wm.dict_get(skin, d, slot) or "" for d in dicts + ("move_swing_sounds", "move_hit_sounds")]
        stem = slot + ("_repeat" if repeat else "")
        return own + [self.read("content/presentation/%s/%s.tres" % (d, stem)) for d in ("timelines", "fx_schedules")] + [self.read("content/clip_marks/%s.tres" % self.cid)]

    def do_validate(self):
        mark = sha(self.read("content/skins/%s_default.tres" % self.cid), *self.wired())
        if self.skip("validate", mark):
            return
        code, lines = self.heavy("validate", self.validate)
        bad = [x for x in lines if "PROBLEM" in x or "SCRIPT ERROR" in x]
        heroes = [f[:-5] for f in os.listdir(os.path.join(ROOT, "content/characters")) if f.endswith(".tres")]
        others = [x for x in bad if not_mine(x, self.cid, heroes)]
        if others and len(others) == len(bad):
            return self.done("validate", mark, "no problem in %s's files" % self.cid, ["WARN another hero's file: " + x for x in others])
        if code or bad:
            print("\n".join("    " + x for x in bad or lines[-5:]))
            raise halt("validate", (bad or lines[-1:] or ["the content check failed"])[0], "stop and report the lines above")
        self.done("validate", mark, next((x for x in lines if "files checked" in x), "no problems"))

    def validate(self):
        p = subprocess.run([os.path.join(ROOT, "tools/godot.sh"), "headless", "--script", "res://tools/validate_content.gd"], cwd=ROOT, capture_output=True, text=True, errors="replace", timeout=600)
        print(p.stdout + p.stderr)
        return p.returncode

    def do_watch(self):
        if wm.is_repeat(self.head):    # the film shows a move's first use
            self.tell("SKIP", "watch", "a repeat look cannot be filmed yet: the film would show the first use")
            return
        mark = sha(self.text + self.auto(), self.mark, *self.wired())
        if self.skip("watch", mark):
            return
        before = len(self.pictures)
        if not hasattr(self, "numbers"):
            self.numbers = choose(self.find_groups(), self.cid, self.data["picks"], self.data["failed"])[0]
        code, lines = self.heavy("watch", watch_move.watch, self.cid, self.path, None, self.numbers)
        said = self.look(lines)
        if code:
            print("\n".join("    " + x for x in said))
            for p in self.pictures[before:]:
                print("    PICTURE " + p)
            fix = next((x.strip() for x in said if x.strip().startswith("FIX")), next((x for x in said if x.startswith("CANNOT SAY")), None))
            if not fix:
                raise halt("watch", next((x for x in said if x.startswith("FAIL")), "no film"), "stop and report the lines above")
            sums = self.sums_of_the_film()
            if sums and self.may("watch"):
                raise sums
            if sums:
                raise halt("watch", "%d corrections after a film did not cure it, the last film still says: %s" % (AUTO["watch"], fix), "stop and report this line")
            if "stop and report this line" in fix:
                raise halt("watch", fix.replace(" Do this: stop and report this line: ", " "), "stop and report this line")
            raise self.fix_stop("watch", fix, "(more than one way: .claude/skills/animate-moves/references/watch-fixes.md) ")
        self.done("watch", mark, "%s in the battle" % self.name, said)

    # ---- all of them
    def run(self):
        self.begin()
        while True:
            try:
                return self.steps()
            except Again as e:
                self.correct(e)
                self.do_form()

    def begin(self):
        self.do_form()
        self.take_picks()
        if not os.path.isfile(os.path.join(ROOT, "assets/characters", self.cid, self.cid + "_model.tscn")):
            raise halt("form", "no assets/characters/%s/%s_model.tscn: the hero is not in the game yet" % (self.cid, self.cid), "stop and report this line")
        if os.path.isfile(self.join_file()) and "form_rows" not in self.data:    # nothing to compare with: not a change of this run
            self.data["seen"] = None
        if self.state.count(self.inputs()):
            print("Something was changed since the last run: this is fix round %d of %d." % (self.data["rounds"], ROUNDS))
        elif self.data["rounds"]:
            print("Fix rounds used so far: %d of %d." % (self.data["rounds"], ROUNDS))
        self.state.save()

    def now(self, step):
        self.step = step
        return getattr(self, "do_" + step)

    def steps(self):
        """All steps after the form; Again = a sum was wrong and they start over with the right one."""
        self.now("find")()
        self.now("plan")()
        self.now("try")()
        self.now("keep")()
        if self.kind == "buff":
            return self.end("buff: no slot yet. The clip is kept; the skin was not touched")
        if not self.playable:
            return self.end("%s is not playable yet (no files in content/characters or content/moves). The clip is kept" % self.cid)
        for step in ("skin", "hit", "reindex", "wire", "validate", "watch"):
            self.now(step)()
        self.data["auto"] = {}
        self.state.save()
        return self.end("%s_%s plays custom/%s" % (self.cid, self.moment, self.name))

    def end(self, words):
        print("REPORT %s; %s; %s; fix rounds %d; sums corrected by itself %d; kept; %s; needs game code: %s" % (
            self.name, self.kind, self.words["try"].replace("nothing changed since it passed. ", ""), self.data["rounds"], len(self.record["rows"]) + len(self.record["parts"]),
            self.words.get("hit", "no hit time").replace("nothing changed since it passed. ", ""), "; ".join(x.split("|")[0].strip() for x in getattr(self, "no_code", [])) or "none"))
        for p in dict.fromkeys(self.pictures):
            print("PICTURE " + p)
        print("PASS  build %s: %s. Next: open every PICTURE above with Read, look, then report." % (self.name, words))
        return 0


def main(argv=None):
    p = argparse.ArgumentParser(prog="tools/anim/move.sh", description=__doc__, formatter_class=argparse.RawDescriptionHelpFormatter)
    p.add_argument("id")
    p.add_argument("command", choices=("build",))
    p.add_argument("form", help="pipeline/<id>/forms/<Name>.form.md")
    p.add_argument("--from", dest="start", choices=STEPS)
    p.add_argument("--pick", action="append", default=[], metavar="BEAT=CLIP")
    p.add_argument("--new-version", action="store_true")
    p.error = lambda message: p.exit(2, "STOP build: %s. Next: check the command's spelling (tools/anim/move.sh <id> build --help).\n" % message)
    a, job = p.parse_args(argv), None
    try:
        if not re.fullmatch(r"[a-z0-9_]+", a.id):
            raise halt("build", "id is lower case letters, numbers, _", "check the command's spelling", 2)
        if not all(re.fullmatch(r"\d+=(\d+|recipe)", x) for x in a.pick):
            raise halt("build", "--pick is written like 2=3 (beat 2, clip 3 of find) or 2=recipe", "check the command's spelling", 2)
        path = os.path.abspath(a.form) if os.path.isfile(a.form) else os.path.join(ROOT, a.form if a.form.endswith(".md") else "pipeline/%s/forms/%s.form.md" % (a.id, a.form))
        if not os.path.isfile(path) or path != os.path.join(ROOT, "pipeline", a.id, "forms", move.form_name(path) + ".form.md"):
            raise halt("build", "there is no form pipeline/%s/forms/%s.form.md" % (a.id, move.form_name(path)), "check the spelling", 2)
        picks = {int(x.split("=")[0]): "recipe" if x.endswith("recipe") else int(x.split("=")[1]) for x in a.pick}
        job = Build(a.id, path, a.start, picks, a.new_version)
        return job.run()
    except Halt as e:
        print(e.line)
        return e.code
    except (move.Stop, wm.Stop, subprocess.TimeoutExpired, OSError) as e:
        print(move.stop_line("build", e) if isinstance(e, move.WaitMemory) else halt("build", str(e)).line)
        return 3 if isinstance(e, move.WaitMemory) else 2
    except Exception as e:    # never a page of code for the reader
        if job:
            job.log("the tool itself failed", traceback.format_exc())
        print("STOP %s: the tool itself failed (%s). Next: stop and report this line." % (job.step if job else "build", " ".join(("%s: %s" % (type(e).__name__, e)).split())[:200]))
        return 2


if __name__ == "__main__":
    sys.exit(main())
