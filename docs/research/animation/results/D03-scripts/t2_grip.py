"""D03 T2: do the fingers wrap the weapon handle? Star Rail's own holding pose against the recipe
builder's single curl, in the weapon's own frame. Usage: REPO=<repo> python3 -I t2_grip.py"""
import sys, os, numpy as np
sys.path.insert(0, os.path.dirname(os.path.abspath(__file__)))
from handlib import *
REPO=os.environ.get('REPO','.')
def eul(v):
    x,y,z=np.radians(v)
    Rx=np.array([[1,0,0],[0,np.cos(x),-np.sin(x)],[0,np.sin(x),np.cos(x)]]); Ry=np.array([[np.cos(y),0,np.sin(y)],[0,1,0],[-np.sin(y),0,np.cos(y)]]); Rz=np.array([[np.cos(z),-np.sin(z),0],[np.sin(z),np.cos(z),0],[0,0,1]])
    return Ry@Rx@Rz
def qm(q):
    x,y,z,w=q
    return np.array([[1-2*(y*y+z*z),2*(x*y-z*w),2*(x*z+y*w)],[2*(x*y+z*w),1-2*(x*x+z*z),2*(y*z-x*w)],[2*(x*z-y*w),2*(y*z+x*w),1-2*(x*x+y*y)]])
# skin numbers from content/skins/*_default.tres; handle radius from the weapon mesh (handle.py)
W={'saber':('Ani_Skill01_Ready_Loop',(-0.053,0.015,0.051),(0,-20,110),0.013,(-0.10,0.10)),
   'phainon':('Ani_StandBy',(-0.0006,0.0235,0.09),(2.3625,2.4652,92.4387),0.015,(-0.36,-0.06)),
   'welt':('Ani_StandBy',(0.102,0.04,0.013),(0,40,-90),0.016,(-0.20,0.00))}
FR=0.009   # finger half-thickness, guess from hand width / 3.4
S='Right'
def joints(h, Ph, Gh, local):
    """positions of finger joints given the hand's global P,G and a local-rotation function"""
    c=h.c; P={S+'Hand':Ph}; G={S+'Hand':Gh}
    for b in h.finger_bones(S):
        ch=[x for x in h.chain(b)]; i=ch.index(S+'Hand')
        for x in ch[i+1:]:
            if x in P: continue
            pb=c.parent[x]; P[x]=P[pb]+qrot(G[pb],c.off[x]); G[x]=qmul(G[pb],local(x))
    return P,G
def seg_points(h,P,G):
    out={}
    for f in FINGERS:
        segs=[S+f+g for g in SEGS]
        pts=[P[b] for b in segs]
        tip=P[segs[2]]+qrot(G[segs[2]],h.c.off[segs[2]]*0.85)   # distal tip extrapolated
        pts.append(tip)
        out[f]=[(pts[i]+pts[i+1])/2 for i in range(3)]
    t=[S+'Thumb'+g for g in TSEGS]; tp=[P[b] for b in t]; tp.append(P[t[2]]+qrot(G[t[2]],h.c.off[t[2]]*0.85))
    out['Thumb']=[(tp[i]+tp[i+1])/2 for i in range(3)]
    return out
def main():
  for cid,(clip,off,rot,rad,(y0,y1)) in W.items():
      h=Hands(cid); c=h.c
      fr=c.sample(clip); P0,G0,L0=fr[0]
      Ph,Gh=P0[S+'Hand'],G0[S+'Hand']
      E=qm(Gh)@eul(rot)
      def to_w(p): return E.T@(p-Ph-qm(Gh)@np.array(off))
      def report(tag,local):
          P,G=joints(h,Ph,Gh,local); sp=seg_points(h,P,G)
          line=[]
          gaps=[]
          for f in FINGERS+['Thumb']:
              ws=[to_w(p) for p in sp[f]]
              d=[np.hypot(w[0],w[2])-rad-FR for w in ws]; y=[w[1] for w in ws]
              gaps.append(d)
              line.append(f"{f[0]} gap {'/'.join('%+.3f'%x for x in d)} y {'/'.join('%+.2f'%x for x in y)}")
          # palm point: between wrist and middle knuckle
          pm=to_w((P[S+'Hand']+P[S+'MiddleProximal'])/2)
          print(f"  {tag:18s} palm gap {np.hypot(pm[0],pm[2])-rad:+.3f} | "+' | '.join(line))
          return np.array(gaps[:4])
      print(f"== {cid} ({clip} frame 0): handle radius {rad} m, handle runs y {y0}..{y1}; gaps are finger surface to handle surface, metres (negative = inside the handle)")
      report('Star Rail pose',lambda b:L0[b])
      best=None
      for cv in np.arange(0,1.01,0.1):
          g=report(f'builder curl {cv:.1f}',lambda b,cv=cv:(qmul(c.restrot[b],axis_angle(h.axis[b],np.radians(CURL[[k for k in CURL if b.endswith(k)][0]]*(THUMB_FACTOR if 'Thumb' in b else 1)*cv)))))
          sc=np.abs(g[:,1]).mean()
          if best is None or sc<best[0]: best=(sc,cv)
      print(f"  builder curl closest to touching (middle segments): {best[1]:.1f}")

if __name__=='__main__': main()