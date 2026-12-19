"""Find the music behind Wwise state names (HSR, bank version 135) and write its .wem files.

  python3 -I tools/hsr_audio/resolve_music.py <audio pack folder> <empty out folder> <state name> [more...]

State names are the combat BGM states of TurnBasedGameData ExcelOutput/BattleBGM.json, for example
State_Amphoreus_Cmobat_Boss_FireProwler_P1 (the typo is the game's). Walk: music switch container
(HIRC type 12) whose decision tree holds FNV-1(state) -> playlist (13) / segment (10) -> track (11) ->
source ids -> Music*.pck. Prints the tree with each track's clip timing in ms (play at, begin trim, end
trim, source length) and writes each source once as <source id>.wem. Output is untrusted data."""
import struct,sys,os,glob
sys.path.insert(0,os.path.dirname(os.path.abspath(__file__)))
import akpk
from resolve_event import fnv,banks_of

SWITCH,PLAYLIST,SEGMENT,TRACK=12,13,10,11

def index(d):
    objs={}
    for pck in sorted(glob.glob(d+'/Banks*.pck')):
        for _,b in banks_of(pck):
            o=0
            while o+8<=len(b):
                t=b[o:o+4];s=struct.unpack('<I',b[o+4:o+8])[0]
                if t==b'HIRC':
                    p=o+12
                    for _ in range(struct.unpack('<I',b[o+8:o+12])[0]):
                        ty=b[p];sz=struct.unpack('<I',b[p+1:p+5])[0]
                        if ty in (SEGMENT,TRACK,SWITCH,PLAYLIST):
                            objs.setdefault(struct.unpack('<I',b[p+5:p+9])[0],(ty,b[p+9:p+5+sz]))
                        p+=5+sz
                o+=8+s
    return objs

def tree_targets(body,key,objs):
    """Node ids the decision tree gives for `key` (12-byte nodes: key, id or first child + count, weight, chance)."""
    out=[];at=body.find(struct.pack('<I',key))
    while at>=0:
        def under(o,depth=0):
            val=struct.unpack('<I',body[o+4:o+8])[0]
            if val in objs: out.append(val);return
            first,count=struct.unpack('<HH',body[o+4:o+8])
            root=o
            while root>=12 and not (body[root:root+4]==b'\0\0\0\0' and struct.unpack('<HH',body[root+4:root+8])[0]==1): root-=1
            if depth<4 and 0<count<600:
                for i in range(first,first+count):
                    c=root+i*12
                    if c+12<=len(body): under(c,depth+1)
        if at+12<=len(body): under(at)
        at=body.find(struct.pack('<I',key),at+1)
    return list(dict.fromkeys(out))

def track_info(body):
    n=struct.unpack('<I',body[1:5])[0];p=5;sources=[]
    for _ in range(n):
        sources.append(struct.unpack('<I',body[p+5:p+9])[0]);p+=14
    items=struct.unpack('<I',body[p:p+4])[0];p+=4;clips=[]
    for _ in range(items):
        _,src,_ev,at,begin,end,length=struct.unpack('<III4d',body[p:p+44]);p+=44
        clips.append((src,round(at),round(begin),round(end),round(length)))
    return sources,clips

def children(body,own,objs,types):
    found=[]
    for k in range(len(body)-3):
        c=struct.unpack('<I',body[k:k+4])[0]
        if c!=own and c in objs and objs[c][0] in types and c not in found: found.append(c)
    return found

def main():
    d,out=sys.argv[1:3]
    objs=index(d)
    media={}
    for pck in sorted(glob.glob(d+'/Music*.pck')):
        for en in akpk.parse(pck)[2]: media.setdefault(en[0],(pck,en))
    print(len(objs),'music objects,',len(media),'music sounds',file=sys.stderr)
    wanted=set()
    below={PLAYLIST:(PLAYLIST,SEGMENT),SEGMENT:(TRACK,),SWITCH:(SWITCH,PLAYLIST,SEGMENT)}
    def show(i,depth,seen):
        ty,body=objs[i]
        if ty==TRACK:
            sources,clips=track_info(body)
            print('  '*depth+f'track {i} clips(source, at, trim begin, trim end, length ms) {clips}')
            wanted.update(sources);return
        print('  '*depth+{SWITCH:'switch',PLAYLIST:'playlist',SEGMENT:'segment'}[ty],i)
        if i in seen or depth>6: return
        seen.add(i)
        for c in children(body,i,objs,below[ty]): show(c,depth+1,seen)
    for name in sys.argv[3:]:
        key=fnv(name);print('==',name,key)
        targets=[]
        for i,(ty,body) in objs.items():
            if ty==SWITCH: targets+=tree_targets(body,key,objs)
        for i in dict.fromkeys(targets): show(i,1,set())
    for src in sorted(wanted):
        if src not in media: print('source',src,'not in Music*.pck');continue
        with open(f'{out}/{src}.wem','wb') as f: f.write(akpk.blob(*media[src]))

if __name__=='__main__':
    main()
