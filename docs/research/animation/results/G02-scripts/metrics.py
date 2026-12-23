# per frame metrics for each video: brightness, white share, frame difference, global shift (phase correlation)
import sys,subprocess,numpy as np,cv2,imageio_ffmpeg,re,json
FF=imageio_ffmpeg.get_ffmpeg_exe()
W,H=320,180
def info(p):
    e=subprocess.run([FF,"-i",p],capture_output=True,text=True).stderr
    fps=float(re.search(r"([\d.]+) fps",e).group(1))
    h,m,s=re.search(r"Duration: (\d+):(\d+):([\d.]+)",e).groups()
    return fps,int(h)*3600+int(m)*60+float(s)
def frames(p):
    pr=subprocess.Popen([FF,"-v","error","-i",p,"-vf",f"scale={W}:{H}","-pix_fmt","bgr24","-f","rawvideo","-"],stdout=subprocess.PIPE)
    while True:
        b=pr.stdout.read(W*H*3)
        if len(b)<W*H*3: break
        yield np.frombuffer(b,np.uint8).reshape(H,W,3)
for p in sys.argv[1:]:
    fps,dur=info(p); prev=None; rows=[]
    win=cv2.createHanningWindow((W,H),cv2.CV_32F)
    for i,f in enumerate(frames(p)):
        g=cv2.cvtColor(f,cv2.COLOR_BGR2GRAY).astype(np.float32)
        br=float(g.mean()); wh=float((g>235).mean()); dk=float((g<25).mean())
        sat=float(cv2.cvtColor(f,cv2.COLOR_BGR2HSV)[:,:,1].mean())
        if prev is None: d=0;dx=dy=r=0
        else:
            d=float(np.abs(g-prev).mean())
            (dx,dy),r=cv2.phaseCorrelate(prev,g,win)
        rows.append((i,br,wh,dk,sat,d,dx,dy,r)); prev=g
    np.save(p.replace(".mp4",".npy"),np.array(rows))
    print(p.split("/")[-1],fps,round(dur,1),len(rows))
