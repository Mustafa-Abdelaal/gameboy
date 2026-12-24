"""H01: plays and checks face beats. Standard library only.

  python3 face_beat.py check beats.json      -> does every beat keep the H01 rules?
  python3 face_beat.py show  beats.json smile -> weights on every 4th frame

A beat: { "beat", "length", "hold": [first, last], "parts": [ {"part", "shape", "keys": [[frame, weight], ...], "ease"} ],
          "gaze": [[frame, left, up]], "head": [[frame, nod, turn, tilt]], "blink_at": [frame], "drift": {...} }
frame = 60 a second. The weight "now" on a first key means "whatever the face shows when the beat starts".
ease: "in_out" (slow, fast, slow; the default), "out" (fast, then slow), "step" (jumps on the later key)."""
import json, math, sys

EASE = {'in_out': lambda x: x*x*(3-2*x), 'out': lambda x: 1-(1-x)**2, 'step': lambda x: 1.0 if x >= 1 else 0.0}

def at(keys, f, ease='in_out', now=0.0):
    k = [[a[0], *[now if v == 'now' else v for v in a[1:]]] for a in keys]
    if f <= k[0][0]: return k[0][1:]
    for a, b in zip(k, k[1:]):
        if f < b[0]:
            x = EASE[ease]((f-a[0])/(b[0]-a[0]))
            return [p+(q-p)*x for p, q in zip(a[1:], b[1:])]
    return k[-1][1:]

def blink(f, start):                       # 3 to shut, 1 shut, 4 to open (settled by D02)
    return at([[start, 0], [start+3, 1], [start+4, 1], [start+8, 0]], f)[0]

def sample(beat, f, now=None):
    """-> weights, gaze (left, up), head (nod, turn, tilt). now = the weights shown when the beat started."""
    now = now or {}; w = {}
    for s, v in now.items():               # a shape the beat does not name leaves over 16 frames
        if v and s not in {p['shape'] for p in beat['parts']}: w[s] = at([[0, v], [16, 0]], f)[0]
    for p in beat['parts']: w[p['shape']] = at(p['keys'], f, p.get('ease', 'in_out'), now.get(p['shape'], 0.0))[0]
    d = beat.get('drift'); a, z = beat['hold']
    if d and a <= f <= z:                  # small swell of the held shapes, fading in and out so nothing jumps
        g = min(1, (f-a)/12, (z-f)/12)
        for s in d['shapes']: w[s] *= 1-d['amount']*g*(0.5-0.5*math.cos(2*math.pi*(f-a)/d['every']))
    b = max([blink(f, s) for s in beat.get('blink_at', [])] or [0])
    if b:
        for s in list(w):
            if s.startswith('Eye_') and 'Wink' not in s: w[s] *= 1-b
        for s in 'LR': w['Eye_WinkB_'+s] = max(w.get('Eye_WinkB_'+s, 0), b)
    for s in 'LR': w['eye_shut_'+s.lower()] = 1.0 if sum(v for k, v in w.items() if k.startswith('Eye_Wink') and k.endswith('_'+s)) >= .95 else 0.0
    return w, at(beat.get('gaze', [[0, 0, 0]]), f), at(beat.get('head', [[0, 0, 0, 0]]), f)

def today(target, f, now=None):
    """The game on 24 Dec 2026: every shape together, straight line, 0.08 s = 4.8 frames."""
    now = now or {}; x = min(1, max(0, f/4.8))
    w = {s: now.get(s, 0)+(target.get(s, 0)-now.get(s, 0))*x for s in set(now)|set(target)}
    for s in ('eye_shut_l', 'eye_shut_r'): w[s] = 1.0 if w.get(s, 0) >= .95 else 0.0
    return w

def first_move(p, now=0.0):
    k = [[a[0], now if a[1] == 'now' else a[1]] for a in p['keys']]
    for a, b in zip(k, k[1:]):
        if a[1] != b[1]: return a[0], b[0], abs(b[1]-a[1])

def readable(b):
    """How many frames the face can be read: every part's strongest shape is at half its size or more."""
    top = {}
    for p in b['parts']:
        m = max(abs(v) for _, v in p['keys'] if v != 'now')
        if m > top.get(p['part'], (0,))[0]: top[p['part']] = (m, p['keys'], p.get('ease', 'in_out'))
    # parts that come and go inside the beat (a shut-eye rest, a sigh) do not count
    t = {k: v for k, v in top.items() if abs(at(v[1], sum(b['hold'])/2, v[2])[0]) >= v[0]/2}
    return sum(all(abs(at(k, f, e)[0]) >= m/2 for m, k, e in t.values()) for f in range(b['length']+1))

def check(b):
    bad = []; say = lambda m: bad.append(f"{b['beat']}: {m}"); snap = b.get('snap', False)
    st = {}
    for p in b['parts']:
        k = p['keys']
        if any(y[0] <= x[0] for x, y in zip(k, k[1:])): say(p['shape']+' keys out of order')
        if k[-1][0] > b['length']: say(p['shape']+' has a key after the end')
        if p.get('ease', 'in_out') not in EASE: say(p['shape']+' uses an unknown ease (a straight line is not allowed)')
        m = first_move(p)
        if m: st.setdefault(p['part'], []).append(m)
    if bad: return bad                     # the rest needs keys that can be played
    if not snap:
        for part, ms in st.items():
            for s, e, d in ms:
                if d >= .3 and e-s < 6: say(f'{part} changes in {e-s} frames: under 6 reads as a cut')
        lead = min(m[0] for ms in st.values() for m in ms if m[2] >= .3)
        firsts = {part: min(m[0] for m in ms) for part, ms in st.items()}
        if len(set(firsts.values())) < 2 and b.get('family') != 'surprise': say('every part starts on the same frame')
        if max(firsts.values())-lead > 12 and not b.get('slow'): say('parts start more than 12 frames apart: reads as two faces')
    a, z = b['hold']; r = readable(b)
    if z-a < 12: say(f'held {z-a} frames: nobody can read it (12 is the floor)')
    if r < 30 and not b.get('leads_on'): say(f'readable for {r} frames: 30 is the working minimum')
    d = b.get('drift')
    if d and not (0 < d['amount'] <= .08 and d['every'] >= 60): say('drift too big or too quick')
    if z-a >= 60 and not (d or len(b.get('head', [])) > 2 or b.get('blink_at') or b.get('freeze')): say('nothing moves in a hold of a second or more')
    for g in ('head',):
        for x in b.get(g, []):
            if any(abs(v) > 12 for v in x[1:]): say(g+' over 12 degrees')
    prev = None
    for f in range(b['length']+1):
        w = sample(b, f)[0]
        if prev and not snap:
            for s in w:
                if 'WinkB' in s or 'eye_shut' in s: continue
                if s.startswith('Eye_') and any(x <= f <= x+8 for x in b.get('blink_at', [])): continue
                full = max([1]+[abs(v) for p in b['parts'] if p['shape'] == s for _, v in p['keys'] if v != 'now'])
                if abs(w[s]-prev.get(s, 0)) > .3*full: say(f'{s} jumps {abs(w[s]-prev.get(s,0)):.2f} on frame {f}'); break
        prev = w
    return bad

if __name__ == '__main__':
    doc = json.load(open(sys.argv[2]))
    if sys.argv[1] == 'check':
        bad = [m for b in doc['beats'] for m in check(b)]
        print('\n'.join(bad) or f"OK: {len(doc['beats'])} beats keep the rules"); sys.exit(bool(bad))
    b = next(x for x in doc['beats'] if x['beat'] == sys.argv[3])
    for f in range(0, b['length']+1, 4):
        w, g, h = sample(b, f); print(f, {k: round(v, 2) for k, v in w.items() if v}, 'gaze', [round(v, 1) for v in g], 'head', [round(v, 1) for v in h])
