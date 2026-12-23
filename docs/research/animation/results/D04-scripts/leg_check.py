"""D04 leg check: builds a recipe's legs on a real rig, frame by frame at 60 fps, and reports what the
small model cannot see in the numbers: straight-leg knee snaps, feet that cannot reach their mark,
toes or heels pushed into the floor by a foot turn, and planted feet that float.

Run from the repository root:
  python3 -I docs/research/animation/results/D04-scripts/leg_check.py RECIPE.json [--char welt] [--zone 0.02] [--table]
Lines:
  SNAP   leg over 98.5 % straight while the knee turns more than 5 degrees in one frame
  REACH  the ankle cannot reach its FootPos mark (the leg is too short): the foot floats or slides
  SINK   a foot or toe point goes more than 1 cm under the floor (a foot turn without lifting FootPos y)
  FLOAT  a foot that should stand (FootPos y under 0.005) has its lowest point more than 1.5 cm up
  SLIDE  mesh points of a foot that touch the floor (within 5 mm) on two frames in a row move along the floor
         faster than 0.2 m/s (median of those points; A01 rule 20). The game's own travel is not added here:
         use C04-scripts/travel_check.py for that
  STRAIGHT share of frames with a leg over 98 % straight (A01 rule 24 wants 0 in holds)
The recipe channels are read exactly as tools/anim/lint_recipe.py reads them (stance, hidden end keys, eases).
"""
import os, sys, json, argparse
import numpy as np
here = os.path.dirname(os.path.abspath(__file__))
root = os.path.abspath(os.path.join(here, *(['..'] * 5)))
sys.path.insert(0, os.path.join(root, 'tools', 'anim')); sys.path.insert(0, here)
import lint_recipe as LR
from legs import Body

SNAP_STRETCH, SNAP_DEG = 0.985, 5.0   # A01 rule 23 limit (guess there)
SINK_M, FLOAT_M, PLANT_Y = 0.01, 0.015, 0.005
TOUCH_M, SLIDE_MPS = 0.005, 0.2

def frames_of(r, base):
    chans = LR.channels_of(r, base)
    eased = any(k[2] for lst in chans.values() for k in lst)
    interp = 'eased' if eased else r.get('interp', 'cubic')
    n = int(round(float(r['length']) * 60))
    want = ['Hips_pos', 'Hips', 'L_FootPos', 'R_FootPos', 'L_Foot', 'R_Foot', 'L_Toes', 'R_Toes']
    return n, interp, {c: [LR.evaluate(chans[c], min(i / 60, float(r['length'])), interp) for i in range(n + 1)] for c in want}

def check(path, cid='welt', zone=0.0, table=False, quiet=False):
    r = json.load(open(path))
    if r.get('length') is None or 'keys' not in r:
        return None
    base = LR.load_stance(r.get('base', 'stance_relaxed'))
    n, interp, P = frames_of(r, base)
    b = Body(cid)
    out = {s: [] for s in 'LR'}
    for i in range(n + 1):
        for s in 'LR':
            out[s].append(b.leg(s, P['Hips_pos'][i], P['Hips'][i], P[s + '_FootPos'][i], P[s + '_Foot'][i], P[s + '_Toes'][i], zone))
    lines, stats = [], dict(snap=0, reach=0, sink=0, float=0, straight=0, frames=2 * (n + 1), max_want=0, max_knee_step=0,
                            worst_sink=0, worst_miss=0, worst_float=0, slide=0, slide_m=0.0, worst_slide=0.0)
    for s in 'LR':
        prev = None
        for i, o in enumerate(out[s]):
            stats['max_want'] = max(stats['max_want'], o['want'])
            step = abs(o['knee'] - prev['knee']) if prev else 0
            if o['used'] > SNAP_STRETCH or (prev and prev['used'] > SNAP_STRETCH):
                stats['max_knee_step'] = max(stats['max_knee_step'], step)
                if step > SNAP_DEG:
                    stats['snap'] += 1; lines.append(f'SNAP   {s} frame {i}: leg {o["used"]*100:.1f} % straight, knee turns {step:.1f} deg in one frame')
            if o['used'] > 0.98: stats['straight'] += 1
            if o['miss'] > 0.005:
                stats['reach'] += 1; stats['worst_miss'] = max(stats['worst_miss'], o['miss'])
                lines.append(f'REACH  {s} frame {i}: ankle {o["miss"]*100:.1f} cm short of its mark')
            if o['low'] < -SINK_M:
                stats['sink'] += 1; stats['worst_sink'] = max(stats['worst_sink'], -o['low'])
                lines.append(f'SINK   {s} frame {i}: lowest foot point {-o["low"]*100:.1f} cm under the floor')
            if P[s + '_FootPos'][i][1] < PLANT_Y and o['low'] > FLOAT_M:
                stats['float'] += 1; stats['worst_float'] = max(stats['worst_float'], o['low'])
                lines.append(f'FLOAT  {s} frame {i}: standing foot {o["low"]*100:.1f} cm above the floor')
            if prev is not None:
                fl = b.floor
                a_on = np.abs(prev['pts'][:, 1] - fl) < TOUCH_M
                b_on = np.abs(o['pts'][:, 1] - fl) < TOUCH_M
                both = a_on & b_on
                if both.sum() >= 3:
                    dxz = o['pts'][both][:, [0, 2]] - prev['pts'][both][:, [0, 2]]
                    v = float(np.median(np.hypot(dxz[:, 0], dxz[:, 1]))) * 60
                    if v > SLIDE_MPS:
                        stats['slide'] += 1; stats['slide_m'] += v / 60; stats['worst_slide'] = max(stats['worst_slide'], v)
                        lines.append(f'SLIDE  {s} frame {i}: planted foot slides {v:.2f} m/s')
            prev = o
    if table:
        for i in range(n + 1):
            print(i, ' '.join(f'{s}: want {out[s][i]["want"]:.3f} knee {out[s][i]["knee"]:5.1f} low {out[s][i]["low"]*100:5.1f}cm' for s in 'LR'))
    if not quiet:
        def squash(ls):
            res, last = [], None
            for l in ls:
                key = l.split(':')[0].split(' frame')[0]
                if key == last and len(res) and res[-1][1] < 999:
                    res[-1][1] += 1; continue
                res.append([l, 1]); last = key
            return [l if c == 1 else f'{l}  (+{c-1} more frames)' for l, c in res]
        print(f'== {os.path.basename(path)} on {cid} (interp {interp}, soft zone {zone} m)')
        for l in squash(lines)[:40]:
            print('  ' + l)
        print(f'  SUMMARY max stretch wanted {stats["max_want"]*100:.1f} %, straight {stats["straight"]}/{stats["frames"]} leg-frames, '
              f'snap {stats["snap"]}, reach {stats["reach"]} (worst {stats["worst_miss"]*100:.1f} cm), sink {stats["sink"]} (worst {stats["worst_sink"]*100:.1f} cm), '
              f'float {stats["float"]} (worst {stats["worst_float"]*100:.1f} cm), slide {stats["slide"]} frames ({stats["slide_m"]*100:.0f} cm in all, worst {stats["worst_slide"]:.2f} m/s), '
              f'biggest knee step near straight {stats["max_knee_step"]:.1f} deg')
    return stats

def main(argv=None):
    p = argparse.ArgumentParser()
    p.add_argument('recipes', nargs='+')
    p.add_argument('--char', default='welt')
    p.add_argument('--zone', type=float, default=0.0, help='soft stop zone in metres (0 = the hard stop used today)')
    p.add_argument('--table', action='store_true')
    a = p.parse_args(argv)
    for f in a.recipes:
        check(f, a.char, a.zone, a.table)

if __name__ == '__main__':
    main()
