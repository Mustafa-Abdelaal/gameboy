"""Resolves a cinematic sheet written with named anchors ("beat+frames") into frames on one clock, and checks it.
This is the format proposed in F05 for a small AI model to write. Read-only; prints the resolved sheet.
Run: python3 -I resolve_sheet.py F05_WeltSheet.json

Sheet: {"fps": 60, "beats": [["name", start_frame], ..., ["end", last_frame]],
        "tracks": {"body": [{"at": "beat+n", "do": "..."}], "camera": [...], "fx": [...], "sound": [...],
                   "hits": [...], "ui": [...]},
        "sounds": {"key": seconds_long}, "pairs": [["overlay in", "overlay out"], ...]}
"at" is "<beat>", "<beat>+n" or "<beat>-n" (n in frames at fps). Nothing else is allowed: no raw numbers."""
import json, re, sys

def resolve(sheet):
    fps = sheet["fps"]
    beats = sheet["beats"]
    errors, starts = [], {}
    for i, (name, start) in enumerate(beats):
        if name in starts:
            errors.append("beat %s appears twice" % name)
        if i and start <= beats[i - 1][1]:
            errors.append("beat %s starts at %d, not after %s (%d)" % (name, start, beats[i - 1][0], beats[i - 1][1]))
        starts[name] = start
    end = starts.get("end")
    if end is None:
        errors.append("the last beat must be called end")
        end = beats[-1][1]
    rows = []
    for track, items in sheet["tracks"].items():
        for it in items:
            m = re.fullmatch(r"([a-z0-9_]+)([+-]\d+)?", it["at"])
            if not m or m.group(1) not in starts:
                errors.append("%s '%s': at '%s' must be a beat name with an optional +n or -n" % (track, it["do"], it["at"]))
                continue
            f = starts[m.group(1)] + int(m.group(2) or 0)
            if not 0 <= f <= end:
                errors.append("%s '%s' at %s = frame %d is outside the sheet (0 to %d)" % (track, it["do"], it["at"], f, end))
            rows.append((f, track, it["do"], it["at"]))
            if track == "sound":
                key = it["do"].split()[0]
                length = sheet.get("sounds", {}).get(key)
                if length is None:
                    errors.append("sound %s has no length in 'sounds'" % key)
                elif f + round(length * fps) > end + 6:
                    errors.append("sound %s runs %.2f s past the end: shorten it or stop it at end" % (key, (f + length * fps - end) / fps))
    rows.sort()
    done = [r[2] for r in rows]
    for a, b in sheet.get("pairs", []):
        if a in done and b not in done:
            errors.append("'%s' is never followed by '%s'" % (a, b))
        if a in done and b in done and done.index(b) < done.index(a):
            errors.append("'%s' comes before '%s'" % (b, a))
    return fps, end, rows, errors

if __name__ == "__main__":
    sheet = json.load(open(sys.argv[1]))
    fps, end, rows, errors = resolve(sheet)
    print("frame  sec    track   at                what")
    for f, track, what, at in rows:
        print("%5d  %5.2f  %-7s %-17s %s" % (f, f / fps, track, at, what))
    print("%d items, sheet %d frames (%.2f s)" % (len(rows), end, end / fps))
    print("errors:" if errors else "no errors")
    for e in errors:
        print("  - " + e)
    sys.exit(1 if errors else 0)
