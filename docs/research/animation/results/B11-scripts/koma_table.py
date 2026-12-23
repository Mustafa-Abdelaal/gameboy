#!/usr/bin/env python3
"""B11 test T2: anime frame counts (24 a second) turned into this game's frames (60 a second),
and the battle cameras' lenses in film terms. Pure arithmetic, no files read.
Usage: python3 -I koma_table.py
"""
import math

ANIME, GAME = 24, 60
print("anime holds (koma) -> game frames, and the pattern that keeps the beat over 12 poses")
for koma in (1, 2, 3, 4, 6):
    exact = koma * GAME / ANIME
    pattern, t = [], 0.0
    for _ in range(12):           # place 12 poses on the 60-a-second grid, rounding each start
        start = round(t)
        t += exact
        pattern.append(round(t) - start)
    print("  on %ds: %.1f frames each; poses per second %.0f; rounded holds %s" % (
        koma, exact, ANIME / koma, pattern))
print("single events")
for name, koma in (("1 koma", 1), ("2 koma", 2), ("3 koma", 3)):
    print("  %s = %.1f frames at 60" % (name, koma * GAME / ANIME))
print("  game impact frame: 2 frames at 30 = %d frames at 60 = %.1f koma" % (2 * GAME // 30, 2 * ANIME / 30))
print("lens: vertical field of view -> focal length on 35 mm film (24 mm tall picture)")
for name, fov in (("main battle camera", 34.0), ("actor idle shot", 44.0), ("attack track shot", 45.5)):
    f = 12.0 / math.tan(math.radians(fov) / 2)
    print("  %-18s %.1f deg -> %.0f mm" % (name, fov, f))
for mm in (28, 35, 50):
    print("  %d mm lens -> %.1f deg vertical" % (mm, math.degrees(2 * math.atan(12.0 / mm))))
