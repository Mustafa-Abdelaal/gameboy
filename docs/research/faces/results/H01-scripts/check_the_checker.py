"""Does the checker catch bad faces, and does a beat cut off half-way start the next one without a jump?"""
import json, sys, os, copy; sys.path.insert(0, os.path.dirname(os.path.abspath(__file__)))
import face_beat as F
B = {b['beat']: b for b in json.load(open(sys.argv[1]))['beats']}
def bad(name, f):
    b = copy.deepcopy(B['smile']); f(b); b['beat'] = name; r = F.check(b); print(f"{'caught' if r else 'MISSED'}: {name}: {r[0] if r else ''}")
def all_five(b):
    for p in b['parts']: p['keys'] = [[0, 0], [5, p['keys'][1][1]], [84, p['keys'][1][1]], [89, 0]]
bad('today, 5 frames, all together', all_five)
bad('straight line', lambda b: b['parts'][0].update(ease='linear'))
bad('held too short', lambda b: (b.update(hold=[27, 35]), [p['keys'].__setitem__(2, [35, p['keys'][2][1]]) or p['keys'].__setitem__(3, [50, 0]) for p in b['parts']]))
bad('dead hold', lambda b: (b.pop('drift'), b.update(hold=[20, 84], blink_at=[], head=[[0, 0, 0, 0]])))
bad('mouth 20 frames late', lambda b: b['parts'][3].update(keys=[[20, 0], [44, .9], [86, .9], [116, 0]]))
print('\nCut off at every frame and sent to every other beat: biggest one-frame step on any shape (weight), first 3 frames')
worst = (0,)
for a in B.values():
    for c in B.values():
        if a is c or c.get('snap'): continue
        for f in range(0, a['length'], 3):
            now = {k: v for k, v in F.sample(a, f)[0].items() if 'eye_shut' not in k}; p = now
            for x in range(1, 4):
                w = F.sample(c, x, now)[0]
                m = max((abs(w.get(k, 0)-p.get(k, 0)), k) for k in set(w)|set(p) if 'eye_shut' not in k)
                if m[0] > worst[0]: worst = (m[0], m[1], a['beat'], f, c['beat'], x)
                p = w
print(worst)
