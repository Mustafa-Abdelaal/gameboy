"""How high or far a body can go before it leaves the default battle camera.
Run: python3 -I arena_limits.py   (needs numpy). Numbers copied from content/presentation/battle_presentation.tres."""
import numpy as np
cam = np.array([-8, 4.8, 9.0]); look = np.array([0.5, 0.8, -2.5]); vfov = np.radians(34); aspect = 16 / 9
party = np.array([-3.3, 0, -0.3]); enemy = np.array([6.6, 0, -6.2]); spacing = np.array([3.3, 0, 0.8])
BODY = 1.8  # metres
f = look - cam; f /= np.linalg.norm(f)
r = np.cross(f, [0, 1, 0]); r /= np.linalg.norm(r)
u = np.cross(r, f)

def screen(p):
    """x, y in -1..1 (inside the picture) and distance from the camera."""
    d = p - cam
    z = d @ f
    return (d @ r) / (z * np.tan(vfov / 2) * aspect), (d @ u) / (z * np.tan(vfov / 2)), z

for k in (-1, 0, 1):
    p = enemy + spacing * k
    head = max(h for h in np.arange(0, 20, 0.02) if screen(p + [0, h + BODY, 0])[1] <= 1)
    feet = max(h for h in np.arange(0, 20, 0.02) if screen(p + [0, h, 0])[1] <= 1)
    away = (p - party) / np.linalg.norm(p - party)
    size = lambda s: screen(p)[2] / screen(p + away * s)[2]
    print(f"enemy{k:+d}: head leaves the top with feet {head:.1f} m up, whole body gone at {feet:.1f} m; "
          f"flung straight back 5 m shows at {size(5):.0%} size, 10 m at {size(10):.0%}")
