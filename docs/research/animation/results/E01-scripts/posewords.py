"""Pose words: turn each key pose of a recipe into a few plain words (PoseScript-style 'posecodes'),
so a model can read what its numbers did. Upper body only (recipe.py has no legs or hand IK).
Model space: x = character's left, y = up, z = forward."""
import numpy as np, recipe
# (name, low threshold, high threshold, words low/mid/high). Metres are scaled to the rig's size.
M=0.15          # PoseScript's 0.15 m dead zone for 'left of / above / in front of'
def _bin(v,lo,hi,w):
    return w[0] if v<lo else (w[2] if v>hi else w[1])
def angle(a,b,c):
    u=a-b; v=c-b
    return np.degrees(np.arccos(np.clip(np.dot(u,v)/np.linalg.norm(u)/np.linalg.norm(v),-1,1)))
def yaw(q):
    f=recipe.qrot(q,np.array([0,0,1.0])); return np.degrees(np.arctan2(f[0],f[2]))
def values(P,G,i,rig):
    s=rig.pos_scale; out={}
    for side,S in (('R','Right'),('L','Left')):
        h=P[S+'Hand'][i]; sh=P[S+'UpperArm'][i]; ch=P['Chest'][i]; hp=P['Hips'][i]
        out[side+'_hand_height']=(h[1]-sh[1])/s
        out[side+'_hand_forward']=(h[2]-ch[2])/s
        out[side+'_hand_side']=(h[0]-hp[0])/s
        out[side+'_elbow']=angle(sh,P[S+'LowerArm'][i],h)
    out['hands_apart']=np.linalg.norm(P['RightHand'][i]-P['LeftHand'][i])/s
    out['chest_turn']=yaw(G['UpperChest'][i] if 'UpperChest' in G else G['Chest'][i]) - yaw(rig.c.grest.get('UpperChest',rig.c.grest['Chest']))
    hd=P['Head'][i]-P['Hips'][i]
    out['lean']=np.degrees(np.arctan2(hd[2],hd[1]))
    return out
BINS={ # value: (lo, hi, words, margin)
 'hand_height':(-M,M,('below shoulder','shoulder height','above shoulder'),0.05),
 'hand_forward':(-M,M,('behind chest','beside chest','in front'),0.05),
 'hand_side':(-M,M,('its right side','middle','its left side'),0.05),
 'elbow':(75,135,('bent tight','bent','straight'),10),
 'hands_apart':(0.2,0.6,('hands close','hands apart','hands wide'),0.05),
 'chest_turn':(-15,15,('chest turned right','chest ahead','chest turned left'),5),
 'lean':(-8,8,('leaning back','upright','leaning forward'),3),
}
def spec(name):
    for k,v in BINS.items():
        if name.endswith(k): return v
def words(vals):
    return {k:_bin(v,*spec(k)[:3]) for k,v in vals.items()}
def changed(clean_vals,new_vals):
    """Names whose new value left the clean value's word by more than the margin."""
    out=[]
    for k,v in new_vals.items():
        lo,hi,w,m=spec(k); c=clean_vals[k]
        if c<lo: ok=v<lo+m
        elif c>hi: ok=v>hi-m
        else: ok=lo-m<=v<=hi+m
        if not ok: out.append(k)
    return out
def key_times(r):
    return sorted({round(float(k[0]),4) for v in r['keys'].values() for k in v})
def readback(r,rig):
    P,G,n=recipe.build(r,rig,bones=('RightHand','LeftHand','Head'))
    res=[]
    for t in key_times(r):
        i=min(n-1,int(round(t*60)))
        res.append((t,values(P,G,i,rig)))
    return res
def text(r,rig):
    lines=[]
    for t,v in readback(r,rig):
        w=words(v)
        lines.append(f"{t:.2f}s (frame {int(round(t*60))}): right hand {w['R_hand_height']}, {w['R_hand_forward']}, {w['R_hand_side']}, elbow {w['R_elbow']}; "
                     f"left hand {w['L_hand_height']}, {w['L_hand_forward']}, {w['L_hand_side']}, elbow {w['L_elbow']}; "
                     f"{w['hands_apart']}; {w['chest_turn']}; {w['lean']}")
    return "\n".join(lines)
if __name__=='__main__':
    import json,sys
    rig=recipe.Rig(sys.argv[2] if len(sys.argv)>2 else 'saber')
    print(text(json.load(open(sys.argv[1])),rig))
