"""T10: a run-time 'hit wobble' spring (added on top of the hit clip). Damped spring x'' + 2 z w x' + w^2 x = 0
started by a kick of speed v0 at the hit. For each target from A06 F5 (head swings past once by 10 deg in a light
hit, 18 deg in a heavy one, calm in about 30 / 60 frames; torso never swings back), find w and v0, and check
the second swing and the calm frame by simulation at 60 fps (exact solution, so frame-rate independent)."""
import numpy as np, math
FPS = 60
def sim(f, z, v0, frames=180):
    w = 2*math.pi*f; t = np.arange(frames)/FPS
    if z < 1:
        wd = w*math.sqrt(1-z*z); x = v0/wd*np.exp(-z*w*t)*np.sin(wd*t)
    else:
        x = v0*t*np.exp(-w*t)
    return x
def describe(x, label):
    k = int(np.argmax(x)); peak = x[k]; second = max(0.0, -x[k:].min())
    calm = np.where(np.abs(x) > max(0.5, 0.05*peak))[0]; calm = int(calm[-1]+1) if len(calm) else 0
    print(f"{label:44} peak {peak:5.1f} deg at frame {k:2d}, swing back {second:4.1f} deg, calm (within 0.5 deg or 5%) at frame {calm}")
def v0_for(f, z, peak):
    return peak / sim(f, z, 1.0).max()
for name, f, z, peak in [('light hit, head', 2.2, 0.6, 10), ('heavy hit, head', 1.2, 0.6, 18),
                         ('light hit, chest (critical, no swing back)', 3.0, 1.0, 4), ('heavy hit, chest (critical)', 2.0, 1.0, 8),
                         ('light hit, head, z 0.45 (too bouncy?)', 2.2, 0.45, 10)]:
    v0 = v0_for(f, z, peak); x = sim(f, z, v0)
    describe(x, f"{name}: f {f} Hz, z {z}, kick {v0:.0f} deg/s")
