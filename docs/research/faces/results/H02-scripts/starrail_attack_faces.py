"""What the face bones do INSIDE Star Rail attack and ultimate body clips (60 keys a second).
python3 -I starrail_attack_faces.py <D02-scripts folder> file_imported.res ...
For each part of the face it takes the bone that turned most, measures how far it is from its pose on the
clip's first key, and lists: how much the part ever moves, the changes (stretches with speed > 0.2 deg a frame),
how long the face is dead still between changes, and jumps (3 deg or more on one frame = a swap, not a blend).
Only turning was exported, not sliding: TIMING can be trusted, SIZE is a lower limit."""
import sys,math,re,statistics as st
sys.path.insert(0,sys.argv[1]); import godot_res as g
PARTS={'gaze':r'^eye_[LR]$','lids':r'^(eyeup|eyedn|eyeconner)_','brows':r'^(brow|eyebrow)_','mouth':r'^(lip|mouth)','jaw':r'^(DownTeeth|JawdnEnd_M)'}
def ang(a,b): # chord form: exact for tiny turns, where acos is only noise
    m=min(math.dist(a,b),math.dist(a,[-x for x in b])); return math.degrees(4*math.asin(min(1,m/2)))
WANT=re.compile(r'(Attack0|Skill0|Skill1|Skill2|NormalAtk|Ultra|Combo)')
rows=[]
for f in sys.argv[2:]:
    who=f.split('/')[-1].split('_imp')[0]
    lib=g.animations(f)
    for cn,c in sorted(lib.items()):
        if not WANT.search(cn) or 'Maze' in cn: continue
        tr={}
        for t,p,k in g.tracks(c):
            if t=='rotation_3d':
                k=list(k); tr[p.split(':')[-1]]=[k[i+2:i+6] for i in range(0,len(k),6)]
        n=round((c.get('length') or 0)*60)
        if n<20: continue
        line={}; busy=[False]*(n+2); jumps=set(); have=0
        for part,rx in PARTS.items():
            bs=[b for b in tr if re.search(rx,b)]; have+=len(bs)
            full=[b for b in bs if len(tr[b])>=n-1]
            peak=0
            for b in full:
                q=tr[b]; peak=max(peak,max(ang(q[0],x) for x in q))
                for i in range(1,min(len(q),n+1)):
                    s=ang(q[i-1],q[i])
                    if s>.2: busy[i]=True
                    if s>=3: jumps.add(i)
            line[part]=peak
        # groups of busy frames, joined over gaps up to 3
        ch=[];i=1
        while i<=n:
            if busy[i]:
                j=i;q=0
                while j+1<=n and q<=3:
                    j+=1; q=0 if busy[j] else q+1
                ch.append((i-1,j-q)); i=j+1
            else: i+=1
        ch=[x for x in ch if x[1]>x[0]]
        still=[];last=0
        for a,b in ch: still.append(a-last); last=b
        still.append(n-last)
        jg=[]
        for x in sorted(jumps):
            if not jg or x-jg[-1]>2: jg.append(x)
            else: jg[-1]=x
        rows.append((who,cn,n,line,ch,max(still),jg,have))
print('who clip frames | peak turn deg gaze/lids/brows/mouth/jaw | changes (from-to) | longest still | jumps at')
for who,cn,n,l,ch,s,jg,h in rows:
    print(f"{who:10}{cn:28}{n:4} | "+'/'.join(f'{l[p]:.1f}' for p in PARTS)+f" | {len(ch)}: "+' '.join(f'{a}-{b}' for a,b in ch)+f" | still {s} | jumps {jg}")
mv=[r for r in rows if max(r[3][p] for p in('lids','brows','mouth','jaw'))>=3]
print('\nCLIPS',len(rows),'with a face part that turns 3 deg or more',len(mv))
print('per hero',{w:(sum(r[0]==w for r in mv),sum(r[0]==w for r in rows)) for w in dict.fromkeys(r[0] for r in rows)})
if mv:
    print('changes per second (moving clips): median %.2f'%st.median(len(r[4])/(r[2]/60) for r in mv),'max %.2f'%max(len(r[4])/(r[2]/60) for r in mv))
    d=[b-a for r in mv for a,b in r[4]]; print('change length median',st.median(d),'quartiles',st.quantiles(d,n=4))
    h=[r[5] for r in mv]; print('longest still stretch: median',st.median(h),'min',min(h),'max',max(h))
    print('clips with a jump',sum(bool(r[6]) for r in mv),'jumps total',sum(len(r[6]) for r in mv))
