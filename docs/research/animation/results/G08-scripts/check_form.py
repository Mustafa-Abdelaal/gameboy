"""G08: check a filled move form before anything is built.  python3 -I check_form.py <file.md or .txt> [...]
Reads every ```form block. Frames are 60 a second; frame 0 is the main contact. Prints FAIL (must fix) and WARN (look again)."""
import sys, re
VERB = dict(ready=(6, 60), gather=(8, 40), wait=(6, 30), run=(16, 90), pounce=(6, 20), vanish=(2, 10), strike=(3, 8), follow=(6, 16), hold=(10, 60), rise=(8, 30),
            air=(4, 60), fall=(8, 40), land=(3, 12), home=(20, 60), draw=(6, 30), sheathe=(16, 60), cast=(12, 60),
            gesture=(12, 60), toss=(6, 14), step=(10, 24), hover=(12, 200), settle=(20, 60))
FOE = dict(stand=(1, 400), notice=(6, 30), sway=(8, 24), duck=(8, 24), hop_back=(11, 24), brace=(6, 40), unaware=(6, 60), jolt=(4, 30), launch=(12, 32), hang=(4, 24), fly=(14, 40), tumble=(10, 40),
           skid=(8, 30), lie=(10, 400), stagger=(30, 90), recover=(16, 70), dissolve=(20, 60),
           receive=(8, 40), power_up=(20, 80))          # the last two are for an ally
EVADE = ('sway', 'duck', 'hop_back')
LIST = dict(lead='R_hand L_hand both_hands R_finger L_finger R_foot L_foot blade body head none'.split(), way='forward back up down left right up_forward down_forward left_forward right_forward none'.split(),
            stance='upright bent deep kneel air lying'.split(), lean='back none slight lean deep flat'.split(), feet='planted step_L step_R run off_floor hidden slide'.split(),
            speed='build even burst brake drift ease rise fall freeze'.split())
SPEED_OK = dict(strike=('burst',), wait=('drift',), hold=('drift',), vanish=('even',), pounce=('even',), rise=('rise',), fall=('fall',), follow=('brake',), home=('ease',), run=('even',), gather=('build', 'ease'), settle=('ease',), hover=('drift', 'ease'), toss=('burst', 'ease'))
# Optional lanes: letter -> (number of fields, {field number: allowed words}). The first field is always start>end.
LANE = dict(F=(4, {1: 'neutral half_smile grin wide_smile focused cold angry pain surprised'.split(), 2: 'target hand prop ally up down camera closed'.split()}),
            H=(3, {1: 'relaxed open claw fist point flick pinch cup flat grip'.split(), 2: 'relaxed open claw fist point flick pinch cup flat grip'.split()}),
            P=(6, {2: 'appear grow rattle spin held fly open hover lock burst fade'.split(), 3: 'R_hand L_hand between_hands straight low_arc high_arc above_target around_target on_target floor behind_hero'.split()}),
            V=(5, {}), M=(5, {1: 'neutral hand shoulder low_wide wide target face behind high'.split(), 2: 'still push pull follow whip orbit cut return shake'.split()}),
            W=(3, {}), T=(3, {}), D=(3, {}))
HEAD = 'MOVE HERO KIND TARGET SENTENCE FEEL REFERENCE MUST_READ_AS MUST_NOT WEAPON COLOUR'.split()
KIND = dict(basic=(90, 180), light=(120, 240), heavy=(120, 240), followup=(120, 240), ultimate=(300, 480))      # owner's guideline; a character may break it
LEVEL = 'none L1 L2 L3 L4'.split()

def check(text):
    out, head, rows = [], {}, {k: [] for k in 'AECGFHPVMWTD'}
    bad = lambda s: out.append('FAIL ' + s); warn = lambda s: out.append('WARN ' + s)
    for line in text.splitlines():
        m = re.match(r'([A-Z_]+):\s*(.*)', line)
        if m: head[m[1]] = m[2]; continue
        c = [x.strip() for x in line.split('|')]
        if c[0] in rows and len(c) > 2: rows[c[0]].append(c[1:])
    for h in HEAD:
        if not head.get(h): bad(f'{h} is empty')
    if head.get('KIND') not in KIND: bad('KIND must be one of ' + ' '.join(KIND))
    span = lambda r: tuple(int(x) for x in r[0].split('>'))
    for who, verbs, col in (('A', VERB, None), ('E', FOE, None)):
        last = None
        for r in rows[who]:
            a, b = span(r); verb = r[1]; tag = f'{who} {r[0]} {verb}'
            if verb not in verbs: bad(f'{tag}: verb not in the list'); continue
            lo, hi = verbs[verb]
            if not lo <= b - a <= hi: bad(f'{tag}: {b - a} frames, allowed {lo} to {hi}')
            if last is not None and a != last: bad(f'{tag}: starts at {a}, the row above ends at {last}')
            last = b
            if who == 'A':
                if len(r) != 10: bad(f'{tag}: {len(r)} fields, needs 10'); continue
                for k, v in zip(('lead', 'way', 'stance', 'lean', 'feet', 'speed'), r[2:8]):
                    if v not in LIST[k]: bad(f'{tag}: {k} "{v}" not in the list')
                if verb in SPEED_OK and r[7] not in SPEED_OK[verb]: bad(f'{tag}: speed must be {" or ".join(SPEED_OK[verb])}')
                if verb in ('pounce', 'rise', 'air', 'fall') and r[6] not in ('off_floor', 'hidden'): bad(f'{tag}: feet must be off_floor')
                if not r[8]: bad(f'{tag}: pose sentence empty')
    A, E = rows['A'], rows['E']
    if not A or not E or not rows['C'] or any(x.startswith('FAIL') and 'KIND' in x for x in out): bad('needs a KIND and A, E and C rows'); return out
    if span(A[0])[0] != span(E[0])[0] or span(A[-1])[1] != span(E[-1])[1]: bad('attacker and enemy rows must start and end on the same frames')
    strikes = [span(r) for r in A if r[1] in ('strike', 'toss')]; seen = []
    for c in rows['C']:                     # frame | what touches | where | hit, miss, give or release | gap m | level | freeze or - | effect | sound
        if len(c) != 9: bad(f'C {c[0]}: {len(c)} fields, needs 9'); continue
        f, kind, gap, lv = int(c[0]), c[3], float(c[4]), c[5]; seen.append(kind)
        if kind not in ('hit', 'miss', 'give', 'release'): bad(f'C {f}: kind must be hit, miss, give or release')
        flown = [r for r in rows['P'] if len(r) > 2 and r[1] == c[1] and r[2] in ('fly', 'lock') and span(r)[1] == f]
        prop = c[1] not in LIST['lead']
        if prop and not flown: bad(f'C {f}: no P row brings "{c[1]}" to the target on this frame')
        if kind == 'release' and not any(len(r) > 2 and r[1] == c[2] and r[2] == 'fly' and span(r)[0] == f for r in rows['P']): bad(f'C {f}: no P row starts to fly on this frame')
        if not prop and not any(a <= f <= b for a, b in strikes) and not any(r[1] == 'vanish' and span(r)[0] <= f <= span(r)[1] + 24 for r in A): bad(f'C {f}: no strike or vanish row covers this frame')
        lead = [r[2] for r in A if r[1] in ('strike', 'toss') and span(r)[0] <= f <= span(r)[1] and len(r) > 2]
        if lead and not prop and lead[0] != c[1]: bad(f'C {f}: touches with {c[1]}, but the strike row leads with {lead[0]}')
        if lv not in LEVEL: bad(f'C {f}: level must be one of {" ".join(LEVEL)}')
        now = [r for r in E if span(r)[0] <= f < span(r)[1]]
        if kind == 'hit':
            if gap > .05: bad(f'C {f}: a hit needs a gap of 0.05 m or less')
            if not any(span(r)[0] == f and r[1] in ('jolt', 'launch', 'fly', 'stagger', 'tumble', 'skid') for r in E): bad(f'C {f}: no enemy reaction row starts on this frame')
        elif kind == 'give':
            if not any(span(r)[0] == f and r[1] in ('receive', 'power_up') for r in E): bad(f'C {f}: the ally needs a receive or power_up row that starts on this frame')
        elif kind == 'miss':
            if not .08 <= gap <= .25: bad(f'C {f}: a miss needs a gap of 0.08 to 0.25 m')
            if not now or now[0][1] not in EVADE or not 3 <= f - span(now[0])[0] <= 10: bad(f'C {f}: the enemy must start an evade 3 to 10 frames before a miss')
            if lv != 'none': bad(f'C {f}: a miss has level none')
    if not {'hit', 'give'} & set(seen): bad('no hit or give in the C rows')
    hitf = [int(c[0]) for c in rows['C'] if c[3] in ('hit', 'give')]
    if 0 not in hitf: bad('the main hit must be frame 0')
    lvs = [LEVEL.index(c[5]) for c in rows['C'] if c[3] == 'hit' and c[5] in LEVEL]
    if lvs and lvs[-1] < max(lvs): warn('the last hit is not the strongest')
    first = min(hitf) if hitf else 0
    for r in E:
        if r[1] in ('jolt', 'launch', 'fly', 'stagger', 'skid', 'lie', 'tumble') and span(r)[0] < first: bad(f'E {r[0]} {r[1]}: reacts before the first hit')
    G = [(int(g[0]), float(g[1]), float(g[2]), float(g[3])) for g in rows['G']]                 # frame | hero x | enemy x | enemy height, then hero height
    H = [float(g[4]) for g in rows['G']]
    for (f0, x0, e0, y0), (f1, x1, e1, y1), h0, h1 in zip(G, G[1:], H, H[1:]):
        n = max(f1 - f0, 1); hid = any(r[6] == 'hidden' and span(r)[0] <= f0 and span(r)[1] >= f1 for r in A if len(r) > 6)
        s = max(abs(x1 - x0), abs(h1 - h0)) / n
        if s > .30 and not hid: bad(f'G {f0}>{f1}: the hero moves {s:.2f} m a frame, limit 0.30')
        if max(abs(e1 - e0), abs(y1 - y0)) / n > .30: bad(f'G {f0}>{f1}: the enemy moves too fast')
        if abs(x1 - x0) > .02:
            for r in A:
                a, b = span(r)
                if len(r) > 6 and a < f1 and b > f0 and r[6] == 'planted': bad(f'G {f0}>{f1}: the hero travels while "{r[1]}" has planted feet')
    a0, z0 = span(A[0])[0], span(A[-1])[1]
    for k, (n, words) in LANE.items():
        for r in rows[k]:
            if len(r) != n: bad(f'{k} {r[0]}: {len(r)} fields, needs {n}'); continue
            for i, ok in words.items():
                if r[i] not in ok: bad(f'{k} {r[0]}: "{r[i]}" not in the list')
            if span(r)[0] < a0 or span(r)[0] > z0: bad(f'{k} {r[0]}: starts outside the move')
    if head['KIND'] in ('basic', 'light', 'heavy', 'followup') and len(rows['M']) > 4: warn('more than 4 camera rows; normal moves use little camera work')
    freeze = sum(int(c[6]) if c[6] != '-' else (0, 6, 12, 20, 16)[LEVEL.index(c[5])] for c in rows['C'] if len(c) == 9 and c[5] in LEVEL)
    total = z0 - a0 + freeze
    if head.get('KIND') in KIND and not KIND[head['KIND']][0] <= total <= KIND[head['KIND']][1]: warn(f'{total / 60:.1f} s is outside the usual {KIND[head["KIND"]][0] / 60:.1f} to {KIND[head["KIND"]][1] / 60:.1f} s for {head["KIND"]}')
    for a, b in zip(A, A[1:]):
        if a[1] == 'gather' and b[1] == 'strike': warn(f'A {b[0]}: no wait between gather and strike')
    if len(head.get('MUST_READ_AS', '').split(';')) > 3: bad('MUST_READ_AS: 3 things at most')
    out.append(f'{total} frames = {total / 60:.2f} s with {freeze} frozen, {len(A)} hero beats, {len(E)} enemy beats, {len(hitf)} hits')
    return out

if __name__ == '__main__':
    worst = 0
    for f in sys.argv[1:]:
        for i, t in enumerate(re.findall(r'```form\n(.*?)```', open(f, encoding='utf-8').read(), re.S), 1):
            r = check(t); worst |= any(x.startswith('FAIL') for x in r); name = re.search(r'MOVE:\s*(\S+)', t); print(f'== {name[1] if name else i}'); print('\n'.join(r))
    sys.exit(worst)
