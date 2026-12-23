"""T7: does a held pose stay still between keys? pose_lib's 'cubic' formula vs modified Akima (Makima,
new in Godot 4.8 as INTERPOLATION_MAKIMA). 1-D stand-in for one channel; scipy's makima, whose end
handling may differ from Godot's (not checked against Godot's code)."""
import sys, os, numpy as np
from scipy.interpolate import Akima1DInterpolator
sys.path.insert(0, os.path.dirname(__file__))
def pose_lib_cubic(T, V, t):
    out = []
    for x in t:
        i = max(0, min(len(T) - 2, np.searchsorted(T, x, 'right') - 1))
        t0, t1, p0, p1 = T[i], T[i+1], V[i], V[i+1]; u = (x - t0) / (t1 - t0)
        m0 = (p1 - V[i-1]) / (t1 - T[i-1]) if i > 0 else 0.0
        m1 = (V[i+2] - p0) / (T[i+2] - t0) if i + 2 < len(T) else 0.0
        dt = t1 - t0; u2 = u*u; u3 = u2*u
        out.append(p0*(2*u3-3*u2+1) + m0*dt*(u3-2*u2+u) + p1*(-2*u3+3*u2) + m1*dt*(u3-u2))
    return np.array(out)
cases = {
  'strike then 2-key hold (slash arm, y channel)': ([0, .38, .55, .62, .74, 1.15, 1.7, 2.0], [0, 0, 0, 74, 108, 108, 0, 0]),
  'same with a 3rd equal key in the hold':           ([0, .38, .55, .62, .74, .95, 1.15, 1.7, 2.0], [0, 0, 0, 74, 108, 108, 108, 0, 0]),
}
for name, (T, V) in cases.items():
    T = np.array(T); V = np.array(V, float); t = np.linspace(0, T[-1], int(T[-1]*60)+1)
    a, b = np.where(np.isclose(T, .74))[0][0], np.where(np.isclose(T, 1.15))[0][0]
    m = (t >= T[a]) & (t <= T[b])
    for lab, y in [('pose_lib cubic', pose_lib_cubic(T, V, t)), ('makima', Akima1DInterpolator(T, V, method='makima')(t))]:
        seg = y[m]
        print(f"{name:48} {lab:15} hold drifts {np.ptp(seg):5.1f} deg (max {seg.max()-108:+.1f}, min {seg.min()-108:+.1f}); whole-curve overshoot past 108: {y.max()-108:+.1f}")
