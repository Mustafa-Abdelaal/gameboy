"""T2: what a spring after contact does to one channel, as a function of frequency f and damping z.
Input: a 1-D strike curve like the recipes make: wait at 0, strike of S frames with ease 'in' to 100,
ease 'out' follow-through of 7 frames to 120, then a hold. Measures what A06 measures in clips."""
import sys, os, json, numpy as np
sys.path.insert(0, os.path.dirname(__file__))
import polish as P, recipe
def curve(strike=4, follow=7, hold=60, amp=100.0, follow_share=0.2):
    xs = [0.0]*10
    for i in range(1, strike+1): xs.append(amp*recipe.ease('in', i/strike))
    for i in range(1, follow+1): xs.append(amp + amp*follow_share*recipe.ease('out', i/follow))
    xs += [xs[-1]]*hold
    return np.array(xs)[:, None], 10+strike
rows = []
for strike in (4,):
    x, ic = curve(strike)
    hold_v = x[-1,0]
    for f in (1.0, 1.5, 2.0, 2.5, 3.0, 4.0):
        for z in (0.3, 0.4, 0.5, 0.6, 0.7, 0.8, 1.0):
            for r in (0.0, 1.0):
                y = P.spring_after(x, ic, f, z, r)[:,0]
                strike_turn = x[ic,0]-x[0,0]
                past = y[ic:]
                far = int(np.argmax(past)); peak = past[far]
                follow = (peak - x[ic,0]) / strike_turn          # carry-on past contact, share of strike
                over = max(0.0, peak - hold_v)                    # past the held pose
                after = past[far:]; back = max(0.0, hold_v - after.min())  # swing back under the held pose
                tol = max(1.0, 0.05*strike_turn)
                dev = np.where(np.abs(y - hold_v) > tol)[0]
                settle = int(dev[-1]+1-ic) if len(dev) else 0
                rows.append(dict(f=f, z=z, r=r, follow=round(follow,2), far=far, over_pct=round(over/strike_turn*100,1),
                                 back_pct=round(back/strike_turn*100,1), settle=settle))
print(' f    z    r   follow far over%  back%  settle(frames after contact)')
for d in rows:
    print(f"{d['f']:.1f} {d['z']:.1f} {d['r']:.0f}   {d['follow']:5.2f} {d['far']:3d} {d['over_pct']:5.1f} {d['back_pct']:5.1f}  {d['settle']:3d}")
json.dump(rows, open('out/t2_sweep.json','w'), indent=1)
