"""Player and checker for H05 beats. python3 play.py check beats.json | import sample()"""
import json, sys
def ease(x): return x*x*(3-2*x)
def at(keys, f, e=True):
    if f <= keys[0][0]: return keys[0][1:] if len(keys[0])>2 else keys[0][1]
    for a, b in zip(keys, keys[1:]):
        if f <= b[0]:
            x=(f-a[0])/(b[0]-a[0]); x=ease(x) if e else x
            r=[p+(q-p)*x for p,q in zip(a[1:],b[1:])]; return r if len(r)>1 else r[0]
    return keys[-1][1:] if len(keys[-1])>2 else keys[-1][1]
def scale_w(s, t, w, k):
    """Strength scales every shape, except lids that shut fully: a half-shut lid is a different face."""
    if 'Wink' in s and max(q[1] for q in t) >= .95: return w
    return max(-1.0, min(1.0 if s.startswith('Mouth') else 1.6, w*k))
def sample(b, f, k=None):
    k = b.get('strength',1) if k is None else k
    w={s: scale_w(s, t, at(t,f), k) for s,t in b['tracks'].items()}
    for bf in b['blink_at']:
        x=at([[bf,0],[bf+3,1],[bf+4,1],[bf+8,0]], f)
        if x>0:
            for s in 'LR': w['Eye_WinkB_'+s]=max(w.get('Eye_WinkB_'+s,0),x)
    return finish(w), *turns(b, f, k)
def lids(w, S): return sum(w.get(f'Eye_Wink{q}_{S}',0) for q in 'ABC')
def finish(w):
    """Two rules the player applies after mixing: other eye shapes give way to a shutting pair of lids, and eye_shut follows the lids."""
    w=dict(w)
    c=min(1,lids(w,'L'),lids(w,'R'))
    for s in w:
        if s.startswith('Eye_') and 'Wink' not in s: w[s]*=1-min(1,c)
    for S in 'LR': w['eye_shut_'+S.lower()]=1.0 if lids(w,S)>=.95 else 0.0
    return w
def turns(b, f, k):
    h=[v*k for v in at(b['head'],f)]; g=list(at(b['gaze'],f))
    sh=b.get('gaze_shake')
    if sh and sh['start']<=f<sh['end']:
        i=((f-sh['start'])//sh['every'])%4; g[0]+=sh['size']*(1,1,-1,-1)[i]; g[1]+=sh['size']*(1,-1,-1,1)[i]
    return h,[*g, at(b['pupil'],f) if 'pupil' in b else 1.0]   # third gaze number: iris size
def leave(b, f, k=None):
    """Frame f after the end: the held pose lets go. Eyes start at once, brows after 2 frames, mouth after 4; a blink may cover it."""
    n=b['out']['frames']; w,_,_=sample(b,b['length'],k); r={}
    for s,v in w.items():
        if s.startswith('eye_shut'): continue
        d=4 if s.startswith('Mouth') else 2 if s.startswith('Brow') else 0
        r[s]=v*(1-ease(max(0,min(1,(f-d)/(n-4)))))
    if b['out']['blink']:
        x=at([[0,0],[3,1],[4,1],[8,0]],f)
        for S in 'LR':
            free=max(0,1-lids(r,S)); r['Eye_WinkB_'+S]=r.get('Eye_WinkB_'+S,0)+x*free
    return finish(r)
BIG_MOUTH=['Mouth_A01','Mouth_Fury01','Mouth_Smile02','Mouth_Angry03','Mouth_Doya02']
def check(doc, names):
    bad=[]
    for b in doc['beats']:
        n=b['name'];L=b['length']
        for s,t in b['tracks'].items():
            s=s if s in names else doc.get('fallback',{}).get(s,s)
            if s not in names: bad.append(f'{n}: no shape {s}')
            if any(q[0]<=p[0] for p,q in zip(t,t[1:])): bad.append(f'{n}: {s} keys out of order')
            if s.startswith('Mouth') and max(abs(q[1]) for q in t)>1: bad.append(f'{n}: {s} over 1, the game clamps mouths there')
            if t[-1][0]>L: bad.append(f'{n}: {s} key after the end')
            for p,q in zip(t,t[1:]):
                if abs(q[1]-p[1])>=.5 and q[0]-p[0]<2: bad.append(f'{n}: {s} jumps in {q[0]-p[0]} frame at {p[0]}')
        for f in range(L+1):
            w,h,g=sample(b,f)
            o=[s for s in BIG_MOUTH if w.get(s,0)>.6]
            if len(o)>1: bad.append(f'{n}: two big mouths at {f}: {o}'); break
            for S in 'LR':
                if lids(w,S)>1.05: bad.append(f'{n}: two lid shapes at once on {S} at {f}'); break
            if any(abs(x)>12 for x in h) or abs(g[0])>6 or not -8<=g[1]<=5: bad.append(f'{n}: head over 12 degrees or gaze past the limits at {f}'); break
        if any(abs(v)>.01 for s,v in leave(b,b['out']['frames']).items()): bad.append(f'{n}: the exit does not reach neutral')
        big=[f for f in range(L+1) if sample(b,f)[0].get('Eye_Ha',0)>.65]
        if len(big)>10: bad.append(f'{n}: Eye_Ha over 0.65 for {len(big)} frames, a strip of skin shows above the eye')
        a,z=b['marks']['hold']
        i,j=longest_still(b)
        if j-i>32 and not b.get('still_on_purpose'): bad.append(f'{n}: nothing moves from {i} to {j}')
        if z-a<10: bad.append(f'{n}: hold only {z-a} frames')
        st=sorted({min(k[0] for k,k2 in zip(t,t[1:]) if k2[1]!=k[1]) for t in b['tracks'].values() if any(k2[1]!=k[1] for k,k2 in zip(t,t[1:]))})
        if len(st)<2 and not b.get('all_at_once'): bad.append(f'{n}: every shape starts on the same frame')
    return bad
def play_chain(doc, name, f):
    """A new beat starts from whatever the face shows: mix from that pose for `blend` frames."""
    c=doc['chains'][name]; by={b['name']:b for b in doc['beats']}
    i=max(i for i,p in enumerate(c['parts']) if p[1]<=f); n,st=c['parts'][i][:2]; cur=sample(by[n],f-st)
    bl=c['blend'][i]
    if i and f-st<bl:
        x=ease((f-st)/bl); old=play_chain(doc,name,st-1)
        w={s: old[0].get(s,0)+(cur[0].get(s,0)-old[0].get(s,0))*x for s in set(old[0])|set(cur[0])}
        return finish(w), [a+(b-a)*x for a,b in zip(old[1],cur[1])], [a+(b-a)*x for a,b in zip(old[2],cur[2])]
    return cur
def longest_still(b):
    """Longest run of frames in which nothing changes enough to see: every shape within 0.04, head and gaze within 0.4 degrees."""
    best=(0,0); i=0; v=[]
    for f in range(b['length']+1):
        w,h,g=sample(b,f); v.append([*(w[s]*10 for s in sorted(w) if not s.startswith('eye_shut')),*h,*g])
    for f in range(len(v)):
        while any(max(q[c] for q in v[i:f+1])-min(q[c] for q in v[i:f+1])>.4 for c in range(len(v[0]))): i+=1
        if f-i>best[1]-best[0]: best=(i,f)
    return best
if __name__=='__main__':
    doc=json.load(open(sys.argv[2])); names=set(json.load(open(sys.argv[3])))
    r=check(doc,names); print('\n'.join(r) or f'OK: {len(doc["beats"])} beats, {len(doc["chains"])} chains'); sys.exit(bool(r))
