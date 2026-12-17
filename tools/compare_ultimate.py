#!/usr/bin/env python3
"""Compares two logs from tools/measure_ultimate.gd (D02: a move must not change when it moves to the cue player).
Usage: python3 -I tools/compare_ultimate.py before.txt after.txt
Each log line "@frame what" is paired with the same "what" in the other log (first with first, second with second).
Sound lines get the sound's name from the "audio: play <name>" lines the audio hub prints, in order.
Prints every difference and the largest gap in frames. Exit code 1 if any event is missing on one side or
differs by more than the allowed gap (0 frames: at a fixed 30 fps, under one frame means the same frame)."""
import re
import sys

ALLOWED = 0


def events(path):
    names = []
    out = []
    total = None
    for line in open(path, encoding="utf-8", errors="replace"):
        line = line.rstrip("\n")
        m = re.match(r"audio: play (\S+)", line)
        if m:
            names.append(m.group(1))
            continue
        m = re.match(r"total (-?\d+) frames", line)
        if m:
            total = int(m.group(1))
            continue
        m = re.match(r"@(\d+) (.*)", line)
        if not m:
            continue
        frame, what = int(m.group(1)), m.group(2)
        n = re.match(r"sound x(\d+)", what)
        if n:
            for _ in range(int(n.group(1))):
                out.append((frame, "sound " + (names.pop(0) if names else "?")))
            continue
        out.append((frame, what))
    return out, total


def paired(items):
    seen = {}
    keyed = {}
    for frame, what in items:
        k = seen.get(what, 0)
        seen[what] = k + 1
        keyed[(what, k)] = frame
    return keyed


def main():
    before, total_b = events(sys.argv[1])
    after, total_a = events(sys.argv[2])
    kb, ka = paired(before), paired(after)
    worst = 0
    bad = 0
    for key in sorted(set(kb) | set(ka), key=lambda k: (kb.get(k, ka.get(k)), k)):
        what, n = key
        if key not in ka:
            print("only before: @%d %s" % (kb[key], what)); bad += 1
        elif key not in kb:
            print("only after:  @%d %s" % (ka[key], what)); bad += 1
        else:
            d = ka[key] - kb[key]
            worst = max(worst, abs(d))
            if d:
                print("moved %+d: %s (before @%d, after @%d)" % (d, what, kb[key], ka[key]))
                if abs(d) > ALLOWED:
                    bad += 1
    print("events before %d, after %d; largest gap %d frame(s) (%.3f s); total before %s, after %s"
          % (len(before), len(after), worst, worst / 30.0, total_b, total_a))
    sys.exit(1 if bad else 0)


main()
