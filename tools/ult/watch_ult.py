"""The film test of an ultimate: plays it in the invisible battle at 60 pictures a second and answers yes or no.
Used by ult.py. The measuring is game/battle/ult_watch_probe.gd; the limits are in shots.json under "watch"."""
import base64
import json
import math
import os
import re
import subprocess
import textwrap

import move
import ult
import watch_move as seen
from watch_move import dot, on_screen, sub

W = ult.TABLE["watch"]
WHOLE = {"hands": ("LeftHand", "RightHand"), "body": ("Head", "LeftHand", "RightHand", "LeftFoot", "RightFoot"), "head": ("Head",)}


def capture(cid, data, strip, frames, labels, first, cols, heads, only=(), pages=()):
    listed = data[:-len(".json")] + "_pages.json"
    if pages:
        with open(listed, "w") as f:
            json.dump(pages, f)
    for path in (data, strip, *(x["out"] for x in pages)):
        if os.path.exists(path):
            os.remove(path)
    args = ["--watch=" + data, "--scene=res://game/battle/battle.tscn", "--rehearse=" + cid, "--watch-move=ultimate", "--watch-strip=" + strip,
            "--watch-frames=" + ",".join(map(str, frames)), "--watch-first=%d" % first, "--watch-labels=" + "|".join(labels), "--watch-cols=%d" % cols,
            "--watch-heads=" + ",".join(map(str, heads))] + (["--watch-only=" + ",".join("%d:%d" % x for x in only)] if only else []) + (["--watch-pages=" + listed] if pages else [])
    script = 'source tools/lib_capture.sh; capture_run "$(tools/capture_mirror.sh)" "--fixed-fps 60" -- "$@"'
    try:
        p = subprocess.run(["bash", "-c", script, "_"] + args, cwd=ult.ROOT, capture_output=True, text=True, errors="replace", timeout=W["timeout_s"],
                           env=dict(os.environ, CAPTURE_RES=os.environ.get("CAPTURE_RES", "640x360"), ALLOW_SOFTWARE_FILM="1"))  # tools/heavy.sh has no graphics-card route for `ult.sh watch`
    except subprocess.TimeoutExpired:
        raise ult.Stop("the film took more than %d minutes. Fix: run it again when no other Godot runs (the drawing is done by the processor)" % (W["timeout_s"] // 60))
    said = [x for x in (p.stdout + p.stderr).splitlines() if re.search("watch:|ERROR", x)]
    if not os.path.exists(data):
        raise ult.Stop("the battle did not run: %s" % " | ".join(said)[:900])
    found = move.read_json(data)
    found["errors"] = [x for x in said if "SCRIPT ERROR" in x or "SHADER ERROR" in x]
    return found


def pixels(row):
    raw = base64.b64decode(row["small"])
    return [(raw[i] / 255, raw[i + 1] / 255, raw[i + 2] / 255) for i in range(0, len(raw), 3)]


def light(rgb):
    """Relative luminance, 0 black to 1 white."""
    r, g, b = ((c / 12.92 if c <= 0.04045 else ((c + 0.055) / 1.055) ** 2.4) for c in rgb)
    return 0.2126 * r + 0.7152 * g + 0.0722 * b


def flashes(pictures):
    """The usual rule for safe flashing: a flash is a pair of opposite changes of 10% or more of full light, the darker
    side under 80%, on a quarter of the screen at once. -> frames on which such a change was complete"""
    n = len(pictures[0])
    edge, way = [p for p in pictures[0]], [0] * n
    out, wave = [], 0
    for f in range(1, len(pictures)):
        up = down = 0
        for i, now in enumerate(pictures[f]):
            step = now - edge[i]
            if (way[i] >= 0 and now > edge[i]) or (way[i] <= 0 and now < edge[i]):
                if way[i] and abs(step) > 0:
                    edge[i] = now       # still going the same way
                    continue
            if abs(step) >= W["flash_step"] and min(now, edge[i]) < W["flash_dark"]:
                way[i] = 1 if step > 0 else -1
                edge[i] = now
                up += step > 0
                down += step < 0
        for count, sign in ((up, 1), (down, -1)):
            if count >= n * W["flash_area"] and wave != sign:
                out.append(f)
                wave = sign
    return out


def most_in(frames, window):
    return max([sum(a <= f < a + window for f in frames) for a in frames] + [0])


def where_ok(words, spot):
    """Is a point of the screen (-1..1 both ways) where the card's words say?"""
    if spot is None:
        return False
    x, y = spot[0], spot[1]
    return not ("left" in words and x > -W["side"] or "right" in words and x < W["side"] or "top" in words and y < W["high"] or "bottom" in words and y > -W["high"]
                or "middle" in words and (abs(x) > W["middle"] or not words & {"top", "bottom"} and abs(y) > 2 * W["middle"]))


def inside(spot):
    return spot is not None and abs(spot[0]) <= W["edge"] and abs(spot[1]) <= W["edge"]


def share(rows, test):
    found = [test(r) for r in rows]
    found = [x for x in found if x is not None]
    return sum(found) / len(found) if found else None


def middle(body):
    b = body["bones"]
    return b.get("Chest") or b.get("Hips") or body["feet"]


def near_line(eye, at, thing, size):
    """Does a ball of this size stand between two points?"""
    way = sub(at, eye)
    along = dot(sub(thing, eye), way) / max(dot(way, way), 1e-6)
    if not 0.02 < along < 0.95:
        return False
    foot = [e + w * along for e, w in zip(eye, way)]
    return dot(sub(thing, foot), sub(thing, foot)) ** 0.5 < size / 2


def body_share(row, see):
    """How much of the picture's height her body fills, feet to head."""
    ys = [spot[1] for spot in (see(row, p) for p in row["hero"].get("all") or row["hero"]["bones"].values()) if spot]
    return (max(ys) - min(ys)) / 2 if ys else 0.0


def size_seen(row, at, metres):
    """How much of the picture's height a thing of this many metres fills at that place."""
    camera = row["camera"]
    return metres / max(2 * dot(sub(at, camera["at"]), [-x for x in camera["back"]]) * math.tan(math.radians(camera["fov"] / 2)), 1e-6)


def faces_us(rows, data):
    """-> (share of the pictures in which the face is turned to the camera, degrees in the middle one), or None: not measured. The yaw of the
    card only says where the camera stands; a clip can turn the head away from it."""
    turned = [seen.face_at(r, data)[1] for r in rows if r["hero"].get("face") and not r["hero"]["hidden"]]
    return (sum(t <= seen.L["face_deg"] for t in turned) / len(turned), sorted(turned)[len(turned) // 2]) if turned else None


def burnt(rows):
    """The pictures of her face -> (share of nearly white points, blue as a share of red), or None without a face"""
    dots = [p for r in rows if r.get("skin") for p in pixels({"small": r["skin"]})]
    if not dots:
        return None
    return sum(min(p) >= W["burnt"] for p in dots) / len(dots), sum(p[2] for p in dots) / max(sum(p[0] for p in dots), 1e-6)


def shown(card):
    """What the card's own rows say one must see -> [(words, a, b, where(row) -> [(point, metres)], least share of the height)]"""
    out = []
    for r in card.rows["P"]:
        a, b = ult.ends(r[0])
        if r[2] in ("grow", "hover", "fly", "lock") and r[3] != "behind_hero" and b - a >= 6:
            out.append(("the %s (%s)" % (r[1], r[2]), a, b, lambda row: [(t["at"], t["size"]) for t in row["things"] if t["place"] != "behind_hero"], W["thing_tall"]))
    for r in card.rows["A"]:
        a, b = ult.ends(r[0])
        hands = {"R_hand": ["RightHand"], "L_hand": ["LeftHand"], "both_hands": ["LeftHand", "RightHand"]}.get(r[2])
        if hands and r[1] in ("cast", "gather", "toss"):
            out.append(("her hand%s (%s)" % ("s" if len(hands) > 1 else "", r[1]), (a + b) // 2, b, lambda row, hands=hands: [(row["hero"]["bones"][h], W["hand_m"]) for h in hands if h in row["hero"]["bones"]], W["hand_tall"]))
    return out


def answers(card, data):
    """-> [(question, ok, why, fix)]"""
    rows, out, aspect = data["rows"], [], data["aspect"]
    shots = [ult.read_shot(r) for r in card.rows["S"]]
    first, last = shots[0]["a"], shots[-1]["b"]
    say = lambda *x: out.append(x)
    see = lambda row, at: on_screen(row["camera"], at, aspect)
    hit = next((n for n, r in enumerate(rows) if r["hit"]), None)
    early = ult.early_hit(card)
    if hit is not None and early is not None:       # the probe saw the first blow; everything below asks about the main one
        hit -= early
    blow = None if hit is None else hit + first
    pressed = next((ult.wm.span(e)[0] for e in card.rows["E"] if e[1] == "crushed"), None)      # from here they are gone, then thrown

    for i, s in enumerate(shots, 1):
        part = rows[max(s["a"] - first, 0) + W["skip"]:max(s["b"] - first - W["skip"], 0)]
        name = "shot %d (%d>%d %s)" % (i, s["a"], s["b"], s.get("shot", "game idle"))
        if not part or s["game"]:
            continue
        info = ult.SHOTS[s["shot"]]
        who = [("hero", lambda r: [r["hero"]]), ("enemies", lambda r: r["enemies"])]
        for word, get in who:
            words = s[word] - {"silhouette"}
            if "not_seen" in words:
                there = share(part, lambda r: any(not b["hidden"] and inside(see(r, middle(b))) for b in get(r)))
                say("%s: %s not seen" % (name, word), there <= 1 - W["seen_share"], "in the picture %.0f%% of the time" % (there * 100), "the S row hides them; is it wired? Run wire")
                continue

            # only the head and shoulders of a dark shape in front stand in the picture
            point = (lambda b: b["bones"].get("Head") or middle(b)) if "silhouette" in s[word] else middle

            def placed(r):
                bodies = [see(r, point(b)) for b in get(r) if not b["hidden"]]
                bodies = [b for b in bodies if b]
                if not bodies:
                    return False
                spot = [sum(b[k] for b in bodies) / len(bodies) for k in (0, 1)]
                if info["whole"] == "eyes" and word == "hero":
                    spot = (see(r, seen.head_of(r["hero"], data["hero_height"])) or bodies[0])[:2]
                    return inside(spot) and where_ok(words, (spot[0], 0.0))    # a face fills the picture from top to bottom
                if word == "hero" and s["move"] == "push" and not inside(spot):      # pushed in to her face: the head is what's left of her
                    spot = see(r, seen.head_of(r["hero"], data["hero_height"])) or spot
                return inside(spot) and where_ok(words, spot)
            part_there = part[len(part) * 3 // 4:] if s["move"] != "still" else part    # a moving camera is judged where it arrives
            if word == "enemies" and pressed is not None and s["a"] + W["skip"] < pressed < s["b"]:
                part_there = part[:pressed - s["a"] - W["skip"]]     # `the throw can be seen` judges the rest
            there = share(part_there, placed)
            at = [see(part_there[-1], point(b)) for b in get(part_there[-1])]
            say("%s: %s at %s" % (name, word, " ".join(sorted(words))), there >= W["seen_share"], "%.0f%% of the time, at the end %s" % (there * 100, " ".join("%.1f,%.1f" % a[:2] if a else "behind" for a in at)),
                "say in the S row where they are, or change size=, yaw or the move")
        part_there = part[len(part) * 3 // 4:] if s["move"] != "still" else part
        if "not_seen" in s["hero"]:
            continue
        if info.get("tall"):
            tall = sorted(body_share(r, see) for r in part_there)[len(part_there) // 2]
            say("%s: she is big enough" % name, tall >= info["tall"], "%.0f%% of the picture's height, at least %.0f%%" % (tall * 100, info["tall"] * 100),
                "size= bigger in the S row: %.2f" % (s["more"].get("size", info["size"]) * info["tall"] / max(tall, 0.01) * 1.05))
        face = burnt(part)
        if face:
            say("%s: her face is not burnt out" % name, face[0] <= W["burnt_share"], "%.0f%% nearly white, at most %.0f%%" % (face[0] * 100, W["burnt_share"] * 100), "front_light_energy lower in the takeover file, see references/surroundings.md")
            say("%s: her skin keeps its colour" % name, face[1] >= W["own_colour"], "blue is %.0f%% of red, at least %.0f%%" % (face[1] * 100, W["own_colour"] * 100), "rim_energy lower and key_color nearly white in content/lighting/%s_ultimate.tres" % card.cid)
        need = WHOLE.get(info["whole"])
        if need:
            cut = {b: 1 - share(part, lambda r, b=b: inside(see(r, r["hero"]["bones"][b])) if b in r["hero"]["bones"] else None) for b in need}
            worst = max(cut, key=cut.get)
            say("%s: %s not cut" % (name, " and ".join(need)), cut[worst] <= 1 - W["seen_share"], "%s out of the picture %.0f%% of the time" % (worst, cut[worst] * 100), "a smaller size= or a wider shot")
        if info["whole"] in ("eyes", "head") and s["yaw"] > 60:
            faces = faces_us(part, data)
            if faces:
                say("%s: her face is turned to us" % name, faces[0] >= W["seen_share"], "%.0f%% of the time, %.0f degrees away in the middle of the shot" % (faces[0] * 100, faces[1]), "another yaw, or another clip in the B row that runs then")
            eyes = [r["head"]["eyes"] for r in part if "eyes" in r.get("head", {})]
            if eyes:
                say("%s: her eyes free" % name, sum(eyes) / len(eyes) >= W["eyes_share"], "%.0f%% of the nearer eye seen" % (100 * sum(eyes) / len(eyes)), "another yaw, or a hand gesture lower than the face")
        free = share(part, lambda r: not any(near_line(r["camera"]["at"], seen.head_of(r["hero"], data["hero_height"]), t["at"], t["size"]) for t in r["things"] if t["place"] != "behind_hero"))
        say("%s: nothing between the camera and her face" % name, free >= W["seen_share"], "free %.0f%% of the time" % (free * 100), "a smaller P row, or another place for it")
        jumps = []
        for n in range(max(s["a"] - first, 0) + 2, min(s["b"] - first - W["skip"], len(rows) - 1)):    # the game may start the next shot 2 frames early
            if blow is not None and 0 <= n - hit < W["shake_frames"]:
                continue
            old, a, b = rows[n - 2]["camera"], rows[n - 1]["camera"], rows[n]["camera"]
            far = max(dot(sub(b["at"], middle(rows[n]["hero"])), sub(b["at"], middle(rows[n]["hero"]))) ** 0.5, 0.5)
            step = [y - x for x, y in zip(a["at"], b["at"])]
            was = [y - x for x, y in zip(old["at"], a["at"])]
            change = dot(sub(step, was), sub(step, was)) ** 0.5 / far
            turn = seen.degrees_between(a["back"], b["back"]) - seen.degrees_between(old["back"], a["back"])
            if change > W["step_share"] or turn > W["turn_deg"]:
                jumps.append(n + first)
        say("%s: no jump inside" % name, not jumps, "at %s" % ", ".join(map(str, jumps[:4])) if jumps else "steady", "the S rows there: use `runs on` with travel, or a real cut")

    for words, a, b, spots, least in shown(card):
        part = [r for r in rows[max(a - first, 0):max(b - first, 0)] if not r["hero"]["hidden"]]
        if not part:
            continue
        good = share(part, lambda r: any(inside(see(r, at)) and size_seen(r, at, m) >= least for at, m in spots(r)))
        big = max([size_seen(r, at, m) for r in part for at, m in spots(r) if see(r, at)] + [0])
        say("%d>%d: %s can be seen" % (a, b, words), good >= W["seen_share"], "in the picture %.0f%% of the time, at most %.0f%% of its height" % (good * 100, big * 100),
            "in the S row of that time: size= bigger when it is too small; when it is outside, size= smaller or another place for it in the P row")
    say("the hit is on frame 0", hit is not None and abs(blow) <= W["hit_off"], "at %s" % blow, "a T row or the length of the first A rows")
    on = [n for n, r in enumerate(rows) if not r["hud"]]
    say("bars hidden from the start to the end", bool(on) and on[0] <= W["skip"] and len(on) >= (last - first) * 0.8, "hidden %s" % ("%d>%d" % (on[0] + first, on[-1] + first) if on else "never"), "a W row `stage dark`")
    over = len(rows) - 1 + first
    say("bars back and the battle goes on", data["ended"] and rows[-1]["hud"], "after %d" % (on[-1] + first if on else over), "")
    if on:
        say("it lasts as long as the card says", abs(on[-1] + first - last) <= W["length_off"], "to %d, card %d" % (on[-1] + first, last), "the clip is longer than the A rows: shorten it")
    small = [pixels(r) for r in rows]
    lit = [[light(p) for p in s] for s in small]
    if hit is not None:
        out.extend(after_the_hit(card, rows, lit, hit, data["hero_height"], aspect))
    out.extend(clear_pictures(card, shots, lit, first))
    marks = flashes(lit)
    pairs = most_in(marks, W["flash_window"]) // 2
    say("safe for eyes: flashes", pairs <= W["flashes"], "%d in the worst second, bright changes at %s" % (pairs, ", ".join(str(m + first) for m in marks) or "none"), "fewer or smaller bright effects within one second")
    red = [n for n, s in enumerate(small) if sum(p[0] > 0.3 and p[0] / max(sum(p), 1e-6) >= W["red"] for p in s) >= W["red_area"] * len(s)]
    say("safe for eyes: strong red", not red, "a quarter of the screen %s" % (", ".join(str(n + first) for n in red[:4]) if red else "never"), "a red thing fills the screen: a wider shot for it (FAR_SIDE), or a smaller P row")
    b, a = data["before"], data["after"]
    wrong = []
    if set(b["meshes"]) - set(a["meshes"]):
        wrong.append("gone: %s" % ", ".join(sorted(set(b["meshes"]) - set(a["meshes"]))[:3]))
    wrong += ["%s %s, was %s" % (k, a[k], b[k]) for k in ("ambient", "exposure") if abs(a[k] - b[k]) > W["same_light"]]
    wrong += ["%s %s, was %s" % (k, a[k], b[k]) for k in ("hud", "speed", "sets") if a[k] != b[k]]
    wrong += ["light %s" % k for k in b["lights"] if abs(a["lights"].get(k, 0) - b["lights"][k]) > W["same_light"]]
    for k, body in b["bodies"].items():
        now = a["bodies"].get(k, body)
        if now["hidden"] != body["hidden"] or now["alive"] and dot(sub(now["at"], body["at"]), sub(now["at"], body["at"])) ** 0.5 > W["same_m"]:
            wrong.append("%s not back in place" % k)
    say("the arena is the same as before", not wrong, "; ".join(wrong) or "things, light, bodies, speed", "end every set, light and dim in the card")
    say("no errors in the game", not data["errors"], (data["errors"] or ["none"])[0][:160], "")
    return out


def after_the_hit(card, rows, lit, hit, tall, aspect):
    """Does the blow do something at once: to the enemies, and to the picture?"""
    blow = next(c for c in card.rows["C"] if c[0] == "0")
    frozen = int(blow[6]) if blow[6].isdigit() else 0
    n = min(hit + frozen + W["touched_by"], len(rows) - 1)
    before, now = rows[max(hit - 1, 0)]["enemies"], rows[n]["enemies"]
    head = lambda b: b["bones"].get("Head") or middle(b)
    moved = [99.0 if b["hidden"] else dot(sub(head(b), head(a)), sub(head(b), head(a))) ** 0.5 for a, b in zip(before, now)]
    out = [("the blow reaches the enemies", not moved or min(moved) >= W["touched_m"], "buried" if moved and min(moved) == 99.0 else "a head moved %.2f m by %d, at least %.2f" % (min(moved or [0]), n - hit, W["touched_m"]),
            "they stand unharmed: E row `crushed` under a big thing until the burst, or `fly` from the end of the freeze")]
    throw = next((ult.wm.span(e) for e in card.rows["E"] if e[1] in ("fly", "launch", "tumble") and ult.wm.span(e)[0] >= 0), None)
    if throw and any(e[1] == "crushed" for e in card.rows["E"]):    # `crushed` then only `lie`: there is no throw to ask about
        a, b = throw
        air = [(r, middle(e)) for r in rows[hit + a:hit + b] for e in r["enemies"][:1] if not e["hidden"]]
        seen_at = [size_seen(r, at, tall) for r, at in air if inside(on_screen(r["camera"], at, aspect))]
        out.append(("the throw can be seen", len(seen_at) >= W["throw_frames"] and max(seen_at) >= W["throw_tall"],
                    "in the picture for %d frames, at most %.0f%% of its height, at least %d and %.0f%%" % (len(seen_at), max(seen_at or [0]) * 100, W["throw_frames"], W["throw_tall"] * 100),
                    "a speck beside a blast: G rows that bring them at the camera, 5 to 7 m high and past the lens, in front of something bright"))
    a, b = min(hit + frozen + W["skip"], len(lit) - 1), min(hit + frozen + W["answers_by"], len(lit) - 1)
    changed = sum(abs(x - y) > W["answers_light"] for x, y in zip(lit[a], lit[b])) / len(lit[a])
    out.append(("the picture answers the blow", changed >= W["answers_share"], "%.0f%% of it changes by frame %d, at least %.0f%%" % (changed * 100, b - hit, W["answers_share"] * 100),
                "nothing gives way: the floor sinks, cracks run, dust shoots out, a `jolt` row, all from frame 0"))
    return out


def clear_pictures(card, shots, lit, first):
    """A wide picture shows a place: a quarter of it must be light enough to read. A charge, and a `stage dark, cold blue`
    (the light goes out), may be darker, not black."""
    dark = [(a, b) for w in card.rows["W"] for state, a, b in (ult.set_states(w) or (None, []))[1] if state in ("charge", "held", "fall") and b is not None]
    dark += [ult.ends(w[0]) for w in card.rows["W"] if ult.is_dark(w) and "cold blue" in w[1]]
    out = []
    for i, s in enumerate(shots, 1):
        if s["game"] or ult.SHOTS[s["shot"]]["step"] < 5 or card.excused("dark picture"):
            continue
        end = min(s["b"], 0) if s["a"] < 0 else s["b"]     # what the blow itself lights up doesn't count
        n = s["a"] + (end - s["a"]) * 3 // 4
        if not 0 <= n - first < len(lit):
            continue
        clear = sorted(lit[n - first])[len(lit[n - first]) * 3 // 4]
        least = W["clear_charge"] if any(a <= n < b for a, b in dark) else W["clear"]
        out.append(("shot %d (%d>%d %s): clear enough to read" % (i, s["a"], s["b"], s["shot"]), clear >= least, "light %.3f, at least %.3f" % (clear, least), "more light in the set's own state or in content/lighting/%s_ultimate.tres; dark before bright only works after a clear picture" % card.cid))
    return out


def stills(shots, first):
    """Pictures of the film to keep: near the start, in the middle and near the end of every shot."""
    out = []
    for i, s in enumerate(shots, 1):
        for n in range(W["stills"]):
            at = s["a"] + 2 + round((s["b"] - s["a"] - 4) * n / (W["stills"] - 1))
            out.append((at - first, "shot %d %s %s" % (i, s.get("shot", "game idle"), "" if s["game"] else s["move"])))
    return out


def heads(shots, first):
    """The pictures on which the slow eye test runs: a few of every shot that shows the face."""
    out = []
    for s in shots:
        if not s["game"] and ult.SHOTS[s["shot"]]["whole"] in ("eyes", "head") and s["yaw"] > 60:
            out += [s["a"] - first + W["skip"] + round((s["b"] - s["a"] - 2 * W["skip"]) * (n + 0.5) / W["heads"]) for n in range(W["heads"])]
    return out


FLASHES, RED = "safe for eyes: flashes", "safe for eyes: strong red"


def look_for(card, shots, i):
    """What shot i should show, from the card alone: its S row's last field, the light and the sets of its frames.
    The light is `dark` only where a W row `stage dark` covers the shot."""
    s = shots[i - 1]
    a, b = s["a"], s["b"]
    dark = [(x, y) for x, y in (ult.ends(w[0]) for w in card.rows["W"] if ult.is_dark(w)) if x < b and y > a]
    light = "normal"
    if dark:
        x, y = min(d[0] for d in dark), max(d[1] for d in dark)
        light = "dark" if x <= a and y >= b else "dark from %d to %d, else normal" % (max(x, a), min(y, b))
    sets = []
    for w in card.rows["W"]:
        name, states = ult.set_states(w) or (None, [])
        there = [state for state, x, y in states if x < b and (y is None or y > a)]
        if there:
            sets.append("%s (%s)" % (name, ", ".join(there)))
    return "%s; light: %s; set: %s" % (s["says"], light, "; ".join(sets) or "none")


def report(card, found, numbers=()):
    """The answers as printed lines: each shot's, the rest after them."""
    out, rest = [], list(found)
    line = lambda x: "ANSWER  %s  %s (%s)" % ("yes" if x[1] else "NO ", x[0], x[2])
    for i in numbers or range(1, len(card.rows["S"]) + 1):
        mine = [x for x in rest if x[0].startswith("shot %d (" % i)]
        rest = [x for x in rest if x not in mine]
        out += [line(x) for x in mine]
    return out + [line(x) for x in rest]


def pages(card, shots, labels, stem):
    """One small picture file per shot and one for the blow, so no reader has to find the row on the big sheet.
    labels: those of the film's pictures, in their order. -> what the probe draws and what is printed about it"""
    out = []

    def page(name, path, mine, about, says):
        if mine:
            out.append({"name": name, "out": "%s_%s.png" % (stem, path), "stills": mine, "about": says,
                        "head": ["%s, %s" % (name.upper(), about)] + textwrap.wrap("LOOK FOR: " + says, W["head_letters"])})
    for i, s in enumerate(shots, 1):
        page("shot %d" % i, "shot%d" % i, [n for n, x in enumerate(labels) if x.startswith("shot %d " % i)],
             "frames %d to %d (left to right: start, middle, end)" % (s["a"], s["b"]), look_for(card, shots, i))
    blow = next((c for c in card.rows["C"] if c[0] == "0"), None)
    page("blow", "blow", [n for n, x in enumerate(labels) if x == "the blow"], "the hit itself (frames %s)" % ", ".join(map(str, W["blow"])),
         blow[7].replace("IMPACT_DRAWING", "a black-and-white drawing of the blow") if blow else "the hit")
    return out


def with_blow(picked, shots, first, numbers=()):
    """The pictures plus one row of the blow itself, unless only shots without frame 0 are filmed."""
    if numbers and not any(shots[n - 1]["a"] <= 0 < shots[n - 1]["b"] for n in numbers):
        return picked
    return picked + [(at - first, "the blow") for at in W["blow"]]


def chosen(card, data, numbers):
    """The answers for some shots only: the film drew nothing outside them."""
    shots = [ult.read_shot(r) for r in card.rows["S"]]
    marks = ["%d>%d " % (shots[n - 1]["a"], shots[n - 1]["b"]) for n in numbers]
    general = ("safe for eyes", "no errors")
    found = [x for x in answers(card, data) if x[0].startswith(general) or any(x[0].startswith("shot %d (" % n) and m in x[0] for n, m in zip(numbers, marks))]
    # frames that were not drawn can't say yes about the eyes; red that was seen is still told
    return [x for x in found if x[0] != FLASHES and not (x[0] == RED and x[1])]


def watch(card, only=None, some=None):
    timeline = "content/presentation/timelines/%s_ultimate.tres" % card.cid
    if not ult.wm.exists(timeline) or timeline not in ult.wm.read(ult.skin_path(card.cid)):
        raise ult.Stop("the game does not play this card yet. Fix: tools/ult/ult.sh %s wire" % card.cid)
    move.check_memory()
    shots = [ult.read_shot(r) for r in card.rows["S"]]
    first = shots[0]["a"]
    work = os.path.join(ult.ROOT, "pipeline", card.cid, "work", "watch")
    os.makedirs(work, exist_ok=True)
    frames = sorted(int(f) - first for f in only.split(",")) if only else []
    numbers = sorted({int(n) for n in some.split(",")}) if some else []
    if any(not 1 <= n <= len(shots) for n in numbers):
        raise ult.Stop("--shots: the card has shots 1 to %d" % len(shots))
    picked = [(f, "") for f in frames] if only else stills(shots, first)
    drawn = []
    for n, s in enumerate(shots, 1):    # an effect that began earlier is only whole when its shot is drawn too
        a, b = s["a"] - first, s["b"] - first
        if n in numbers or any(a <= f < b for f in frames):
            drawn.append((max(a - W["run_up"], 0), b))
    if numbers:
        picked = [p for n in numbers for p in picked[(n - 1) * W["stills"]:n * W["stills"]]]
    if not only:    # the film takes its pictures in the order of time
        picked = sorted(with_blow(picked, shots, first, numbers))
    name = card.name + ("_frames" if only else "_shots" if some else "")
    strip = os.path.join(work, name + ".png")
    small = [] if only else pages(card, shots, [p[1] for p in picked], os.path.join(work, card.name))
    data = capture(card.cid, os.path.join(work, name + ".json"), strip, [p[0] for p in picked], [p[1] for p in picked], first, W["stills"] if not only else 3 if len(frames) > 4 else 2,
                   [] if only else heads(shots, first), drawn, small)
    if only:
        print("PICTURE %s" % strip)
        return 0
    found = chosen(card, data, numbers) if some else answers(card, data)
    print("\n".join(report(card, found, numbers)))
    if some:
        for question in (FLASHES, RED):
            if question not in [x[0] for x in found]:
                print("ANSWER  --   %s (not asked: only a whole film can tell)" % question)
    for question, ok, why, fix in found:
        if not ok:
            print("  FIX  %s: %s" % (question, fix or "read the numbers above"))
    if data["rows"]:
        most = max(range(len(data["rows"])), key=lambda n: data["rows"][n].get("draws", 0))
        print("COST  most work for the graphics card on frame %d: %d draw calls (things drawn one after another)" % (most + first, data["rows"][most].get("draws", 0)))
    for x in small:
        print("PICTURE %s: %s LOOK FOR: %s" % (x["name"], x["out"], x["about"]))
    print("SHEET  %s  (every picture on one page, for people)" % strip)
    bad = sum(not x[1] for x in found)
    passed = "PASS for shots %s only, film everything once at the end" % ",".join(map(str, numbers)) if some else "PASS  every answer is yes"
    print(passed if not bad else "FAIL  %d answers are no" % bad)
    if not some:    # the word of the report is decided here, not by whoever looks at the pictures
        print("RESULT  %s" % ("built, watch NOT PASSED" if bad else "built"))
    return 1 if bad else 0
