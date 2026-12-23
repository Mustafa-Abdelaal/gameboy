#!/usr/bin/env python3
"""The ten one-hit templates of G05, as data, plus the rule checker.

    python3 templates.py            check every template
    python3 templates.py --tables   also print the markdown tables used in the report

A shot is: seconds, size, lens, yaw, elevation, look point, move, speed, background, fx, sound, screen, what.
yaw = angle round the look point from the attacker->target line: 0 = behind the attacker looking at the
target, 90 = side view, 180 = in front of the attacker looking back. All yaws 0..180 = one side of the line.
elevation = degrees the camera looks down (+) or up (-). Distance is never hand written: it comes from
size + lens. The gap between attacker and target on the takeover stage is 6 m.
A shot with size "INS" is a full-screen insert (impact drawing, flash, black): no camera.
"""
import math, sys

SIZE_H = {"ECU": 0.3, "CU": 0.6, "MCU": 1.0, "MS": 1.4, "FS": 2.3, "WS": 5.0, "EWS": 14.0}  # metres of world visible top to bottom
SIZE_N = {"ECU": 0, "CU": 1, "MCU": 2, "MS": 3, "FS": 4, "WS": 5, "EWS": 6}
LENS = {"L14": 14, "L20": 20, "N35": 35, "N40": 40, "W51": 51, "W65": 65}  # vertical field of view, degrees
LOOK = {"eyes": 1.6, "chest": 1.2, "hands": 1.1, "feet": 0.2, "mid": 1.0, "t_chest": 1.2, "t_eyes": 1.6,
        "high": 4.0, "giant": 4.0}
MOVES = {"still", "push", "pull", "follow", "pan", "orbit", "rise"}
OPPOSITE = {("push", "pull"), ("pull", "push")}
MOVE_AMOUNT = {"push": "0.2 m closer", "pull": "0.5 m back", "follow": "keeps the runner at one screen spot",
               "pan": "one direction, ease out", "orbit": "25 degrees, one direction", "rise": "1 m up, ease out"}


def dist(size, lens):
    return SIZE_H[size] / (2 * math.tan(math.radians(LENS[lens]) / 2))


def shot(sec, size, lens, yaw, elev, look, move, speed, bg, fx, sfx, pos, what, hit=0):
    return dict(sec=sec, size=size, lens=lens, yaw=yaw, elev=elev, look=look, move=move, speed=speed,
                bg=bg, fx=fx, sfx=sfx, pos=pos, what=what, hit=hit)


def ins(sec, fx, sfx, what, hit=0):
    return dict(sec=sec, size="INS", lens=None, yaw=None, elev=None, look=None, move="still", speed=1,
                bg="WHITE", fx=fx, sfx=sfx, pos="full", what=what, hit=hit)


T = {}
T["T1 QUICK_DRAW"] = [
    shot(1.2, "MS", "N35", 150, -5, "chest", "still", 1, "DIM", "GATHER", "HUM", "C", "low stance, hand on hilt, held"),
    shot(0.5, "CU", "L14", 90, 0, "hands", "still", 1, "DIM", "GLINT", "SILENCE", "C", "thumb pushes the guard"),
    shot(0.4, "ECU", "L14", 170, 0, "eyes", "push", 1, "BLACK", "-", "BREATH", "C", "eyes snap open"),
    shot(0.35, "WS", "W51", 90, 5, "mid", "still", 1, "ARENA", "AFTERIMAGE SLASH_LINE", "WHOOSH", "L to R", "streak crosses the whole frame"),
    ins(0.2, "IMPACT_DRAW", "SNAP", "black shapes on white, one line through the target", hit=1),
    shot(1.4, "MS", "N35", 60, 0, "chest", "still", 0.25, "ARENA", "-", "SILENCE", "R third", "attacker past the target, back turned, sheathes"),
    shot(1.6, "FS", "N40", 90, 5, "t_chest", "still", 1, "ARENA", "CUT_LINE RING DUST SHAKE_H NUMBER", "BOOM", "C", "cut opens late, target drops"),
]
T["T2 LAUNCH_AIR_HIT"] = [
    shot(0.8, "CU", "N35", 90, -5, "chest", "still", 1, "ARENA", "DUST", "STEP", "L third", "crouch under the target"),
    shot(0.6, "FS", "W51", 75, -15, "mid", "rise", 1, "ARENA", "TRAIL SHAKE_L", "WHOOSH", "C", "lifting blow, no damage number"),
    shot(0.9, "EWS", "W51", 90, -10, "high", "still", 0.25, "SKY", "-", "RISE", "upper half", "target floats, small against sky"),
    shot(0.6, "MS", "N35", 30, 20, "high", "still", 1, "SKY", "SPEEDLINES", "WHOOSH", "C", "attacker is already above, winds up"),
    shot(1.0, "MS", "N35", 90, 0, "high", "still", 0, "SKY", "RING IMPACT_DRAW NUMBER", "HIT_H", "C", "blow lands, both frozen 0.3 s", hit=1),
    shot(1.2, "WS", "W51", 60, 35, "feet", "still", 1, "ARENA", "CRACK CHUNKS SHAKE_H", "BOOM", "C", "target slams into the floor"),
    shot(1.7, "FS", "N40", 150, -10, "mid", "still", 1, "ARENA", "SMOKE", "RING_OUT", "L third", "attacker lands in front, crater behind"),
]
T["T3 CHARGE_BEAM"] = [
    shot(1.1, "FS", "N40", 120, 0, "mid", "still", 1, "ARENA", "AURA", "HUM", "C", "raises weapon or hand"),
    shot(0.9, "CU", "L14", 170, 5, "eyes", "push", 1, "DIM", "GATHER", "RISE", "C", "eyes"),
    shot(1.4, "MS", "N35", 140, -15, "chest", "orbit", 1, "DIM", "GATHER RIBBONS", "RISE", "C", "light grows until it fills a third of the frame"),
    shot(0.8, "WS", "W51", 15, 10, "mid", "still", 0.25, "DIM", "-", "SILENCE", "L third", "from behind: target far and small"),
    shot(1.3, "WS", "W51", 90, 0, "mid", "still", 1, "DIM", "BEAM SHAKE_H NUMBER", "BOOM", "L to R", "beam crosses the frame and hits", hit=1),
    ins(0.2, "IMPACT_DRAW", "SNAP", "black silhouette of target in white"),
    shot(1.0, "MS", "N35", 130, 0, "t_chest", "still", 0.25, "ELEM", "SILHOUETTE", "RUMBLE", "C", "target inside the light"),
    shot(1.8, "EWS", "W51", 70, 15, "mid", "still", 1, "ARENA", "BLAST_LINE SMOKE", "RUMBLE", "C", "row of explosions runs away, smoke climbs"),
]
T["T4 GROUND_SLAM"] = [
    shot(0.8, "MS", "W65", 160, 0, "hands", "still", 1, "ARENA", "-", "BREATH", "C", "open hand huge in front, face behind"),
    shot(0.5, "ECU", "L14", 175, 0, "eyes", "still", 1, "BLACK", "-", "SILENCE", "C", "eyes"),
    shot(0.9, "FS", "W51", 165, 10, "mid", "pull", 1, "ARENA", "RING DUST SHAKE_L", "HIT_H", "C", "hands or weapon strike the floor"),
    shot(1.0, "WS", "W51", 40, 15, "feet", "still", 1, "ARENA", "CRACK CHUNKS", "RUMBLE", "bottom", "crack runs from the hero toward the target"),
    shot(0.8, "CU", "N35", 20, 0, "t_eyes", "still", 0.25, "ARENA", "-", "SILENCE", "R third", "target sees it coming"),
    shot(0.9, "MS", "N35", 90, 0, "t_chest", "still", 1, "ARENA", "ERUPTION CHUNKS SHAKE_H NUMBER", "BOOM", "C", "rock bursts up into the target", hit=1),
    shot(1.6, "FS", "N40", 60, -10, "t_chest", "still", 1, "ARENA", "SMOKE", "RING_OUT", "C", "target pinned high, rocks spread out from it"),
]
T["T5 MANY_CUTS_ONE_HIT"] = [
    shot(0.9, "MS", "N35", 120, -10, "chest", "push", 1, "ARENA", "GLINT", "UNSHEATHE", "C", "blades out, cloak moving"),
    shot(0.5, "WS", "W51", 90, 10, "mid", "follow", 1, "ARENA", "AFTERIMAGE DUST", "WHOOSH", "L to R", "rush in"),
    shot(1.2, "WS", "W51", 90, 10, "t_chest", "still", 1, "DIM", "SLASH_LINES", "SNAP", "C", "many white arcs, no number yet"),
    shot(0.5, "CU", "L14", 40, 0, "t_eyes", "still", 0, "ELEM", "-", "SILENCE", "R third", "target face frozen"),
    shot(0.9, "WS", "W51", 90, 10, "t_chest", "still", 1, "DIM", "SLASH_LINES SHAKE_L", "SNAP", "C", "same framing, arcs doubled"),
    shot(0.6, "MS", "N35", 45, 0, "chest", "still", 0.25, "ARENA", "-", "SILENCE", "R third", "attacker lands past the target"),
    ins(0.25, "IMPACT_DRAW NUMBER", "HIT_H", "every cut lights at once", hit=1),
    shot(1.7, "FS", "N40", 150, 5, "mid", "still", 1, "ARENA", "CHUNKS DUST SHAKE_H", "BOOM", "L third", "attacker in front, target bursts behind"),
]
T["T6 GIANT_SUMMON"] = [
    shot(1.4, "MS", "N35", 165, 0, "chest", "still", 1, "DIM", "AURA", "VOICE", "C", "calls"),
    shot(0.9, "CU", "L14", 175, 0, "eyes", "push", 1, "BLACK", "GATHER", "RISE", "C", "eyes"),
    ins(0.15, "FLASH_W", "SNAP", "white"),
    shot(1.5, "WS", "W51", 25, -5, "high", "rise", 1, "ELEM", "PILLAR RING", "RUMBLE", "C", "from behind hero: column shoots up"),
    shot(1.7, "EWS", "W51", 150, -8, "giant", "still", 0.25, "ELEM", "AURA", "ROAR", "top two thirds", "giant behind the small hero"),
    shot(1.0, "WS", "W51", 90, 5, "t_chest", "still", 1, "ELEM", "RING CRACK SHAKE_K NUMBER", "BOOM", "C", "giant limb comes down, fills the frame", hit=1),
    shot(1.8, "EWS", "W51", 60, 20, "mid", "still", 1, "ARENA", "SMOKE EMBERS", "RING_OUT", "C", "giant fades, crater"),
]
T["T7 WALK_UP_ONE_PUNCH"] = [
    shot(2.0, "FS", "L20", 175, 0, "mid", "still", 1, "ARENA", "HAZE", "STEP", "C", "walks toward camera, face calm"),
    shot(0.7, "CU", "L14", 170, 0, "eyes", "still", 1, "ARENA", "-", "SILENCE", "C", "flat face"),
    shot(1.2, "FS", "W51", 30, -10, "t_chest", "still", 1, "DIM", "AURA SHAKE_L", "ROAR", "C", "enemy winds up a huge attack"),
    shot(0.35, "MS", "N35", 90, 0, "chest", "still", 1, "ARENA", "-", "WHOOSH", "L third", "one plain arm movement"),
    ins(0.2, "IMPACT_DRAW NUMBER", "HIT_H", "white, fist shape", hit=1),
    shot(1.5, "MS", "W65", 135, 0, "chest", "still", 0.25, "ARENA", "WIND", "SILENCE", "R third", "holds the punch pose, fist near the lens"),
    shot(2.0, "EWS", "W51", 60, 25, "mid", "still", 1, "SKY", "CONE DEBRIS SHAKE_H", "BOOM", "C", "shock cone behind the target, land torn open"),
]
T["T8 ELEMENT_SLASH"] = [
    shot(1.2, "CU", "L20", 150, 0, "eyes", "push", 1, "DIM", "EMBERS", "BREATH", "C", "breath, eyes"),
    shot(0.8, "MCU", "N35", 80, 0, "hands", "still", 1, "BLACK", "GATHER", "HUM", "C", "blade ignites from guard to tip"),
    shot(0.9, "FS", "N40", 45, -10, "chest", "orbit", 1, "DIM", "RIBBONS", "WHOOSH", "C", "swing starts, element follows the blade"),
    shot(1.4, "WS", "W51", 90, 5, "mid", "still", 0.25, "DIM", "RIBBONS", "RISE", "C", "element ring wraps both fighters"),
    ins(0.2, "FLASH_W", "SNAP", "white"),
    shot(1.4, "WS", "W51", 90, 5, "mid", "still", 1, "ELEM", "RIBBONS SHAKE_H NUMBER", "HIT_H", "C", "cut lands, element fills the arena", hit=1),
    shot(1.6, "CU", "L20", 140, 0, "eyes", "still", 1, "ELEM", "EMBERS", "RING_OUT", "C", "face, sparks drifting"),
]
T["T9 DOMAIN"] = [
    shot(1.5, "ECU", "L20", 160, 0, "eyes", "still", 1, "DIM", "-", "SILENCE", "C", "eyes, nothing moves"),
    shot(1.2, "MCU", "N35", 180, 0, "hands", "still", 1, "BLACK", "GATHER", "VOICE", "C", "hand sign"),
    ins(0.3, "BLACK", "SILENCE", "black"),
    shot(1.5, "FS", "W51", 150, 10, "mid", "still", 1, "DOMAIN", "SYMBOL", "HUM", "C", "new world, one large symbol"),
    shot(1.4, "WS", "W51", 20, 25, "t_chest", "push", 1, "DOMAIN", "WALLS", "RUMBLE", "C", "target surrounded, shapes close in"),
    shot(0.8, "CU", "N35", 30, 0, "t_eyes", "still", 0, "DOMAIN", "-", "SILENCE", "R third", "target face"),
    shot(1.1, "WS", "W51", 90, 5, "t_chest", "still", 1, "DOMAIN", "ALL_SIDES SHAKE_H NUMBER", "HIT_H", "C", "hit from every side at once", hit=1),
    shot(1.8, "FS", "N40", 150, 0, "mid", "still", 1, "ARENA", "SHARDS SMOKE", "RING_OUT", "L third", "world breaks, arena is back"),
]
T["T10 LONG_RANGE"] = [
    shot(1.0, "FS", "N40", 100, -5, "mid", "still", 1, "ARENA", "-", "HUM", "L third", "draws or shoulders the weapon"),
    shot(0.8, "CU", "L14", 115, 0, "eyes", "push", 1, "DIM", "GATHER", "SILENCE", "C", "eye along the weapon"),
    shot(0.9, "EWS", "W51", 10, 8, "mid", "still", 1, "ARENA", "-", "SILENCE", "C", "from behind: target tiny"),
    shot(0.4, "MS", "N35", 60, 0, "chest", "still", 1, "ARENA", "MUZZLE RING", "SNAP", "L third", "release, recoil"),
    shot(0.6, "WS", "W51", 90, 0, "mid", "follow", 1, "ELEM", "TRAIL SPEEDLINES", "WHOOSH", "C", "shot in flight"),
    shot(0.8, "CU", "N35", 40, 0, "t_eyes", "still", 0.25, "ARENA", "GLINT", "SILENCE", "R third", "light grows on target face"),
    ins(0.25, "IMPACT_DRAW NUMBER", "HIT_H", "white, burst shape", hit=1),
    shot(1.9, "EWS", "W51", 90, 15, "mid", "still", 1, "ARENA", "BLAST SMOKE SHAKE_H", "BOOM", "C", "smoke column, debris falls"),
]


def check(name, shots):
    bad = []
    real = [s for s in shots if s["size"] != "INS"]
    total = sum(s["sec"] for s in shots)
    if not 4 <= total <= 12:
        bad.append(f"TOTAL {total:.2f} s outside 4-12")
    if not 5 <= len(real) <= 8:
        bad.append(f"COUNT {len(real)} camera shots, want 5-8")
    for i, s in enumerate(shots, 1):
        if s["size"] == "INS":
            if not 0.08 <= s["sec"] <= 0.35:
                bad.append(f"LEN shot {i}: insert {s['sec']} s outside 0.08-0.35")
            continue
        if not 0.35 <= s["sec"] <= 4.5:
            bad.append(f"LEN shot {i}: {s['sec']} s outside 0.35-4.5")
        if not 0 <= s["yaw"] <= 180:
            bad.append(f"LINE shot {i}: yaw {s['yaw']} crosses the line")
        h = LOOK[s["look"]] + dist(s["size"], s["lens"]) * math.sin(math.radians(s["elev"]))
        if h < 0.1:
            bad.append(f"FLOOR shot {i}: camera {h:.2f} m high")
        if s["move"] not in MOVES:
            bad.append(f"MOVE shot {i}: {s['move']}")
    for i in range(1, len(real)):
        a, b = real[i - 1], real[i]
        same = all(a[k] == b[k] for k in ("size", "lens", "yaw", "elev", "look"))
        step = abs(SIZE_N[a["size"]] - SIZE_N[b["size"]])
        turn = abs(a["yaw"] - b["yaw"])
        subject = a["look"].startswith("t_") != b["look"].startswith("t_")
        if not same and step < 2 and turn < 30 and not subject:
            bad.append(f"JUMP camera shots {i}->{i+1}: size step {step}, turn {turn}, same subject")
        if (a["move"], b["move"]) in OPPOSITE:
            bad.append(f"FIGHT camera shots {i}->{i+1}: {a['move']} then {b['move']}")
    run = 0
    for s in real:
        run = run + 1 if s["move"] != "still" else 0
        if run > 2:
            bad.append("BUSY three moving shots in a row")
    still = sum(s["sec"] for s in shots if s["move"] == "still") / total
    if still < 0.5:
        bad.append(f"BUSY only {still:.0%} of the time is still")
    hits = [i for i, s in enumerate(shots) if s["hit"]]
    if len(hits) != 1:
        bad.append(f"HITS {len(hits)} hit shots, want exactly 1")
        return bad
    h = hits[0]
    block = shots[h]["sec"] + (shots[h + 1]["sec"] if shots[h]["size"] == "INS" else 0)
    if block < 0.8:
        bad.append(f"CHOPPED only {block:.2f} s of continuous picture from the hit")
    after = sum(s["sec"] for s in shots[h + 1:]) + (0 if shots[h]["size"] == "INS" else shots[h]["sec"] / 2)
    if after < 1.5:
        bad.append(f"NOREST {after:.2f} s after the hit")
    last = shots[-1]
    if last["sec"] < 1.4 or last["move"] != "still" or last["size"] not in ("FS", "WS", "EWS", "CU"):
        bad.append("END last shot must be 1.4 s or more, still, FS/WS/EWS or a CU face")
    for i, s in enumerate(shots):
        if "SHAKE_H" in s["fx"] and i < h:
            bad.append(f"EARLY big shake before the hit (shot {i+1})")
    if sum(s["sec"] for s in shots if s["speed"] == 0) > 1.0:
        bad.append("FREEZE more than 1 s fully frozen")
    if sum(("IMPACT_DRAW" in s["fx"]) or ("FLASH" in s["fx"]) for s in shots) > 2:
        bad.append("FLASH more than 2 flashes or impact drawings")
    return bad


def table(name, shots):
    out = [f"**{name}** ({sum(s['sec'] for s in shots):.1f} s)", "",
           "| s | size lens dist | yaw/elev, look, screen | move, speed | what | bg; fx; sound |", "|---|---|---|---|---|---|"]
    for s in shots:
        if s["size"] == "INS":
            cam, ang = "insert", "full screen"
        else:
            cam = f"{s['size']} {s['lens']} {dist(s['size'], s['lens']):.1f} m"
            ang = f"{s['yaw']}/{s['elev']:+d} {s['look']}, {s['pos']}"
        out.append(f"| {s['sec']} | {cam} | {ang} | {s['move']} x{s['speed']} | {'**HIT** ' if s['hit'] else ''}{s['what']} | {s['bg']}; {s['fx']}; {s['sfx']} |")
    return "\n".join(out)


if __name__ == "__main__":
    failed = 0
    for n, shots in T.items():
        problems = check(n, shots)
        failed += bool(problems)
        print(f"{n:24s} {sum(s['sec'] for s in shots):5.2f} s  {'OK' if not problems else '; '.join(problems)}", file=sys.stderr)
    if "--tables" in sys.argv:
        print("\n\n".join(table(n, s) for n, s in T.items()))
    sys.exit(1 if failed else 0)
