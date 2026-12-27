"""Check a filled move form before anything is built (tools/anim/move.sh <id> form <Name>).
Reads every ```form block. Frames are 60 a second; frame 0 is the main contact. Prints FAIL (must fix) and WARN (look again)."""
import json
import os
import re

import reading
import travel

LIMITS = json.load(open(os.path.join(os.path.dirname(os.path.abspath(__file__)), "move_limits.json"), encoding="utf-8"))
CONTACT, QUICK = LIMITS["contact"], LIMITS["quick"]
EXCEPT = ("hits", "end")      # what an X row may let through
VERB = dict(ready=(6, 60), gather=(8, 40), wait=(6, 30), walk=(20, 90), run=(16, 90), pounce=(6, 20), vanish=(2, 10), strike=(3, 8), follow=(6, 16), hold=(10, 90), rise=(8, 30),
            air=(4, 60), fall=(8, 40), land=(3, 12), home=(20, 60), draw=(6, 60), sheathe=(16, 60), cast=(12, 90),
            gesture=(12, 60), toss=(6, 14), step=(10, 24), hover=(12, 200), settle=(20, 60))
FOE = dict(stand=(1, 400), notice=(6, 30), sway=(8, 24), duck=(8, 24), hop_back=(11, 24), brace=(6, 60), unaware=(6, 60), jolt=(4, 30), launch=(12, 32), hang=(4, 24), fly=(14, 40), tumble=(10, 40),
           skid=(8, 30), lie=(10, 400), stagger=(30, 90), recover=(16, 70), dissolve=(20, 60),
           receive=(8, 40), power_up=(20, 80))          # the last two are for an ally
EVADE = ('sway', 'duck', 'hop_back')
LIST = dict(lead='R_hand L_hand both_hands R_finger L_finger R_foot L_foot blade body head none'.split(), way='forward back up down left right up_forward down_forward left_forward right_forward none'.split(),
            stance='upright bent deep kneel air lying'.split(), lean='back none slight lean deep flat'.split(), feet='planted step_L step_R run off_floor hidden slide'.split(),
            speed='build even burst brake drift ease rise fall freeze'.split())
SPEED_OK = dict(strike=('burst',), wait=('drift',), hold=('drift',), vanish=('even',), pounce=('even',), rise=('rise',), fall=('fall',), follow=('brake',), home=('ease',), walk=('even',), run=('even',), gather=('build', 'ease'), settle=('ease',), hover=('drift', 'ease'), toss=('burst', 'ease'))
# Optional lanes: letter -> (number of fields, {field number: allowed words}). The first field is always start>end.
LANE = dict(F=(4, {1: 'neutral half_smile grin wide_smile focused cold angry pain surprised innocent blink smug oh pleased comic_pause effort calm_menace relief determined wink'.split(), 2: 'target hand prop ally up down camera closed away ahead'.split()}),
            H=(3, {1: 'relaxed open claw fist point flick pinch cup flat grip'.split(), 2: 'relaxed open claw fist point flick pinch cup flat grip'.split()}),
            P=(6, {2: 'appear grow rattle spin held fly open hover lock burst fade'.split(), 3: 'R_hand L_hand between_hands straight low_arc high_arc drift_off above_target around_target on_target floor behind_hero beside_hero front_of_target above_hero'.split()}),
            V=(5, {}), M=(5, {1: 'neutral hand shoulder low_wide wide target face behind high'.split(), 2: 'still push pull follow whip orbit cut return shake'.split()}),
            K=(5, {1: 'stay go rush leap blink'.split(), 2: 'home front_of_target behind_target above_target between_enemies front_of_hero beside_hero'.split()}),      # the companion (CompanionPath)
            W=(3, {}), T=(3, {}), D=(3, {}))
HEAD = 'MOVE HERO KIND TARGET SENTENCE FEEL REFERENCE MUST_READ_AS MUST_NOT WEAPON COLOUR'.split()
KIND = dict(basic=(90, 180), light=(120, 240), heavy=(120, 240), followup=(120, 240), buff=(120, 240), ultimate=(300, 480))      # owner's guideline; a character may break it
LEVEL = 'none L1 L2 L3 L4'.split()

FRAMES = re.compile(r'-?\d+>-?\d+$')
NUMBER = re.compile(r'-?\d+(\.\d+)?$')
WHOLE = re.compile(r'-?\d+$')


def forms(path):
    """The form texts in a file (each fenced block that starts with ```form)."""
    with open(path, encoding='utf-8') as f:
        return re.findall(r'```form\n(.*?)```', f.read(), re.S)


def parse(text):
    """-> (top lines {name: text}, rows {lane letter: [[field, ...], ...]})"""
    head, rows = {}, {k: [] for k in 'AECGFHPKVMWTDNX'}
    for line in text.splitlines():
        m = re.match(r'([A-Z_]+):\s*(.*)', line)
        if m: head[m[1]] = m[2]; continue
        c = [x.strip() for x in line.split('|')]
        if c[0] in rows and len(c) > 2: rows[c[0]].append(c[1:])
    return head, rows


def shape(rows):
    """Rows whose frames or numbers cannot be read; the other checks need them."""
    bad = []
    for k, lines in rows.items():
        for r in lines:
            if k == 'X':
                if r[0] not in EXCEPT or len(r) != 2 or len(r[1].split()) < 3: bad.append(f'FAIL X {r[0]}: write "X | {" or ".join(EXCEPT)} | the reason in a few words"')
                continue
            where = f'FAIL {k} {r[0]}: '
            if k == 'N':
                if not WHOLE.match(r[0]) or len(r) != 3 or not re.match(r'\w+$', r[1]): bad.append(where + 'write "N | frame | sound name | what it is", like "N | -30 | alice_vo_heavy_oh | ...Oh."')
                continue
            if k in 'CG':
                if not WHOLE.match(r[0]): bad.append(where + 'the first field is one whole frame number, like -14')
                if k == 'G' and (len(r) != 5 or not all(NUMBER.match(x) for x in r[1:])): bad.append(where + 'needs 4 numbers: hero x, enemy x, enemy height, hero height')
                if k == 'C' and len(r) == 9 and not (NUMBER.match(r[4]) and (r[6] == '-' or WHOLE.match(r[6]))): bad.append(where + 'gap is metres like 0.00; freeze is whole frames or -')
            elif not FRAMES.match(r[0]): bad.append(where + 'frames are written start>end, like -42>-36')
            elif int(r[0].split('>')[0]) >= int(r[0].split('>')[1]): bad.append(where + 'the end must be later than the start')
    return bad


def unseen(A, frame, span):
    """The hit shows during a vanish, or while he still stands where he came back (the late wound): no way home or second vanish yet."""
    for i, r in enumerate(A):
        if r[1] == 'vanish' and span(r)[0] <= frame <= span(r)[1] + CONTACT['vanish_late']:
            after = [x[1] for x in A[i + 1:] if span(x)[0] < frame]
            if not {'vanish', 'home', 'settle', 'ready', 'run', 'walk', 'step'} & set(after): return True
    return False


def flurry(head, rows):
    """A run of very fast hits, only when the head says `FLURRY: first>last`. -> (their frames, [fault]); no frames while there is a fault"""
    if 'FLURRY' not in head: return set(), []
    F, out = LIMITS["flurry"], []
    said = re.fullmatch(r'(-?\d+)\s*>\s*(-?\d+)', head['FLURRY'])
    if not said or int(said[1]) >= int(said[2]): return set(), ['FLURRY: written `FLURRY: first>last`, the frames of the first and last quick hit, like -48>-12']
    a, b = int(said[1]), int(said[2])
    hits = sorted((int(c[0]), c) for c in rows['C'] if len(c) == 9 and c[3] == 'hit' and c[5] in LEVEL)
    run = [(f, c) for f, c in hits if a <= f <= b]
    after = [(f, c) for f, c in hits if f > b]
    frames = [f for f, _ in run]
    if head.get('KIND') not in F["kinds"]: out.append(f'FLURRY: only for {", ".join(F["kinds"])}')
    if not frames or frames[0] != a or frames[-1] != b: out.append(f'FLURRY {a}>{b}: a hit C row must stand on {a} and on {b}')
    if len(run) < F["hits"]: out.append(f'FLURRY {a}>{b}: {len(run)} hits, a flurry has {F["hits"]} or more')
    lo, hi = F["gap"]
    for f0, f1 in zip(frames, frames[1:]):
        if not lo <= f1 - f0 <= hi: out.append(f'C {f1}: {f1 - f0} frames after the hit before; in a flurry hits are {lo} to {hi} frames apart')
    for f, c in run:
        if c[6] != '0': out.append(f'C {f}: a hit of the flurry has no freeze. FIX: write 0 in the freeze field')
        if 'IMPACT_DRAWING' in c[7]: out.append(f'C {f}: a hit of the flurry has no IMPACT_DRAWING, it belongs to the main hit')
    if [f for f, _ in after] != [0]: out.append(f'FLURRY {a}>{b}: after the run comes one hit only, the main one at 0')
    else:
        if -b < F["pause"]: out.append(f'FLURRY {a}>{b}: {-b} frames of stop before the main hit, it needs {F["pause"]}')
        if run and LEVEL.index(after[0][1][5]) <= max(LEVEL.index(c[5]) for _, c in run): out.append('C 0: the main hit after a flurry is stronger than every hit of it (a higher level)')
    return (set() if out else set(frames)), out


def quick(head, rows, hits, span, run=()):
    """The owner's rule for new moves: a light hits several times, a heavy once, and a basic or light is over right after the last hit. -> [(FAIL or WARN, text)]"""
    kind = head['KIND']
    let = {r[0] for r in rows.get('X', [])}
    out, last, end = [], max(hits), span(rows['A'][-1])[1]
    if head.get('MOVE') in QUICK['finished']: return out
    lo, hi = QUICK['hits']
    if kind == 'heavy' and len(hits) > 1 and not run: out.append(('WARN', f'{len(hits)} hits: a heavy is one big hit, unless the owner or the original wants more'))
    if kind == 'light' and 'hits' not in let:
        gaps = sorted({b - a for a, b in zip(hits, hits[1:])})
        if not lo <= len(hits) <= hi:
            out.append(('FAIL', f'C: a light has {lo} to {hi} hits, this one has {len(hits)}. FIX: write one C row per hit, at 0, 14 and 28, the last one the strongest; per hit an E row that starts on its frame (jolt, jolt, skid) and, for a prop, a P row "lock" that ends on it. Only the owner may want it otherwise: "X | hits | his reason"'))
        elif hits[0] != 0: out.append(('FAIL', f'C {hits[0]}: the first of several hits is frame 0. FIX: move every row {-hits[0]:+d}'))
        elif len(gaps) > 1 or not QUICK['gap'][0] <= gaps[0] <= QUICK['gap'][1] or gaps[0] % 2:
            step = min(max(gaps[0] + gaps[0] % 2, QUICK['gap'][0]), QUICK['gap'][1])
            out.append(('FAIL', f'C: the hits are {" and ".join(map(str, gaps))} frames apart; they need the same even number, {QUICK["gap"][0]} to {QUICK["gap"][1]}. FIX: put them at {", ".join(str(i * step) for i in range(len(hits)))}'))
    if kind in QUICK['end'] and 'end' not in let:
        most = QUICK['end'][kind]
        for m in rows['M']:
            if m[1] == 'face' and span(m)[1] > last: out.append(('FAIL', f'M {m[0]} face: a {kind} is used all the time and ends without a look at the face. FIX: delete this row and let "neutral | return" start at {last + 12}'))
        if end - last > most: out.append(('FAIL', f'A {rows["A"][-1][0]} {rows["A"][-1][1]}: {end - last} frames from the last hit to the end, a {kind} has {most} at most. FIX: let every lane end at {last + most} or earlier; "settle" may start on the last hit'))
    return out


def face_free(rows, span):
    """A thing in the hand must not cover the face while an M row shows it. -> [(FAIL, text)]"""
    F, out = LIMITS["face_free"], []
    for hand, side, word in (("R_", "R", "right"), ("L_", "L", "left")):
        front, places = None, []      # places: (first, last, the A row that brought the hand in front of the face)
        for r in rows["A"]:
            if len(r) != 10: continue
            if r[2].startswith(hand) or r[2] == "both_hands" or re.search(r"\b(%s|both)( \w+)? (hand|arm|palm|fingers?)" % word, r[8], re.I):
                if re.search(F["words"], r[8], re.I): front = r
                elif r[1] not in F["stays"]: front = None
            if front: places.append((*span(r), front))
        for p in rows["P"]:
            if len(p) != 6 or p[2] not in F["holds"] or p[3] not in (side + "_hand", "between_hands"): continue
            for m in rows["M"]:
                if len(m) != 5 or m[1] != "face": continue
                for a, b, row in places:
                    first, last = max(a, span(p)[0], span(m)[0]), min(b, span(p)[1], span(m)[1])
                    text = (f'A {row[0]} {row[1]}: brings the {word} hand in front of the face, and from {first} on it holds the {p[1]} there (P {p[0]}) while M {m[0]} shows the face, '
                            f'so the {p[1]} hides it. FIX: in that A row and in the strike row put the hand out to the side, "beside her shoulder" (a flick: "fingers flick open beside her shoulder")')
                    if first < last and not any(row[0] in t for _, t in out): out.append(("FAIL", text))
    return out


def follow_reach(rows, span):
    """An M row that follows a flying thing needs time for the distance. -> [(FAIL, text)]"""
    most, out = LIMITS["follow"]["mean_ms"], []
    if not rows["G"]: return out
    for m in rows["M"]:
        if len(m) != 5 or m[1] != "target" or m[2] != "follow": continue
        a, b = span(m)
        for p in rows["P"]:
            if len(p) != 6 or p[2] != "fly" or not (span(p)[0] < b and span(p)[1] > a): continue
            metres = abs(float(min(rows["G"], key=lambda g: abs(int(g[0]) - span(p)[1]))[2]) - travel.x_at(rows, span(p)[0]))
            need = -int(-metres * 60 // most)
            if b - a < need:
                out.append(("FAIL", f'M {m[0]} target follow: the {p[1]} flies {metres:.1f} m and the camera has {b - a} frames to go with it, too fast to see; it needs {need}. '
                                    f'FIX: cut to a standing shot instead, "M | {a}>{b} | wide | cut | still | the {p[1]} flies in and hits the whole enemy", or give the row and the flight {need} frames'))
                break
    return out


def follow_vanish(rows, span):
    """A camera that goes along with a hero who vanishes and appears far away races after him. -> [(WARN, text)]"""
    most, out = LIMITS["follow"]["vanish_m"], []
    gone = [(*span(r), travel.metres(rows, *span(r))) for r in rows["A"] if len(r) == 10 and r[1] == "vanish"]
    for m in rows["M"]:
        if len(m) != 5 or m[2] not in ("follow", "push", "pull", "whip", "orbit"): continue
        a, b = span(m)
        for v0, v1, metres in gone:
            if metres > most and a < v1 and b > v0:
                out.append(("WARN", f'M {m[0]} {m[1]} {m[2]}: he vanishes in this row ({v0}>{v1}) and appears {metres:.1f} m further on; the camera would race after him. '
                                    f'FIX: start the row when he is back, with a cut: "M | {v1}>{max(b, v1 + 2)} | target | cut | still | both fighters from the side, head to knees"'))
                break
    return out


def check(text, search=False, path=None):
    """search: a draft with only A rows is enough for `find`; only those rows are checked.
    path: the form's file. A hero's own form (pipeline/<id>/forms) is played in the battle, so its distance must be the battle's."""
    head, rows = parse(text)
    draft = search and bool(rows['A']) and not rows['E'] and not rows['C']
    out = shape(rows)
    if out: return out
    bad = lambda s: out.append('FAIL ' + s); warn = lambda s: out.append('WARN ' + s)
    for h in HEAD:
        if not draft and not head.get(h): bad(f'{h} is empty')
    if not draft and head.get('KIND') not in KIND: bad('KIND must be one of ' + ' '.join(KIND))
    if head.get('REPEAT', 'yes').lower() != 'yes': bad('REPEAT is left out, or it is: REPEAT: yes')
    span = lambda r: tuple(int(x) for x in r[0].split('>'))
    for who, verbs, col in (('A', VERB, None), ('E', FOE, None)):
        last = None
        for r in rows[who]:
            a, b = span(r); verb = r[1]; tag = f'{who} {r[0]} {verb}'
            if verb not in verbs: bad(f'{tag}: verb not in the list. Use one of: {" ".join(verbs)}'); continue
            lo, hi = verbs[verb]
            if not lo <= b - a <= hi: bad(f'{tag}: {b - a} frames, allowed {lo} to {hi}')
            if last is not None and a != last: bad(f'{tag}: starts at {a}, the row above ends at {last}')
            last = b
            if who == 'A':
                if len(r) != 10: bad(f'{tag}: {len(r)} fields, needs 10'); continue
                for k, v in zip(('lead', 'way', 'stance', 'lean', 'feet', 'speed'), r[2:8]):
                    if v not in LIST[k]: bad(f'{tag}: {k} "{v}" not in the list. Use one of: {" ".join(LIST[k])}')
                if verb in SPEED_OK and r[7] not in SPEED_OK[verb]: bad(f'{tag}: speed must be {" or ".join(SPEED_OK[verb])}')
                if verb in ('pounce', 'rise', 'air', 'fall') and r[6] not in ('off_floor', 'hidden'): bad(f'{tag}: feet must be off_floor')
                if not r[8]: bad(f'{tag}: pose sentence empty')
    if draft: return out
    A, E = rows['A'], rows['E']
    if not A or not E or not rows['C'] or any(x.startswith('FAIL') and 'KIND' in x for x in out): bad('needs a KIND and A, E and C rows'); return out
    if span(A[0])[0] != span(E[0])[0] or span(A[-1])[1] != span(E[-1])[1]: bad('attacker and enemy rows must start and end on the same frames')
    strikes = [span(r) for r in A if r[1] in ('strike', 'toss')]; seen = []
    for c in rows['C']:                     # frame | what touches | where | hit, miss, give or release | gap m | level | freeze or - | effect | sound
        if len(c) != 9: bad(f'C {c[0]}: {len(c)} fields, needs 9'); continue
        f, kind, gap, lv = int(c[0]), c[3], float(c[4]), c[5]; seen.append(kind)
        if kind not in ('hit', 'miss', 'give', 'release'): bad(f'C {f}: kind must be hit, miss, give or release')
        flown = [r for r in rows['P'] if len(r) > 2 and r[1] == c[1] and r[2] in ('fly', 'lock') and span(r)[1] == f]
        if c[1] == 'companion': flown = [r for r in rows['K'] if len(r) == 5 and span(r)[0] <= f <= span(r)[1] and r[2] not in ('home', 'front_of_hero', 'beside_hero')]
        prop = c[1] not in LIST['lead']
        if prop and not flown: bad(f'C {f}: no K row has the companion at the enemy on this frame' if c[1] == 'companion' else f'C {f}: no P row brings "{c[1]}" to the target on this frame')
        if kind == 'release' and not any(len(r) > 2 and r[1] == c[2] and r[2] == 'fly' and span(r)[0] == f for r in rows['P']): bad(f'C {f}: no P row starts to fly on this frame')
        if not prop and not any(a <= f <= b for a, b in strikes) and not unseen(A, f, span): bad(f'C {f}: no strike row covers this frame, and he is not standing behind the enemy after a vanish (at most {CONTACT["vanish_late"]} frames)')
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
            if not CONTACT['miss_gap'][0] <= gap <= CONTACT['miss_gap'][1]: bad(f'C {f}: a miss needs a gap of {CONTACT["miss_gap"][0]} to {CONTACT["miss_gap"][1]} m')
            if not now or now[0][1] not in EVADE or not CONTACT['evade_lead'][0] <= f - span(now[0])[0] <= CONTACT['evade_lead'][1]: bad(f'C {f}: the enemy must start an evade {CONTACT["evade_lead"][0]} to {CONTACT["evade_lead"][1]} frames before a miss')
            if lv != 'none': bad(f'C {f}: a miss has level none')
    if re.search(r'\bblue\b|\bsteel\b', head.get('COLOUR', '').split(';')[0], re.I) and any(len(r) == 5 and r[2] == 'CORE' and re.search(r'\blight\b', r[1]) for r in rows['V']) and not any(re.search(r'\bsteel\b', r[1]) for r in rows['V']):
        warn('V: COLOUR says blue, but the palette `light` is white-gold. Fix: write `steel` instead of `light` in every CORE row (a blade, a fist, plain speed)')
    run, faults = flurry(head, rows)
    for fault in faults: bad(fault)
    misses = sorted(int(c[0]) for c in rows['C'] if len(c) == 9 and c[3] == 'miss')
    for f0, f1 in zip(misses, misses[1:]):
        if f1 - f0 < CONTACT['misses_apart']: warn(f'C {f1}: {f1 - f0} frames after the last miss. Misses are at least {CONTACT["misses_apart"]} frames apart, else the first dodge cannot finish')
    if head['KIND'] == 'buff':
        if 'hit' in seen or 'give' not in seen: bad('KIND buff needs a C row of kind give and no hit')
        if not any(r[1] == 'power_up' for r in E): bad('KIND buff: the ally needs a power_up row (stands taller, glows)')
        if not any(re.search(r'\bally\b', ' '.join(r[3:]), re.I) for r in rows['V']): bad('KIND buff: no V row puts an effect on the ally (aura light M)')
    elif 'give' in seen: warn('a give without KIND buff: `wire` would put this move in the place of an attack')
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
        thrown = any(r[1] in ('launch', 'fly', 'tumble') and span(r)[0] <= f0 and span(r)[1] >= f1 for r in E)
        s, top = max(abs(e1 - e0), abs(y1 - y0)) / n, .45 if thrown else .30        # a launched or blasted body is faster: measured on Star Rail clips (G06)
        if s > top: bad(f'G {f0}>{f1}: the enemy moves {s:.2f} m a frame, limit {top:.2f}' + ('' if thrown else ' (0.45 only inside a launch, fly or tumble row)'))
        if abs(x1 - x0) > .02:
            for r in A:
                a, b = span(r)
                if len(r) > 6 and a < f1 and b > f0 and r[6] == 'planted': bad(f'G {f0}>{f1}: the hero travels while "{r[1]}" has planted feet')
    if path and re.search(r'(^|/)pipeline/[^/]+/forms/[^/]+$', os.path.abspath(path).replace(os.sep, '/')):
        for level, text in travel.gap_problems(rows, LIST['lead']): out.append(level + ' ' + text)
    for level, text in travel.problems(rows, [(*span(r), r[1], r[6]) for r in A if len(r) == 10]): out.append(level + ' ' + text)
    a0, z0 = span(A[0])[0], span(A[-1])[1]
    for k, (n, words) in LANE.items():
        for r in rows[k]:
            if k == 'W' and len(r) == 2 and r[1].startswith('music out'): r = r + ['']     # nothing more to say about it
            if len(r) != n: bad(f'{k} {r[0]}: {len(r)} fields, needs {n}'); continue
            for i, ok in words.items():
                if r[i] not in ok: bad(f'{k} {r[0]}: "{r[i]}" not in the list. Use one of: {" ".join(ok)}')
            if span(r)[0] < a0 or span(r)[0] > z0: bad(f'{k} {r[0]}: starts outside the move')
    K = [r for r in rows['K'] if len(r) == 5]
    for r, after in zip(K, K[1:]):
        if span(after)[0] != span(r)[1]: bad(f'K {after[0]}: starts at {span(after)[0]}, the row above ends at {span(r)[1]}')
        if after[1] == 'stay' and after[2] != r[2]: bad(f'K {after[0]} stay: it is not at "{after[2]}" yet. FIX: stay at "{r[2]}", or go there first')
    if K and (K[-1][2] != 'home' or span(K[-1])[1] > z0): bad(f'K {K[-1][0]}: the last row brings the companion home before the move ends. FIX: "K | {z0 - 24}>{z0} | go | home | - | back beside the hero"')
    for r in rows['N']:
        if not a0 <= int(r[0]) <= z0: bad(f'N {r[0]}: starts outside the move')
    if head['KIND'] in ('basic', 'light', 'heavy', 'followup') and len(rows['M']) > 4: warn('more than 4 camera rows; normal moves use little camera work')
    freeze = sum(int(c[6]) if c[6] != '-' else (0, 6, 12, 20, 16)[LEVEL.index(c[5])] for c in rows['C'] if len(c) == 9 and c[5] in LEVEL)
    total = z0 - a0 + freeze
    if head.get('KIND') in KIND and not KIND[head['KIND']][0] <= total <= KIND[head['KIND']][1]: warn(f'{total / 60:.1f} s is outside the usual {KIND[head["KIND"]][0] / 60:.1f} to {KIND[head["KIND"]][1] / 60:.1f} s for {head["KIND"]}')
    for a, b in zip(A, A[1:]):
        if a[1] == 'gather' and b[1] == 'strike': warn(f'A {b[0]}: no wait between gather and strike')
    if hitf and 'hit' in seen: out += [level + ' ' + text for level, text in quick(head, rows, sorted(hitf), span, run)]
    if head['KIND'] in reading.R['after_hit']: out += [level + ' ' + text for level, text in face_free(rows, span) + follow_reach(rows, span) + follow_vanish(rows, span)]
    if head['KIND'] in reading.R['after_hit'] and not any(x.startswith('FAIL') for x in out):      # a cinematic has its own shots and its own rules
        froze = {int(c[0]): int(c[6]) if c[6] != '-' else (0, 6, 12, 20, 16)[LEVEL.index(c[5])] for c in rows['C']}
        for level, text in reading.problems(head['KIND'], rows, froze, KIND[head['KIND']][1], run): out.append(level + ' ' + text)
        out.append(reading.pace(rows, froze, run))
        import calm      # here, not at the top: calm needs find_clip, which reads the gestures
        out += [(level + ' ' + text).strip() for level, text in calm.problems(head, rows)]
    if len(head.get('MUST_READ_AS', '').split(';')) > 3: bad('MUST_READ_AS: 3 things at most')
    out.append(f'{total} frames = {total / 60:.2f} s with {freeze} frozen, {len(A)} hero beats, {len(E)} enemy beats, {len(hitf)} hits')
    return out
