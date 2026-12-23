import sys,cv2,numpy as np
# usage: sheet.py video out.jpg [step_frames] [start_s] [end_s]
v=sys.argv[1]; cap=cv2.VideoCapture(v); fps=cap.get(5); F=[]
while True:
    ok,f=cap.read()
    if not ok: break
    F.append(cv2.resize(f,(240,135),interpolation=cv2.INTER_AREA))
n=len(F)
s=int(float(sys.argv[4])*fps) if len(sys.argv)>4 else 0
e=int(float(sys.argv[5])*fps) if len(sys.argv)>5 else n
step=int(sys.argv[3]) if len(sys.argv)>3 else max(1,(e-s)//64)
tiles=[]
for i in range(s,min(e,n),step):
    t=F[i].copy()
    cv2.rectangle(t,(0,0),(92,16),(0,0,0),-1); cv2.putText(t,f'{i/fps:.2f}',(2,12),0,0.45,(0,255,255),1)
    tiles.append(t)
while len(tiles)%8: tiles.append(np.zeros((135,240,3),np.uint8))
rows=[np.hstack([np.pad(t,((1,1),(1,1),(0,0)),constant_values=255) for t in tiles[i:i+8]]) for i in range(0,len(tiles),8)]
cv2.imwrite(sys.argv[2],np.vstack(rows),[1,82])
print(v,f'fps {fps:.2f} frames {n} dur {n/fps:.2f} step {step}')
