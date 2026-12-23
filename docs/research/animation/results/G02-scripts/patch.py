# offset of fixed background patches against frame a, as % of picture height; boxes are x,y fractions of the top-left corner
import sys,subprocess,numpy as np,cv2,imageio_ffmpeg
FF=imageio_ffmpeg.get_ffmpeg_exe(); W,H=640,360; PW,PH=96,64; R=40
def run(n,a,b,boxes):
    raw=subprocess.run([FF,"-v","error","-i",f"dl/{n}.mp4","-vf",f"select='between(n\\,{a}\\,{b})',scale={W}:{H}","-fps_mode","passthrough","-pix_fmt","gray","-f","rawvideo","-"],capture_output=True).stdout
    fr=[np.frombuffer(raw[i*W*H:(i+1)*W*H],np.uint8).reshape(H,W) for i in range(len(raw)//(W*H))]
    out=[]
    for i,f in enumerate(fr):
        got=[]
        for bx,by in boxes:
            x,y=int(bx*W),int(by*H); t=fr[0][y:y+PH,x:x+PW]
            x0,y0=max(0,x-R),max(0,y-R)
            res=cv2.matchTemplate(f[y0:y+PH+R,x0:x+PW+R],t,cv2.TM_CCOEFF_NORMED)
            _,q,_,loc=cv2.minMaxLoc(res)
            if q>0.55: got.append(((x0+loc[0]-x)*100/H,(y0+loc[1]-y)*100/H))
        if got:
            m=np.median(np.array(got),axis=0); out.append(f"{a+i}:{m[0]:+.1f},{m[1]:+.1f}/{len(got)}")
        else: out.append(f"{a+i}:x")
    print(n,a,b,"|"," ".join(out))
for spec in sys.argv[1:]:
    n,a,b,bx=spec.split(":")
    run(n,int(a),int(b),[tuple(map(float,p.split(","))) for p in bx.split(";")])
