"""Which body clips move face bones or face shapes? python3 -I scan_faces.py <D02-scripts folder> file.res ..."""
import sys,math,re; sys.path.insert(0,sys.argv[1]); import godot_res as g
K=re.compile(r'brow|eye|lid|lip|mouth|jaw|cheek|teeth|tongue|nose|face|wink|smile',re.I)
for f in sys.argv[2:]:
    try: lib=g.animations(f)
    except Exception as e: print(f,'ERR',e); continue
    types={}; act=[]
    for n,c in lib.items():
        L=c.get('length',0) or 0; best=[]
        for typ,path,keys in g.tracks(c):
            types[typ]=types.get(typ,0)+1
            b=path.split(':')[-1]
            if not K.search(b): continue
            k=list(keys); w={'position_3d':5,'rotation_3d':6,'scale_3d':5,'blend_shape':3}.get(typ)
            if not w or len(k)<2*w: continue
            rows=[k[i+2:i+w] for i in range(0,len(k),w)]
            if typ=='rotation_3d': d=max(math.degrees(2*math.acos(min(1,abs(sum(a*b for a,b in zip(rows[0],r)))))) for r in rows); lim=1
            elif typ=='position_3d': d=1000*max(math.dist(rows[0],r) for r in rows); lim=.5
            else: d=max(math.dist(rows[0],r) for r in rows); lim=.05
            if d>lim: best.append((round(d,1),typ[:3],b))
        if best: best.sort(reverse=True); act.append((n,round(L*60),len(best),best[:4]))
    print('==',f.split('/')[-1],len(lib),'clips',types,'moving faces:',len(act))
    for a in act[:12]: print('   ',a)
