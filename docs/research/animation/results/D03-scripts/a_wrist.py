"""D03 T1 summary: wrist flexion, extension, radial and ulnar bend per hero, ultimates left out. Usage: python3 -I a_wrist.py t1_all.json"""
import json,sys,numpy as np
d=json.load(open(sys.argv[1]))
# human ranges, AAOS (via Norkin/White and many tables; see report): flex 80, ext 70, radial 20, ulnar 30
H={'flex':80,'ext':70,'rad':20,'uln':30}
tot={'flex':[],'ext':[],'rad':[],'uln':[],'swing':[]}
for cid,v in d.items():
    fl=[];dv=[]
    for clip,r in v['clips'].items():
        if 'Skill03' in clip or 'Ultimate' in clip: continue   # ultimates belong to the cinematic skill
        for f in r['frames']:
            for S in ('Left','Right'):
                fl.append(f[S]['flex']); dv.append(f[S]['dev'])
    fl=np.array(fl); dv=np.array(dv)
    sw=np.degrees(np.arccos(np.clip(np.cos(np.radians(fl))*np.cos(np.radians(dv)),-1,1)))
    p=lambda a,q:np.percentile(a,q)
    print(f"{cid:10s} n={len(fl)} flexion p95 {p(fl,95):5.1f} max {fl.max():5.1f} | extension p95 {-p(fl,5):5.1f} max {-fl.min():5.1f} | radial p95 {p(dv,95):5.1f} max {dv.max():5.1f} | ulnar p95 {-p(dv,5):5.1f} max {-dv.min():5.1f} | swing p95 {p(sw,95):5.1f}, over 70: {np.mean(sw>70):.1%}; over human box: {np.mean((fl>80)|(fl<-70)|(dv>20)|(dv<-30)):.1%}; radial over 20: {np.mean(dv>20):.1%}")
    tot['flex']+=list(fl);tot['ext']+=list(-fl);tot['rad']+=list(dv);tot['uln']+=list(-dv);tot['swing']+=list(sw)
for k,a in tot.items(): print(k,'all heroes p50 %.1f p95 %.1f p99 %.1f'%(np.percentile(a,50),np.percentile(a,95),np.percentile(a,99)))
