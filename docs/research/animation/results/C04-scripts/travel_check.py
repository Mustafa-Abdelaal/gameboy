"""C04 travel check: does a recipe hide the game's own travel (the whole body moved by the battle)?

Usage, from the repository root:
  python3 -I docs/research/animation/results/C04-scripts/travel_check.py RECIPE.json \
      --travel START END METRES [EASE] [--travel ...] [--hidden START END]
Times are seconds inside the recipe. METRES is how far the game moves the fighter in that window
(negative = backwards). EASE is linear (default), in, out or inout, the same curves as the recipe keys.
--hidden marks frames where the fighter is invisible (a vanish), so jumps there are allowed.

It reports, at 60 frames a second:
  SLIDE  a foot is on the floor (its FootPos height under 0.02 m) while it moves faster than 0.2 m/s
         along the floor in the world (game travel + the recipe's own foot move). A01 rule 20.
  JUMP   the body moves more than 0.30 m in one frame while visible (A04 rule 21: needs cover).
  AIR    frames with both feet off the floor (travel there never shows as sliding).
Recipe keys are read with the same maths as tools/anim/lint_recipe.py."""
import sys, os, json, argparse
here = os.path.dirname(os.path.abspath(__file__))
root = os.path.abspath(os.path.join(here, '..', '..', '..', '..', '..'))
sys.path.insert(0, os.path.join(root, 'tools', 'anim'))
import lint_recipe as L

PLANT_M, SLIDE_MPS, JUMP_M = 0.02, 0.2, 0.30

def channel(recipe, name, base):
    keys = recipe['keys'].get(name)
    if not keys:
        return lambda t: base
    ks = [[float(k[0]), [float(x) for x in k[1:4]], k[4] if len(k) > 4 and isinstance(k[4], str) else None] for k in keys]
    if ks[0][0] > 0:
        ks.insert(0, [0.0, base, None])
    L_ = float(recipe['length'])
    if ks[-1][0] < L_ and not recipe.get('hold_end') and not recipe.get('loop'):
        ks.append([L_, base, 'inout'])
    interp = recipe.get('interp', 'eased')
    return lambda t: L.evaluate(ks, t, interp)

def main(argv=None):
    p = argparse.ArgumentParser()
    p.add_argument('recipe')
    p.add_argument('--travel', nargs='+', action='append', default=[], metavar='X')
    p.add_argument('--hidden', nargs=2, type=float, action='append', default=[])
    p.add_argument('--table', action='store_true', help='print every frame')
    a = p.parse_args(argv)
    r = json.load(open(a.recipe))
    n = int(round(float(r['length']) * 60)) + 1
    trav = []
    for t in a.travel:
        s, e, m = float(t[0]), float(t[1]), float(t[2]); ease = t[3] if len(t) > 3 else 'linear'
        trav.append((s, e, m, ease))
    def game(t):
        x = 0.0
        for s, e, m, ease in trav:
            if t >= e: x += m
            elif t > s: x += m * L.ease_amount(ease, (t - s) / (e - s))
        return x
    feet = {side: channel(r, side + '_FootPos', [0.0, 0.0, 0.0]) for side in ('L', 'R')}
    hidden = lambda t: any(s <= t <= e for s, e in a.hidden)
    slide, jumps, air = [], [], 0
    prev = None
    for i in range(n):
        t = i / 60.0
        g = game(t)
        pos = {s: f(t) for s, f in feet.items()}
        if prev is not None:
            pg, ppos = prev
            if abs(g - pg) > JUMP_M and not hidden(t):
                jumps.append((i, g - pg))
            for s in pos:
                planted = pos[s][1] < PLANT_M and ppos[s][1] < PLANT_M
                dx = pos[s][0] - ppos[s][0]; dz = (pos[s][2] - ppos[s][2]) + (g - pg)
                v = (dx * dx + dz * dz) ** 0.5 * 60
                if planted and v > SLIDE_MPS and not hidden(t):
                    slide.append((i, s, v))
        if all(pos[s][1] >= PLANT_M for s in pos):
            air += 1
        if a.table:
            print(f'f{i:3}  game {g:6.2f} m  ' + '  '.join(f'{s} y{pos[s][1]:5.2f}' for s in pos) + ('  hidden' if hidden(t) else ''))
        prev = (g, pos)
    for i, s, v in slide[:12]:
        print(f'SLIDE frame {i}: {s} foot on the floor moves {v:.1f} m/s. Fix: lift the foot (FootPos y 0.03 or more) or move the body only while both feet are up.')
    if len(slide) > 12: print(f'SLIDE ... {len(slide) - 12} more frames')
    for i, d in jumps[:12]:
        print(f'JUMP  frame {i}: the body moves {abs(d):.2f} m in one frame. Fix: spread the travel over more frames, or cover it (afterimages, a vanish with --hidden).')
    if len(jumps) > 12: print(f'JUMP  ... {len(jumps) - 12} more frames')
    total = sum(m for _, _, m, _ in trav)
    print(f'{"PASS" if not slide else "FAIL"}  {os.path.basename(a.recipe)}: {n} frames, game travel {total:+.2f} m, '
          f'{len(slide)} sliding frames, {len(jumps)} frames over {JUMP_M} m, {air} frames with both feet up')
    return 1 if slide else 0

if __name__ == '__main__':
    sys.exit(main())
