"""Writes D03_TwoHandCutHands.json, the D03 worked example, from C06's C06_TwoHandCut.json.
Usage: python3 -I mk_example.py <C06_TwoHandCut.json> <out.json>
Changes to C06's recipe (poses and timing otherwise C06's):
1. Finger keys for both hands (D03 rules H2, H3, H6, H7, H8, H18).
2. Reach: on Saber the builder warned "Right hand target is out of reach" at the hit, and the rear
   hand slid up onto the front fist. The forward (z) offset of the last five right-hand keys is
   reduced (hit 0.45 -> 0.266 m); the left fist stays 0.10 m behind the right along the blade (C06 W1).
3. L_Blade copies R_Blade, so the rear wrist turns with the handle (H16)."""
import json, sys
src, dst = sys.argv[1], sys.argv[2]
d = json.load(open(src))
d['name'] = 'D03_TwoHandCutHands'
# times in seconds; frame = time * 60
d['keys']['R_curl'] = [
  [0.0, 0.25],            # f0  relaxed (stance value, H1)
  [0.15, 0.75, 'out'],    # f9  hand closes on the hilt in 9 frames (H6); grip value from T2 (H8)
  [0.37, 0.75],           # f22 top of the lift
  [0.40, 0.68, 'inout'],  # f24 re-grip: loosen a little in the held wait (H7)
  [0.43, 0.80, 'in'],     # f26 squeeze back before the cut
  [0.50, 0.85, 'snap'],   # f30 hit: small extra squeeze (H3)
  [0.57, 0.85],           # f34 follow-through, held
  [0.85, 0.85],           # f51 end of the held finish
  [1.20, 0.25]]           # f72 back to relaxed with the body
d['keys']['L_curl'] = [   # rear hand a little firmer than the front (H18; kendo: S22)
  [0.0, 0.25], [0.15, 0.80, 'out'], [0.37, 0.80], [0.40, 0.72, 'inout'], [0.43, 0.85, 'in'],
  [0.50, 0.90, 'snap'], [0.57, 0.90], [0.85, 0.90], [1.20, 0.25]]
NEW_Z = {0.467: 0.231, 0.483: 0.259, 0.5: 0.266, 0.57: 0.231, 0.85: 0.231}
blade = {round(k[0], 3): (k[2], k[3]) for k in d['keys']['R_Blade']}
for R in d['keys']['R_HandPos']:
    t = round(R[0], 3)
    if t in NEW_Z:
        R[4] = NEW_Z[t]
        by, bz = blade[t]
        for L in d['keys']['L_HandPos']:
            if abs(L[0] - R[0]) < 1e-6:
                L[3] = round(R[3] - 0.10 * by, 4); L[4] = round(R[4] - 0.10 * bz, 4)
d['keys']['L_Blade'] = [list(k) for k in d['keys']['R_Blade']]
json.dump(d, open(dst, 'w'), indent=1)
