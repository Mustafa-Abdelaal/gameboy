import sys,json; sys.path[:0]=['/root/h05/scripts','/root/h05/beats']
from facelab import *; from play import *
from PIL import Image
doc=json.load(open('beats.json')); by={b['name']:b for b in doc['beats']}; f=Face('/root/w/repo2/gb','alice')
cu=dict(W=300,H=300,dist=0.72,side=0.12,height=0.05,look=0.06,fov=22); front=dict(W=300,H=300,dist=1.65,side=1.0,height=-.0,look=0.06,fov=11)
# battle: 10.9 m away; 1080-line picture, fov about 37.5 -> 48x48 px crop round the head
F=1080/2/math.tan(math.radians(37.5/2)); fb=2*math.degrees(math.atan(24/F)); bt=dict(W=48,H=48,dist=10.9,side=0.9,height=0.5,look=0.06,fov=fb)
def chg(a,b): return int((np.abs(a.astype(int)-b.astype(int)).max(2)>24).sum())
print('changed pixels against neutral, same head: close-up 300x300 | battle 48x48 at strength 1.0 and 1.3')
n0=f.draw({},**cu); b0=f.draw({},**bt); cells=[('neutral battle',np.array(Image.fromarray(b0).resize((192,192),0)))]
for n in by:
    x=(by[n]['marks']['hold'][0]+by[n]['marks']['hold'][1])//2
    if n.startswith('effort'): x=by[n]['marks']['peak']+2
    if n.startswith('pain'): x=6
    w,h,g=sample(by[n],x); w13,h13,_=sample(by[n],x,1.3)
    B=f.draw(w,gaze=g,**bt); B13=f.draw(w13,gaze=g,**bt); BH=f.draw(w13,head=h13,gaze=g,**bt)
    print('%-22s f%-3d %6d | %4d %4d | with head %4d'%(n,x,chg(n0,f.draw(w,gaze=g,**cu)),chg(b0,B),chg(b0,B13),chg(b0,BH)))
    if n.endswith('short') or n in('determined','winded'): cells.append((n+' x1.3',np.array(Image.fromarray(BH).resize((192,192),0))))
sheet(cells,6,'/root/h05/out/t3_battle.png')
cells=[]
for n in ('smug_short','oh_short','innocent_smile_short','effort_short','calm_menace_short','pain_short','relief_short'):
    x={'effort':14,'pain':6,'relief':24}.get(n.split('_')[0],by[n]['marks']['hold'][0]+8)
    for k in (.6,.8,1,1.3):
        w,h,g=sample(by[n],x,k); cells.append((f'{n} x{k}',f.draw(w,head=h,gaze=g,**{**cu,'W':200,'H':200})))
sheet(cells,8,'/root/h05/out/t3_strength.png')
