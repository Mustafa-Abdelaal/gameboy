"""The body clip of an ultimate, all the way from its card into the skin (tools/ult/ult.sh <id> body).

A hero who stands, runs and jumps: the A rows name clips, tools/anim/plan_move.py joins them, as for every other move.
A hero who floats (an A row `hover`, no weapon): pieces of one real floating clip with arm poses laid over it (body.json).
Then the same try and keep as tools/anim/move.sh. Nothing here is typed by hand, and nothing done by hand is overwritten.
"""
import contextlib
import hashlib
import io
import json
import os
import re

import find_clip as fc
import move
import plan_move as pm
import wire_move as wm

ROOT = wm.ROOT
F = 60.0
with open(os.path.join(os.path.dirname(os.path.abspath(__file__)), "body.json"), encoding="utf-8") as _f:
    FLOAT = json.load(_f)
LEAST = 0.02    # seconds: a shorter wait is no wait
HINTS = 5       # LOOK lines after a PASS


class Decide(Exception):
    """Something only the card's writer can decide -> one STOP line, exit code 1."""


def sha(text):
    return hashlib.sha1(text.encode("utf-8")).hexdigest()


# ---------------------------------------------------------------- a hero who floats

def floats(rows, weapon):
    return weapon.lower().startswith("none") and any(r[1] == "hover" for r in rows["A"])


def phase_of(b, seen):
    """Which piece of the floating clip an A row plays: idle, one of body.json's phases, or None when there is no such piece."""
    verb, lead = b["verb"], b["lead"]
    if b["feet"] == "planted":
        if verb in ("ready", "settle", "home", "hold") and not (verb == "hold" and seen and seen[-1] not in ("idle", "snap")):
            return seen[-1] if verb == "hold" and seen else "idle"
        if verb == "cast" and lead == "R_hand" and re.search(r"\bsnaps?\b", b["pose"]):
            return "snap"
        return "descend" if verb == "land" and "descend" in seen else None
    if verb in ("hold", "hover", "air") and seen and seen[-1] in ("gather", "press") and (verb == "hold" or seen[-1] == "gather"):
        return seen[-1]
    if verb == "cast" and lead == "both_hands":
        return "gather"
    if verb in ("toss", "strike") and lead == "R_hand" and b["way"] == "down":
        return "press"
    if verb in ("rise", "hover", "air", "fall"):
        return "descend" if verb == "fall" or "press" in seen else "lift"
    return None


def float_parts(card_name, all_beats, idle):
    """-> (parts of the join file, {recipe name: recipe}, [(the A rows, first second, what plays)])"""
    first, end = all_beats[0]["a"], (all_beats[-1]["b"] - all_beats[0]["a"]) / F
    sec = lambda frame: (frame - first) / F
    runs, seen = [], []
    for b in all_beats:
        name = phase_of(b, seen)
        if not name:
            raise Decide("A %d>%d `%s %s`: a floating hero has no pose for this row. Fix: write one of these: `cast | R_hand` with \"snaps at <frame>\" on planted feet, "
                         "`rise`, `hover`, `cast | both_hands`, `toss | R_hand | down`, `fall`, `land`; or give the row to a stronger model" % (b["a"], b["b"], b["verb"], b["lead"]))
        if seen and seen[-1] == name:
            runs[-1][1].append(b)
        else:
            runs.append((name, [b]))
        seen.append(name)
    if runs[0][0] != "idle" or runs[-1][0] != "idle":
        raise Decide("the A rows of a floating hero begin with `ready` and end with `settle`. Fix: write the row that is missing")

    plan = []       # [phase name, first second, blend into it, first second of the clip, its beats]
    for i, (name, group) in enumerate(runs):
        p = FLOAT["phases"].get(name)
        start = sec(group[0]["a"])
        if name == "idle":
            blend = FLOAT["blend_out"] if i else 0
            plan.append([name, start + (blend if i else 0), blend, FLOAT["idle_from"] if i else None, group])
            continue
        source, blend = p["from"], p["blend"]
        if name == "snap":
            said = re.search(r"\bsnaps? at (-?\d+)", group[0]["pose"])
            at = sec(int(said[1])) if said else sec(group[0]["b"]) - 8 / F
            begins = max(start + blend / 2, at - (p["act"] - p["from"]) / p["speed"])
            source = p["act"] - (at - begins) * p["speed"]
            start = begins
        elif name == "press":
            blend = p["after_gather"] if runs[i - 1][0] == "gather" else blend
        elif name == "gather":
            start -= p["early"]
        elif name == "descend" or name == "lift":
            start += blend
        plan.append([name, start, blend, source, group])
    for before, now in zip(plan, plan[1:]):
        if before[0] == "snap":     # the hand sinks again before the next piece
            p = FLOAT["phases"]["snap"]
            now[1] = max(now[1], before[1] + (p["to"] - before[3]) / p["speed"] + now[2])

    parts, recipes, table, files = [], {}, [], {}
    clip = "imported/" + fc.brought_name(FLOAT["source"])
    for i, (name, start, blend, source, group) in enumerate(plan):
        until = plan[i + 1][1] - plan[i + 1][2] if i + 1 < len(plan) else end
        room = until - start
        if room < 2 / F:
            raise Decide("A %d>%d `%s`: no time is left for it (%.2f s). Fix: make this row longer" % (group[0]["a"], group[-1]["b"], group[0]["verb"], room))
        if name == "idle":
            part = dict({"clip": idle}, **({"from": source, "to": round(source + room, 3)} if source is not None else {"to": round(room, 3)}))
        else:
            p = FLOAT["phases"][name]
            part = {"clip": clip}
            if "arms" in p:
                if p["arms"] not in files:
                    files[p["arms"]] = "%s_arms%s" % (card_name, "" if not files else len(files) + 1)
                    recipes[files[p["arms"]]] = dict({"name": files[p["arms"]]}, **FLOAT["arms"][p["arms"]])
                part["arms"] = files[p["arms"]]
            to = min(p["to"], source + room * p["speed"])
            part["from"], part["to"] = round(source, 3), round(to, 3)
            if p["speed"] != 1:
                part["speed"] = p["speed"]
            wait = room - (to - source) / p["speed"]
            if wait > LEAST:
                part["hold"], part["drift"] = round(wait, 2), True
        if parts:
            parts[-1]["blend"] = round(blend, 3)
        parts.append(part)
        table.append((", ".join(b["label"] for b in group), start, "idle" if name == "idle" else name))
    return parts, recipes, table


# ---------------------------------------------------------------- the plan

def planned(card, head, rows):
    """-> ({path: text} of the join file and its recipes, [(A rows, second, what plays)], [NOTE lines]). Writes nothing."""
    cid, name = card.cid, card.name
    folder = "pipeline/%s/recipes/" % cid
    all_beats = fc.beats(rows)
    if floats(rows, head["WEAPON"]):
        idle = fc.idle_clip(cid)
        if not idle:
            raise Decide("no idle clip found for this hero")
        parts, recipes, table = float_parts(name, all_beats, idle)
        return dict({folder + n + ".json": pm.recipe_text(r) for n, r in recipes.items()}, **{folder + name + ".move.json": pm.move_text(parts)}), table, []
    named_exactly(cid, rows)
    all_beats = fc.beats(rows)
    try:
        segs, notes = pm.segments(rows, cid, {}, head["WEAPON"], name, move.other_entries(cid, name))
    except pm.CannotPlan as e:
        raise Decide(" ".join(str(e).split("\n")))
    parts, table, more = pm.join(segs)
    pm.mark_swaps(parts, table, head["WEAPON"], all_beats)
    pm.mark_wave(parts, all_beats)
    pm.mark_weapons(parts, table, pm.weapon_places(cid, head["WEAPON"]), all_beats)
    files = {}
    for s, r in pm.recipes_of(segs, rows, head, pm.gesture_fit.load(cid)):
        path = folder + s["clip"] + ".json"
        if r:
            files[path] = pm.recipe_text(r)
        elif not wm.exists(path):
            raise Decide("%s: no clip and no gesture is known for this row. Fix: name a clip with its seconds in the row's last field; the card's writer picks it" % s["label"])
    files[folder + name + ".move.json"] = pm.move_text(parts)
    notes = [n for n in notes if "does not have yet" not in n and "the battle hides" not in n]
    return files, [(label, a, p["clip"]) for label, a, _, _, p in table], notes + more


def named_exactly(cid, rows):
    """A clip that an A row names is the clip that plays. The planner looks for another one when it does not know the name, so:
    a name the clip gets once it is fetched (Shared_...) becomes its name in the clip list, and a name in no list stops here."""
    made, names = fc.own_clips(cid)
    entries = fc.load_index(cid)
    listed = {fc.brought_name(e["id"]): e["id"] for e in entries}
    for row in rows["A"]:
        for word in re.findall(r"\bShared_\w+", row[-1]):
            if word not in names and word in listed:
                row[-1] = row[-1].replace(word, listed[word])
    for b in fc.beats(rows):
        lost = fc.unknown_clip({"beats": [b]}, cid, entries)
        if lost:
            raise Decide("%s: %s (in the card)" % (b["label"], lost.replace("the form", "the card")))


def to_fetch(cid, files):
    """The clips of the plan this hero does not have yet -> their names in the clip list (hero/Clip)"""
    have = fc.own_clips(cid)[1]
    ids = {fc.brought_name(e["id"]): e["id"] for e in fc.load_index(cid)}
    used = [p["clip"].split("/", 1)[1] for path, text in files.items() if path.endswith(".move.json") for p in json.loads(text)["parts"] if p["clip"].startswith("imported/")]
    lost = [n for n in dict.fromkeys(used) if n not in have]
    unknown = [n for n in lost if n not in ids]
    if unknown:
        raise Decide("the clip %s is in no list. Fix: write a clip of the hero's own list in that A row" % unknown[0])
    return [ids[n] for n in lost]


def differences(cid, files):
    """The planned files next to those on disk -> lines"""
    out = []
    for path, text in files.items():
        if not wm.exists(path):
            out.append("NEW   " + path)
            continue
        if wm.read(path) == text:
            out.append("SAME  " + path)
            continue
        old, new = json.loads(wm.read(path)), json.loads(text)
        if "parts" not in new:
            out.append(("SAME  %s (written another way, the same poses)" if old == new else "OTHER %s: other poses") % path)
            continue
        said = []
        if len(old["parts"]) != len(new["parts"]):
            said.append("%d parts, on disk %d" % (len(new["parts"]), len(old["parts"])))
        for i, (a, b) in enumerate(zip(old["parts"], new["parts"]), 1):
            for k in list(dict.fromkeys(list(a) + list(b))):
                if a.get(k) != b.get(k):
                    said.append("part %d %s %s, on disk %s" % (i, k, json.dumps(b.get(k)), json.dumps(a.get(k))))
        out.append(("OTHER %s: %s" % (path, "; ".join(said))) if said else "SAME  %s (written another way, the same parts)" % path)
    return out


def by_hand(card, files):
    """Is there a join file that `body` did not plan, and that says something else? (made by hand, or on another computer)"""
    main = next(p for p in files if p.endswith(".move.json"))
    return main if not wm.exists(stamp_path(card)) and wm.exists(main) and json.loads(wm.read(main)) != json.loads(files[main]) else None


def stamp_path(card):
    return "pipeline/%s/work/ult/%s.body.json" % (card.cid, card.name)


def store(card, files, fresh):
    """Writes the plan. A file somebody changed by hand stays as long as the card says the same; a new plan replaces it and keeps a copy. -> lines"""
    note = stamp_path(card)
    before = json.loads(wm.read(note)) if wm.exists(note) else {}
    out = []
    main = by_hand(card, files)
    if main and not fresh:      # never thrown away in silence
        return ["KEPT  %s: it was there before and differs from the plan; it is used as it is. `body --fresh` writes the plan over it (the old one is copied first)" % main]
    for path, text in files.items():
        full = os.path.join(ROOT, path)
        if wm.exists(path) and wm.read(path) != text and before.get(path) == sha(text) and not fresh:
            out.append("KEPT  %s: changed by hand after the last plan, and the card says the same" % path)
            continue
        os.makedirs(os.path.dirname(full), exist_ok=True)
        said = pm.refresh(card.cid, full, text)
        out.append(said.replace(ROOT + "/", ""))
    wm.put(note, json.dumps({p: sha(t) for p, t in files.items()}, indent=1) + "\n")
    return out


# ---------------------------------------------------------------- the whole way

@contextlib.contextmanager
def forms_from(card, path):
    """move.py looks for the form of this move among the cards; the body needs the copy on the game's clock."""
    real = move.load_form
    move.load_form = lambda cid, name, *more, **words: real(cid, path if name == card.name else name, *more, **words)
    try:
        yield
    finally:
        move.load_form = real


def said_by(work, *args):
    """Runs one step of move.py and keeps what it prints, without the lines that name its own next step."""
    said = io.StringIO()
    try:
        with contextlib.redirect_stdout(said):
            code = work(*args)
    finally:
        lines = [x for x in said.getvalue().splitlines() if x.strip()]
    return code, [x for x in lines if not re.match(r"If the pictures look right|Saved in|To let `find`|STOP|HIT TIME|  It prints several|It prints several|  inside m|  anim_|Next:", x)]


def after_pass(lines):
    """The check's lines after a PASS: nothing that reads like work to do. Advice is cut off, at most HINTS LOOK lines stay,
    an ANSWER that is not `yes` becomes one of them, and the rest of the ANSWER lines go."""
    out, looks = [], 0
    for line in lines:
        line = re.split(r"\s*\bFIX\b|\s*\bFix:", line)[0].rstrip()
        answer = re.match(r"ANSWER \d+ (.*?): (?!yes\b|not asked\b)(.*)", line)
        if answer:
            line = "  LOOK %s: %s" % (answer[1], answer[2])
        if not line or line.startswith("ANSWER") or "LOOK lines not shown" in line:
            continue
        if line.lstrip().startswith("LOOK "):
            looks += 1
            if looks > HINTS:
                continue
        out.append(re.sub(r"(problem|thing)\(s\) to (fix|look at).*", r"\1s to \2", line) if line.startswith("PASS") else line)
    return out


def in_skin(card):
    """Writes the clip into the hero's skin. `unwire` takes it out again. -> True when something changed"""
    skin, slot, value = "content/skins/%s_default.tres" % card.cid, card.cid + "_ultimate", '[&"custom/%s"]' % card.name
    now = wm.read(skin)
    if wm.dict_get(now, "move_anims", slot) == value:
        return False
    wm.save(card.cid, "ultimate", {}, skin, wm.dict_set(now, "move_anims", slot, value), {"move_anims": value})
    return True


def body(card, card_text, dry=False, fresh=False, ready=lambda: False):
    """make(), and a STOP after an earlier save says that the saved clip is still there."""
    try:
        return make(card, card_text, dry, fresh, ready)
    except (Decide, move.Stop) as e:
        if dry or isinstance(e, move.WaitMemory) or not ready():
            raise
        raise Decide("%s. The clip saved before is still in the game, nothing is lost. `tools/ult/ult.sh %s body --fresh` throws the hand changes "
                     "of the join file away and plans again from the card" % (str(e).rstrip("."), card.cid))


def make(card, card_text, dry, fresh, ready):
    """card_text: the card on the game's clock. ready: is the clip saved in the hero's library? -> exit code"""
    cid, name = card.cid, card.name
    form = "pipeline/%s/work/ult/%s.form.md" % (cid, name)
    wm.put(form, card_text)
    head, rows, lines = move.load_form(cid, os.path.join(ROOT, form), True)
    faults = [x for x in lines if x.startswith("FAIL")]
    if faults:
        print("\n".join(faults))
        raise Decide("the copy of the card on the game's clock has %d faults (lines above; its frames are the game's, the card's are the viewer's). Fix: do what they say in the card" % len(faults))
    files, table, notes = planned(card, head, rows)
    fetch = to_fetch(cid, files)
    first = "PLAN  "
    for label, second, what in table:
        print("%s%5.2f s  %-52s %s" % (first, second, label, what))
    print("\n".join("NOTE  " + n for n in notes) or "NOTE  every row has its clip")
    if dry:
        print("\n".join(differences(cid, files)))
        print("\n".join("WOULD FETCH  " + c for c in fetch) or "NOTE  the hero has every clip already")
        print("PASS  dry run: nothing written into the game. Next: tools/ult/ult.sh %s body" % cid)
        return 0

    if ready() and by_hand(card, files) and not fresh:
        print("\n".join(differences(cid, files)))
        print("PASS  the body that is saved was not planned by this command, and it stays. `body --fresh` plans it from the card again. Next: tools/ult/ult.sh %s wire" % cid)
        return 0
    print("\n".join(store(card, files, fresh)))
    work = os.path.join(ROOT, "pipeline", cid, "work", "try", name)
    os.makedirs(work, exist_ok=True)
    kept, parts_of = os.path.join(work, "kept.json"), move.load_move(cid, name)[1] if not fetch else []
    if parts_of and ready() and os.path.isfile(kept) and move.read_json(kept) == recipes_mark(parts_of):
        changed = in_skin(card)
        print("PASS  the body is saved already, nothing in it has changed%s. Next: tools/ult/ult.sh %s wire" % (" (its line in the skin is back)" if changed else "", cid))
        return 0
    if fetch:
        code, said = said_by(move.do_bring, cid, fetch)
        print("\n".join(said))
    with forms_from(card, os.path.join(ROOT, form)):
        code, said = said_by(move.do_try, cid, name, "ultimate", work)
        print("\n".join(said if code else after_pass(said)))
        if code:
            raise Decide("the body did not pass its check. Fix: do each FIX line above as it is written, then run this again (part numbers count in pipeline/%s/recipes/%s.move.json). "
                         "A FIX line that does not say what to change: report it" % (cid, name))
        code, said = said_by(move.do_keep, cid, name, work)
        print("\n".join(said))
    if code or not ready():
        raise Decide("the clip passed its check but was not saved. Next: stop and report the lines above")
    with open(kept, "w", encoding="utf-8") as f:
        json.dump(recipes_mark(move.load_move(cid, name)[1]), f)
    print("SKIN  content/skins/%s_default.tres %s" % (cid, "plays custom/" + name if in_skin(card) else "plays it already"))
    print("PASS  the clip is finished, saved and in the skin. LOOK lines are no work: change no file for them. Next: Read the pictures named above, then tools/ult/ult.sh %s wire" % cid)
    return 0


def recipes_mark(files):
    """The state of the join file and its recipes; the clip libraries are left out, `keep` itself changes one."""
    return move.fingerprint([f for f in files if f.endswith(".json")])
