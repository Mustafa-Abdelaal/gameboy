"""C05: measure entrance, victory, defeat and death clips in the project's own animation libraries.
Usage: python3 -I moments.py <lib.res> <clip> [<clip> ...]   (prints one JSON line per clip)
All frame numbers are at 60 frames per second."""
import sys, os, json, math
sys.path.insert(0, os.path.dirname(os.path.abspath(__file__)))
import godot_res as g
import b01measure as m
MOVE = 0.5    # deg per 60 fps frame on the fastest main bone counts as "moving" (guess, as B01's 0.3 near-hold)
def per60(times, sp):
    # speeds per sample -> per 1/60 s
    out = [0.0]
    for i in range(1, len(times)):
        dt = max(times[i] - times[i-1], 1e-6) * 60
        out.append(sp[i] / dt)
    return out
def analyse(props, name):
    bones, hp = m.load_clip(props)
    if 'Hips' not in bones: return None
    times = bones['Hips'][0]; N = len(times)
    L = props.get('length', times[-1])
    sp = {b: per60(times, m.speeds(q)) for b, (t, q) in bones.items() if len(q) == N and b in m.MAIN}
    main = [max(sp[b][i] for b in sp) for i in range(N)]
    fr = [round(t*60) for t in times]
    moving = [x > MOVE for x in main]
    last = max([i for i in range(N) if moving[i]] or [0])
    first = min([i for i in range(N) if moving[i]] or [0])
    # middle holds: runs of still samples between first and last movement, >= 6 frames
    holds = []; s = None
    for i in range(first, last+1):
        if not moving[i]:
            s = i if s is None else s
        elif s is not None:
            if fr[i-1]-fr[s] >= 6: holds.append((fr[s], fr[i-1]))
            s = None
    # secondary motion in the final hold
    sec = [b for b in bones if m.classify(b) in ('hair', 'cloth') and len(bones[b][1]) == N]
    secmov = None
    if sec and last < N-2:
        ss = {b: per60(times, m.speeds(bones[b][1])) for b in sec}
        tail = range(last+1, N)
        secmov = round(sum(max(ss[b][i] for b in sec) for i in tail)/len(tail), 2)
    # chest breathing in final hold
    chest = None
    for b in ('UpperChest', 'Chest', 'Spine'):
        if b in bones and last < N-2:
            q = bones[b][1][last+1:]
            chest = round(max(m.ang(q[0], x) for x in q), 2); break
    hy = None
    if hp:
        ys = [p[1] for p in hp[1]]
        hy = (round(ys[0], 2), round(min(ys), 2), round(ys[-1], 2))
    top = max(range(N), key=lambda i: main[i])
    return dict(clip=name, frames=round(L*60), loop=props.get('loop_mode', 0), first_move=fr[first], settle=fr[last],
                end_hold=round(L*60)-fr[last], mid_holds=holds, peak=round(main[top], 1), peak_at=fr[top],
                secondary_in_hold=secmov, chest_drift_in_hold=chest, hips_y_start_min_end=hy)
if __name__ == '__main__':
    lib = g.animations(sys.argv[1])
    for n in sys.argv[2:]:
        if n in lib:
            print(json.dumps(analyse(lib[n], n)))
