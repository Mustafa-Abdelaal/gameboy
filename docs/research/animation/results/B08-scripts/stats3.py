import sys, glob, os, statistics as st, collections
sys.path.insert(0, os.path.dirname(__file__))
from bbs import parse
files=sorted(f for f in glob.glob(os.path.join(sys.argv[1],'BBS_*.txt')) if 'EF' not in os.path.basename(f) and 'BOSS' not in f)
groups={'entry':lambda n:n.startswith('CmnActEntry') or n=='entry_default','round/match win':lambda n:n in('CmnActRoundWin','CmnActMatchWin'),'lose':lambda n:n=='CmnActLose',
 'knockdown/get-up':lambda n:n.startswith('CmnAct') and ('Down' in n),'guard':lambda n:'Guard' in n,'dash/landing':lambda n:n in('CmnActFDash','CmnActFDashStop','CmnActBDash','CmnActJumpLanding','CmnActLandingStiff')}
for g,fn in groups.items():
    hs=[]; ends_inf=0; nst=0
    for f in files:
        for name,ev in parse(f).items():
            if not fn(name): continue
            nst+=1
            s=[e[2] for e in ev if e[0]=='S']
            if s and s[-1]>=2**31-1: ends_inf+=1
            hs+=[x for x in s if x<=12]
    c=collections.Counter(hs); n=len(hs)
    print(f"{g}: states {nst}, poses {n}, median hold {st.median(hs)}, mean {st.mean(hs):.2f} (≈{60/st.mean(hs):.0f} poses/s), share 1-2f {100*sum(v for k,v in c.items() if k<=2)/n:.0f}%, 3-4f {100*sum(v for k,v in c.items() if 3<=k<=4)/n:.0f}%, 5+f {100*sum(v for k,v in c.items() if k>=5)/n:.0f}%; states whose last pose is held until told {ends_inf}")
