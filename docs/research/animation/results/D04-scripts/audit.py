"""D04 M4 (SLIDE ignores the game's own travel, see C04): leg_check on every recipe in the repo (templates, tools/anim/recipes, research examples),
on four bodies, with today's hard stop and with A01's soft zone. Prints one line per recipe and body.
Run from the repository root: python3 -I docs/research/animation/results/D04-scripts/audit.py [--zone 0.02]"""
import os, sys, glob, json, io, contextlib, argparse
here = os.path.dirname(os.path.abspath(__file__)); sys.path.insert(0, here)
root = os.path.abspath(os.path.join(here, *(['..'] * 5)))
from leg_check import check

def recipes():
    pats = ['.claude/skills/animate-moves/templates/*.json', 'tools/anim/recipes/*.json',
            'docs/research/animation/results/*/*.json', 'docs/research/animation/results/*/*/*.json']
    out = []
    for p in pats:
        for f in sorted(glob.glob(os.path.join(root, p))):
            try:
                r = json.load(open(f))
            except Exception:
                continue
            if '/D04-example/' in f:
                continue      # this report's own examples are checked separately (M9)
            if isinstance(r, dict) and 'keys' in r and 'length' in r and isinstance(r['keys'], dict):
                out.append(f)
    return out

def main():
    ap = argparse.ArgumentParser(); ap.add_argument('--zone', type=float, default=0.0)
    ap.add_argument('--chars', default='welt,saber,gintoki,sonic')
    a = ap.parse_args()
    tot = {}
    print(f'{"recipe":34s} {"body":8s} {"maxwant":>7s} {"straight":>9s} {"snap":>4s} {"reach":>5s} {"miss_cm":>7s} {"sink":>4s} {"sink_cm":>7s} {"float":>5s} {"slide":>5s} {"slide_cm":>8s} {"kneestep":>8s}')
    for f in recipes():
        for c in a.chars.split(','):
            with contextlib.redirect_stdout(io.StringIO()):
                try:
                    s = check(f, c, a.zone, quiet=True)
                except Exception as e:
                    s = None
            if not s:
                continue
            name = os.path.relpath(f, root).replace('docs/research/animation/results/', 'res/').replace('.claude/skills/animate-moves/templates/', 'tpl/').replace('tools/anim/recipes/', 'rcp/')
            print(f'{name[-34:]:34s} {c:8s} {s["max_want"]*100:6.1f}% {s["straight"]:4d}/{s["frames"]:<4d} {s["snap"]:4d} {s["reach"]:5d} {s["worst_miss"]*100:7.1f} {s["sink"]:4d} {s["worst_sink"]*100:7.1f} {s["float"]:5d} {s["slide"]:5d} {s["slide_m"]*100:8.0f} {s["max_knee_step"]:8.1f}')
            t = tot.setdefault(c, dict(n=0, snapr=0, reachr=0, sinkr=0, floatr=0, slider=0, straight=0, frames=0))
            t['slider'] += s['slide'] >= 6
            t['n'] += 1; t['snapr'] += s['snap'] > 0; t['reachr'] += s['reach'] > 0; t['sinkr'] += s['sink'] > 0; t['floatr'] += s['float'] > 0
            t['straight'] += s['straight']; t['frames'] += s['frames']
    print()
    for c, t in tot.items():
        print(f'{c}: {t["n"]} recipes; with SNAP {t["snapr"]}, REACH {t["reachr"]}, SINK {t["sinkr"]}, FLOAT {t["floatr"]}, SLIDE on 6+ frames {t["slider"]}; legs over 98 % straight on {100*t["straight"]/t["frames"]:.0f} % of leg-frames')

if __name__ == '__main__':
    main()
