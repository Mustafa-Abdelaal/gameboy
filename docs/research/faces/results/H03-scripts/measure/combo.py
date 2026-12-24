import sys
from limits import *
job=sys.argv[1]
if job=='a':
  for s in (.7,.8,.9,1.1,1.15):
    for y in (-9,-6,-3,6,9,12,15): print('s',s,'yaw',y,f(measure(y,0,s)),flush=True)
else:
  T={'Eye_Tired':.05*0}
  for y,p in ((-5,4),(-6,-5),(10,4),(12,-5),(-4,-8),(8,-8)):
    sh={} if p==0 else ({'Eye_Tired':-.1*p,'Eye_Lowereyelid':.1*p} if p<0 else {'Eye_Ha':min(.35,p*.09),'Eye_Lowereyelid':.1*p})
    print('yp',y,p,f(measure(y,p,1,sh)),flush=True)
  for nm,sh in {'happy squint low.5':{'Eye_Lowereyelid':.5},'jito.55':{'Eye_Jito':.55},'jito.65+low1':{'Eye_Jito':.65,'Eye_Lowereyelid':1},'hostility.9':{'Eye_Hostility':.9},'ha.35':{'Eye_Ha':.35}}.items():
    print(nm,f(measure(0,0,1,sh)),flush=True)
