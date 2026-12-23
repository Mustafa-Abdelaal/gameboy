import json,glob,os,sys,re
base=sys.argv[1]
out={}
for f in sorted(glob.glob(base+'/Config/ConfigAnimEvents/Avatar/Effect/Avatar_*_00_Effect_AnimEvent.json')):
    n=os.path.basename(f).replace('Avatar_','').replace('_00_Effect_AnimEvent.json','')
    try: d=json.load(open(f))
    except Exception: continue
    ev=[]
    for s in d.get('AnimatorStateEvents',[]):
        if s.get('AnimatorStateName')!='Skill01': continue
        for e in s.get('EventList',[]):
            p=e.get('EffectPath') or ''
            if p: ev.append((round(s.get('NormalizedTime',0),3),p.split('/')[-1].replace('.prefab','').replace('Eff_Avatar_','')))
    out[n]=sorted(ev)
json.dump(out,open(sys.argv[2],'w'),indent=1)
for n,ev in out.items():
    print(n, ' | '.join(f"{t}:{e.split('_00_')[-1] if '_00_' in e else e}" for t,e in ev)[:300])
