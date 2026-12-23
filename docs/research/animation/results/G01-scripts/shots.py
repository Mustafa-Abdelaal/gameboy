import sys,subprocess,re
import numpy as np
from PIL import Image,ImageDraw
ff,out=sys.argv[1],sys.argv[2]; W,H=213,120; rows=[]
for spec in sys.argv[3:]:
    p,cuts,dur=spec.split(':'); c=[0]+[float(x) for x in cuts.split(',')]+[float(dur)]
    raw=subprocess.run([ff,'-v','error','-i',p,'-vf',f'scale={W}:{H}','-f','rawvideo','-pix_fmt','rgb24','-'],capture_output=True).stdout
    a=np.frombuffer(raw,np.uint8).reshape(-1,H,W,3); fps=24
    for k in range(len(c)-1):
        s,e=int(c[k]*fps),int(c[k+1]*fps)-1
        if e-s<6: continue
        r=Image.new('RGB',(W*3,H))
        for i,f in enumerate([s+1,(s+e)//2,max(s,e-1)]):
            im=Image.fromarray(a[min(f,len(a)-1)]); d=ImageDraw.Draw(im); d.rectangle([0,0,110,11],fill='black'); d.text((2,0),f'{p.split("/")[-1][:-4]} {c[k]:.1f}-{c[k+1]:.1f}s',fill='yellow'); r.paste(im,(i*W,0))
        rows.append(r)
half=(len(rows)+1)//2
sheet=Image.new('RGB',(W*6+12,half*(H+3)),(255,0,255))
for i,r in enumerate(rows): sheet.paste(r,((i//half)*(W*3+12),(i%half)*(H+3)))
sheet.save(out)
