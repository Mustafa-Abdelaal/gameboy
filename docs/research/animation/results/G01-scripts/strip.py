# usage: strip.py ffmpeg out.png video:start_s:nframes:step ...  (one row per spec, frame numbers printed)
import sys,subprocess,re
import numpy as np
from PIL import Image,ImageDraw
ff,out=sys.argv[1],sys.argv[2]
W,H=213,120
rows=[]
for spec in sys.argv[3:]:
    p,s,n,step=spec.split(':'); s=float(s);n=int(n);step=int(step)
    info=subprocess.run([ff,'-hide_banner','-i',p],capture_output=True,text=True).stderr
    fps=float(re.search(r'([\d.]+) fps',info).group(1))
    f0=max(0,round(s*fps))
    raw=subprocess.run([ff,'-v','error','-i',p,'-vf',f'select=between(n\\,{f0}\\,{f0+n*step-1}),scale={W}:{H}','-fps_mode','passthrough','-f','rawvideo','-pix_fmt','rgb24','-'],capture_output=True).stdout
    a=np.frombuffer(raw,np.uint8).reshape(-1,H,W,3)[::step]
    row=Image.new('RGB',(W*n,H),'black')
    for i,fr in enumerate(a[:n]):
        im=Image.fromarray(fr); d=ImageDraw.Draw(im)
        d.rectangle([0,0,70,11],fill='black'); d.text((2,0),f'{p.split("/")[-1][:-4]} f{f0+i*step}',fill='yellow')
        row.paste(im,(i*W,0))
    rows.append(row)
sheet=Image.new('RGB',(max(r.width for r in rows),H*len(rows)+4*len(rows)),(255,0,255))
for i,r in enumerate(rows): sheet.paste(r,(0,i*(H+4)))
sheet.save(out)
