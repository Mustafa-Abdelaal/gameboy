"""How many screen pixels a face and its parts cover, from distance and vertical field of view (1080 lines).
python3 -I screen_size.py   (inputs are written below; distances are straight lines from the camera)"""
import math
H = 1080
parts = {'face 0.20 m (forehead to chin, guess)': 0.20, 'eye width 35.6 mm (Welt, measured)': 0.0356,
         'eye opening 11.2 mm (Welt lid bones)': 0.0112, 'mouth open 15 mm (Welt shout add)': 0.015,
         'brow move 2 mm (Welt focused, measured)': 0.002}
def dist(a, b): return math.dist(a, b)
cam = (-8.0, 4.8, 9.0)
cases = [
    ('fixed battle camera to party centre face', dist(cam, (-3.3, 1.5, -0.3)), 34.0),
    ('fixed battle camera to enemy centre face', dist(cam, (6.6, 1.5, -6.2)), 34.0),
    ('enemy_turn shot: camera 9.5 m behind enemy to hero (about 9.5 + 11.5 m)', 21.0, 38.0),
    ('contact_punch shot: camera to struck enemy (rough 4.5 m)', 4.5, 37.5),
    ('idle_shoulder_b over the hero shoulder to enemy (rough 3.9 + 11.5 m)', 15.4, 40.0),
]
for name, d, fov in cases:
    ppm = H / (2 * d * math.tan(math.radians(fov / 2)))
    print(f'{name}: {d:.1f} m, fov {fov}, {ppm:.0f} px per metre')
    for pn, s in parts.items(): print(f'    {pn}: {s*ppm:.1f} px')
