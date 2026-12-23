"""Read Main / Main/Root_M curves from a Unity .anim (HSR export) and print root path per frame at 60 fps."""
import sys, re, math, json

def parse(path):
    sec=None; keys=[]; cur=None; out={}
    num=re.compile(r'(\w): ([-+0-9.eEInfa]+)')
    stop=None
    with open(path) as f:
        for line in f:
            if line.startswith('  m_') and not line.startswith('   '):
                sec=line.split(':')[0].strip(); keys=[]; continue
            if 'm_StopTime:' in line: stop=float(line.split(':')[1])
            if sec not in ('m_RotationCurves','m_PositionCurves','m_ScaleCurves'): continue
            s=line.strip()
            if s.startswith('time:'):
                cur={'t':float(s[5:])}; keys.append(cur)
            elif s.startswith(('value:','inSlope:','outSlope:')) and cur is not None:
                k,v=s.split(':',1)
                cur[k]={a:float(b) for a,b in num.findall(v)}
            elif s.startswith('path:'):
                p=s[5:].strip()
                if p in ('Main','Main/Root_M','','motion'): out[(sec,p)]=keys
                keys=[]
    return out, stop

def ev(keys,t,comps):
    if not keys: return None
    if t<=keys[0]['t']: return [keys[0]['value'][c] for c in comps]
    if t>=keys[-1]['t']: return [keys[-1]['value'][c] for c in comps]
    lo,hi=0,len(keys)-1
    while hi-lo>1:
        m=(lo+hi)//2
        if keys[m]['t']<=t: lo=m
        else: hi=m
    a,b=keys[lo],keys[hi]; d=b['t']-a['t']; u=(t-a['t'])/d
    r=[]
    for c in comps:
        p0,p1=a['value'][c],b['value'][c]; m0=a['outSlope'][c]*d; m1=b['inSlope'][c]*d
        if not (math.isfinite(m0) and math.isfinite(m1)): r.append(p0); continue
        u2,u3=u*u,u*u*u
        r.append((2*u3-3*u2+1)*p0+(u3-2*u2+u)*m0+(-2*u3+3*u2)*p1+(u3-u2)*m1)
    return r

def qmul(a,b):
    ax,ay,az,aw=a; bx,by,bz,bw=b
    return [aw*bx+ax*bw+ay*bz-az*by, aw*by-ax*bz+ay*bw+az*bx, aw*bz+ax*by-ay*bx+az*bw, aw*bw-ax*bx-ay*by-az*bz]
def qn(q):
    n=math.sqrt(sum(x*x for x in q)) or 1; return [x/n for x in q]
def qrot(q,v):
    x,y,z,w=q; r=qmul(qmul(q,[v[0],v[1],v[2],0]),[-x,-y,-z,w]); return r[:3]

def sample(path,fps=60):
    d,stop=parse(path); n=int(round(stop*fps))+1; out=[]
    for f in range(n):
        t=f/fps
        mp=ev(d.get(('m_PositionCurves','Main')),t,'xyz') or [0,0,0]
        mr=qn(ev(d.get(('m_RotationCurves','Main')),t,'xyzw') or [0,0,0,1])
        ms=ev(d.get(('m_ScaleCurves','Main')),t,'xyz') or [1,1,1]
        hp=ev(d.get(('m_PositionCurves','Main/Root_M')),t,'xyz') or [0,0,0]
        hr=qn(ev(d.get(('m_RotationCurves','Main/Root_M')),t,'xyzw') or [0,0,0,1])
        o=ev(d.get(('m_PositionCurves','motion')),t,'xyz')
        rv=qrot(mr,[hp[i]*ms[i] for i in range(3)])
        w=[mp[i]+rv[i] for i in range(3)]
        out.append((w,qn(qmul(mr,hr)),mp,o))
    return out,d

def angle(q,q0):
    d=abs(sum(a*b for a,b in zip(q,q0))); return math.degrees(2*math.acos(min(1,d)))

if __name__=='__main__':
    ref,_=sample(sys.argv[1]); w0,q0=ref[0][0],ref[0][1]
    step=int(sys.argv[3]) if len(sys.argv)>3 else 3
    s,d=sample(sys.argv[2])
    print(sys.argv[2].split('/')[-1],'frames',len(s)-1,'ref hips',[round(x,3) for x in w0],'curves',[(k[0][2:5],k[1],len(v)) for k,v in d.items()])
    # pelvis up axis: the local axis that points up in the reference pose
    ax=max([[1,0,0],[-1,0,0],[0,1,0],[0,-1,0],[0,0,1],[0,0,-1]],key=lambda a:qrot(q0,a)[1])
    prev=None
    for f,(w,q,mp,o) in enumerate(s):
        if f%step==0 or f==len(s)-1:
            u=qrot(q,ax); tilt=math.degrees(math.acos(max(-1,min(1,u[1]))))
            v=0 if prev is None else math.dist(w,prev[1])/((f-prev[0])/60)
            print(f'{f:4d} x={w[0]:7.3f} y={w[1]:7.3f} z={w[2]:7.3f} tilt={tilt:5.0f} rot={angle(q,q0):4.0f} v={v:5.1f}'+(f' motion={[round(x,2) for x in o]}' if o else ''))
            prev=(f,w)
