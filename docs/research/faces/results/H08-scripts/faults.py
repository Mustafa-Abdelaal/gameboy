"""Plants known faults in good tracks and counts which checks catch them; also counts false alarms on good tracks and on hand-made anime clips."""
import sys, copy, random, json, collections; sys.path.insert(0,'.')
import facetrack as F, today
L=F.lib(); names=[b for b in L['beats']]
def good(seed):
    r=random.Random(seed); a=-r.choice([120,160,208]); z=r.choice([150,192,230]); marks={'start':a,'end':z,'fast':[[0,45]],'no_blink':[[0,14]]}
    pts=[f for f in range(a,z-40) if not 0<=f<45]; B=[]; f=a; last=None
    while f<z-55 and len(B)<5:
        if 0<=f<45: f=45+r.randint(0,10)
        if -12<f<0: f=-12
        nm=r.choice([x for x in names if x!=last]); last=nm
        b={'at':f,'beat':nm,'strength':r.choice([.6,.7,.8,.9,1.0]),'look':r.choice(list(L['looks']))}
        if r.random()<.3: b['head_tilt']=r.choice([-8,-5,5,8])
        B.append(b); f+=r.randint(50,120)
    return {'move':'t%d'%seed,'beats':B},marks
def codes(res): return {c for lv,c,_,_ in res if lv=='FAIL'}
def run(doc,marks,mut=None,r=None):
    if mut and mut in BEATM:
        doc=copy.deepcopy(doc); BEATM[mut](doc,marks,r); bad=F.check_beats(doc,L,marks); return ({'BEATS'} if bad else set()), None
    T=F.build(doc,marks,L)
    if mut:
        old={c:list(v) for c,v in T['curves'].items()}; CURVE[mut](T['curves'],r,doc,T)
        if max(abs(x-y) for c in T['curves'] for x,y in zip(T['curves'][c],old.get(c,[0]*len(T['curves'][c]))))<.15: raise IndexError   # nothing visible was changed
    return codes(F.lint(T,L,marks,doc)),T
def ch(C,p,mn=.3): return [c for c in C if c.startswith(p) and max(C[c])>mn]
def m_same(C,r,doc,T):                       # every part re-timed onto the beat frame, same length
    a=T['start']; n=len(next(iter(C.values()))); B=doc['beats']; cur={c:0 for c in C}; new={c:[0]*n for c in C}
    for i,b in enumerate(B):
        e=(B[i+1]['at'] if i+1<len(B) else T['end']+1)-a; s=b['at']-a; k=min(n-1,e-3)
        for c in C:
            v=C[c][k]
            for j in range(s,min(n,e)): new[c][j]=cur[c]+(v-cur[c])*min(1,(j-s)/5)
            cur[c]=v
    for c in C: 
        if not c.startswith(('Eye_WinkB','eye_shut')): C[c]=new[c]
def m_dead(C,r,doc,T):                       # long freeze of everything
    n=len(next(iter(C.values()))); s=r.randint(20,max(21,n-160))
    for c in C: C[c]=C[c][:s]+[C[c][s]]*min(130,n-s)+C[c][s+130:]
def m_mouth2(C,r,doc,T):
    n=len(next(iter(C.values()))); C['Mouth_Fury01']=[.5]*n
    c=ch(C,'Mouth'); 
def m_overw(C,r,doc,T): c=r.choice(ch(C,'Mouth')+ch(C,'Brow')); m=max(C[c]); C[c]=[v*1.4/m for v in C[c]]
def m_blinkadd(C,r,doc,T):                   # blink added on top of a shut beat
    n=len(next(iter(C.values()))); C.setdefault('Eye_Hostility',[0]*n)
    k=max(range(n),key=lambda i:max(C[c][i] for c in C if 'Wink' in c)); C['Eye_Hostility']=[.9 if abs(i-k)<30 else v for i,v in enumerate(C['Eye_Hostility'])]
def m_noswitch(C,r,doc,T): C['eye_shut_r']=[0]*len(next(iter(C.values())))
def m_half(C,r,doc,T):
    n=len(next(iter(C.values()))); k=r.randint(20,n-50)
    C.setdefault('Eye_WinkB_L',[0]*n)
    for i in range(k,k+30): C['Eye_WinkB_L'][i]=.7
def m_pop(C,r,doc,T):
    c=r.choice([c for c in ch(C,'Mouth') or ch(C,'Brow')]); k=max(range(1,len(C[c])),key=lambda i:abs(C[c][i]-C[c][i-1])); j=min(len(C[c])-1,k+8); 
    for i in range(k-8 if k>8 else 0,j): C[c][i]=C[c][j] if i>=k else C[c][max(0,k-8)]
def m_busy(C,r,doc,T):
    n=len(next(iter(C.values()))); import math
    for p in ('Mouth','Brow','Eye_J'):
        for c in (ch(C,p) or [])[:2]:
            k=r.randint(0,30); C[c]=[v if not 30+k<i<150+k else .5+.4*math.sin(i*.5) for i,v in enumerate(C[c])]
def m_noblink(C,r,doc,T):
    n=len(next(iter(C.values())))
    for s in 'LR': C['Eye_WinkB_'+s]=[0]*n; C['eye_shut_'+s.lower()]=[0]*n
    C['Eye_WinkA_L']=C['Eye_WinkA_R']=[0]*n; C['Eye_WinkC_R']=C['Eye_WinkC_L']=[0]*n
def m_fast(C,r,doc,T):
    c=r.choice(ch(C,'Mouth')); k=10-T['start']; C[c]=[v if i<k else v*max(0,1-F.ease((i-k)/8)) for i,v in enumerate(C[c])]
def m_wrong(C,r,doc,T):                      # last beat never arrives
    s=doc['beats'][-1]['at']-T['start']-1
    for c in C:
        if c.startswith(('Mouth','Brow')): C[c]=C[c][:s]+[C[c][s]]*(len(C[c])-s)
def m_swap(C,r,doc,T):                       # left and right swapped
    for c in list(C):
        if c.endswith('_L') and c[:-2]+'_R' in C: C[c],C[c[:-2]+'_R']=C[c[:-2]+'_R'],C[c]
def m_even(C,r,doc,T):
    for c in list(C):
        if c.startswith('Brow') and c.endswith('_L'): o=C.get(c[:-2]+'_R',[0]*len(C[c])); m=[(x+y)/2 for x,y in zip(C[c],o)]; C[c]=m; C[c[:-2]+'_R']=list(m)
    for c in list(C):
        if c.startswith('Brow') and c.endswith('_R') and c[:-2]+'_L' not in C: m=[x/2 for x in C[c]]; C[c]=m; C[c[:-2]+'_L']=list(m)
def m_leak(C,r,doc,T):                       # a shape of the first beat never goes away
    c=(ch(C,'Mouth')+ch(C,'Brow'))[0]; k=C[c].index(max(C[c])); C[c]=C[c][:k]+[max(C[c])]*(len(C[c])-k)
def m_short(C,r,doc,T):
    c=ch(C,'Mouth')[0]; k=max(range(1,len(C[c])),key=lambda i:C[c][i]); v=max(C[c]); 
    for i in range(k+6,min(len(C[c]),k+14)): C[c][i]=v*(1-F.ease((i-k-6)/7))
    for i in range(min(len(C[c]),k+14),min(len(C[c]),k+22)): C[c][i]=v*F.ease((i-k-14)/7)
CURVE=dict(all_parts_same_frame=m_same,frozen_130_frames=m_dead,second_mouth_shape=m_mouth2,weight_1_4=m_overw,lid_added_on_top=m_blinkadd,shut_paint_missing=m_noswitch,lid_stuck_at_0_7=m_half,one_frame_jump=m_pop,flutter=m_busy,no_blinks=m_noblink,change_in_fast_part=m_fast,last_beat_missing=m_wrong,left_right_swapped=m_swap,one_sided_made_even=m_even,shape_left_on=m_leak,mouth_flicker=m_short)
def b_name(d,m,r): r.choice(d['beats'])['beat']=r.choice(['surprise','smirk','happy','shocked'])
def b_close(d,m,r): d['beats'].append({'at':d['beats'][-1]['at']+8,'beat':'grin' if d['beats'][-1]['beat']!='grin' else 'angry'})
def b_strength(d,m,r): r.choice(d['beats'])['strength']=r.choice([80,1.5,.1])
def b_fast(d,m,r): d['beats'][0]['at']=r.randint(2,40); d['beats']=d['beats'][:1]
def b_same(d,m,r): d['beats'].append(dict(d['beats'][-1],at=min(m['end']-31,d['beats'][-1]['at']+45)))
def b_field(d,m,r): r.choice(d['beats'])['ease']='bounce'
def b_late(d,m,r): d['beats'][-1]['at']=m['end']-5
BEATM=dict(unknown_beat=b_name,beats_too_close=b_close,strength_wrong=b_strength,beat_in_fast_part=b_fast,beat_repeated=b_same,invented_field=b_field,beat_too_late=b_late)
if __name__=='__main__':
    N=200; fa=collections.Counter(); base={}
    for s in range(N):
        d,m=good(s); assert not F.check_beats(d,L,m),(F.check_beats(d,L,m),d,m); T=F.build(d,m,L); res=F.lint(T,L,m,d); base[s]=codes(res)
        for x in {(lv,c) for lv,c,_,_ in res}: fa[x]+=1
        if codes(res) and sum(1 for b in base.values() if b)<=3: print(s,d,res)
    print('good tracks',N,'messages on them',dict(fa)); tot=hit=0; miss=collections.Counter()
    for mut in list(BEATM)+list(CURVE):
        k=n=0; by=collections.Counter()
        for s in range(60):
            d,m=good(s); r=random.Random(s)
            if mut=='no_blinks' and m['end']-m['start']<370: continue
            if mut=='one_sided_made_even' and not L['beats'][d['beats'][-1]['beat']].get('one_sided') : continue
            if mut=='all_parts_same_frame' and len(d['beats'])<2: continue
            try: c,_=run(d,m,mut,r)
            except IndexError: continue
            new=c-base[s]; n+=1; k+=bool(new)
            if not new and miss[mut]<2: miss[mut]+=1; print('   missed',mut,s,d['beats'])
            for q in new: by[q]+=1
        tot+=n; hit+=k; print('%-24s %3d of %3d  %s'%(mut,k,n,dict(by.most_common(4))))
    print('all',hit,'of',tot)
    print('--- today\'s heavy attack'); [print(*x) for x in F.lint(today.HEAVY,L,{'fast':[[0,60]],'no_blink':[[0,14]]})]
