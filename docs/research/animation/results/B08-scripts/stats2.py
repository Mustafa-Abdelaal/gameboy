"""Holds by phase in Strive ground attacks (markers apply to the pose above them, see bbs.py)."""
import sys, glob, os, statistics as st, collections
sys.path.insert(0, os.path.dirname(__file__))
from bbs import parse, tagged
root=sys.argv[1]
files=sorted(f for f in glob.glob(os.path.join(root,'BBS_*.txt')) if 'EF' not in os.path.basename(f) and 'BOSS' not in f)
W=12
ph=collections.defaultdict(list); pps=[]; idle=[]; late=0; n3=0; ones=collections.Counter(); peak_after=[]
for f in files:
    S=parse(f)
    ev=S.get('CmnActStand',[]); on=False; h=[]
    for e in ev:
        if e[0]=='L' and e[1]=='loop': on=True; continue
        if on and e[0]=='S': h.append(e[2])
        if on and e[0] in ('L','exitState','endState'): break
    if h: idle.append(sum(h)/len(h))
    for name,ev in S.items():
        if not name.startswith('NmlAtk'): continue
        t=tagged(ev)
        if not t or not any(p=='active' for _,p in t) or not any(p=='recovery' for _,p in t) or any(d>W for d,_ in t): continue
        for d,p in t: ph[p].append(d)
        pps.append(60*len(t)/sum(d for d,_ in t))
        su=[d for d,p in t if p=='startup']
        if len(su)>=3:
            n3+=1; m=min(su)
            if max(i for i,x in enumerate(su) if x==m)>=len(su)-2: late+=1
            for i,x in enumerate(su):
                if x==1: ones['first pose' if i==0 else ('last two before contact' if i>=len(su)-2 else 'middle')]+=1
        ia=[i for i,(d,p) in enumerate(t) if p=='active'][0]
        rest=[d for d,_ in t[ia:]]
        peak_after.append(rest.index(max(rest)))
def show(k,v): print(f"{k}: n={len(v)} median={st.median(v)} mean={st.mean(v):.2f} (~{60/st.mean(v):.0f} poses/s) 1-2f={100*sum(1 for x in v if x<=2)/len(v):.0f}% >=4f={100*sum(1 for x in v if x>=4)/len(v):.0f}%")
for k in ('startup','active','recovery'): show('attack '+k,ph[k])
print('attacks',len(pps),'poses per second median',round(st.median(pps),1),'range',round(min(pps),1),round(max(pps),1))
print(f'attacks with 3+ wind-up poses: {n3}; shortest wind-up hold in the last two poses before contact: {late} ({100*late/n3:.0f}%)')
print('1-frame wind-up poses by place:',dict(ones))
c=collections.Counter(peak_after); print('index of the longest hold counted from the first active pose (0 = the active pose):',dict(sorted(c.items())[:8]),'median',st.median(peak_after))
print('idle frames per pose: median',round(st.median(idle),2),'range',round(min(idle),2),round(max(idle),2),'fighters',len(idle))
