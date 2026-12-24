"""face depths, shape names, how much a near camera swells the nose, and face height of every camera move"""
import sys, json, re, glob, os
import numpy as np
from face_render import Hero
repo = sys.argv[1]
for n in ("alice", "welt", "saber", "archer", "gilgamesh", "phainon", "mydei"):
    h = Hero(repo, n)
    f = np.concatenate([p["v"] for p in h.parts if p["node"] == "Face"])
    c = h.centre
    mid = f[np.abs(f[:, 0]) < 0.004]
    y0, y1 = h.lo[1], h.hi[1]
    nose = mid[(mid[:, 1] > y0 + .15*(y1-y0)) & (mid[:, 1] < y0 + .6*(y1-y0))]
    nose = nose[nose[:, 2].argmax()]
    # skin at the outer eye corner: 30 mm out, at nose height + 25 mm
    e = f[(np.abs(np.abs(f[:, 0]) - .030) < .006) & (np.abs(f[:, 1] - (nose[1] + .028)) < .010)]
    ze = np.median(e[:, 2]) if len(e) else np.nan
    print(n, "face height mm %.0f width %.0f depth %.0f | nose tip y %.3f z %.3f | nose ahead of the outer eye skin mm %.0f | nose to back of face mesh mm %.0f" % (
        1000*h.height, 1000*(f[:, 0].max()-f[:, 0].min()), 1000*(f[:, 2].max()-f[:, 2].min()), nose[1], nose[2], 1000*(nose[2]-ze), 1000*(nose[2]-f[:, 2].min())))
    if n in ("alice", "welt"):
        for d in (.35, .5, .6, .7, .85, 1.0, 1.2, 1.4, 1.6, 2, 3, 5):
            print("   %.2f m: nose drawn %.1f%% bigger than the eyes" % (d, 100*(d/(d-(nose[2]-ze))-1)), end="")
        print()
        for p in h.parts:
            if p["morph"]: print("  ", p["node"], len(p["morph"]), [k for k in p["morph"] if re.search("mouth|Mouth|jaw|Face|move|Move|_L$|_R$", k)][:80])
