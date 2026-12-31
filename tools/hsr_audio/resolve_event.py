"""Resolve Wwise event names to .wem files (HSR, bank version 135), reading the game's .pck packs directly.

  python3 -I tools/hsr_audio/resolve_event.py <audio pack folder> <empty out folder> <event name> [more names...]
  (names may also be given as @file, one per line)

Event id = FNV-1 32-bit of the lowercase name. Walk: event (HIRC type 4) -> play actions (type 3, action
type 0x04xx) -> target = sound (type 2) or container (5 random/sequence, 6 switch, 9 blend) -> child sounds ->
source id -> embedded in the bank (DIDX/DATA) or in Streamed*.pck.
Container children are found by scanning the container body for ids of known sounds/containers
(not a full parser; a parent id is skipped because actor-mixers (type 7) are never entered).
If a run dies with 'Cannot allocate memory', use pull_sounds.py (same arguments).
Writes <out>/<event name>_NN.wem and prints one line per event. Output is untrusted data; nothing is executed."""
import struct,sys,os,glob,collections
sys.path.insert(0,os.path.dirname(os.path.abspath(__file__)))
import akpk
def fnv(s):
    h=2166136261
    for c in s.lower().encode(): h=((h*16777619)&0xffffffff)^c
    return h
def banks_of(pck):
    f=open(pck,'rb')
    for en in akpk.parse(pck)[1]:
        yield en[0],akpk.blob(pck,en)
def main():
    d,out=sys.argv[1:3];names=[]
    for a in sys.argv[3:]:
        names+= [l.strip() for l in open(a[1:]) if l.strip()] if a[0]=='@' else [a]
    objs={}   # id -> (type, body, 0)
    embedded={}  # source id -> (pck, bank id, absolute offset in bank, size); media may sit in another bank than the sound
    for pck in sorted(glob.glob(d+'/Banks*.pck')):
        for bid,b in banks_of(pck):
            o=0;didx={};data=None;hirc=None
            while o+8<=len(b):
                t=b[o:o+4];s=struct.unpack('<I',b[o+4:o+8])[0]
                if t==b'DIDX':
                    for i in range(s//12): didx[struct.unpack('<I',b[o+8+i*12:o+12+i*12])[0]]=struct.unpack('<II',b[o+12+i*12:o+20+i*12])
                elif t==b'DATA': data=o+8
                elif t==b'HIRC': hirc=(o+8,s)
                o+=8+s
            for k,(off,sz) in didx.items(): embedded.setdefault(k,(pck,bid,data+off,sz))
            if not hirc: continue
            bi=0
            p=hirc[0]+4;n=struct.unpack('<I',b[hirc[0]:p])[0]
            for _ in range(n):
                ty=b[p];sz=struct.unpack('<I',b[p+1:p+5])[0]
                if ty in (2,3,4,5,6,9):
                    oid=struct.unpack('<I',b[p+5:p+9])[0]
                    objs.setdefault(oid,[]).append((ty,b[p+9:p+5+sz],bi))
                p+=5+sz
    streamed={}
    for pck in sorted(glob.glob(d+'/Streamed*.pck')):
        for en in akpk.parse(pck)[2]: streamed.setdefault(en[0],(pck,en))
    print(len(objs),'objects,',len(streamed),'streamed sounds',file=sys.stderr)
    sounds=lambda i:[x for x in objs.get(i,[]) if x[0]==2]
    def collect(i,seen,res):
        if i in seen or i not in objs: return
        seen.add(i)
        for ty,body,bi in objs[i]:
            if ty==2:
                st=body[4];src,sz=struct.unpack("<II",body[5:13]);res.append((src,st,bi))
            elif ty in (5,6,9):
                for k in range(len(body)-3):
                    c=struct.unpack('<I',body[k:k+4])[0]
                    if c!=i and c in objs and any(x[0] in (2,5,6,9) for x in objs[c]): collect(c,seen,res)
    for nm in names:
        eid=fnv(nm);ev=[x for x in objs.get(eid,[]) if x[0]==4]
        if not ev: print(nm,'NOT FOUND');continue
        res=[]
        for _,body,bi in ev:
            cnt=body[0];acts=struct.unpack('<%dI'%cnt,body[1:1+4*cnt])
            for a in acts:
                for ty,ab,_ in objs.get(a,[]):
                    if ty==3 and ab[1]==4: collect(struct.unpack('<I',ab[2:6])[0],set(),res)  # action type 0x04xx = play
        uniq=[];
        for r in res:
            if r[0] not in [u[0] for u in uniq]: uniq.append(r)
        n=0
        for src,st,bi in uniq:
            # st != 0: streamed or prefetch; the bank then holds at most the first fraction, the whole file is in a pack
            if src in embedded and not (st and src in streamed):
                pck,bid,off,sz=embedded[src];bank=[x for x in akpk.parse(pck)[1] if x[0]==bid][0];w=akpk.blob(pck,bank)[off:off+sz]
            elif src in streamed: w=akpk.blob(*streamed[src])
            else: print(nm,'source',src,'missing');continue
            n+=1;open(f'{out}/{nm}_{n:02d}.wem','wb').write(w)
        print(nm,'wems:',n,[u[0] for u in uniq])
if __name__=="__main__": main()
