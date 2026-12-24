import sys; sys.path.insert(0,'/root/w/s'); from glb import *
R='/root/w/repo/assets/characters/'
for c in ['alice','raiden_shogun','lasignora']:
    g=Glb(R+f'{c}/{c}.glb'); n=lambda s:g.name.index(s)
    for mn in ['Pupil','EyeStar']:
        if mn not in g.name: continue
        for r in g.mesh(n(mn)):
            P=g.skin(r)*1000; L=P[:,0]>0
            # connected parts by index
            par=list(range(len(P)))
            def f(a):
                while par[a]!=a: par[a]=par[par[a]]; a=par[a]
                return a
            # weld by position
            key={}
            for i,p in enumerate(np.round(P,2)): par[f(i)]=f(key.setdefault(tuple(p),i))
            for t in r['idx']: par[f(t[1])]=f(t[0]); par[f(t[2])]=f(t[0])
            gr={}
            for i in range(len(P)): gr.setdefault(f(i),[]).append(i)
            print(c,mn)
            for k,v in gr.items():
                q=P[v]
                if q[:,0].mean()<0: continue
                print('  part v',len(v),'min',np.round(q.min(0),1),'max',np.round(q.max(0),1),'uv',np.round(r['uv'][v].min(0),3),np.round(r['uv'][v].max(0),3))
