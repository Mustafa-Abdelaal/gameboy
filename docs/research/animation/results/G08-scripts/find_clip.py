"""G08: search the index. python -I find_clip.py <index.json ...> --kind kick --way up --limb R --high head --air --low --lean 20 --tips --travel --max-gap 0.5 [-n 5]
Each option adds a point when it matches; the best clips are listed with the reason. Only --kind and --role remove clips. --role attack (default) leaves out hit, stun and defeat clips, judged by name."""
import re, json, argparse
a = argparse.ArgumentParser(); a.add_argument('index', nargs='+'); a.add_argument('-n', type=int, default=5)
a.add_argument('--kind', choices=['arm swing', 'kick', 'step', 'still', 'slow']); a.add_argument('--limb', choices=['R', 'L', 'any'], default='any')
a.add_argument('--way', nargs='*', default=[]); a.add_argument('--high', choices=['overhead', 'head', 'chest', 'waist', 'knee', 'floor'])
for f in ('air', 'low', 'tips', 'travel', 'back', 'held', 'spin', 'wide'): a.add_argument('--' + f, action='store_true')
a.add_argument('--role', choices=['attack', 'reaction', 'any'], default='attack'); a.add_argument('--lean', type=int); a.add_argument('--max-gap', type=float); q = a.parse_args()
rows = []
for e in [e for f in q.index for e in json.load(open(f))]:
    if q.role != 'any' and (q.role == 'reaction') != bool(re.search(r'Hit_|HitReact|Die|Death|Stun|Break|Fall', e['id'])): continue
    for b in e['blows'] or [None]:
        kind = b['kind'] if b else 'still' if e['still_share'] >= .6 else 'slow'
        if q.kind and kind != q.kind: continue
        s, why = 0, []
        def add(ok, p, w):
            global s
            if ok: s += p; why.append(w)
        pose = b['pose'] if b else e['lowest']
        if b:
            add(q.limb != 'any' and b['limb'][0] == q.limb, 1, b['limb']); add(bool(q.way) and set(q.way) <= set(b['way']), 3, 'goes ' + ' and '.join(b['way']))
            add(q.high and q.high in (b['highest'], b['ends']), 2, f'{q.high} high'); add(q.held and b['hold'] >= .15, 1, f"held {b['hold']} s")
        add(q.air and pose['height'] == 'in the air', 3, 'in the air'); add(q.low and pose['drop'] > .25, 3, f"hips down {pose['drop']}"); add(q.wide and pose['feet'] > .6, 1, 'feet wide')
        add(q.lean is not None and abs(pose['lean'] - q.lean) <= 10, 2, f"lean {pose['lean']}"); add(q.tips and e['tilt'] > 75, 4, f"tips {e['tilt']}")
        add(q.spin and e['turn'] > 200, 2, f"turns {e['turn']}"); add(q.travel and e['travel'] > .8, 2, f"travels {e['travel']}"); add(q.back and e['forward'] < -.4, 3, f"goes back {e['forward']}")
        if q.max_gap is not None and e.get('end_gap') is not None: add(e['end_gap'] <= q.max_gap, 1, f"ends {e['end_gap']} from idle")
        rows.append((s, -(e['length']), e['id'], f"{b['contact']} s" if b else '-', ', '.join(why)))
full = (q.limb != 'any') + 3 * bool(q.way) + 2 * bool(q.high) + q.held + 3 * q.air + 3 * q.low + q.wide + 2 * (q.lean is not None) + 4 * q.tips + 2 * q.spin + 2 * q.travel + 3 * q.back + (q.max_gap is not None)
best = {}
for x in sorted(rows, reverse=True): best.setdefault(x[2], x)
for x in list(best.values())[:q.n]: print(f"{x[0]:>2}  {x[2]:<44} contact {x[3]:<7} {x[4]}")
top = max([x[0] for x in rows] or [0])
print(f'best {top} of {full} points, {len(best)} clips in the running:', 'NOTHING FITS' if top < .66 * full else 'look at these')
