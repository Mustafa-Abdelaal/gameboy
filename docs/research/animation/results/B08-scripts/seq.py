"""Print one move frame by frame: pose@first-frame x hold. A hit/recovery marker is printed before
the pose it applies to (the pose above it in the script, see bbs.py)."""
import sys, os
sys.path.insert(0, os.path.dirname(__file__))
from bbs import parse, main_path
S=parse(sys.argv[1])
for name in sys.argv[2:]:
    ev=main_path(S[name]); t=1; out=[]; last=None
    for e in ev:
        if e[0]=='S':
            last=len(out); out.append(f"{e[1].split('_')[-1]}@{t}x{e[2]}"); t+=e[2]
        elif e[0] in('hit','recoveryState') and last is not None:
            start=out[last].split('@')[1].split('x')[0]
            out.insert(last, f"[{e[0]} from {start}]"); last+=1
    print(name,'total',t-1,' '.join(out))
