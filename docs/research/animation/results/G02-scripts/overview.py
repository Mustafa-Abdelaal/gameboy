# overview.py video out.jpg step_frames [start end]
import sys,subprocess,numpy as np
p,out,step=sys.argv[1],sys.argv[2],int(sys.argv[3])
n=len(np.load(p.replace(".mp4",".npy")))
a=int(sys.argv[4]) if len(sys.argv)>4 else 0
b=int(sys.argv[5]) if len(sys.argv)>5 else n
fr=list(range(a,b,step))
subprocess.run([sys.executable,"-I","scripts/sheet.py",p,out,"10","192",",".join(map(str,fr))],check=True)
