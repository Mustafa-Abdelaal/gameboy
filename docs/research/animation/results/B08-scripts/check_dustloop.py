"""Compare startup/active from the script dump with Dustloop's published numbers (S19)."""
# Script names: A=P, B=K, C=S (Near=c.S, Far=f.S), D=H, E=D (Dust); NAG 2H/5H use Dustloop's Level 1 row.
import sys, os
sys.path.insert(0, os.path.dirname(__file__))
from bbs import parse, phases
root=sys.argv[1]
dl={'NAG':{'NmlAtk5A':(5,3,9),'NmlAtk5B':(7,2,14),'NmlAtk5CNear':(7,6,10),'NmlAtk2A':(6,3,11),'NmlAtk2B':(7,5,8),'NmlAtk2D':(19,7,29),'NmlAtk6A':(12,5,15),'NmlAtk6B':(15,3,13),'NmlAtk5D':(20,3,26)},
    'TST':{'NmlAtk5A':(6,3,9),'NmlAtk5B':(7,4,11),'NmlAtk5CNear':(8,6,10),'NmlAtk5CFar':(12,3,18),'NmlAtk5D':(13,2,25),'NmlAtk2A':(5,3,10),'NmlAtk2B':(6,2,13),'NmlAtk2C':(10,3,18),'NmlAtk2E':(14,3,22),'NmlAtk6A':(11,6,15)}}
n=ok_s=ok_a=na=0
for ch,moves in dl.items():
    S=parse(os.path.join(root,f'BBS_{ch}.txt'))
    for mv,(s,a,r) in moves.items():
        if mv not in S: print(ch,mv,'missing'); continue
        p=phases(S[mv]); n+=1
        ok_s+= p.get('startup')==s
        if 'active' in p: na+=1; ok_a+= p['active']==a
        print(f"{ch} {mv:13s} dustloop {s}/{a}/{r}  script startup {p.get('startup')} active {p.get('active')} listed frames after active {p.get('recovery')} total {p['total']}")
print(f'startup equal {ok_s}/{n}; active equal {ok_a}/{na}')
