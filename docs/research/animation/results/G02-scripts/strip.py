# strip.py video out.jpg start end [step]   8 per row, 240 px wide
import sys,subprocess
p,out,a,b=sys.argv[1],sys.argv[2],int(sys.argv[3]),int(sys.argv[4])
st=int(sys.argv[5]) if len(sys.argv)>5 else 1
subprocess.run([sys.executable,"-I","scripts/sheet.py",p,out,"8","240",",".join(map(str,range(a,b,st)))],check=True)
