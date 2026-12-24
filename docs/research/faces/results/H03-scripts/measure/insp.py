import sys,re; sys.path.insert(0,'/root/w/s'); from glb import *
from collections import Counter
g=Glb(sys.argv[1]); pat=re.compile(sys.argv[2],re.I)
for i,n in enumerate(g.name):
    if pat.search(n) and 'mesh' not in g.j['nodes'][i]: print('bone',i,n,'parent',g.name[g.parent.get(i,0)],'pos mm',np.round(g.g[i][:3,3]*1000,1),'x',np.round(g.g[i][:3,0],2),'y',np.round(g.g[i][:3,1],2))
for i,x in enumerate(g.j['nodes']):
    if 'mesh' not in x: continue
    for k,r in enumerate(g.mesh(i)):
        P=g.skin(r); c=Counter()
        if 'J' in r:
            for a,w in zip(r['J'],r['W']):
                for q,ww in zip(a,w):
                    if ww>.01: c[g.name[r['joints'][q]]]+=1
        mt=g.j['materials'][r['mat']]['name'] if r['mat'] is not None else ''
        print('mesh',x['name'],k,'v',len(P),'t',len(r['idx']),mt,'min',np.round(P.min(0)*1000,1),'max',np.round(P.max(0)*1000,1),'morphs',len(r['morph']),{a:b for a,b in c.items() if pat.search(a)} , len(c))
