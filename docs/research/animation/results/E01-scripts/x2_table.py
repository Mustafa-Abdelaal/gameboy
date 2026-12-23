"""X2: does the skill's words-to-numbers table (references/posing.md, upper arm) put the arm where its words say?
Builds one held pose per table row on Saber and measures the upper arm direction."""
import numpy as np, recipe
rig=recipe.Rig('saber')
def arm_dir(ua):
    r={'length':1.0,'hold_end':True,'base':'stance_relaxed','interp':'eased',
       'keys':{'R_UpperArm':[[0.5]+ua],'R_LowerArm':[[0.5,0,0,0]],'L_UpperArm':[[0.5,-4,0,-54]]}}
    P,G,n=recipe.build(r,rig,bones=('RightLowerArm','RightUpperArm'))
    d=P['RightLowerArm'][n-1]-P['RightUpperArm'][n-1]; d/=np.linalg.norm(d)
    up=np.degrees(np.arccos(np.clip(-d[1],-1,1)))          # 0 = hanging straight down, 90 = level, 180 = straight up
    az=np.degrees(np.arctan2(-d[0],d[2]))                    # 0 = forward, 90 = to its right, 180/-180 = back
    return up,az,d
rows=[]
for N in (20,45,60):  rows.append((f'forward {N} up (table: -N,0,54)',N,0,[-N,0,54]))
for N in (90,120,160): rows.append((f'forward {N} up (table: 53-N,88,0)',N,0,[53-N,88,0]))
for N in (45,90,135): rows.append((f'out to the side {N} up (table: 0,0,54-N)',N,90,[0,0,54-N]))
for N in (20,45): rows.append((f'back {N} (table: N,0,54)',N,180,[N,0,54]))
print('words | numbers | measured: degrees up from hanging | measured direction (0 forward, 90 its right, 180 back)')
for w,N,az0,ua in rows:
    up,az,d=arm_dir(ua)
    print(f'{w} | {ua} | {up:.0f} (asked {N}) | {az:.0f} (asked {az0})')
