import json,sys,math
import os; sys.path.insert(0, os.path.dirname(os.path.abspath(__file__)))
from phases import qang, sub, norm, MAIN
fn,clip=sys.argv[1],sys.argv[2]
c=json.load(open(fn))['clips'][clip]; P=c['pos']; R=c['rot']; N=c['frames']+1
H=P['head'][0][1]-min(P['l_foot'][0][1],P['r_foot'][0][1]); k=1.5/H
step=int(sys.argv[3]) if len(sys.argv)>3 else 1
print('frame  rh_v  lh_v  rf_v  lf_v  body  rh_up rh_fwd hips_dz head_turn')
for f in range(1,N,step):
    out=[]
    for l in ('r_hand','l_hand','r_foot','l_foot'):
        a=sub(P[l][f],P['hips'][f]); b=sub(P[l][f-1],P['hips'][f-1]); out.append(norm(sub(a,b))*k*60)
    body=max(qang(R[b][f-1],R[b][f]) for b in MAIN)
    rh=sub(P['r_hand'][f],P['hips'][f]); rh0=sub(P['r_hand'][0],P['hips'][0])
    print(f"{f:4} "+' '.join(f"{x:5.1f}" for x in out)+f" {body:5.1f} {(rh[1]-rh0[1])*k:6.2f} {(rh[2]-rh0[2])*k:6.2f} {(P['hips'][f][2]-P['hips'][0][2])*k:6.2f} {qang(R['head'][0],R['head'][f]):5.1f}")
