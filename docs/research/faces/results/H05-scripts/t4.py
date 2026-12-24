import sys,json; sys.path[:0]=['/root/h05/scripts','/root/h05/beats']
from facelab import *; from play import *
doc=json.load(open('/root/h05/beats/beats.json')); by={b['name']:b for b in doc['beats']}
kw=dict(W=190,H=190,dist=0.72,side=0.12,height=0.05,look=0.06,fov=22)
for ch in sys.argv[1:]:
    f=Face('/root/w/repo2/gb',ch); names=set(json.load(open(f'/root/h05/beats/shapes_{ch}.json'))); fb=doc['fallback']
    full=f.draw({},**kw).astype(int)
    print(ch,'brow pixels changed: with fringe / without')
    import inspect
    cells=[('neutral',f.draw({},**kw))]
    for n in ('smug_short','pleased_short','oh_short','comic_pause_long','innocent_smile_short','effort_short','calm_menace_short','pain_short','relief_short','relief_long','determined','shock_tremble','wink','winded'):
        b=by[n]; x={'effort_short':15,'pain_short':6,'relief_short':25,'relief_long':125,'wink':19,'comic_pause_long':100}.get(n,b['marks']['hold'][0]+8)
        w,h,g=sample(b,x); w={(s if s in names or s.startswith('eye_shut') else fb.get(s,s)):v for s,v in w.items()}
        cells.append((f'{n} {x}',f.draw(w,head=h,gaze=g,**kw)))
    sheet(cells,8,f'/root/h05/out/t4_{ch}.png')
