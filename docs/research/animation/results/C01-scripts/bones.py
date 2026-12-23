import json,sys
import os; sys.path.insert(0, os.path.dirname(os.path.abspath(__file__)))
from phases import qang
fn,clip=sys.argv[1],sys.argv[2]; bones=sys.argv[3].split(',')
step=int(sys.argv[4]) if len(sys.argv)>4 else 1
c=json.load(open(fn))['clips'][clip]; R=c['rot']; N=c['frames']+1
ref=int(sys.argv[5]) if len(sys.argv)>5 else 0
print('frame '+' '.join(f"{b[:10]:>10}" for b in bones)+'   (deg from frame %d / deg per frame)'%ref)
for f in range(0,N,step):
    print(f"{f:4} "+' '.join(f"{qang(R[b][ref],R[b][f]):5.1f}/{(qang(R[b][f-1],R[b][f]) if f else 0):4.1f}" for b in bones))
