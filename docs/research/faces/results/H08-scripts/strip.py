"""Draws a compiled face track as a strip of close-ups. usage: strip.py out.png track(heavy|today) f1,f2,..."""
import sys,json,os
from PIL import Image,ImageDraw
import facetrack as F, face, today
def at(T,f):
    i=f-T['start']; w={}
    MESH={s:m for m,l in face.SH.items() for s in l}
    for k,c in T['curves'].items():
        if k in MESH and abs(c[i])>1e-3: w.setdefault(MESH[k],{})[k]=c[i]
    return w,i
def strip(T,fr,out,size=256,labels=True,cols=8):
    n=len(fr); r=(n+cols-1)//cols; im=Image.new('RGB',(cols*size,r*size)); d=ImageDraw.Draw(im)
    for j,f in enumerate(fr):
        w,i=at(T,f); c=T['curves']; g=(c.get('gaze_x',[0]*999)[i],c.get('gaze_y',[0]*999)[i])
        im.paste(face.draw(w,size=size,gaze=g if max(map(abs,g))<.02 else (0,0)),(j%cols*size,j//cols*size))
        if labels: d.text((j%cols*size+6,j//cols*size+4),str(f),fill=(255,255,0))
    im.save(out)
if __name__=='__main__':
    L=F.lib()
    T=today.HEAVY if sys.argv[2]=='today' else F.build(json.load(open('heavy.json')),json.load(open('heavy_marks.json')),L,1)
    strip(T,[int(x) for x in sys.argv[3].split(',')],sys.argv[1])
