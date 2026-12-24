"""Checks one face shot against H02's rules, and draws it.
python3 -I face_shot_check.py <repo> <H09-scripts folder> track.json [strip.jpg]
Also builds what the game plays today for the same shot (whole face, straight line, 5 frames) and prints both.
mm = the furthest any point of that part travels.  Needs numpy; for the strip also numba, pillow, pygltflib."""
import sys,json; import numpy as np
repo,h9,track=sys.argv[1:4]; sys.path.insert(0,h9); import face_render as fr
T=json.load(open(track)); hero=fr.Hero(repo,'alice'); morph={p['node']:p['morph'] for p in hero.parts if p['morph']}
E={'linear':lambda x:x,'in_out':lambda x:x*x*(3-2*x),'step':lambda x:float(x>=1)}
a,b=T['shot']
def at(moves,f):
    w={m:dict(s) for m,s in T['start'].items()}
    for mv in moves:
        if f<=mv['from']: continue
        k=E[mv['ease']](min(1,(f-mv['from'])/max(1,mv['to']-mv['from']))); d=w.setdefault(mv['mesh'],{})
        for s,v in mv['set'].items(): d[s]=d.get(s,0)*(1-k)+v*k
    return w
def off(w,mesh): return sum((morph[mesh][s]*v for s,v in w.get(mesh,{}).items() if s in morph[mesh]),np.zeros_like(next(iter(morph[mesh].values()))))
def report(name,moves):
    print('\n==',name); W=[at(moves,f) for f in range(a,b+1)]; bad=[]
    parts={}
    for mv in moves: parts.setdefault(mv['part'],mv['mesh'])
    speed={}
    for p,m in parts.items():
        V=[off(w,m) for w in W]; s=[0]+[float(np.linalg.norm(V[i]-V[i-1],axis=1).max())*1000 for i in range(1,len(V))]; speed[p]=s
        print(f"  {p:6} travels {float(np.linalg.norm(V[-1]-V[0],axis=1).max())*1000:4.1f} mm, frames {min(i for i,x in enumerate(s) if x>1e-6)-1}-{max(i for i,x in enumerate(s) if x>1e-6)}, busiest frame {max(s):.2f} mm = {100*max(s)/sum(s):.0f} % of the travel")
    tot=[sum(s[i] for s in speed.values()) for i in range(len(W))]; mv_f=[i for i,x in enumerate(tot) if x>1e-6]
    snap=all(m['to']-m['from']<=2 for m in moves); starts=[m['from'] for m in moves]; first,last=min(starts),max(m['to'] for m in moves)
    def ck(ok,t): print('  '+('ok  ' if ok else 'FAIL')+' '+t); bad.append(not ok)
    oncut=first-a<=2
    ck(oncut or not snap,'R1 a snap sits on the cut')
    ck(oncut or len(set(starts))>1 or len(parts)==1,f'R2 inside a shot the parts do not all start on one frame (starts {starts})')
    ck(oncut or max(tot)/sum(tot)<=.12,f'R3 busiest frame carries {100*max(tot)/sum(tot):.0f} % of the change (at most 12)')
    ck(b-last>=22 ,f'R4 last change ends {b-last} frames before the cut (at least 22)')
    ck(len({id(m) for m in moves})<=4,f'R5 {len(moves)} part moves in this shot (at most 4)')
    print('  face moving on',len(mv_f),'of',b-a,'frames; longest still stretch',max(np.diff([0]+mv_f+[b-a])))
    return W
new=T['moves']; mid=36
old=[{**m,'from':mid,'to':mid+5,'ease':'linear'} for m in new]
A=report('TODAY: whole face, linear, 5 frames, cue at 36',old); B=report('PROPOSED: '+track.split('/')[-1],new)
if len(sys.argv)>4:
    from PIL import Image,ImageDraw
    fs=[0,30,36,38,41,46,52,58,79]; S=Image.new('RGB',(200*len(fs),400))
    for r,W in enumerate((A,B)):
        for i,f in enumerate(fs):
            v=fr.View(hero,W[f],yaw=-20,pitch=2,dist=1.7,fov=9,size=(400,400),light=(35,30))
            fr.save('/tmp/_h02.png',fr.picture(v.shade((35,30),face_mode='flat')),mask=v.id>=0)
            im=Image.open('/tmp/_h02.png').resize((200,200)); ImageDraw.Draw(im).text((5,5),f"{'today' if r==0 else 'new'} {f}",fill=(255,255,0)); S.paste(im,(200*i,200*r))
    S.save(sys.argv[4],quality=88)
