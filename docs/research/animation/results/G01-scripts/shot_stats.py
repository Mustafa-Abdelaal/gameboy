#!/usr/bin/env python3
"""Shot lengths and climax position written in the published prompts (prompts/*.txt), in seconds.
Numbers were typed in by hand from those files. climax = start of the biggest blow (None = no single blow)."""
from statistics import median

def cuts(*t):
    return [round(b - a, 2) for a, b in zip(t, t[1:])]

P = {  # name: (duration, shot lengths, climax start)
    "01 shonen climax": (8, cuts(0, 2, 5, 8), 6.0),
    "02 summoning ultimate": (10, cuts(0, .5, 1, 1.6, 2.2, 2.8, 3, 3.7, 4.3, 5, 6, 7, 7.9, 8.6, 10), None),
    "05 water vs thunder": (15, cuts(0, 5, 10, 15), 10.0),
    "06 factory fight": (15, [1.5] * 10, 12.0),
    "07 street battle": (15, [3] * 5, 12.0),
    "08 reina/mio part 1": (30, cuts(0, 4, 8, 12, 17, 21, 26, 30), 21.0),
    "09 reina/mio ultimate": (30, cuts(0, 4, 9, 14, 18, 24, 30), 18.0),
    "10 li bai seg 1": (15, cuts(0, 1.5, 5, 8.5, 12, 15), 12.0),
    "11 rooftop fight": (20, cuts(0, 1, 2.5, 4, 5.5, 6.5, 8, 9, 10.5, 11.5, 13, 15, 17, 20), 15.0),
    "12 forest duel": (20, cuts(0, 2, 5, 7, 10, 12, 14.5, 17, 20), 14.5),
    "14 one-punch": (45, cuts(0, 2.5, 4.5, 6, 7.5, 10, 12, 13, 14.5, 17, 19, 21.5, 24, 25.5, 27, 29,
                              30.5, 34, 37.5, 41, 45), 30.5),
}
for name, (d, s, c) in P.items():
    share = "" if c is None else f"climax at {100 * c / d:.0f}%"
    print(f"{name:24s} {d:3d} s  {len(s):2d} shots  median {median(s):4.2f} s  {share}")
all_shots = [x for _, s, _ in P.values() for x in s]
shares = [c / d for d, _, c in P.values() if c is not None]
print(f"all shots: n={len(all_shots)} median={median(all_shots):.2f} s; climax share median={100 * median(shares):.0f}%")
