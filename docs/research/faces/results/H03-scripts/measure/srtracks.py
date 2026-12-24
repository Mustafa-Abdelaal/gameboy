import sys,math; sys.path.insert(0,'/root/w/repo/docs/research/animation/results/D02-scripts'); import godot_res as g
def rows(k,st):
    if isinstance(k,dict): k=k.get('values') or []
    return [tuple(k[i:i+st]) for i in range(0,len(k),st)]
import re
def ang(a,b):
    d=abs(sum(x*y for x,y in zip(a,b))); return math.degrees(2*math.acos(min(1,d)))
if __name__=='__main__':
    f,pat=sys.argv[1:3]; a=g.animations(f)
    for n,c in a.items():
        o=[]
        for typ,path,keys in g.tracks(c):
            if not re.search(pat,path) or keys is None: continue
            st=6 if typ=='rotation_3d' else 5
            try: r=rows(keys,st)
            except Exception as e: continue
            if len(r)<1: continue
            b=path.split(':')[-1]
            if typ=='rotation_3d':
                m=max(ang(x[2:6],r[0][2:6]) for x in r); 
                if m>.3: o.append(f'{b} rot max {m:.1f}deg from first, {len(r)} keys')
            else:
                v=[max(x[2+i] for x in r)-min(x[2+i] for x in r) for i in range(3)]
                if typ=='scale_3d': 
                    s=[x[2] for x in r]; 
                    if min(s)<.98 or max(s)>1.02 : o.append(f'{b} scale {min(s):.2f}..{max(s):.2f}')
                elif max(v)>.0004: o.append(f'{b} pos range mm {[round(1000*q,1) for q in v]}')
        if o: print(n,round(c.get('length',0),2),'|',' ; '.join(o))
