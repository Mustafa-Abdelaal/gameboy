import sys, json, statistics as st
import os; sys.path.insert(0,os.path.dirname(os.path.abspath(__file__)))
import godot_res as g, measure as m
chars=sys.argv[2:]
rows=[]
tracktypes={}
for c in chars:
    lib=g.animations(f'assets/characters/{c}/{c}_imported.res')
    for n,p in lib.items():
        for t,path,k in g.tracks(p):
            if t!='rotation_3d':
                key=(c,t,path.split(':')[-1]); tracktypes[key]=tracktypes.get(key,0)+1
        r=m.analyse(p,n)
        if r: r['char']=c; rows.append(r)
json.dump(rows,open(sys.argv[1],'w'))
print('clips',len(rows))
print('clips with any exact-hold frame (<0.02 deg/frame on every main bone):',sum(1 for r in rows if r['exact_hold_frames']>0))
print('longest exact hold overall', max(r['longest_exact'] for r in rows), [ (r['char'],r['clip'],r['longest_exact']) for r in rows if r['longest_exact']>=3][:20])
print('non-rotation track kinds:')
kinds={}
for (c,t,b),n in tracktypes.items(): kinds.setdefault((c,t),[]).append(b)
for k,v in kinds.items(): print(' ',k,len(v),v[:8])
def grp(r):
    n=r['clip']
    for key,lab in (('StandBy','idle'),('TeamStandBy','team idle'),('Ready_Loop','ready loop'),('Skill01_Ready','ready'),('Skill01','basic (Skill01)'),('Skill02','skill (Skill02)'),('Hit_L','light hit'),('Hit_H','heavy hit'),('Die','defeat'),('Stun_Loop','stun loop')):
        if n.endswith(key) or n=='Ani_'+key: return lab
    return None
G={}
for r in rows:
    l=grp(r)
    if l: G.setdefault(l,[]).append(r)
for l,rs in G.items():
    def med(k): 
        v=[r[k] for r in rs if r[k] is not None]; return round(st.median(v),2) if v else None
    print(l,len(rs),'peak',med('peak_deg_per_frame'),'near_hold',med('near_hold_frames'),'longest_near',med('longest_near'),'secondary_during_holds',med('secondary_deg_per_frame_during_near_holds'),
          'fingers', med('fingers_moving'),'/',med('fingers_total'),'hair',med('hair_moving'),'/',med('hair_total'),'cloth',med('cloth_moving'),'/',med('cloth_total'))
