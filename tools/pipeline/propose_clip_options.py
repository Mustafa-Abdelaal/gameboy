#!/usr/bin/env python3
"""Guess the per-clip import options of a Star Rail hero from the hips of its unedited clips.

    tools/godot.sh headless --script res://tools/anim/hip_scan.gd -- --lib=res://assets/characters/<id>/<id>_imported.res --json > scan.txt
    python3 -I tools/pipeline/propose_clip_options.py scan.txt            (prints the proposal as JSON)

Input: the HIPSCAN_JSON lines of hip_scan.gd --json (the first import pass made with port_pack.sh --raw).
Output: {"in_place": [...], "root_motion": {"Ani_X": bool}, "trim": {"Ani_X": "start,end"}, "cuts": {"Ani_X": [seconds]}, "notes": {...}}.
Rules (every number is in content/clip_marks/hsr_guess_limits.tres):
  - in place: the hips leave the straight line between where the clip starts and ends by more than in_place_out_m (a dash out
    and back, or a lunge that stops short): the battle moves the hero itself. Death clips are never in place.
  - root motion: kept (true) for clips whose name starts with one of root_motion_prefixes (Die), removed (false) for all others.
  - start trim: a hips yaw jump over start_jump_deg within start_window_seconds of the start: trimmed to start_trim_seconds.
  - long clip: a clip longer than long_clip_seconds that a battle move plays is cut to the action around its strongest blow
    (detect_hits finds the blows). Archer's ultimate (8.1 s, blows at 4.83 and 5.22) comes out as the owner's hand trim, 3.4 to 6.6.
  - camera cut: a one-sample hips yaw jump over cut_jump_deg whose neighbours turn less than cut_calm_deg (a cut, not a spin),
    further than cut_edge_seconds from both ends. The clip is trimmed to one side. Which side: the one with blows (from
    detect_hits, passed in `blows`), the owner's answer, or the longer one when neither side has a blow.
The functions are plain so they can be tested without Godot (tools/pipeline/test_hsr.py). Standard library only.
"""
import json
import os
import sys

sys.path.insert(0, os.path.dirname(os.path.abspath(__file__)))
import tres_data  # noqa: E402


def ang_diff(a, b):
    d = (b - a + 180.0) % 360.0 - 180.0
    return d


def parse_hipscan(text):
    return [json.loads(l.split("HIPSCAN_JSON ", 1)[1]) for l in text.splitlines() if "HIPSCAN_JSON " in l]


def detour(rec):
    """(furthest, at_end): the furthest the hips get from the straight line between where the clip starts and where it ends
    (same time), on the floor (x, z), and the distance between start and end. In metres. A walk or a plain step is a straight
    line (detour 0); a dash out and back, or a lunge that stops short, is a big detour."""
    pos = rec.get("pos") or []
    if not pos:
        return 0.0, 0.0
    a, e = pos[0], rec.get("pos_end") or pos[-1]
    far = 0.0
    for i, p in enumerate(pos):
        f = min(1.0, i * rec.get("pos_step", 0.1) / rec["length"]) if rec["length"] > 0 else 0.0
        lx, lz = a[0] + (e[0] - a[0]) * f, a[2] + (e[2] - a[2]) * f
        far = max(far, ((p[0] - lx) ** 2 + (p[2] - lz) ** 2) ** 0.5)
    return far, ((e[0] - a[0]) ** 2 + (e[2] - a[2]) ** 2) ** 0.5


def yaw_deltas(rec):
    yaw = rec.get("yaw") or []
    return [abs(ang_diff(yaw[i - 1], yaw[i])) for i in range(1, len(yaw))]  # deltas[i-1] = turn between sample i-1 and i


def start_jump(rec, lim):
    d = yaw_deltas(rec)
    n = int(lim["start_window_seconds"] * rec["yaw_fps"])
    for i in range(min(n, len(d))):
        if d[i] > lim["start_jump_deg"]:
            return (i + 1) / rec["yaw_fps"]
    return None


def find_cuts(rec, lim):
    """Times (seconds) of one-sample yaw jumps that are camera cuts."""
    d = yaw_deltas(rec)
    fps, out = rec["yaw_fps"], []
    for i in range(1, len(d) - 1):
        t = (i + 1) / fps
        if d[i] > lim["cut_jump_deg"] and d[i - 1] < lim["cut_calm_deg"] and d[i + 1] < lim["cut_calm_deg"]:
            if lim["cut_edge_seconds"] <= t <= rec["length"] - lim["cut_edge_seconds"]:
                out.append(round(t, 3))
    return out


def fmt(x):
    return ("%.2f" % x).rstrip("0").rstrip(".") if abs(x - round(x)) > 1e-9 else str(int(round(x)))


def trim_string(a, b):
    return "%s,%s" % (fmt(a), fmt(b))


def parts_of(rec, cuts, lim, begin):
    """The pieces between the cuts as (start, end) in seconds, with the margin kept off each cut."""
    edges = [begin] + list(cuts) + [rec["length"]]
    m = lim["cut_margin_seconds"]
    out = []
    for i in range(len(edges) - 1):
        a = edges[i] + (m if i > 0 else 0.0)
        b = edges[i + 1] - (m if i < len(edges) - 2 else 0.0)
        out.append((round(a, 3), round(b, 3)))
    return out


def action_window(rec, hits, lim, begin):
    """(start, end) around the strongest blow and the blows near it, or None. hits: [(time, score)]."""
    if not hits:
        return None
    top = max(hits, key=lambda h: h[1])
    near = [t for t, _s in hits if abs(t - top[0]) <= lim["blow_cluster_seconds"]]
    a = max(begin, min(near) - lim["blow_lead_seconds"])
    b = min(rec["length"], max(near) + lim["blow_tail_seconds"])
    return (round(a, 3), round(b, 3)) if b > a else None


def propose(records, lim, blows=None, cut_choice=None, long_ok=None):
    """records: hip_scan lines. blows: {clip: [(time, score), ...]} (only needed for clips with a cut). cut_choice: {clip: "A"|"B"|...}.
    Returns the proposal; result["ask"] lists clips with blows on both sides and no answer yet."""
    blows, cut_choice = blows or {}, cut_choice or {}
    res = {"in_place": [], "root_motion": {}, "trim": {}, "cuts": {}, "ask": [], "notes": {}}
    for rec in records:
        clip = rec["clip"]
        short = clip[4:] if clip.startswith("Ani_") else clip
        notes = res["notes"].setdefault(clip, [])
        keep_motion = any(short.startswith(p) for p in lim["root_motion_prefixes"])
        res["root_motion"][clip] = keep_motion
        far, net = detour(rec)
        if not keep_motion and far > lim["in_place_out_m"]:
            res["in_place"].append(clip)
            notes.append("hips leave the straight line from start to end by %.2f m (start to end %.2f m)" % (far, net))
        jump = start_jump(rec, lim)
        begin = lim["start_trim_seconds"] if jump is not None else 0.0
        if jump is not None:
            notes.append("hips yaw jumps at %.2f s" % jump)
        cuts = find_cuts(rec, lim)
        if cuts:
            res["cuts"][clip] = cuts
            parts = parts_of(rec, cuts, lim, begin)
            names = [chr(ord("A") + i) for i in range(len(parts))]
            notes.append("camera cut at %s s: parts %s" % (", ".join("%.2f" % c for c in cuts),
                         ", ".join("%s %.2f to %.2f" % (n, a, b) for n, (a, b) in zip(names, parts))))
            hits = blows.get(clip)
            pick = cut_choice.get(clip)
            if pick not in names:
                pick = None
                if hits is not None:
                    strong = [t for t, s in hits if s >= lim["cut_blow_score"]]
                    with_blows = [n for n, (a, b) in zip(names, parts) if any(a <= t <= b for t in strong)]
                    if len(with_blows) == 1:
                        pick = with_blows[0]
                        notes.append("only part %s has blows" % pick)
                    elif len(with_blows) > 1:
                        res["ask"].append({"clip": clip, "parts": dict(zip(names, parts)), "cuts": cuts})
                        continue
                    else:
                        notes.append("no blow found on either side")
                if pick is None:  # no blows to decide by: the longest part
                    long_i = max(range(len(parts)), key=lambda i: parts[i][1] - parts[i][0])
                    pick = names[long_i]
                    notes.append("kept the longest part %s" % pick)
            a, b = parts[names.index(pick)]
            if b - a >= lim["cut_min_part_seconds"]:
                res["trim"][clip] = trim_string(a, b)
                continue
            notes.append("the kept part is under %.1f s: clip left whole" % lim["cut_min_part_seconds"])
        if rec["length"] > lim["long_clip_seconds"] and (long_ok is None or clip in long_ok) and blows.get(clip):
            win = action_window(rec, blows[clip], lim, begin)
            if win:
                notes.append("long clip (%.1f s): kept the action around the blows at %s s" % (rec["length"], ", ".join("%.2f" % t for t, _s in blows[clip])))
                res["trim"][clip] = trim_string(*win)
                continue
        if begin > 0.0:
            res["trim"][clip] = trim_string(begin, rec["length"])
    return res


def main(argv):
    if not argv:
        print(__doc__)
        return 2
    text = sys.stdin.read() if argv[0] == "-" else open(argv[0]).read()
    print(json.dumps(propose(parse_hipscan(text), tres_data.load_limits()), indent=1))
    return 0


if __name__ == "__main__":
    sys.exit(main(sys.argv[1:]))
