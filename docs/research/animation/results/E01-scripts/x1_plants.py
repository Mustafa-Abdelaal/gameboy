"""X1: do pose words (and the repo's linter) catch the mistakes language models are reported to make?
Plants one mistake at a time in each template, compares pose words at the key times with the clean recipe."""
import json, copy, os, subprocess, sys, random, numpy as np, recipe, posewords as pw
REPO=os.environ.get('GAMEBOY_REPO','/home/claude/gameboy')
T=f'{REPO}/.claude/skills/animate-moves/templates/'
MOMENT={'slash':'basic','punch':'basic','overhead_chop':'heavy','cast':'light','hit_light':'light_hit',
        'hit_heavy':'heavy_hit','victory':'victory','idle':'idle'}
TORSO=['Hips','Spine','Chest','UpperChest','Neck','Head']
ANG=lambda ch: not (ch.endswith('_pos') or ch.endswith('FootPos') or ch.endswith('curl'))
rig=recipe.Rig('saber')
def strike_index(r):
    """Key of R_UpperArm (else L_) that arrives with the biggest change: where the main swing lands."""
    for ch in ('R_UpperArm','L_UpperArm'):
        ks=r['keys'].get(ch)
        if ks and len(ks)>1:
            d=[np.linalg.norm(np.array(ks[i][1:4])-np.array(ks[i-1][1:4])) for i in range(1,len(ks))]
            return ch,1+int(np.argmax(d))
    return None,None
def flip(r,ch,axis,only=None):
    for i,k in enumerate(r['keys'].get(ch,[])):
        if only is None or i==only: k[1+axis]=-k[1+axis]
def plants(r):
    out={}
    ch,si=strike_index(r)
    if ch:
        for ax,n in ((0,'x'),(1,'y'),(2,'z')):
            a=copy.deepcopy(r); flip(a,ch,ax,si)
            if a!=r: out[f'M1{n} sign of {n} flipped on the main swing key']=a
        a=copy.deepcopy(r)
        for k in a['keys'][ch]: k[1:4]=[v/57.2958 for v in k[1:4]]
        out['M4 radians written for degrees on the swinging upper arm']=a
    a=copy.deepcopy(r); keys={}
    for c,v in a['keys'].items():
        c2='R_'+c[2:] if c.startswith('L_') else ('L_'+c[2:] if c.startswith('R_') else c); keys[c2]=v
    a['keys']=keys
    if a!=r: out['M2 left and right swapped without flipping signs']=a
    a=copy.deepcopy(r)
    for c in ('Spine','Chest','UpperChest'): flip(a,c,1)
    if a!=r: out['M3 chest twist turned the wrong way']=a
    a=copy.deepcopy(r)
    for c in ('Spine','Chest','UpperChest'): flip(a,c,0)
    if a!=r: out['M7 lean forward and back swapped']=a
    if r.get('side')=='right' and 'R_UpperArm' in r['keys']:
        a=copy.deepcopy(r)
        for c in ('UpperArm','LowerArm','Shoulder','Hand'):
            if 'R_'+c in a['keys']:
                a['keys']['L_'+c]=[[k[0],k[1],-k[2],-k[3]]+k[4:] for k in a['keys']['R_'+c]]
        out['M5 both arms the same (mirror image)']=a
    a=copy.deepcopy(r)
    for c in TORSO+['Hips_pos']: a['keys'].pop(c,None)
    if a!=r: out['M6 arm only: no hips, back, neck or head keys']=a
    return out
def noisy(r,amp,seed):
    a=copy.deepcopy(r); g=random.Random(seed)
    for c,ks in a['keys'].items():
        if not ANG(c): continue
        for k in ks: k[1:4]=[v+g.uniform(-amp,amp) for v in k[1:4]]
    return a
def lint(r,moment):
    p='/tmp/e01_lint.json'; json.dump(r,open(p,'w'))
    o=subprocess.run([sys.executable,f'{REPO}/tools/anim/lint_recipe.py',p,'--moment',moment],capture_output=True,text=True).stdout
    return [l for l in o.splitlines() if l.startswith('FAIL')], [l for l in o.splitlines() if l.startswith('WARN')]
def vals(r): return [v for t,v in pw.readback(r,rig)]
def diff(cv,nv):
    ch=set()
    for a,b in zip(cv,nv): ch|=set(pw.changed(a,b))
    return sorted(ch)
def hand_move(cr,nr):
    """Largest distance (cm) the hands end up from the clean pose at any key time."""
    P1,_,n=recipe.build(cr,rig); P2,_,_=recipe.build(nr,rig); best=0
    for t in pw.key_times(cr):
        i=min(n-1,int(round(t*60)))
        for h in ('RightHand','LeftHand'): best=max(best,np.linalg.norm(P1[h][i]-P2[h][i]))
    return 100*best/rig.pos_scale
def main():
    rows=[]; noise=[]
    for f in sorted(os.listdir(T)):
        if not f.endswith('.json'): continue
        name=f[:-5]; r=json.load(open(T+f)); cv=vals(r); m=MOMENT[name]
        cf,cw=lint(r,m)
        for label,a in plants(r).items():
            d=diff(cv,vals(a)); lf,lw=lint(a,m)
            newf=[l for l in lf if l not in cf]; neww=[l for l in lw if l not in cw]
            rows.append(dict(template=name,plant=label,words=d,lint_fail=len(newf),lint_warn=len(neww),cm=round(hand_move(r,a),1),
                             lint_first=(newf+neww)[:1]))
        for amp in (5,10,15):
            for s in range(20):
                d=diff(cv,vals(noisy(r,amp,s)))
                noise.append(dict(template=name,amp=amp,seed=s,words=d))
    json.dump(dict(rows=rows,noise=noise),open('x1_results.json','w'),indent=1)
    from collections import defaultdict
    by=defaultdict(list)
    for x in rows: by[x['plant'][:3]].append(x)
    print('plant | n | caught by pose words | caught by lint FAIL | lint FAIL or WARN | median hand move cm')
    for k in sorted(by):
        xs=by[k]; n=len(xs)
        print(f"{xs[0]['plant']} | {n} | {sum(bool(x['words']) for x in xs)} | {sum(x['lint_fail']>0 for x in xs)} | {sum((x['lint_fail']+x['lint_warn'])>0 for x in xs)} | {np.median([x['cm'] for x in xs]):.0f}")
    for amp in (5,10,15):
        xs=[x for x in noise if x['amp']==amp]
        print(f'noise ±{amp}°: {sum(bool(x["words"]) for x in xs)} of {len(xs)} flagged by pose words')
    for x in rows:
        print(x['template'],'|',x['plant'][:3],'|',','.join(x['words']) or '-','|',x['cm'],'| lint',x['lint_fail'],x['lint_warn'],x['lint_first'])

if __name__=='__main__':
    main()
