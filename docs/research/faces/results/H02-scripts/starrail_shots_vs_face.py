"""Lines up face-bone changes with the camera cuts of three Star Rail ultimates (same clock, 60 a second).
python3 -I starrail_shots_vs_face.py <D02-scripts folder> <folder with *_imported.res>
Camera shots are result F02's measured table.  For each shot and face part: frames in which the part turns
faster than 0.2 deg a frame, how far it ends from where it began, and one-frame jumps of 3 deg or more."""
import sys,math,re; sys.path.insert(0,sys.argv[1]); import godot_res as g
PARTS={'gaze':r'^eye_[LR]$','lids':r'^(eyeup|eyedn|eyeconner)_','brows':r'^(brow|eyebrow)_','mouth':r'^(lip|mouth)','jaw':r'^(DownTeeth|JawdnEnd_M)'}
SHOTS={'saber':[(0,62,'FACE from above'),(63,137,'body from above'),(138,194,'EYES'),(195,295,'far'),(296,428,'very far')],
'mydei':[(0,157,'FACE, pulls out to wide'),(158,228,'scenery, hero not shown'),(229,327,'FACE'),(328,361,'wide, away'),(362,482,'wide')],
'archer':[(0,52,'FACE'),(53,121,'body from the floor'),(122,287,"bird's eye, hero hidden"),(288,486,'full body, whip pan')]}
A=lambda a,b: math.degrees(4*math.asin(min(1,min(math.dist(a,b),math.dist(a,[-x for x in b]))/2)))
for who,sh in SHOTS.items():
    lib=g.animations(f'{sys.argv[2]}/{who}_imported.res'); tr={}
    for t,p,k in g.tracks(lib['Ani_Skill03_Full']):
        if t=='rotation_3d': k=list(k); tr[p.split(':')[-1]]=[k[i+2:i+6] for i in range(0,len(k),6)]
    print('==',who)
    for a,b,nm in sh:
        o=[]
        for part,rx in PARTS.items():
            bs=[x for x in tr if re.search(rx,x) and len(tr[x])>b-5]; mv=set(); jp={}; net=0
            for x in bs:
                q=tr[x]; e=min(b,len(q)-1); net=max(net,A(q[a],q[e]))
                for i in range(max(a,1),e+1):
                    s=A(q[i-1],q[i])
                    if s>.2: mv.add(i)
                    if s>=3: jp[i]=max(jp.get(i,0),round(s,1))
            if mv: o.append(f"{part} moves {min(mv)}-{max(mv)} ({len(mv)} f), net {net:.1f} deg"+(f", jumps {jp}" if jp else ''))
        print(f'  shot {a}-{b} {nm}: '+('; '.join(o) or 'face still'))
