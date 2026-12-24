"""Check an eye track, and print what the two eyes do on any frame.
  python check_gaze.py <track.json> [--rig alice|starrail] [--frames 0,4,44] [--selftest]
ERROR = will look broken or cannot be played. NOTE = allowed, look at it once. No packages needed."""
import sys,json,copy
RIG={ # degrees. inward = toward the nose, outward = toward the ear. mm = iris travel per degree
 'alice':   dict(inn=6.,out=10.,hard_out=12.,up=5.,down=8.,grow=1.15,shrink=.7,mm=.84),
 'starrail':dict(inn=18.,out=30.,hard_out=35.,up=15.,down=20.,grow=1.,shrink=1.,mm=.24)}
BLINK={'normal':(3,1,4,1.),'snap':(2,1,3,1.),'half':(3,2,4,.5),'slow':(8,6,12,1.),'long':(8,16,12,1.),'double':(3,1,3,1.)} # close, shut, open frames, depth
LOOK=('target','camera','ahead')
KEYS={'id','about','length','stage','head','gaze','blinks','steady','pupil_scale','highlight_scale','lid_shapes'}
sm=lambda t:(lambda x:x*x*(3-2*x))(max(0.,min(1.,t)))
def at(keys,f,d,col=1):
    if not keys: return d
    if f<=keys[0][0]: return keys[0][col]
    for a,b in zip(keys,keys[1:]):
        if f<b[0]: return a[col]+(b[col]-a[col])*sm((f-a[0])/(b[0]-a[0]))
    return keys[-1][col]
def inward(r,k): return min(r['hard_out'],r['inn']+18*(1-k)) if r['grow']>1 else r['inn'] # smaller iris may turn further in
def blinks(t):
    b=[]
    for g in t.get('gaze',[]):
        if g.get('blink'): b.append((g['at']-1,'normal' if g['blink'] is True else g['blink']))
    for x in t.get('blinks',[]): b.append((x['at'],x.get('kind','normal')))
    o=[]
    for a,k in sorted(b):
        o.append((a,k)); 
        if k=='double': o.append((a+sum(BLINK[k][:3])+3,k+'2'))
    return o
def shut(t,f):
    v=0.
    for a,k in blinks(t):
        c,h,o,d=BLINK[k.rstrip('2')]; x=f-a
        if 0<=x<c+h+o: v=max(v,d*(sm(x/c) if x<c else 1. if x<c+h else 1-sm((x-c-h)/o)))
    return v
def goal(t,g,f,r): # target minus head, cut to what the eyes can do BEFORE easing, or a far target makes the move too fast
    if 'look' not in g: y,p=g.get('yaw',0),g.get('pitch',0)
    elif g['look']=='ahead': y=p=0
    else: s=t.get('stage',{}).get(g['look'],[0,0]); h=t.get('head',[]); y,p=s[0]-at(h,f,0,1),s[1]-at(h,f,0,2)
    return max(-r['out'],min(r['out'],y)),max(-r['down'],min(r['up'],p))
def gaze(t,f,r): # the goal is read again on every frame, so the eyes come home by themselves as the head arrives
    cur=(0.,0.)
    for i,g in enumerate(t['gaze']):
        if f<g['at']: break
        end=t['gaze'][i+1]['at'] if i+1<len(t['gaze']) else 1e9; ff=min(f,end); G=goal(t,g,ff,r); u=sm((ff-g['at'])/max(1,g['frames'])); cur=tuple(a+(b-a)*u for a,b in zip(cur,G))
    return cur
def frame(t,f,r):
    y,p=gaze(t,f,r); k=at(t.get('pupil_scale'),f,1.); inn=inward(r,k); out=r['out']; c=lambda lo,x,hi:max(lo,min(hi,x))
    b=shut(t,f); q=c(-r['down'],p,r['up']); w=1-b; m=lambda n:at(t.get('lid_shapes',{}).get(n),f,0)
    lids=dict(Eye_Tired=round(max(0,-.1*q)*w,3),Eye_Lowereyelid=round(.1*q*w,3),Eye_Ha=round(min(.35,max(0,.09*q)+at(t.get('lid_shapes',{}).get('Eye_Ha'),f,0))*w,3),Eye_WinkB=round(b,3))
    return dict(frame=f,wanted=(round(y,1),round(p,1)),L_yaw=round(c(-inn,y,out),1),R_yaw=round(c(-out,y,inn),1),pitch=round(q,1),iris=round(k,3),light=round(at(t.get('highlight_scale'),f,1.),3),lids=lids)
def check(t,r):
    E,N=[],[]; e=E.append; n=N.append; L=t.get('length'); G=t.get('gaze',[])
    for k in set(t)-KEYS: e(f'unknown field "{k}"')
    if not L: e('"length" is missing')
    if not G: e('"gaze" is empty'); return E,N
    bl=blinks(t); st=t.get('steady',[])
    for i,g in enumerate(G):
        w=f'gaze key at frame {g.get("at")}'
        if 'at' not in g or 'frames' not in g: e(w+': needs "at" and "frames"'); return E,N
        if 'look' in g and g['look'] not in LOOK: e(f'{w}: look must be one of {LOOK}'); continue
        if ('look' in g)==('yaw' in g or 'pitch' in g): e(w+': give either "look" or yaw/pitch, not both, not neither'); continue
        if g.get('blink') not in (None,False,True,*BLINK): e(f'{w}: blink must be one of {tuple(BLINK)}'); return E,N
        if i and g['at']<G[i-1]['at']+G[i-1]['frames']: e(w+': starts before the last eye move has ended')
        if 'look' not in g:
            y,p=g.get('yaw',0),g.get('pitch',0)
            if abs(y)>r['hard_out']: e(f'{w}: yaw {y} is past {r["hard_out"]}; turn the head for the rest')
            elif abs(y)>r['out']: n(f'{w}: yaw {y} will stop at {r["out"]}')
            if p>r['up'] or p<-r['down']: e(f'{w}: pitch {p} is outside -{r["down"]}..+{r["up"]}')
        a=gaze(t,g['at'],r); b=gaze(t,g['at']+g['frames'],r); d=((a[0]-b[0])**2+(a[1]-b[1])**2)**.5
        if d>.5 and g['frames']<(2 if d<10 else 3): e(f'{w}: {d:.0f} degrees in {g["frames"]} frame(s) is a pop; give 2 or more (3 from 10 degrees)')
        if g['frames']>24: n(f'{w}: {g["frames"]} frames is slower than most hand-made eye moves; only for a sleepy or following look')
        if d*r['mm']>=5 and not any(abs(x-g['at'])<=9 for x,_ in bl): n(f'{w}: a {d:.0f} degree move with no blink; fine for a stare, else add "blink"')
        if any(x<g['at']<y for x,y in st): e(w+': eye move inside a "steady" stretch')
        nx=G[i+1]['at'] if i+1<len(G) else L or 0; ev=[g['at']]+[x for x,_ in bl if g['at']<x<nx]+[nx]
        for x,y in zip(ev,ev[1:]):
            if y-x>150: n(f'frames {x} to {y}: nothing happens in the eyes for {y-x} frames; add a 2 to 3 degree dart or a blink')
    for x,k in bl:
        if any(a<=x<b for a,b in st): e(f'blink at frame {x} is inside a "steady" stretch')
        if k.rstrip('2') not in BLINK: e(f'blink kind "{k}" is unknown')
    for (a,k),(b,_) in zip(bl,bl[1:]):
        if b-a<sum(BLINK[k.rstrip('2')][:3]): e(f'blinks at {a} and {b} run into each other')
        elif b-a<40 and not k.startswith('double'): n(f'blinks at {a} and {b} are close; use one "double" if it is meant')
    for nm,lo,hi in (('pupil_scale',r['shrink'],r['grow']),('highlight_scale',0.,1.25)):
        K=t.get(nm,[])
        for f,v in K:
            if not lo<=v<=hi: e(f'{nm} {v} at frame {f} is outside {lo}..{hi}')
        for a,b in zip(K,K[1:]):
            if b[0]<=a[0]: e(f'{nm}: frames must rise ({a[0]} then {b[0]})')
            elif abs(b[1]-a[1])>.1 and b[0]-a[0]<6 and shut(t,b[0])<.9 and shut(t,a[0])<.9: e(f'{nm}: {a[1]} to {b[1]} in {b[0]-a[0]} frames is a pop; take 8 or more, or do it while the eye is shut')
    H=t.get('lid_shapes',{}).get('Eye_Hostility',[])
    if any(v>.6 for _,v in H) and any(abs(gaze(t,f,r)[0])>1 and at(H,f,0)>.6 for f in range(L or 0)): e('Eye_Hostility above 0.6 with a sideways look: the lid already cuts the iris at the nose')
    if r['grow']>1:
        bad=[f for f in range(L or 0) if at(t.get('pupil_scale'),f,1.)>1 and abs(gaze(t,f,r)[0])>4 and shut(t,f)<.5]
        if bad: e(f'frames {bad[0]} to {bad[-1]}: a grown iris must stay within 4 degrees of the middle')
    for f,v in t.get('lid_shapes',{}).get('Eye_Ha',[]):
        if v>.35: e(f'Eye_Ha {v} at frame {f}: above 0.35 a blank strip opens over the eye')
    return E,N
def selftest(t,r):
    def mut(f): x=copy.deepcopy(t); f(x); return x
    T=[('yaw 20',lambda x:x['gaze'][1].update(yaw=20)),('1-frame move',lambda x:x['gaze'][1].update(frames=1)),('iris 1.4',lambda x:x['pupil_scale'].__setitem__(2,[120,1.4])),
       ('iris pop',lambda x:x['pupil_scale'].__setitem__(2,[114,.8])),('blink in steady',lambda x:x['blinks'].append(dict(at=130,kind='normal'))),('overlap',lambda x:x['gaze'][2].update(at=47)),
       ('look + yaw',lambda x:x['gaze'][0].update(yaw=3)),('bad word',lambda x:x['gaze'][0].update(look='sky')),('grown iris to the side',lambda x:x['pupil_scale'].__setitem__(0,[0,1.1])),('wide lids',lambda x:x['lid_shapes']['Eye_Ha'].__setitem__(1,[120,1.5]))]
    ok=not check(t,r)[0]; print('good track passes:',ok)
    for n,f in T: c=bool(check(mut(f),r)[0]); ok&=c; print(f'broken on purpose ({n}) is caught:',c)
    return ok
if __name__=='__main__':
    a=sys.argv; D=json.load(open(a[1],encoding='utf8')); r=RIG[a[a.index('--rig')+1] if '--rig' in a else 'alice']; ok=True
    for t in D.get('tracks',[D]): # one track, or a file with many
        E,N=check(t,r); ok&=not E; print(t.get('id','track')+':','OK' if not E else f'{len(E)} error(s)')
        for x in E: print('  ERROR',x)
        for x in N: print('  NOTE ',x)
        if '--frames' in a:
            for f in a[a.index('--frames')+1].split(','): print(' ',json.dumps(frame(t,int(f),r)))
        if '--selftest' in a: ok&=selftest(t,r)
    sys.exit(0 if ok else 1)
