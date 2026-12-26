"""tools/anim/corrections.py: sums that `build` corrects by itself, and that no FIX is printed which the tools refuse. Run: python3 tools/anim/_test/test_corrections.py"""
import contextlib
import glob
import io
import json
import math
import os
import re
import sys
import tempfile
import unittest
from unittest import mock

sys.path.insert(0, os.path.dirname(os.path.abspath(__file__)))
sys.path.insert(0, os.path.join(os.path.dirname(os.path.abspath(__file__)), ".."))
import build_move as bm  # noqa: E402
import check_form  # noqa: E402
import corrections as co  # noqa: E402
import move  # noqa: E402
import move_checks  # noqa: E402
import test_watch_move as films  # noqa: E402
import watch_move as wm  # noqa: E402

ROOT = bm.ROOT
FORMS = ["phainon/forms/Phainon_Heavy_Skyfall", "gintoki/forms/Gintoki_Basic_OneCut", "gintoki/forms/Gintoki_Heavy_KickAndSend", "gintoki/forms/Gintoki_Light_VanishCut"]
FORMS = [(p.split("/")[0], p.split("/")[-1], os.path.join(ROOT, "pipeline", p + ".form.md")) for p in FORMS]
A = [["-36>-6", "wait", "Slam 0.30-0.33"], ["-6>2", "strike", "Slam 0.38-0.51"], ["2>40", "hold", "Slam 0.51-0.58"]]


def pieces(rows, changes):
    new = {c["row"]: c["new"] for c in changes}
    return [tuple(map(float, new.get("A " + a[0], a[-1]).split()[1].split("-"))) for a in rows["A"]]


class Shift(unittest.TestCase):
    def test_a_short_wait_keeps_its_length(self):
        """The FIX that stopped the second Haiku: the blade came 2 frames early and the wait row was told to play 0.30-0.30."""
        for frames in range(-8, 9):
            got = pieces({"A": A}, co.shift({"A": A}, 0, frames, ""))
            self.assertTrue(all(b - a >= 0.019 for a, b in got), got)
            self.assertAlmostEqual(got[1][0] - 0.38, frames / 8 * 0.13, delta=0.002)
            self.assertAlmostEqual(got[1][1], got[2][0], places=3)        # the hold goes on where the strike ends

    def test_the_clip_has_an_end_and_a_start(self):
        self.assertEqual(co.shift({"A": A}, 0, 8, "", lambda clip: 0.6), [])
        self.assertNotEqual(co.shift({"A": A}, 0, 8, "", lambda clip: 2.0), [])
        self.assertEqual(co.shift({"A": [["-6>2", "strike", "Slam 0.02-0.15"]]}, 0, -4, ""), [])

    def test_a_row_without_seconds_is_left_alone(self):
        self.assertEqual(co.shift({"A": [["-6>2", "strike", "recipe"]]}, 0, 4, ""), [])


class Rows(unittest.TestCase):
    G = {"G": [["-20", "0.0", "11.5"], ["-6", "9.0", "11.5"], ["0", "9.0", "11.5"], ["12", "9.0", "12.0"], ["20", "0.0", "12.0"]]}

    def test_closer_moves_every_row_with_that_place(self):
        got = co.closer(self.G, 0, 0.5, "")
        self.assertEqual([(c["row"], c["new"]) for c in got], [("G -6", "9.5"), ("G 0", "9.5"), ("G 12", "9.5")])
        self.assertEqual(co.closer(self.G, 0, 1.9, ""), [])    # nearer than 0.8 m

    def test_a_step_is_written_only_when_one_foot_took_it(self):
        rows = {"A": [["-9>0", "gather", "body", "up", "bent", "lean", "planted", "ease", "x", "y"]]}
        ask = lambda **feet: [c["new"] for c in co.step_word(rows, "-9>0 | gather", feet, "")]
        self.assertEqual(ask(L=(0.0, 0.0), R=(0.3, 0.05)), ["step_R"])
        self.assertEqual(ask(L=(0.0, 0.0), R=(0.3, 0.0)), [])        # it slid
        self.assertEqual(ask(L=(0.3, 0.05), R=(0.3, 0.05)), [])

    def test_the_writers_new_word_wins(self):
        text = "A | -6>2 | strike | Slam 0.40-0.50\nG | 0 | 9.0 | 11.5\n"
        old = [{"row": "A -6>2", "cell": 3, "old": "Slam 0.38-0.51", "new": "Slam 0.35-0.48", "why": ""}, {"row": "G 0", "cell": 2, "old": "9.0", "new": "9.5", "why": ""}]
        new, used = co.apply(text, old)
        self.assertEqual(new, "A | -6>2 | strike | Slam 0.40-0.50\nG | 0 | 9.5 | 11.5\n")
        self.assertEqual(used, old[1:])

    def test_two_corrections_of_one_field_become_one(self):
        a = [{"row": "G 0", "cell": 2, "old": "9.0", "new": "9.5", "why": "a"}]
        got = co.add_rows(a, [{"row": "G 0", "cell": 2, "old": "9.5", "new": "9.7", "why": "b"}])
        self.assertEqual([(c["old"], c["new"]) for c in got], [("9.0", "9.7")])


class PrintedFixes(unittest.TestCase):
    """Every FIX with a number in it is applied to the form, and the form and the planner take it."""

    def test_a_blow_at_the_wrong_moment_or_place(self):
        tried = 0
        for cid, name, path in FORMS:
            text = co.corrected(cid, name, check_form.forms(path)[0])
            rows = check_form.parse(text)[1]
            for frames in (-6, -3, -2, 2, 3, 6):
                for changes in (co.shift(rows, 0, frames, "", lambda clip: co.clip_length(cid, clip)), co.closer(rows, 0, abs(frames) / 10, "")):
                    if not changes or co.refused(cid, name, text, changes, None, path):
                        continue        # `watch` does not print these
                    new, used = co.apply(text, changes)
                    self.assertEqual(len(used), len(changes))
                    self.assertFalse([x for x in check_form.check(new, path=path) if x.startswith("FAIL")], (name, changes))
                    by_hand = text
                    for row, want, was in re.findall(r"in the row (.*?) write `(.*?)` instead of `(.*?)`", co.words(changes)):
                        by_hand = "\n".join(x.replace(was, want) if re.sub(r"\s", "", x).startswith(re.sub(r"\s", "", row) + "|") else x for x in by_hand.splitlines()) + "\n"
                    self.assertEqual(re.sub(r"\s+", " ", by_hand).strip(), re.sub(r"\s+", " ", new).strip())
                    tried += 1
        self.assertGreater(tried, 12)

    def test_a_refused_correction_is_not_printed(self):
        rows = {"A": films.Fight.A} | films.Fight.ROWS
        f = films.Fight()
        d = f.sweeping(4)
        hits = wm.blows(rows, lambda x: x / 2 + 10)
        yes = next(x for x in wm.fight(d, hits, form=rows, accepts=lambda c: True) if x["key"] == "touch")
        no = next(x for x in wm.fight(d, hits, form=rows, accepts=lambda c: False) if x["key"] == "touch")
        self.assertTrue(yes["auto"])
        self.assertIn("Slash 0.94-1.18", yes["fix"])
        self.assertEqual(no["auto"], [])
        self.assertNotRegex(no["fix"], r"\d-\d")

    def test_fixes_of_the_join_checks(self):
        part = lambda clip, a, b, **more: dict({"clip": clip, "from": a, "to": b}, **more)
        joins = [[part("X", 0, 0.5, speed=0.2), part("Y", 0, 1.0)], [part("X", 0, 0.9, speed=3.5), part("Y", 0, 1.0)], [part("X", 0, 0.5, blend=0.3), part("X", 0.5, 1.0)]]
        seen = 0
        for parts in joins:
            lines = ["FIX  " + x for level, x in move_checks.join_checks({"parts": parts}, None) if level == "FAIL"]
            for x in lines:
                changes = co.part_changes(x, parts, "")
                self.assertTrue(changes, x)
                new, used = co.apply_parts({"parts": parts}, changes)
                self.assertEqual(len(used), len(changes))
                self.assertNotIn(x, ["FIX  " + y for level, y in move_checks.join_checks(new, None) if level == "FAIL"])
                seen += 1
        self.assertGreater(seen, 1)

    def test_a_longer_change_moves_no_beat(self):
        parts = [{"clip": "a", "from": 0.186, "to": 0.28, "speed": 0.33, "blend": 0.05}, {"clip": "b", "from": 0.1, "to": 0.4}]
        fix = "FIX  Head bend 90 deg (111 deg at 1.30s)  Fix: it is in the blend between part 1 (wait -70>-52, a) and 2: \"blend\": 0.15 on part 1 (wait -70>-52, a) (now 0.05)."
        long = lambda ps: (ps[0]["to"] - ps[0]["from"]) / ps[0]["speed"] + ps[0]["blend"]
        changes = co.part_changes(fix, parts, "")
        self.assertEqual([(c["key"], c["new"]) for c in changes], [("blend", 0.15), ("to", 0.247)])
        self.assertAlmostEqual(long(co.apply_parts({"parts": parts}, changes)[0]["parts"]), long(parts), 2)

    def test_only_sums_are_corrected(self):
        parts = [{"clip": "X", "from": 0.2, "to": 0.5}, {"clip": "Y"}]
        self.assertEqual(co.part_changes("FIX  the blow lands late.  Fix: 'from' of part 1 (-6>2, X) 0.05 s earlier.", parts, "")[0]["new"], 0.15)
        self.assertEqual(co.part_changes("FIX  too long.  Fix: lower \"to\" of part 1 (the last part) by 0.10 s", parts, "")[0]["new"], 0.4)
        self.assertEqual(co.part_changes("FIX  Fix: take the next clip from find for this beat.", parts, ""), [])
        self.assertEqual(co.part_changes("FIX  Fix: \"speed\": 0.90 on part 2, and the last part's \"to\" changed so the move stays as long", parts, ""), [])


class NoCrash(unittest.TestCase):
    def test_a_piece_of_no_length(self):
        self.assertIsNotNone(move_checks.rough_spans([{"clip": "X", "from": 0.3, "to": 0.3, "speed": 0.0}, {"clip": "X", "from": 0.3, "to": 0.4}], {}))
        faults = co.piece_faults({"A": [["-9>0", "wait", "Slam 0.30-0.30"], ["0>9", "hold", "Slam 0.5-0.4"], ["9>12", "hold", "Slam 0.183-0.190"]]})
        self.assertEqual(len(faults), 2)
        self.assertIn("0 seconds long", faults[0])

    def test_every_form_has_whole_pieces(self):
        for path in glob.glob(os.path.join(ROOT, "pipeline/*/forms/*.form.md")):
            cid = path.split(os.sep)[-3]
            for block in check_form.forms(path):
                self.assertEqual(co.piece_faults(check_form.parse(block)[1], cid), [], path)


class InBuild(unittest.TestCase):
    """The loop of `build`, with steps that only pretend."""

    def setUp(self):
        folder = tempfile.TemporaryDirectory()
        self.addCleanup(folder.cleanup)
        self.folder = folder.name
        self.cid, self.name, self.form = FORMS[0]
        self.rows = check_form.parse(check_form.forms(self.form)[0])[1]
        for thing in (mock.patch.object(co, "path_of", lambda cid, name: os.path.join(self.folder, name + ".auto.json")),
                      mock.patch.object(bm.State, "save", lambda s: None), mock.patch.object(bm.Build, "log", lambda *a: None)):
            thing.start()
            self.addCleanup(thing.stop)
        self.job = self.fresh()

    def fresh(self):
        state = bm.State(os.path.join(self.folder, "state"))
        with mock.patch.object(bm, "State", return_value=state):
            return bm.Build(self.cid, self.form)

    def change(self):
        return co.shift(self.rows, 0, 1, "the blade was late")

    def run_with(self, watch):
        out = io.StringIO()
        with contextlib.redirect_stdout(out), mock.patch.multiple(bm.Build, begin=lambda s: s.do_form(), end=lambda s, w: 0, do_watch=watch, **{"do_" + x: lambda s: None for x in bm.STEPS[1:-1]}):
            code = self.job.run()
        return code, out.getvalue()

    def test_a_sum_costs_no_fix_round_and_leaves_the_form(self):
        with open(self.form, encoding="utf-8") as f:
            before = f.read()
        calls = []

        def watch(job):
            calls.append([a[-1] for a in job.rows["A"]])
            if len(calls) == 1:
                raise bm.Again("watch", self.change())
        code, said = self.run_with(watch)
        self.assertEqual((code, len(calls), self.job.data["rounds"]), (0, 2, 0))
        self.assertNotEqual(*calls)            # the second film shows the corrected row
        self.assertRegex(said, r"AUTO  row A \| -\d+>0: `.*` is now `.*`, because the blade was late")
        with open(self.form, encoding="utf-8") as f:
            self.assertEqual(f.read(), before)
        self.assertFalse(self.job.state.count(self.job.inputs()))
        again = self.fresh()                    # the next `build` of the same form still plays it
        with contextlib.redirect_stdout(io.StringIO()):
            again.do_form()
        self.assertEqual([a[-1] for a in again.rows["A"]], calls[1])
        self.assertEqual([a[-1] for a in move.load_form(self.cid, self.form)[1]["A"]], calls[1])

    def test_no_record_changes_nothing(self):
        text = check_form.forms(self.form)[0]
        self.assertIs(co.corrected(self.cid, self.name, text), text)

    def test_three_films_and_then_a_stop_with_its_reason(self):
        job, answer = self.job, dict(key="touch", ok=False, auto=self.change(), row="C | 0 | blade")
        with contextlib.redirect_stdout(io.StringIO()):
            job.do_form()
        job.mark, job.numbers = "x", {}
        with mock.patch.object(bm.Build, "wired", lambda s: []), mock.patch.object(wm, "LAST", [answer]), contextlib.redirect_stdout(io.StringIO()), \
                mock.patch.object(bm.Build, "heavy", lambda *a: (1, ["  FIX   answer 2, C | 0: measured 0.4 m. Do this: write other seconds.", "FAIL  NOT PASSED"])):
            for _ in range(3):
                with self.assertRaises(bm.Again):
                    job.do_watch()
                job.data["auto"]["watch"] = job.data["auto"].get("watch", 0) + 1
            with self.assertRaises(bm.Halt) as stop:
                job.do_watch()
        self.assertRegex(stop.exception.line, r"^STOP watch: 3 corrections after a film did not cure it, .*0\.4 m.* Next: stop and report this line\.$")

    def test_numbers_of_the_join_file(self):
        plan = {"parts": [{"clip": "X", "from": 0.0, "to": 0.6}, {"clip": "Y"}]}
        got, used = co.apply_parts(plan, [{"part": 1, "clip": "X", "key": "to", "old": 0.6, "new": 0.5, "why": ""}, {"part": 2, "clip": "Z", "key": "to", "old": None, "new": 0.5, "why": ""}])
        self.assertEqual((got["parts"][0]["to"], len(used), plan["parts"][0]["to"]), (0.5, 1, 0.6))

    def test_a_fault_of_the_tool_is_one_line(self):
        out = io.StringIO()
        with contextlib.redirect_stdout(out), mock.patch.object(bm.Build, "run", side_effect=ZeroDivisionError("float division by zero")):
            code = bm.main([self.cid, "build", self.form])
        self.assertEqual((code, out.getvalue()), (2, "STOP form: the tool itself failed (ZeroDivisionError: float division by zero). Next: stop and report this line.\n"))


class InFront(unittest.TestCase):
    def ask(self, tip, later=None):
        hit = {"at": 0, "until": 10, "lead": "blade"}
        rows = [{"frame": f, "enemy": {"feet": [0, 0, 5]}, "hero": {"hidden": False, "feet": [0, 0, 1], "bones": {}, "holds": {"RightHand": {"bare": False, "grip": [0, 1, 1], "tip": tip if f <= 1 or not later else later}}}} for f in range(12)]
        return wm.in_front(rows, hit, [0, 0, 11.5])

    def test_the_side_of_the_hero(self):
        self.assertAlmostEqual(self.ask([0.5, 0.1, 1.9])[0], 0.9)
        self.assertEqual(self.ask([0.5, 0.1, 1.9])[1], 1.0)
        self.assertAlmostEqual(self.ask([0.5, 0.1, 0.2])[0], -0.8)        # behind his back
        self.assertLess(self.ask([0.5, 0.1, 1.9], [0, 0.1, 0.2])[1], 0.3)    # it swings on behind him
        self.assertLess(self.ask([0.5, 0.1, 1.9], [0, 1.5, 1.9])[1], 0.3)    # it does not stay down


class Camera(unittest.TestCase):
    def test_a_wide_stance_is_whole_at_the_hit(self):
        """Cameras that go in with a hero who hits by himself: his feet, 0.8 m apart, stay in the picture while the hit shakes it (2.5 degrees)."""
        with open(os.path.join(ROOT, "tools/anim/camera_moves.json"), encoding="utf-8") as f:
            names = [m["name"] for m in json.load(f)["moves"] if not m["thrown"]]
        self.assertIn("run_side_launch", names)
        for name in names:
            with open(os.path.join(ROOT, "content/presentation/camera/moves/%s.tres" % name), encoding="utf-8") as f:
                text = f.read()
            hit = re.search(r'&"hit": (\d+)', text)
            key = next((b for b in text.split("[sub_resource")[1:] if hit and re.search(r"^frame = %s$" % hit[1], b, re.M)), None)
            if key is None:
                continue
            g = lambda k: float((re.search(r"^%s = ([-\d.]+)" % k, key, re.M) or [0, 0])[1])
            for gap in (1.0, 2.0):
                anchor, look = g("anchor") and gap, g("look_at") and gap
                at = (anchor - g("back"), g("height"), g("side"))
                to = (anchor + (look - anchor) * g("look_share") + g("look_ahead"), g("look_height"), 0)
                for x, z in ((-0.8, 0), (0.8, 0), (0, 0.5)):
                    flat = [math.hypot(p[0] - at[0], p[1] - at[2]) for p in ((to[0], to[2]), (x, z))]
                    down = math.degrees(math.atan2(at[1], flat[1]) + math.atan2(to[1] - at[1], flat[0]))
                    edge = math.tan(math.radians(down + 2.5)) / math.tan(math.radians(g("fov") / 2))
                    self.assertLess(edge, wm.L["body_edge"], "%s: a foot at %.1f, %.1f" % (name, x, z))


if __name__ == "__main__":
    unittest.main()
