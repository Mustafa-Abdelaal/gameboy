# usage: sheet.py video out.jpg cols tilew frame,frame,...   (rows separated by ';' start on a new row)
import sys,subprocess,numpy as np,cv2,imageio_ffmpeg,re
FF=imageio_ffmpeg.get_ffmpeg_exe()
p,out,cols,tw,spec=sys.argv[1],sys.argv[2],int(sys.argv[3]),int(sys.argv[4]),sys.argv[5]
rows=[[int(x) for x in r.split(",")] for r in spec.split(";") if r]
th=tw*9//16
want=sorted({f for r in rows for f in r if f>=0})
b=b""
for k in range(0,len(want),60):
    sel="+".join(f"eq(n\\,{f})" for f in want[k:k+60])
    b+=subprocess.run([FF,"-v","error","-i",p,"-vf",f"select='{sel}',scale={tw}:{th}","-fps_mode","passthrough","-pix_fmt","bgr24","-f","rawvideo","-"],capture_output=True).stdout
got={f:np.frombuffer(b[i*tw*th*3:(i+1)*tw*th*3],np.uint8).reshape(th,tw,3).copy() for i,f in enumerate(want) if (i+1)*tw*th*3<=len(b)}
lines=[]
for r in rows:
    for k in range(0,len(r),cols):
        tiles=[]
        for f in r[k:k+cols]:
            t=got.get(f,np.zeros((th,tw,3),np.uint8))
            cv2.rectangle(t,(0,0),(8+9*len(str(f)),16),(0,0,0),-1)
            cv2.putText(t,str(f),(3,12),0,0.45,(0,255,255),1)
            tiles.append(t)
        while len(tiles)<cols: tiles.append(np.zeros((th,tw,3),np.uint8))
        lines.append(np.hstack([np.pad(t,((1,1),(1,1),(0,0)),constant_values=128) for t in tiles]))
cv2.imwrite(out,np.vstack(lines),[cv2.IMWRITE_JPEG_QUALITY,82])
