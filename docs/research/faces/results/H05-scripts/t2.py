import sys,json; sys.path[:0]=['/root/h05/scripts','/root/h05/beats']
from facelab import *; from play import *
doc=json.load(open('beats.json')); f=Face('/root/w/repo2/gb','alice'); by={b['name']:b for b in doc['beats']}
kw=dict(W=200,H=170,dist=0.72,side=0.12,height=0.0,look=0.03,fov=9)
sheet([(f'A01 {k}',f.draw({'Mouth_A01':k},**kw)) for k in(.05,.1,.15,.2,.25,.3,.35,.4,.5,.6,.8,1)]+[(f'Smile02 {k}',f.draw({'Mouth_Smile02':k},**kw)) for k in(.1,.2,.3,.4,.5,.7)]+[(f'Doya02 {k}',f.draw({'Mouth_Doya02':k},**kw)) for k in(.1,.3,.5,.7,.9,1.1)]+[(f'Angry03 {k}',f.draw({'Mouth_Angry03':k},**kw)) for k in(.1,.2,.3,.5,.8,1)]+[(f'Fury01 {k}',f.draw({'Mouth_Fury01':k},**kw)) for k in(.1,.2,.35,.5,.8,1.1)],6,'/root/h05/out/t2_mouth.png')
kw=dict(W=190,H=190,dist=0.72,side=0.12,height=0.05,look=0.06,fov=22)
cells=[]
for c,frs in (('smug_oh_innocent',[17,50,60,63,66,70,90,107,110,113,140,142,155,158,162,169,200,220]),('effort_winded_relief',[20,45,60,89,94,102,120,150,154,158,166,180,200,226]),('pain_determined',[2,20,40,83,87,90,97,120])):
    for x in frs: w,h,g=play_chain(doc,c,x); cells.append((f'{c[:14]} {x}',f.draw(w,head=h,gaze=g,**kw)))
sheet(cells,9,'/root/h05/out/t2_chain.png')
