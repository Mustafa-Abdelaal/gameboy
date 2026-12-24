import sys,json; sys.path[:0]=['/root/h05/scripts','/root/h05/beats']
from facelab import *; from play import sample
doc=json.load(open('/root/h05/beats/beats.json')); f=Face('/root/w/repo2/gb',sys.argv[1]); names=sys.argv[3].split(',')
kw=dict(W=230,H=230,dist=0.72,side=0.12,height=0.05,look=0.06,fov=22)
cells=[]
for n in names:
    b=next(x for x in doc['beats'] if x['name']==n)
    fr=sorted({k[0] for t in b['tracks'].values() for k in t}|{k[0] for k in b['head']}); c=[0]
    m=b['marks']; L=b['length']; want=[0,(m['peak'])//2 if m['peak']>3 else 1,m['peak'],m['hold'][0]+4,(m['hold'][0]+m['hold'][1])//2,m['hold'][1]-2,L]
    want=list(map(int,sys.argv[4].split(','))) if len(sys.argv)>4 else want
    for x in want:
        w,h,g=sample(b,x); cells.append((f'{n} {x}',f.draw(w,head=h,gaze=g,**kw)))
sheet(cells,7,sys.argv[2])
