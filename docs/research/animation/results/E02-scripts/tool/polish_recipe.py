#!/usr/bin/env python3
"""Polish a rough attack recipe automatically (E02 research, tested in Python on 3 templates, not yet in Godot).

Usage: python3 polish_recipe.py <in.json> <out.json> [--driver R_UpperArm] [--no-stagger] [--no-settle]

A recipe is the small JSON file of key poses (docs/pipeline/authoring-animations.md). This script reads one
whose body parts are keyed on the same frames (wind-up, wait, contact, follow-through, end of hold, home)
and writes a copy with two changes, both plain recipe keys you can read and edit afterwards:

1. Stagger (per-part delay): the hips, spine and chest leave the wait before the arm and reach contact
   1 to 2 frames earlier, the head arrives 1 frame later, and the parts after contact finish in order.
   The striking arm keeps its own strike length. Numbers: A06 rules 1, 3 and 5 (Star Rail medians).
2. Settle keys (arms, neck and head only): each part's follow-through key becomes two keys, "farthest" (a little past the held
   pose, ease out) and "settled" (the held pose, ease inout), at its own frame. Numbers: A06 rule 9 and
   its worked example. The wrist gets no overshoot, so the weapon locks early (A06 rule 6).

Only for attacks and skills with one main hit, written in the 6-beat pattern of the repo templates.
Not for hits, idles, loops or joined moves. Run tools/anim/lint_recipe.py on the result and look at it.
Frames are 1/60 s. The contact key is found as the driver channel's fastest key."""
import argparse, copy, json, sys

FPS = 60.0
ARM = ("R_Shoulder", "R_UpperArm", "R_LowerArm", "R_Hand", "L_Shoulder", "L_UpperArm", "L_LowerArm", "L_Hand")
# lead = frames before contact that the part's wait key goes (arm parts keep the template's own gap g;
# others lead by g + lead - 5); contact = shift of the part's contact key; after = shifts of the keys after contact.
STAGGER = {
    "Hips": (12, -2, (4, 4, -4)), "Hips_pos": (12, -2, (4, 4, -4)),
    "Spine": (8, -1, (3, 2, -3)), "Chest": (8, -1, (3, 2, -3)),
    "UpperChest": (8, 0, (5, 4, -2)), "Neck": (7, 0, (5, 4, -6)), "Head": (6, 1, (5, 6, -6)),
    "R_Shoulder": (6, 0, (5, 4, 1)), "R_UpperArm": (5, 0, (4, 5, 2)), "R_LowerArm": (4, 0, (6, 6, 3)),
    "R_Hand": (5, 0, (3, 6, 4)), "L_UpperArm": (6, 1, (6, 5, 2)), "L_LowerArm": (6, 1, (6, 5, 2)),
}
# far / settled = frames after the part's contact key; share = how far past the held pose "farthest" goes,
# as a share of the move from the contact pose to the held pose. The torso gets none: in tests, settle keys on
# the hips and chest stopped them braking at contact (A06 rule 3), and their overshoot was only 1 to 1.5 deg.
SETTLE = {
    "Neck": (5, 15, 0.10), "Head": (4, 17, 0.10), "R_Shoulder": (5, 13, 0.10),
    "R_UpperArm": (4, 19, 0.15), "R_LowerArm": (6, 20, 0.15), "R_Hand": (3, 14, 0.0),
    "L_UpperArm": (5, 15, 0.10), "L_LowerArm": (5, 15, 0.10),
}
MIRROR = lambda ch: ("L_" + ch[2:]) if ch.startswith("R_") else (("R_" + ch[2:]) if ch.startswith("L_") else ch)


def values(k):
    return [float(x) for x in k[1:] if not isinstance(x, str)]


def ease_of(k):
    return k[-1] if isinstance(k[-1], str) else None


def find_contact(keys, driver):
    best, bi, pt, pv = -1.0, 1, 0.0, None
    for i, k in enumerate(keys[driver]):
        v = values(k)
        if pv is not None:
            rate = max(abs(a - b) for a, b in zip(v, pv)) / max(k[0] - pt, 1e-3)
            if rate > best:
                best, bi = rate, i
        pt, pv = k[0], v
    return bi


def table_for(table, ch, side):
    """The tables are written for a right-handed strike; for a left-handed one swap the sides."""
    return table.get(ch if side == "right" else MIRROR(ch))


def stagger(r, driver, side):
    keys = r["keys"]; ci = find_contact(keys, driver); tc = keys[driver][ci][0]
    g = round((tc - keys[driver][ci - 1][0]) * FPS); L = float(r["length"])
    for ch, lst in keys.items():
        s = table_for(STAGGER, ch, side)
        if s is None or len(lst) <= ci or ci < 1:
            continue
        lead, cshift, after = s
        lead = g if (ch if side == "right" else MIRROR(ch)) in ARM[:4] else max(g, g + lead - 5)
        new = [k[0] for k in lst]
        new[ci] = tc + cshift / FPS
        new[ci - 1] = tc - lead / FPS
        for j, d in enumerate(after):
            if ci + 1 + j < len(lst):
                new[ci + 1 + j] = lst[ci + 1 + j][0] + d / FPS
        for j in range(1, len(new)):
            new[j] = max(new[j], new[j - 1] + 1 / FPS)
        for j, k in enumerate(lst):
            k[0] = round(min(max(new[j], 0.0), L - 1 / FPS), 4)
        if ch in ("Hips", "Hips_pos", "Spine", "Chest") and ease_of(lst[ci]):
            lst[ci][-1] = "inout"   # the torso brakes into contact (A06 rule 3)
    return r


def settle(r, driver, side):
    keys = r["keys"]; ci = find_contact(keys, driver)
    for ch, lst in keys.items():
        s = table_for(SETTLE, ch, side)
        if s is None or len(lst) <= ci + 1:
            continue
        far_f, set_f, share = s
        tc = lst[ci][0]; con = values(lst[ci]); held = values(lst[ci + 1])
        t_far = tc + far_f / FPS; t_set = tc + set_f / FPS
        nxt = lst[ci + 2][0] if len(lst) > ci + 2 else float(r["length"])
        t_set = min(t_set, nxt - 2 / FPS)
        if t_far >= t_set - 2 / FPS:
            continue
        far = [round(h + share * (h - c), 2) for h, c in zip(held, con)]
        lst[ci + 1:ci + 2] = [[round(t_far, 4)] + far + ["out"], [round(t_set, 4)] + held + ["inout"]]
    return r


def main(argv=None):
    ap = argparse.ArgumentParser(description=__doc__.splitlines()[0])
    ap.add_argument("inp"); ap.add_argument("out")
    ap.add_argument("--driver", default=None, help="channel that strikes (default R_UpperArm, or L_UpperArm when side is left)")
    ap.add_argument("--no-stagger", action="store_true"); ap.add_argument("--no-settle", action="store_true")
    a = ap.parse_args(argv)
    r = json.load(open(a.inp)); side = r.get("side", "right")
    driver = a.driver or ("L_UpperArm" if side == "left" else "R_UpperArm")
    if driver not in r.get("keys", {}):
        sys.exit(f"no '{driver}' channel: this script needs the striking arm's angle keys")
    if not any(ease_of(k) for k in r["keys"][driver]):
        sys.exit("the recipe has no ease words: add them first (interp 'eased'), or holds will drift")
    r = copy.deepcopy(r)
    if not a.no_stagger:
        r = stagger(r, driver, side)
    if not a.no_settle:
        r = settle(r, driver, side)
    json.dump(r, open(a.out, "w"), indent=1)
    print(f"wrote {a.out}: contact key {find_contact(r['keys'], driver)} of {driver}; now run lint_recipe.py and look at the strip")


if __name__ == "__main__":
    main()
