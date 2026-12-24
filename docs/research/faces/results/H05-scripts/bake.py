"""Turns beats.json into plain per-shape keys for one character, with every player rule already worked in.
python3 bake.py beats.json shapes_alice.json faces.json out.json   (faces.json holds each character's limits)
Output: {"smug_short": {"length": seconds, "tracks": {"Face": {"Mouth_Doya02": [[seconds, weight], ...]}, ...}, "blink": bool,
"head": [[seconds, nod, turn, tilt]], "gaze": [[seconds, left, up]]}}. Each beat also gets a second clip, <name>_out, that goes from its last pose back to neutral. Keys are for STRAIGHT lines between them, Godot's default."""
import json, sys
from play import sample, leave
MESH=lambda s: 'Brow' if s.startswith('Brow') else 'Face' if s.startswith('Mouth') else 'Face_Eye'
def thin(v, tol):
    """Fewest keys whose straight lines stay within tol of the sampled curve (greedy)."""
    keep=[0]; i=0
    while i<len(v)-1:
        j=len(v)-1
        while j>i+1 and any(abs(v[i]+(v[j]-v[i])*(x-i)/(j-i)-v[x])>tol for x in range(i+1,j)): j-=1
        keep.append(j); i=j
    return keep
def swap(s):   # mirror left and right
    return s[:-2]+('_R' if s.endswith('_L') else '_L') if s.endswith(('_L','_R')) else s
def fit(w, names, face, fallback, mirror):
    out={}
    for s,v in w.items():
        if mirror and s.startswith(('Eye_Wink','Brow')): s=swap(s)
        elif mirror and s.startswith('eye_shut'): s={'eye_shut_l':'eye_shut_r','eye_shut_r':'eye_shut_l'}[s]
        if s not in names and not s.startswith('eye_shut'): s=fallback[s]
        lo,hi=face.get('limits',{}).get(s,(-9,9)); out[s]=out.get(s,0)+max(lo,min(hi,v))
    return out
def keys(fr):
    tr={}; L=len(fr)-1
    for s in sorted({q for w in fr for q in w}):
        v=[w.get(s,0) for w in fr]
        if max(map(abs,v))<.01: continue
        ks=range(len(v)) if s.startswith('eye_shut') else thin(v,.01)
        if s.startswith('eye_shut'): ks=sorted({0,L,*(x for x in range(1,L+1) if v[x]!=v[x-1]),*(x-1 for x in range(1,L+1) if v[x]!=v[x-1])})
        tr.setdefault(MESH(s),{})[s]=[[round(k/60,4),round(v[k],3)] for k in ks]
    return tr
def bake(doc, names, face, strength=1.0):
    res={}
    for b in doc['beats']:
        L=b['length']; mir=b['name'] in face.get('mirror',[]); go=lambda w: fit(w,names,face,doc['fallback'],mir)
        tr=keys([go(sample(b,f,strength)[0]) for f in range(L+1)])
        flip=-1 if mir else 1
        res[b['name']]=dict(length=round(L/60,4),tracks=tr,blink=b['auto_blink'],
            head=[[round(k[0]/60,4),k[1],k[2]*flip,k[3]*flip] for k in b['head']],gaze=[[round(k[0]/60,4),k[1]*flip,k[2]] for k in b['gaze']])
        if 'pupil' in b: res[b['name']]['pupil']=[[round(x/60,4),y] for x,y in b['pupil']]
        N=b['out']['frames']; res[b['name']+'_out']=dict(length=round(N/60,4),tracks=keys([go(leave(b,f,strength)) for f in range(N+1)]),blink=False)
        if 'loop' in b: res[b['name']]['loop']=[round(x/60,4) for x in b['loop']]
    return res
if __name__=='__main__':
    doc=json.load(open(sys.argv[1])); names=set(json.load(open(sys.argv[2]))); ch=sys.argv[2].split('shapes_')[1][:-5]
    r=bake(doc,names,json.load(open(sys.argv[3])).get(ch,{})); json.dump(r,open(sys.argv[4],'w'),separators=(',',':'))
    n=sum(len(k) for b in r.values() for m in b['tracks'].values() for k in m.values()); print(ch,len(r),'clips (beats and their exits)',n,'keys')
