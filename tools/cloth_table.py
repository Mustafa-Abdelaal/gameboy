#!/usr/bin/env python3
"""Compares tables of tools/cloth_film.sh --table. Usage: cloth_table.py <reference.csv> [<other.csv> ...]
For the reference: per chain the biggest swing away from the pose without springs (degrees), how far it settles from it,
and per stop how far it swings past its rest (share of the lag before it). For the others: the biggest difference."""
import csv, sys, bisect


def load(path):
    rows = list(csv.reader(open(path)))
    names = rows[0][2:]
    out = [(float(r[0]), r[1], [tuple(map(float, c.split("|"))) for c in r[2:]]) for r in rows[1:] if len(r) == len(rows[0])]
    return names, out


def at(rows, times, t, i):
    k = min(max(bisect.bisect_left(times, t), 1), len(rows) - 1)
    a, b = rows[k - 1], rows[k]
    u = min(max((t - a[0]) / max(b[0] - a[0], 1e-6), 0), 1)
    return [x + (y - x) * u for x, y in zip(a[2][i], b[2][i])]


names, ref = load(sys.argv[1])
others = [(p, load(p)[1]) for p in sys.argv[2:]]
print("%-22s %s  rest  %s" % ("chain (degrees)", "  ".join("%14s" % p for p in dict.fromkeys(r[1] for r in ref)), "  ".join(p.split("/")[-1][:16] for p, _ in others)))
still = [r for r in ref if r[1] == ref[0][1]][-20:]  # the end of the first part: standing still
for i, name in enumerate(names):
    cells = []
    for part in dict.fromkeys(r[1] for r in ref):
        rows = [r for r in ref if r[1] == part]
        home = [sum(r[2][i][k] for r in still) / len(still) for k in (1, 2, 3)]
        off = [[r[2][i][k + 1] - home[k] for k in range(3)] for r in rows]
        size = [sum(x * x for x in o) ** .5 for o in off]
        far = size.index(max(size))
        lag = off[far]
        past = -min(sum(x * y for x, y in zip(o, lag)) for o in off[far:far + 45]) / max(size[far] ** 2, 1e-6)
        cells.append("%4.0f past %3.0f%%" % (max(r[2][i][0] for r in rows), max(past, 0) * 100))
    line = "%-22s %s  %4.0f " % (name, "  ".join("%14s" % c for c in cells), still[0][2][i][0])
    for _, rows in others:
        times = [r[0] for r in rows]
        worst = max(sum((x - y) ** 2 for x, y in zip(r[2][i][1:], at(rows, times, r[0], i)[1:])) ** .5 for r in ref)
        top = max(r[2][i][0] for r in rows)
        line += "  %5.1fcm %4.0fdeg" % (worst, top)
    print(line)
