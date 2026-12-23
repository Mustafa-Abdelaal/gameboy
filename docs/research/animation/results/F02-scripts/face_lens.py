#!/usr/bin/env python3
"""F02 test T2: why face close-ups use a long lens. For a face (0.25 m chin to brow) filling 60% of the
screen height, how far the camera stands at each vertical field of view, and how much bigger the nose tip
(0.10 m nearer than the face centre) and smaller the ears (0.08 m further) draw than at an infinitely far camera.
Also the 35 mm-film focal length (24 mm sensor height, as Unity's physical camera and hsr_camera_bake.py use).
    python3 -I face_lens.py
"""
import math
FACE, FILL, NOSE, EAR = 0.25, 0.60, 0.10, 0.08
print("fov  focal_mm  distance_m  nose_bigger  ears_smaller  nose/ear")
for fov in (9.8, 12.4, 15.2, 20, 24, 26, 34, 45, 51.3):
    d = FACE / (2 * math.tan(math.radians(fov) / 2) * FILL)
    nose = d / (d - NOSE); ear = d / (d + EAR)
    print("%5.1f  %5.0f  %8.2f  %+8.1f%%  %+8.1f%%  %6.2f" % (fov, 12 / math.tan(math.radians(fov) / 2), d, 100 * (nose - 1), 100 * (ear - 1), nose / ear))
