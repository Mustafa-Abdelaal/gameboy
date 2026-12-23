"""F04: share of the screen the impact frame's radial lines cover, copying impact_paper.gdshader's maths
with the numbers in content/presentation/feedback.tres. usage: python3 -I paper_lines_cover.py [cx cy]"""
import sys, numpy as np
W, H = 1920, 1080
cx, cy = (float(sys.argv[1]), float(sys.argv[2])) if len(sys.argv) > 2 else (0.5, 0.5)
count, inner, spread, width, wspread, fade = 110.0, 0.14, 0.3, 0.06, 0.55, 0.08
def h(n): return np.modf(np.sin(n * 91.345) * 47453.5453)[0] % 1.0
y, x = np.mgrid[0:H, 0:W]
dx = (x / W - cx) * W / H; dy = y / H - cy
turn = (np.arctan2(dy, dx) / (2 * np.pi) + 0.5) * count
i = np.floor(turn); w = width + wspread * h(i); st = inner + spread * h(i * 3.1)
r = np.hypot(dx, dy)
t = np.clip((r - st) / fade, 0, 1); ramp = t * t * (3 - 2 * t)
line = (np.abs(turn - i - 0.5) <= w * 0.5) * ramp
print('ink lines cover %.0f %% of the screen; %d lines = %d dark/light pairs' % (line.mean() * 100, count, count))
