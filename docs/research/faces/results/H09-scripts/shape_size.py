"""How far each face shape moves the face, in millimetres, and how tall the face must be on screen before that is 2 pixels.
  shape_size.py REPO"""
import sys, numpy as np
from face_render import Hero
h = Hero(sys.argv[1], "alice"); FACE = 165.0  # mm, chin to hairline, as in the camera table
print("%-10s %-18s %8s %8s  %s" % ("part", "shape", "max mm", "top5% mm", "face height for 2 px at weight 1 / 0.5"))
for p in h.parts:
    for k, d in p["morph"].items():
        if k in ("Mouth_Doya01", "Mouth_Doya02", "Mouth_Smile01", "Mouth_Smile02", "Mouth_Angry02", "Mouth_A01", "Eye_Lowereyelid", "Eye_Jito", "Eye_Hostility", "Eye_Ha", "Eye_WinkA_L",
                 "Brow_Up_L", "Brow_Down_L", "Brow_Angry_L", "Brow_Smily_L", "Brow_Trouble_L", "Brow_Shy_L"):
            s = np.linalg.norm(d[:, :2], axis=1) * 1000
            s = s[s > .05]
            if not len(s): continue
            t = np.percentile(s, 95)
            print("%-10s %-18s %8.1f %8.1f  %4.0f / %4.0f px" % (p["node"], k, s.max(), t, 2*FACE/t, 4*FACE/t))
