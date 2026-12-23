# B12 scratch test: play only the fast part of a stock clip faster (as a .move.json "speed" part would) and re-measure
import sys, json, math
sys.path.insert(0, sys.argv[1])
import godot_res as g, measure as m
lib, clip = sys.argv[2], sys.argv[3]
parts = json.loads(sys.argv[4])   # [[from,to,speed,hold], ...] seconds of the source clip
props = g.animations(lib)[clip]
bones, hp = m.load_clip(props)
def slerp(a,b,u):
    d=sum(x*y for x,y in zip(a,b))
    if d<0: b=tuple(-x for x in b); d=-d
    if d>0.9995: r=tuple(x+(y-x)*u for x,y in zip(a,b))
    else:
        th=math.acos(d); s=math.sin(th); r=tuple((math.sin((1-u)*th)*x+math.sin(u*th)*y)/s for x,y in zip(a,b))
    n=math.sqrt(sum(x*x for x in r)); return tuple(x/n for x in r)
def sample(t, q, tt):
    if tt<=t[0]: return q[0]
    if tt>=t[-1]: return q[-1]
    lo,hi=0,len(t)-1
    while hi-lo>1:
        mid=(lo+hi)//2
        if t[mid]<=tt: lo=mid
        else: hi=mid
    u=(tt-t[lo])/(t[hi]-t[lo]); return slerp(q[lo],q[hi],u)
src_times=[]
for f,to,spd,hold in parts:
    n=int(round((to-f)/spd*60))
    src_times += [f+(to-f)*i/n for i in range(n)]
    src_times += [to]*int(round(hold*60))
CH={'R_arm':['RightUpperArm','RightLowerArm','RightHand']}
N=len(src_times)
new={b:[sample(t,q,s) for s in src_times] for b,(t,q) in bones.items()}
sp={b:m.speeds(q) for b,q in new.items()}
s=[sum(sp[b][i] for b in CH['R_arm']) for i in range(N)]
pk=max(range(N),key=lambda i:s[i]); peak=s[pk]
a=pk
while a>0 and s[a-1]>=0.25*peak: a-=1
b=pk
while b<N-1 and s[b+1]>=0.25*peak: b+=1
mains=[x for x in m.MAIN if x in sp]
h=0;run=0
for i in range(pk+1,N):
    if max(sp[x][i] for x in mains)<1.0: run+=1; h=max(h,run)
    else: run=0
print(json.dumps(dict(clip=clip, parts=parts, frames_60=N, peak=round(peak,1), peak_frame=pk, rise=pk-a, fall=b-pk, body_hold_after=h)))
