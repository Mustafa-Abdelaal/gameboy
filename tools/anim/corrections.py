"""Corrections that are only sums: `build` makes them by itself (AUTO lines), and `watch` prints them as a FIX when it runs alone.

A correction of a form's row is {"row": "A -6>2", "cell": 9, "old": "...", "new": "...", "why": "..."}. cell: which field of the line, the
lane letter is 0. The form stays the writer's text. The corrections lie beside the join file in pipeline/<id>/recipes/<Name>.auto.json, and
everyone who reads the form reads it through `corrected`. One whose old text is no longer in the form is passed over: the writer's new word wins.
A correction of a part of the join file is {"part": 5, "clip": "...", "key": "to", "old": 0.6, "new": 0.57, "why": "..."}, part counted from 1;
the planner's text gets it before it is written.
"""
import json
import os
import re

import find_clip as fc

J = fc.LIMITS["join"]
PIECE = re.compile(r"^(\S+) (\d+\.\d+)-(\d+\.\d+)$")
NEAR_M = 0.8            # a hero never stands nearer to the enemy than this (watch-fixes.md)
STEP_M, LIFT_M = 0.1, 0.03      # a foot that ends this far away and was this high on its way took a step
BESIDE = ["target", "follow", "goes in with him, stops with him", "both fighters"]
WIDER = [["wide", "follow", "goes in with him, stops with him", "both fighters"], ["low_wide", "follow", "goes in with him, stops with him", "both fighters"]]
BEYOND = ["target", "cut", "still", "he stands in front, facing us; the enemy beyond him"]


# ---------------------------------------------------------------- the record beside the join file

def path_of(cid, name):
    return os.path.join(fc.ROOT, "pipeline", cid, "recipes", name + ".auto.json")


def load(cid, name):
    """-> {"rows": [...], "parts": [...], "moment": who set the time of the blow, "" = nobody}"""
    out = {"rows": [], "parts": [], "moment": ""}
    if os.path.isfile(path_of(cid, name)):
        with open(path_of(cid, name), encoding="utf-8") as f:
            out.update(json.load(f))
    return out


def save(cid, name, record):
    path = path_of(cid, name)
    if not record["rows"] and not record["parts"] and not record["moment"]:
        if os.path.isfile(path):
            os.remove(path)
        return
    os.makedirs(os.path.dirname(path), exist_ok=True)
    with open(path + ".new", "w", encoding="utf-8") as f:
        json.dump(dict(record, about="written by tools/anim/move.sh build: sums it corrected by itself; the form stays as it was written"), f, indent=1, sort_keys=True)
        f.write("\n")
    os.replace(path + ".new", path)


def add(old, new, same):
    """The list with the new corrections in it: a second one of the same field joins the first. same: the keys that name the field."""
    out = [dict(x) for x in old]
    for n in new:
        before = next((x for x in out if all(x[k] == n[k] for k in same) and x["new"] == n["old"]), None)
        if before:
            before.update(new=n["new"], why=n["why"])
        else:
            out.append(dict(n))
    return [x for x in out if x["old"] != x["new"]]


def add_rows(old, new):
    return add(old, new, ("row", "cell"))


def add_parts(old, new):
    return add(old, new, ("part", "clip", "key"))


# ---------------------------------------------------------------- rows of the form

def key_of(fields):
    return "%s %s" % (fields[0], fields[1]) if len(fields) > 1 else ""


def apply(text, changes):
    """The form's text with these corrections in it -> (text, [the corrections that fit])"""
    lines, used = text.splitlines(), []
    for i, line in enumerate(lines):
        cells = line.split("|")
        key = key_of([x.strip() for x in cells])
        for c in changes:
            if c["row"] == key and c["cell"] < len(cells) and cells[c["cell"]].strip() == c["old"]:
                cells[c["cell"]] = " %s%s" % (c["new"], " " if c["cell"] < len(cells) - 1 else "")
                used.append(c)
        lines[i] = "|".join(cells)
    return "\n".join(lines) + ("\n" if text.endswith("\n") else ""), used


def corrected(cid, name, text):
    """The form's text as the tools read it: with this move's own corrections."""
    rows = load(cid, name)["rows"]
    return apply(text, rows)[0] if rows else text


def form_path(cid, what):
    path = what if what.endswith(".md") else os.path.join("pipeline", cid, "forms", what + ".form.md")
    return path if os.path.isabs(path) or os.path.isfile(path) else os.path.join(fc.ROOT, path)


def block(cid, what):
    """The form's block as the tools read it now. what: a path or a move name."""
    import check_form
    path = form_path(cid, what)
    return corrected(cid, re.sub(r"(\.form)?\.md$", "", os.path.basename(path)), check_form.forms(path)[0])


def change(letter, row, field, new, why):
    """field: which field of the parsed row (0 = its frames). -> one correction"""
    return {"row": "%s %s" % (letter, row[0]), "cell": field + 1, "old": row[field], "new": new, "why": why}


def words(changes):
    """The corrections as something to do by hand."""
    return "; ".join("in the row %s write `%s` instead of `%s`" % (c["row"].replace(" ", " | ", 1), c["new"], c["old"]) for c in changes)


def lines(changes, name=""):
    """The AUTO lines of `build`."""
    out = []
    for c in changes:
        what = "row %s" % c["row"].replace(" ", " | ", 1) if "row" in c else "part %d (%s), \"%s\"" % (c["part"], c["clip"], c["key"])
        out.append("AUTO  %s: `%s` is now `%s`, because %s" % (what, c["new"] if c["old"] is None else c["old"], c["new"], c["why"]))
    return out


# ---------------------------------------------------------------- the sums

def seconds(x):
    """At least two digits after the point, three when they say something."""
    s = "%.3f" % x
    return s[:-1] if s.endswith("0") else s


def shift(rows, at, frames, why, length=lambda clip: None):
    """The blow lands `frames` form frames too late (below 0: too early): the strike plays a later (earlier) piece of its clip, as fast as before.
    The rows beside it that go on in the same clip move their border with it; one that would get shorter than a piece can be moves as a whole.
    length: clip word -> its seconds or None. -> corrections, [] when the row names no piece or the clip is not long enough"""
    A = rows.get("A", []) if rows else []
    i = next((i for i, a in enumerate(A) if int(a[0].split(">")[0]) <= at <= int(a[0].split(">")[1]) and a[1] in ("strike", "toss", "cast")), None)
    found = [PIECE.match(a[-1].strip()) for a in A]
    if i is None or not found[i] or not frames:
        return []
    clip, pieces = found[i][1], [(float(m[2]), float(m[3])) if m else None for m in found]
    n = (lambda x, y: y - x)(*map(int, A[i][0].split(">")))
    a, b = pieces[i]
    by, new = frames / n * (b - a), {i: (a + frames / n * (b - a), b + frames / n * (b - a))}
    for way in (-1, 1):
        k = i + way
        while 0 <= k < len(A) and pieces[k] and found[k][1] == clip:
            x, y = pieces[k]
            gap = pieces[k - way][0] - y if way < 0 else x - pieces[k - way][1]
            if gap < -0.005 or gap > J["same_clip_gap_s"]:    # another place of the clip: no border between them
                break
            border = (x, y + by) if way < 0 else (x + by, y)
            least = min(y - x, J["piece_least_s"])
            if way < 0 and border[1] - border[0] >= least - 1e-9:
                new[k] = border
                break
            new[k] = (x + by, y + by)       # after the blow the whole piece moves, so he stays in the pose he landed in
            k += way
    end = length(clip)
    if any(x < -1e-9 or end is not None and y > end + 0.005 for x, y in new.values()):
        return []
    text = lambda x, y: "%s %s-%s" % (clip, seconds(x), seconds(y))
    return [change("A", A[k], len(A[k]) - 1, text(*new[k]), why) for k in sorted(new) if text(*new[k]) != A[k][-1].strip()]


def closer(rows, at, metres, why):
    """The hero stands `metres` nearer to the enemy at the hit, and in the rows beside it with the same place. -> corrections, [] when that is too near"""
    G = rows.get("G", []) if rows else []
    i = max((i for i, g in enumerate(G) if int(g[0]) <= at), default=None)
    if i is None:
        return []
    here = float(G[i][1])
    if i + 1 < len(G) and int(G[i][0]) < at and float(G[i + 1][1]) != here:    # he is on his way then: the place is no number of one row
        return []
    first, last = i, i
    while first > 0 and float(G[first - 1][1]) == here:
        first -= 1
    while last + 1 < len(G) and float(G[last + 1][1]) == here:
        last += 1
    room = min(float(g[2]) for g in G[first:last + 1]) - here - NEAR_M
    if not 0 < metres <= room or here == 0 and first == 0:
        return []
    return [change("G", g, 1, ("%.2f" % (here + metres)).rstrip("0"), why) for g in G[first:last + 1]]


def step_word(rows, label, feet, why):
    """A row with planted feet in which the clip really takes one step. label: "-72>-36 | gather". feet: {"L" or "R": (metres from its first to
    its last place, how high it was on its way)}. -> correction or []"""
    row = next((a for a in rows.get("A", []) if "%s | %s" % (a[0], a[1]) == label), None) if rows else None
    went = [s for s, (far, high) in feet.items() if far >= STEP_M and high >= LIFT_M]
    if not row or row[6] != "planted" or len(went) != 1:
        return []
    return [change("A", row, 6, "step_" + went[0], why)]


def camera(rows, at, kind, thrown, behind, why):
    """Ways to show the whole hero at the hit: another M row there, only when the game then takes another camera than now. -> [corrections, ...]"""
    import camera_pick
    M = rows.get("M", []) if rows else []
    row = next((m for m in M if m[2] in camera_pick.MOVING + ("cut",) and int(m[0].split(">")[0]) <= at < int(m[0].split(">")[-1])), None)
    if not row or len(row) < 5:
        return []
    shows = lambda table: (lambda p: (p["name"], [s["name"] for s in p["shots"]], [w for w in p["rows"].values() if w]))(camera_pick.pick(kind, thrown, table))
    now, out = shows(rows), []
    for fields in [BEYOND] if behind else [BESIDE] + WIDER:
        new = [row[0]] + fields
        then = shows(dict(rows, M=[new if m is row else m for m in M]))
        if new != row[:5] and then[:2] != now[:2] and len(then[2]) <= len(now[2]):
            out.append([change("M", row, i, new[i], why) for i in range(1, 5) if new[i] != row[i]])
    return out


# ---------------------------------------------------------------- does it hold?

def clip_length(cid, word):
    """Seconds of a clip as the form names it, or None when no list says it."""
    entries = fc.load_index(cid)
    made, names = fc.own_clips(cid)
    by_id = {e["id"]: e for e in entries}
    word = fc.resolve(word, by_id, names)[0]
    if word in by_id:
        return by_id[word]["length"]
    for (hero, clip), (own, start, end) in made.items():
        if own == word:
            whole = end if end is not None else by_id.get("%s/%s" % (hero, clip), {}).get("length")
            return None if whole is None else whole - start
    return None


def piece_faults(rows, cid=None):
    """FAIL lines for A rows that name a piece of a clip that has no length, runs backwards or goes on after the clip's end."""
    out = []
    for a in rows.get("A", []):
        m = PIECE.match(a[-1].strip()) if a else None
        if not m:
            continue
        x, y = float(m[2]), float(m[3])
        if y - x < 0.001:
            out.append("FAIL A %s %s: the piece %s is %s. Fix: write a later second number." % (a[0], a[1], m[0], "0 seconds long" if x == y else "backwards"))
            continue
        end = clip_length(cid, m[1]) if cid else None
        if end is not None and y > end + 0.05:
            out.append("FAIL A %s %s: the piece %s ends after the clip, which is %.2f s long. Fix: write seconds inside the clip." % (a[0], a[1], m[0], end))
    return out


def refused(cid, name, text, changes, picks=None, form_path=None):
    """Why the tools would not take the form with these corrections; "" = they take it. text: the form block as it is read now.
    Only what the corrections bring in counts. Writes nothing."""
    import check_form
    import move_checks
    import plan_move
    import wire_move

    def faults(block):
        out = [x for x in check_form.check(block, path=form_path) if x.startswith("FAIL")]
        if out:
            return out
        head, rows = check_form.parse(block)
        out = piece_faults(rows, cid) + wire_move.size_faults(rows)
        if out:
            return out
        files, real = {}, plan_move.refresh
        plan_move.refresh = lambda cid_, path, body, dry=False: files.update({path: body}) or ""
        try:
            code, said = plan_move.plan(cid, name, head, rows, dict(picks or {}), [e for e in fc.load_index(cid) if e["id"] != "%s/custom/%s" % (cid, name)], True)
        except (KeyError, IndexError, ValueError, ZeroDivisionError) as e:
            return ["the planner fails: %s %s" % (type(e).__name__, e)]
        finally:
            plan_move.refresh = real
        if code:
            return said[:1]
        parts = next((json.loads(t) for p, t in files.items() if p.endswith(".move.json")), None)
        return [x for level, x in move_checks.join_checks(parts, None) if level == "FAIL"] if parts else []
    new, used = apply(text, changes)
    if len(used) < len(changes):
        return "the form has no such text"
    before = faults(text)
    return next((x for x in faults(new) if x not in before), "")


# ---------------------------------------------------------------- parts of the join file

def part_changes(fix, parts, why):
    """A FIX line of the checks that only names numbers of the join file -> corrections; [] when it asks for more than a number."""
    fix = re.sub(r"\([^()]*\)", "", fix.partition("Fix:")[2] or fix)
    out, waiting = [], {}
    m = re.search(r"(lower|raise) \"to\" of part (\d+) +by (\d+\.\d+) s", fix)
    n = re.search(r"'from' of part (\d+) +(\d+\.\d+) s (earlier|later)", fix)
    if m:
        p = parts[int(m[2]) - 1]
        return [part_change(parts, int(m[2]), "to", p["to"] + float(m[3]) * float(p.get("speed", 1)) * (-1 if m[1] == "lower" else 1), why)] if "to" in p else []
    if n:
        return [part_change(parts, int(n[1]), "from", float(parts[int(n[1]) - 1].get("from", 0)) + float(n[2]) * (-1 if n[3] == "earlier" else 1), why)]
    if "last part's" in fix:
        return []
    m = re.match(r"\s*it is in the blend between part (\d+) +and \d+: \"blend\": (\d+\.\d+) on part \1\b", fix)
    if m:
        return longer_change(parts, int(m[1]), float(m[2]), why)
    left = fix
    for m in re.finditer(r"\"(blend|speed|from|to)\": (\d+(?:\.\d+)?)|\bon part (\d+)", fix):
        if m[3]:
            if not 1 <= int(m[3]) <= len(parts) or not waiting:
                return []
            out += [part_change(parts, int(m[3]), k, v, why) for k, v in waiting.items()]
            waiting = {}
        else:
            waiting[m[1]] = float(m[2])
        left = left.replace(m[0], "", 1)
    return [] if waiting or re.sub(r"\band\b|[\s.,:]", "", left) else [c for c in out if c["old"] != c["new"]]


def longer_change(parts, number, blend, why):
    """More time for the change after this part, taken from the end of the part itself, so that every beat after it stays where it was."""
    p = parts[number - 1]
    out = [part_change(parts, number, "blend", blend, why)]
    by = (out[0]["new"] - float(p.get("blend", 0.15))) * float(p.get("speed", 1))
    if by > 0 and "to" in p and p["to"] - by - float(p.get("from", 0)) >= J["piece_least_s"]:
        out.append(part_change(parts, number, "to", p["to"] - by, "the longer change needs that time"))
    return out if out[0]["old"] != out[0]["new"] else []


def part_change(parts, number, key, new, why):
    p = parts[number - 1]
    return {"part": number, "clip": p["clip"], "key": key, "old": p.get(key), "new": round(new, 3), "why": why}


def apply_parts(move, changes):
    """The join with these corrections in it -> (join, [the corrections that fit])"""
    out, used = json.loads(json.dumps(move)), []
    for c in changes:
        p = out["parts"][c["part"] - 1] if c["part"] <= len(out["parts"]) else {}
        if p.get("clip") == c["clip"] and p.get(c["key"]) == c["old"]:
            p[c["key"]] = c["new"]
            used.append(c)
    bad = [p for p in out["parts"] if "to" in p and p["to"] <= p.get("from", 0) or p.get("speed", 1) <= 0]
    return (move, []) if bad else (out, used)
