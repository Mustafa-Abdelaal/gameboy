"""How much wider does an upright character look at the screen edge in our battle camera?
Cylinder radius 0.4 m (capsule_radius), camera from battle_presentation.tres. Godot fov is vertical."""
import numpy as np, math
cam=np.array([-8.0,4.8,9.0]); look=np.array([0.5,0.8,-2.5]); vfov=34.0; aspect=16/9
f=look-cam; f/=np.linalg.norm(f); up=np.array([0,1.0,0]); r=np.cross(f,up); r/=np.linalg.norm(r); u=np.cross(r,f)
th=math.tan(math.radians(vfov/2)); tw=th*aspect
print('horizontal fov %.1f deg'%(2*math.degrees(math.atan(tw))))
def proj(p):
    d=p-cam; z=d@f; return (d@r)/(z*tw), (d@u)/(z*th), z
def width(center, R=0.4, n=720):
    xs=[]; 
    for a in np.linspace(0,2*math.pi,n,endpoint=False):
        p=center+np.array([R*math.cos(a),0.9,R*math.sin(a)]); xs.append(proj(p)[0])
    return max(xs)-min(xs)
def width_ortho_equiv(center,R=0.4):
    z=(center+np.array([0,0.9,0])-cam)@f
    return 2*R/(z*tw)
slots={}
pc=np.array([-3.3,0,-0.3]); ps=np.array([1.5,0,1.5]); ec=np.array([6.6,0,-6.2]); es=np.array([3.3,0,0.8])
for i in range(4): slots['hero%d'%i]=pc+ps*(i-1.5)
for i in range(3): slots['enemy%d'%i]=ec+es*(i-1)
for k,c in slots.items():
    x,y,z=proj(c+np.array([0,0.9,0])); w=width(c); w0=width_ortho_equiv(c)
    print(f"{k}: screen x {x:+.2f} (−1..1), depth {z:.1f} m, widening vs same-depth centre {100*(w/w0-1):+.1f}%  with ASW 30/70 hybrid ≈ {100*0.3*(w/w0-1):+.1f}%")
