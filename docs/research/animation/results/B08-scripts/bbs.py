"""Parse decompiled ASW BBScript text (Strive Plus dump) into states with sprite holds.
Timing rule (super-continent/bbscript notes, static_db/ggrev2.ron): when a `sprite` line runs, the
lines after it run at once, until the next `sprite` line, where the script waits for the pose to end.
So a `hit:` or `recoveryState:` marker takes effect on the pose ABOVE it, from that pose's first frame."""
import re, sys, json
SPR = re.compile(r"^\s*sprite: s32'([^']+)', (\d+)")
def parse(path):
    states = {}; cur = None
    for line in open(path, encoding='utf-8', errors='replace'):
        m = re.match(r"^beginState: s32'([^']+)'", line)
        if m:
            cur = m.group(1); states[cur] = []; continue
        if cur is None: continue
        s = line.strip()
        m = SPR.match(line)
        if m: states[cur].append(('S', m.group(1), int(m.group(2)))); continue
        for tok in ('hit:', 'recoveryState:', 'endState:', 'exitState:'):
            if s.startswith(tok): states[cur].append((tok[:-1],))
        m = re.match(r"beginLabel: s32'([^']+)'", s)
        if m: states[cur].append(('L', m.group(1)))
    return states

def main_path(ev):
    """Events until the first exitState/endState/label after a pose (the default branch)."""
    out = []
    for e in ev:
        if e[0] in ('exitState', 'endState') or e[0] == 'L':
            if any(x[0] == 'S' for x in out): break
            else: continue
        out.append(e)
    return out

def tagged(ev):
    """[(hold, phase)] where phase is startup/active/recovery; markers apply to the pose above them."""
    out = []; phase = 'startup'
    for e in main_path(ev):
        if e[0] == 'S': out.append([e[2], phase])
        elif e[0] == 'hit' and phase == 'startup':
            phase = 'active'
            if out: out[-1][1] = 'active'
        elif e[0] == 'recoveryState':
            phase = 'recovery'
            if out: out[-1][1] = 'recovery'
    return out

def phases(ev):
    """startup (incl. first active frame, Dustloop style), active, recovery."""
    t = tagged(ev); holds = [h for h, _ in t]
    st = sum(h for h, p in t if p == 'startup'); ac = sum(h for h, p in t if p == 'active'); rc = sum(h for h, p in t if p == 'recovery')
    d = dict(holds=holds, total=sum(holds))
    if any(p == 'active' for _, p in t):
        d['startup'] = st + 1
        if any(p == 'recovery' for _, p in t): d.update(active=ac, recovery=rc)
    return d

if __name__ == '__main__':
    st = parse(sys.argv[1])
    for name in sys.argv[2:]:
        print(name, json.dumps(phases(st[name])))
