import json, math, numpy as np, sys
R=json.load(open("/root/scratchD01/out/rig.json"))
def turnfeat(a):
    a=np.array(a)
    # deviation relative to final value (target in body frame is 0, but gravity can bias; use last 20 frames mean)
    base=a[-20:].mean(); x=a-base
    pk=int(np.argmax(np.abs(x[:60]))); p=x[pk]
    # next opposite extreme
    ext=[i for i in range(pk+1,len(x)-1) if (x[i]-x[i-1])*(x[i+1]-x[i])<=0 and np.sign(x[i])!=np.sign(p) and abs(x[i])>0.05]
    over=None; per=None; zeta=None
    if ext:
        e=ext[0]; over=abs(x[e]/p); per=2*(e-pk)
        if over>0: L=math.log(over); zeta=-L/math.sqrt(math.pi**2+L**2)
    else: zeta=1.0; over=0.0
    settle=next((i for i in range(len(x)) if (np.abs(x[i:])<1.0).all()),None)
    return dict(peak=abs(p),peak_frame=pk,over=over,period=per,zeta=zeta,settle=settle,bias=base)
rows=[]
for r in R:
    c=r["cfg"]
    if c["motion"]=="turn":
        f=turnfeat(r["first"]); t=turnfeat(r["tip"])
        rows.append((c,f,t))
def show(filt):
    print("L    n  s    d    g   | first: peak  pkfr over  zeta  period settle | tip: peak pkfr settle | theory T, zeta")
    for c,f,t in rows:
        if not filt(c): continue
        k=c["s"]/60/c["L"]; dd=c["d"]
        cw=(2-dd-k)/(2*math.sqrt(1-dd))
        if abs(cw)<1:
            T=2*math.pi/math.acos(cw); delta=-T/2*math.log(1-dd); z=delta/math.sqrt(4*math.pi**2+delta**2)
            th="%5.1f %4.2f"%(T,z)
        else: th="  over"
        print("%.2f %d %4.2f %.2f %.1f | %5.1f %4d %5s %5s %5s %5s | %5.1f %4d %5s | %s"%(c["L"],c["n"],c["s"],c["d"],c["g"],f["peak"],f["peak_frame"],
          "%.2f"%f["over"] if f["over"] is not None else "-", "%.2f"%f["zeta"] if f["zeta"] is not None else "-", f["period"], f["settle"], t["peak"],t["peak_frame"],t["settle"],th))
show(lambda c: c["g"]==0 and c["n"]==1 and c["d"] in (0.1,0.2,0.4))

def other(m):
    print("==",m)
    for r in R:
        c=r["cfg"]
        if c["motion"]!=m or c["n"]!=1 or c["d"]!=0.4: continue
        a=np.array(r["first"]); t=np.array(r["tip"])
        if m=="droop":
            print("L %.2f s %4.2f g %.1f  droop first %5.1f tip %5.1f   theory asin(g/s)=%s"%(c["L"],c["s"],c["g"],a[-20:].mean(),t[-20:].mean(), "%.1f"%math.degrees(math.asin(c["g"]/c["s"])) if c["g"]<c["s"] else ">90"))
        else:
            print("L %.2f s %4.2f g %.1f  final dev first %6.1f tip %6.1f   max speed %5.1f deg/frame"%(c["L"],c["s"],c["g"],a[-20:].mean(),t[-20:].mean(), np.abs(np.diff(t)).max()))
import sys
if len(sys.argv)>1: other(sys.argv[1])
