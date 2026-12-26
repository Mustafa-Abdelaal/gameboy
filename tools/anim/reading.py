"""Reading time: can somebody who sees the move once, at normal speed, take in every new thing? Used by check_form.py.
Numbers and where they come from: move_limits.json, "reading". Frames are 60 a second, frame 0 is the main hit."""
import json
import os
import re

LIMITS = json.load(open(os.path.join(os.path.dirname(os.path.abspath(__file__)), "move_limits.json"), encoding="utf-8"))
R, QUICK = LIMITS["reading"], LIMITS["quick"]
NEED = R["need"]
READY = ("gather", "wait", "rise", "step", "pounce")      # rows that lead into the next thing and count as its wind-up
BLOW = ("strike", "toss")
DEEDS = {"cast": "gesture", "gesture": "gesture", "draw": "gesture", "sheathe": "gesture", "walk": "run", "run": "run"}
PROP = {"appear": "appear", "grow": "change", "open": "change", "spin": "gesture", "fly": "flight"}
ANSWER = ("notice", "brace")
HAND = ("R_hand", "L_hand", "between_hands", "behind_hero", "beside_hero")
FAST = re.compile(r"\b(quick\w*|fast|snap\w*|whips?)\b", re.I)
NOT_FAST = re.compile(r"\b(no|not|never|without)( a| any)? (quick\w*|fast|snap\w*|whips?)\b", re.I)


def span(r):
    a, b = r[0].split(">")
    return int(a), int(b)


def few(text, n=7):
    """The first words of a sentence, enough to know which thing is meant."""
    if text.startswith("H_"):       # a ready-made reaction: H_LAUNCH_HIGH
        text = text[2:].replace("_", " ").lower()
    words = re.split(r"[,;:|]", text)[0].split()
    return " ".join(words[:n]) + ("..." if len(words) > n else "")


def thing(row, name, kind, start, end=None, place="hero", need=None, **more):
    """end: the frame this thing is over by itself (a gesture, a flight). None: it stays in the picture and is read until something new starts."""
    return dict(row=row, name=name, kind=kind, start=start, end=end, place=place, need=NEED[kind] if need is None else need, **more)


def hero_things(rows, hits):
    out, ready, last_blow, running = [], [], None, False
    A = rows["A"]
    released = [int(c[0]) for c in rows["C"] if c[3] == "release"]
    for i, r in enumerate(A):
        (a, b), verb = span(r), r[1]
        if verb in READY:
            ready.append(r)
            continue
        lead = ready[0] if ready else r
        tag = "A %s %s" % (lead[0], lead[1])
        if verb in BLOW:
            throws = any(a <= f <= b for f in released)
            chain = last_blow is not None and not last_blow[1]
            start = last_blow[0] if chain else span(lead)[0]
            if verb == "toss":      # the arm swings during the toss itself
                out.append(thing(tag, few(lead[8]), "windup", start, b, chain=chain))
            else:
                out.append(thing(tag, few(lead[8]), "chain" if chain or running else "windup", start, a, chain=chain))
                waits = [w for w in ready if w[1] == "wait"]
                if waits and not chain and span(waits[-1])[1] - span(waits[0])[0] < R["still_before_blow"]:
                    out[-1]["still"] = (waits[-1], span(waits[-1])[1] - span(waits[0])[0])
                out.append(thing("A %s %s" % (r[0], verb), few(r[8]), "blow", a, b, need=0))
            last_blow = (b, throws)
        elif verb in DEEDS:
            out.append(thing(tag, few(r[8]), DEEDS[verb], span(lead)[0], b, slow=verb == "walk"))
        elif verb == "vanish" and any(h >= b for h in hits):
            out.append(thing("A %s vanish" % r[0], "gone, and somewhere else", "elsewhere", b))
        if verb not in ("follow", "land", "air", "fall") + BLOW:
            last_blow = None
        running = verb in ("run", "walk")      # the eyes are on him already
        ready = []
    return out


def prop_things(rows):
    out, grown = [], None
    for r in rows["P"]:
        (a, b), what = span(r), r[2]
        place = "hero" if r[3] in HAND else "enemy" if r[3] in ("above_target", "around_target", "on_target") else "between"
        if what in PROP:
            out.append(thing("P %s %s %s" % (r[0], r[1], what), "%s: %s" % (r[1], few(r[5]) or what), "again" if what == "grow" and grown == r[1] else PROP[what], a, b if what in ("fly", "spin") else None, place))
        elif what == "lock":        # it closes on the enemy: that is the blow, fast on purpose
            out.append(thing("P %s %s lock" % (r[0], r[1]), "%s: %s" % (r[1], few(r[5])), "blow", a, b, place, 0))
        grown = r[1] if what == "grow" else grown if what == "rattle" else None
    return out


def face_things(rows):
    out, before = [], None
    for r in rows["F"]:
        if r[1] == "blink":     # over in a moment, and the face under it stays
            continue
        if before and r[1] not in (before, "neutral"):
            out.append(thing("F %s %s" % (r[0], r[1]), "face: %s" % r[1].replace("_", " "), "face", *span(r)))
        before = r[1]
    return out


def joined(found):
    """Things of the same body that start together are one thing to the eye: the snap and the orb it makes, the hand and the smile."""
    out = []
    for t in sorted(found, key=lambda t: (t["start"], t["kind"] == "face")):
        mate = next((m for m in out if m["place"] == t["place"] and t["kind"] != "blow" and m["kind"] not in ("blow", "hit", "stamp") and t["start"] - m["start"] <= R["together"]
                     and not (t.get("chain") or t["row"].split()[0] == "A" and m["row"].split()[0] == "A")), None)
        if mate:
            mate["need"] = max(mate["need"], t["start"] + t["need"] - mate["start"])
            mate["name"] += " + " + t["name"]
            mate["slow"] = False
            mate["end"] = max(mate["end"], t["end"]) if None not in (mate["end"], t["end"]) else None
        else:
            out.append(dict(t))
    return out


def all_things(rows, freezes, run=()):
    """-> (every new thing in order of time, with `have` = frames the viewer gets for it, the answers of the enemy, the things that are too short by themselves). run: the frames of a flurry, read as one thing"""
    hits = [(int(c[0]), c) for c in rows["C"] if c[3] in ("hit", "give")]
    single = hero_things(rows, [h for h, _ in hits]) + prop_things(rows) + face_things(rows)
    for t in single:
        t["own"] = None if t["end"] is None else t["end"] - t["start"]
    found = joined(single)
    for f, c in hits:
        if f in run:
            if f == min(run):
                found.append(thing("C %d" % f, "THE FLURRY: %d hits" % len(run), "hit", f, None, "enemy"))
            continue
        does = next((few(r[2]) for r in rows["E"] if span(r)[0] == f), "")
        more = any(0 < g - f < NEED["hit"] for g, _ in hits)      # one of several quick hits: only the last one must be read
        found.append(thing("C %d" % f, ("THE HIT" if f == 0 else "hit") + (": " + does if does else ""), "stamp" if more else "hit", f, None, "enemy"))
    known = [t["start"] for t in found] + [span(r)[0] for r in rows["A"]]
    for r in rows["V"]:
        a, size = span(r)[0], [w for w in r[1].split() if w in ("M", "L", "XL", "XXL")]
        if size and not any(abs(a - k) <= R["together"] for k in known) and not any(h <= a < h + NEED["hit"] for h, _ in hits):
            found.append(thing("V %s" % r[0], "effect: %s on %s" % (r[1].split()[0], few(r[3])), "change", a, None, "effect"))
    found.sort(key=lambda t: (t["start"], t["kind"] != "blow"))
    end = span(rows["A"][-1])[1]
    for i, t in enumerate(found):
        # a slow walk right after he is back shows where he is now, so its frames count; a run does not
        t["next"] = next((n for n in found[i + 1:] if not n.get("chain") and not (t["kind"] == "elsewhere" and n.get("slow")) and (n["kind"], n["start"]) != ("blow", t["end"])
                          and (t["kind"] != "blow" or n["start"] > t["start"])), None)
        stop = min([end] + [x for x in (t["end"], t["next"] and t["next"]["start"]) if x is not None])
        t["have"] = max(0, stop - t["start"]) + (freezes.get(t["start"], 0) if t["kind"] in ("hit", "stamp") else 0)
    answers = [thing("E %s %s" % (r[0], r[1]), "enemy: %s" % few(r[2]), "answer", *span(r), place="enemy") for r in rows["E"] if r[1] in ANSWER and span(r)[0] < 0]
    return found, answers, single


def seconds(n):
    return "%.2f s" % (n / 60)


def fast_rows(rows):
    out = []
    for m in rows["M"]:
        a, b = span(m)
        if m[2] == "cut":       # over at once: fine together with the new thing it shows, not in the middle of one
            out.append((a, a, m))
            continue
        said = FAST.search(NOT_FAST.sub("", " ".join(m[3:])))
        if m[2] == "whip" or m[2] not in ("still", "shake") and (said or b - a < R["slow_camera"]):
            out.append((a, b, m))
    return out


def pace(rows, freezes, run=()):
    """-> (the line "What the viewer sees", the things)"""
    found, answers, _ = all_things(rows, freezes, run)
    words = []
    for t in found:
        if t["kind"] == "blow":
            words.append("[%s]" % t["name"])
            continue
        also = [x for x in answers if t["start"] <= x["start"] < t["start"] + max(t["have"], 1)]
        words.append("%s %s" % (t["name"], seconds(t["have"])) + "".join(" (meanwhile %s %s)" % (x["name"], seconds(x["end"] - x["start"])) for x in also))
        answers = [x for x in answers if x not in also]
    hits = [int(c[0]) for c in rows["C"] if c[3] in ("hit", "give")]
    return "What the viewer sees: " + " > ".join(words) + ". After the last hit: %s" % seconds(span(rows["A"][-1])[1] - max(hits) + freezes.get(max(hits), 0))


def problems(kind, rows, freezes, longest=None, run=()):
    """[(FAIL or WARN, text)]. freezes: {frame: frozen frames}. longest: most frames this kind of move takes."""
    found, answers, single = all_things(rows, freezes, run)
    out, missing, said = [], 0, set()
    hits = [int(c[0]) for c in rows["C"] if c[3] in ("hit", "give")]

    def fail(row, text):
        out.append(("FAIL", "%s: %s" % (row, text)))
    for t in single:
        if t["kind"] == "blow" or t["own"] is None or t["own"] >= t["need"]:
            continue
        lack = t["need"] - t["own"]
        missing += lack
        said.add(t["row"])
        fix = "let it end at %d; everything after it moves %d later" % (t["start"] + t["need"], lack) if t["start"] >= 0 else \
            "let it start at %d; everything before it moves %d earlier" % (t["end"] - t["need"], lack)
        fail(t["row"], '"%s" lasts %s, too short to see: %s needs %s (%d frames). Fix: %s.' % (t["name"], seconds(t["own"]), R["words"][t["kind"]], seconds(t["need"]), t["need"], fix))
    for t in found:
        if t["have"] < t["need"] and t["next"] and t["row"] not in said and t["next"]["start"] < t["start"] + t["need"]:
            n, lack = t["next"], t["need"] - t["have"]
            missing += lack
            fix = "start %s at %d; everything after it moves %d later" % (n["row"], n["start"] + lack, lack) if t["start"] >= 0 else \
                "start this at %d; everything before it moves %d earlier" % (t["start"] - lack, lack)
            if t["kind"] == "elsewhere":      # the row's own first frame is not the frame the time counts from
                a = t["start"] - span([t["row"].split()[1]])[0]
                fix = "the time counts from the end of the vanish. " + (fix if t["start"] >= 0 else "Write this row as %d>%d; everything before it moves %d earlier" % (t["start"] - lack - a, t["start"] - lack, lack))
            fail(t["row"], '"%s" has %s before the next new thing, "%s" (%s), and needs %s (%d frames). Fix: %s.' % (t["name"], seconds(t["have"]), n["name"], n["row"], seconds(t["need"]), t["need"], fix))
    for t in single:
        if t.get("still"):
            row, n = t["still"]
            a, b = span(row)
            missing += R["still_before_blow"] - n
            fail("A %s wait" % row[0], "the pose before the blow stands %s and needs %s (%d frames). Fix: let it start at %d." % (seconds(n), seconds(R["still_before_blow"]), R["still_before_blow"], a - (R["still_before_blow"] - n)))
    for x in answers:
        if x["end"] - x["start"] < x["need"]:
            fail(x["row"], "lasts %s; an enemy's reaction needs %s (%d frames). Fix: let it start at %d." % (seconds(x["end"] - x["start"]), seconds(x["need"]), x["need"], x["end"] - x["need"]))
        for t in found:
            if t["kind"] not in ("blow", "hit", "stamp") and not t.get("chain") and 0 <= x["start"] - t["start"] < R["answer_after"]:
                fail(x["row"], 'starts together with "%s" (%s): two new things in two places. Fix: start it at %d or later.' % (t["name"], t["row"], t["start"] + R["answer_after"]))
                break
    for a, b, m in fast_rows(rows):
        if kind in QUICK["end"] and m[2] == "return" and a >= max(hits) + R["camera_rests"]:
            continue      # a basic or light goes home while the last hit rings out: owner, 2026-12-24
        for t in found + answers:
            end = t["start"] + min(t["need"], t.get("have", t["need"]))      # a thing that is cut short was named above already
            if t["kind"] == "blow" or not (a < end and b > t["start"]):
                continue
            rests = R["camera_rests"] if t["end"] in hits else 0
            if t["kind"] == "flight" and (m[2] == "follow" or b <= t["end"] - rests):      # the eye stays on the thing that flies
                continue
            fail("M %s %s" % (m[0], m[2]), 'a fast camera move while "%s" (%s) must be read, frames %d to %d. Fix: move it out of those frames, or make it slow (%d frames or more, no "quick").' % (t["name"], t["row"], t["start"], end, R["slow_camera"]))
            break
    first, last = span(rows["A"][0])[0], span(rows["A"][-1])[1]
    after, least = last - max(hits) + freezes.get(max(hits), 0), R["after_hit"][kind]
    if after < least:
        missing += least - after
        fail("A %s %s" % (rows["A"][-1][0], rows["A"][-1][1]), "the move is over %s after the last hit; a %s needs %s. Fix: let it end at %d." % (seconds(after), kind, seconds(least), last + least - after))
    if missing and longest and last - first + sum(freezes.values()) + missing > longest:
        out.append(("WARN", "the missing time does not fit: a %s takes at most %s. There are too many ideas. Join or drop one (describe-move, \"The idea is too big\") and tell the owner which." % (kind, seconds(longest))))
    return out
