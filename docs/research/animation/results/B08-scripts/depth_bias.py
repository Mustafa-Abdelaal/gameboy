"""Check the depth-only offset (Xrd: attacker drawn ~1 m nearer in depth only) for a vertex shader.
clip  = P * v ; clip2 = P * (v + (0,0,bias,0)) ; POSITION = (clip.x, clip.y, clip2.z/clip2.w*clip.w, clip.w)
Screen position must not change; depth must equal the depth of the point moved 'bias' metres toward the camera."""
import numpy as np, math
def persp_gl(fovy,a,n,f):
    t=1/math.tan(math.radians(fovy)/2)
    return np.array([[t/a,0,0,0],[0,t,0,0],[0,0,(f+n)/(n-f),2*f*n/(n-f)],[0,0,-1,0]])
def persp_revz(fovy,a,n,f):   # reversed-Z, depth 1 at near, 0 at far (Vulkan-style 0..1)
    t=1/math.tan(math.radians(fovy)/2)
    return np.array([[t/a,0,0,0],[0,t,0,0],[0,0,n/(f-n),f*n/(f-n)],[0,0,-1,0]])
rng=np.random.default_rng(1); worst=0
for P,name in ((persp_gl(34,16/9,0.05,4000),'GL'),(persp_revz(34,16/9,0.05,4000),'reversed-Z')):
    for _ in range(2000):
        v=np.array([rng.uniform(-4,4),rng.uniform(-2,3),-rng.uniform(5,25),1.0]); bias=1.0
        c=P@v; c2=P@(v+np.array([0,0,bias,0]))
        pos=np.array([c[0],c[1],c2[2]/c2[3]*c[3],c[3]])
        ndc=pos[:3]/pos[3]; ndc_ref=c[:3]/c[3]; ndc_moved=c2[:3]/c2[3]
        worst=max(worst,abs(ndc[0]-ndc_ref[0]),abs(ndc[1]-ndc_ref[1]),abs(ndc[2]-ndc_moved[2]))
    # does a point 0.5 m BEHIND the target's surface now win the depth test against the target?
    tgt=np.array([0,0.5,-12.0,1]); arm=np.array([0,0.5,-12.5,1])   # arm tip 0.5 m inside/behind target surface
    ca=P@arm; ca2=P@(arm+np.array([0,0,1.0,0])); da=ca2[2]/ca2[3]; dt=(P@tgt)[2]/(P@tgt)[3]
    nearer = da>dt if name=='reversed-Z' else da<dt
    print(f"{name}: arm tip 0.5 m inside the target, with 1 m bias drawn in front: {nearer}")
print('largest error over 4000 random vertices (NDC units):', worst)
