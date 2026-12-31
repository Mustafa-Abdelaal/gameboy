#!/usr/bin/env python3
"""Writes the list of today's joint faults for every hero (clip_check.py, one Godot start a hero).

    tools/anim/clip_report.py <out.md> [hero ...]      without heroes: every one with a model scene
    add --from DIR to write it again from the .json files of an earlier run (no Godot)
"""
import glob
import json
import os
import re
import sys

sys.path.insert(0, os.path.dirname(os.path.abspath(__file__)))
import clip_check  # noqa: E402

ROOT = clip_check.ROOT
HOW = """# 35. Joint limits on finished clips, today

Made by `tools/anim/clip_report.py` (run it again after clips change). A clip is one finished animation. Each one was played on
its hero's model and measured 60 times a second against the limits in `tools/anim/move_limits.json` ("joints"): how far the
elbows, knees, neck, back, wrists and shoulders may go. Angles are in degrees, times in seconds from the start of the clip.

- **Played** means the hero's skin (the file that says which clip the game uses for what) names the clip. Only those can fail
  the ready check.
- **FAIL** means something of ours made or changed the clip and a joint is well past its limit.
- **Warn** means only a little past, or the clip is the game's own, unchanged. Real game animators go past these limits in
  falls, deaths and big swings, so those are not mistakes of ours.
- The check reads bones only. It does not see the body mesh, so it can't say how bad a fault looks. Nobody has looked at
  these clips one by one.
"""


def heroes():
    """Every <id>_model.tscn in assets/characters or in its own folder (the stand-in mannequin is not a hero)."""
    base = os.path.join(ROOT, "assets", "characters")
    found = []
    for path in glob.glob(os.path.join(base, "*_model.tscn")) + glob.glob(os.path.join(base, "*", "*_model.tscn")):
        cid = os.path.basename(path)[:-len("_model.tscn")]
        if os.path.basename(os.path.dirname(path)) in (cid, "characters"):
            found.append(cid)
    return sorted(found)


def played(cid):
    """The clips named by any skin that wears this model (one hero's skins can use several models)."""
    out = set()
    for path in glob.glob(os.path.join(ROOT, "content", "skins", "*.tres")):
        with open(path, encoding="utf-8") as f:
            said = f.read()
        if "/%s_model.tscn\"" % cid in said:
            out |= set(re.findall(r'&"((?:imported|custom|stock)/[^"]+)"', said))
    return out


def text(data):
    """data: {hero: the clips clip_check.measure gave, or a string saying why it could not}"""
    rows, parts, missed = [], [], []
    for cid, clips in data.items():
        if isinstance(clips, str):
            missed.append("- %s: %s" % (cid, clips))
            continue
        used = played(cid)
        found = clip_check.verdicts(clips, clip_check.game_clips(cid))
        bad = [v for v in found if v[0] == "FAIL" and v[1] in used]
        spare = [v for v in found if v[0] == "FAIL" and v[1] not in used]
        warn = [v for v in found if v[0] == "WARN" and v[1] in used]
        worst = clip_check.over_by(bad[0][2][0]) if bad else 0
        rows.append((len(bad), worst, len(spare), cid, "| %s | %d | %d | %d | %d |" % (cid, len(clips), len(bad), len(warn), len(spare))))
        part = ["## " + cid, ""]
        if not bad:
            part.append("No clip the game plays fails.")
        for _, clip, faults, _ in bad:
            part.append("- **FAIL** `%s`: %s" % (clip, "; ".join(clip_check.line(f) for f in faults[:3]) +
                                                 (" (and %d more)" % (len(faults) - 3) if len(faults) > 3 else "")))
        for _, clip, faults, game in warn:
            part.append("- warn `%s`%s: %s" % (clip, " (game's own)" if game else "", clip_check.line(faults[0])))
        if spare:
            part.append("- Not played by the game but over a limit (%d, left-over clips): %s" % (
                len(spare), ", ".join("`%s` (%s %.0f)" % (c, x[0]["joint"], x[0]["value"]) for _, c, x, _ in spare)))
        parts.append((len(bad), worst, "\n".join(part)))
    rows.sort(key=lambda r: (-r[0], -r[1], -r[2], r[3]))
    order = sorted(parts, key=lambda p: (-p[0], -p[1]))
    out = [HOW, "## Summary, worst first", "", "| Hero | Clips checked | Played and failing | Played, warned | Not played, failing |",
           "|---|---|---|---|---|"] + [r[4] for r in rows]
    if missed:
        out += ["", "## Could not be checked", ""] + missed
    return "\n".join(out + [""] + ["\n" + p[2] for p in order]) + "\n"


def main(argv):
    args, source = list(argv), None
    if "--from" in args:
        i = args.index("--from")
        source = args[i + 1]
        del args[i:i + 2]
    if not args:
        print(__doc__)
        return 2
    out, wanted = args[0], args[1:] or heroes()
    keep = source or os.path.join(ROOT, "reports", "joint_check")
    os.makedirs(keep, exist_ok=True)
    data = {}
    for cid in wanted:
        path = os.path.join(keep, cid + ".json")
        if source:
            clips = clip_check.read_json(path).get("clips", "not measured")
        else:
            clips, err = clip_check.measure(cid)
            if clips is None:
                clips = err[-200:]
            with open(path, "w") as f:
                json.dump({"clips": clips}, f)
        data[cid] = clips
        print("%s: %s" % (cid, "%d clips" % len(clips) if isinstance(clips, list) else "NOT CHECKED " + clips), flush=True)
    with open(out, "w", encoding="utf-8") as f:
        f.write(text(data))
    print("WROTE " + out)
    return 0


if __name__ == "__main__":
    sys.exit(main(sys.argv[1:]))
