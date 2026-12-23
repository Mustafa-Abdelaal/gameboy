"""T6: shapes of the overshoot eases. Penner 'back out' (the repo's 'over'), Godot's TRANS_SPRING out
(scene/animation/easing_equations.h, 4.8-stable), and the back constant needed for other overshoot sizes."""
import numpy as np, math
u = np.linspace(0, 1, 100001)
def back_out(u, s): v = u - 1; return 1 + (s + 1) * v**3 + s * v**2
def godot_spring_out(u):
    s = 1 - u
    return (np.sin(u * math.pi * (0.2 + 2.5 * u**3)) * s**2.2 + u) * (1 + 1.2 * s)
def describe(name, y):
    d = np.diff(y); ext = np.where(np.sign(d[1:]) != np.sign(d[:-1]))[0] + 1
    over = (y.max() - 1) * 100; k = int(np.argmax(y))
    # swings: values at extrema after the first peak, relative to 1
    sw = [round((y[e] - 1) * 100, 1) for e in ext]
    slope0 = (y[100] - y[0]) / (u[100] - u[0])
    print(f"{name:28} overshoot {over:5.1f}% at u={u[k]:.2f}; turning points (percent past/short of target): {sw[:6]}; start slope {slope0:.2f}")
describe("'over' (back, s=1.70158)", back_out(u, 1.70158))
describe("Godot TRANS_SPRING out", godot_spring_out(u))
# back constant for a given overshoot
from scipy.optimize import brentq
for o in (0.05, 0.10, 0.15, 0.20, 0.25):
    s = brentq(lambda s: back_out(u, s).max() - 1 - o, 0.01, 10)
    k = int(np.argmax(back_out(u, s)))
    print(f"overshoot {o*100:4.0f}%: back constant s = {s:.4f} (peak at u = {u[k]:.2f}, start slope {s+3:.2f})")
