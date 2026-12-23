"""D03 T1 summary: idle shapes, cascade, grip segment bends and thumb per hero. Writes rows.json for a_cluster.py. Usage: python3 -I a_fingers.py t1_all.json"""
import json,sys,numpy as np
d=json.load(open(sys.argv[1]))
F=['Index','Middle','Ring','Little','Thumb']
allrows=[]
for cid,v in d.items():
    print('=====',cid)
    st=v['clips']['Ani_StandBy']['frames'][0]
    for S in ('Right','Left'):
        print('  idle',S,[st[S]['curl'][k] for k in F],'spread',st[S]['spread'],'(rest',v['rest_spread'][S],')')
    casc=0;tot=0;dl=[];segs=[];thumb=[];offT=[];offF=[]
    for clip,r in v['clips'].items():
        for i,f in enumerate(r['frames']):
            for S in ('Left','Right'):
                c=[f[S]['curl'][k] for k in F]
                allrows.append((cid,clip,i,S,c,f[S]['spread']))
                if np.mean(c[:4])>0.15:
                    tot+=1
                    if c[0]<=c[1]+0.05 and c[1]<=c[2]+0.05 and c[2]<=c[3]+0.05: casc+=1
                    dl.append(c[3]-c[0])
                if np.mean(c[:4])>0.6:
                    segs.append(f[S]['seg']['Middle']+f[S]['seg']['Index']); thumb.append(c[4]); offT.append(f[S]['offaxis']['Thumb']); offF.append(f[S]['offaxis']['Middle'])
    segs=np.array(segs)
    print(f'  cascade (index<=middle<=ring<=little, 0.05 slack) in {casc}/{tot} = {casc/tot:.0%} of curled frames; little-index median {np.median(dl):.2f} [p25 {np.percentile(dl,25):.2f} p75 {np.percentile(dl,75):.2f}]')
    if len(segs):
        m=np.median(segs,0)
        print(f'  grips (mean curl>0.6, n={len(segs)}): middle MCP/PIP/DIP extra bend {np.round(m[:3],0)} index {np.round(m[3:],0)}  (builder at 1.0: 80/95/55)')
        print(f'  thumb curl in grips median {np.median(thumb):.2f}; thumb off-axis median {np.median(offT):.0f} deg vs middle finger off-axis {np.median(offF):.0f}')
json.dump([(a,b,c,dd,e,f) for a,b,c,dd,e,f in allrows],open('rows.json','w'))
