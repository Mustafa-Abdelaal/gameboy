"""Build B05AfterHitHeavy from B02ClosingPose (A03's heavy) by moving its key times.
Usage: python3 -I make_recipe.py <B02ClosingPose.json> <out.json>"""
import json, sys
src = json.load(open(sys.argv[1]))
# old frame -> new frame (60 fps). Wind-up, wait and strike move to the basic's timing (A03 light),
# the weight goes after contact: a 12-frame follow-through, a long held guard, a 30-frame blend home.
MAP = {24: 14, 25: 15, 26: 16, 38: 20, 39: 21, 40: 22, 43: 24, 44: 25, 45: 26,
       54: 38, 66: 52, 90: 92, 124: 118, 130: 122, 132: 124, 133: 125, 134: 126}
out = dict(src)
out["name"] = "B05AfterHitHeavy"
out["length"] = round(128 / 60, 4)
keys = {}
for ch, ks in src["keys"].items():
    nk = []
    for k in ks:
        f = round(k[0] * 60)
        if f not in MAP:
            raise SystemExit(f"no mapping for frame {f} in {ch}")
        nk.append([round(MAP[f] / 60, 4)] + k[1:])
    keys[ch] = nk
out["keys"] = keys
json.dump(out, open(sys.argv[2], "w"), indent=1)
print("wrote", sys.argv[2])
