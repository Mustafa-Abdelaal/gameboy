"""Pull sounds by event name, reading the big packs in 4 MB pieces.

resolve_event.py does the real work; this only changes how packs are read, because one big read from the
game drive can fail with 'Cannot allocate memory'. It also prints which pack it is on, to stderr.
Inputs: a folder of .pck packs, an out folder for the .wem files, event names (or @file, one per line).
The pack folder needs the ordinary Banks*.pck (they define the names) as well as the voice packs: a folder
with only voice packs finds nothing. A full run over the Japanese link folder takes about 25 minutes.

  python3 -I tools/hsr_audio/pull_sounds.py ~/.cache/gameboy-study-scratch/hsr_audio_links/jp /tmp/pull @names.txt > pull.log
"""
import functools,os,sys,time
sys.path.insert(0,os.path.dirname(os.path.abspath(__file__)))
import akpk
import resolve_event

PIECE=4<<20

@functools.lru_cache(maxsize=3)
def blob(path,ent):
    _,blk,size,start,_=ent
    offset=start*(blk or 1)
    out=bytearray(size);view=memoryview(out);done=0;fails=0
    with open(path,'rb',buffering=0) as f:
        f.seek(offset)
        while done<size:
            try: n=f.readinto(view[done:done+PIECE])
            except OSError:
                fails+=1
                if fails>20: raise
                time.sleep(5);f.seek(offset+done);continue
            if not n: break
            done+=n
    return bytes(view[:done])

def main():
    if len(sys.argv)<4: sys.exit(__doc__)
    os.makedirs(sys.argv[2],exist_ok=True)
    akpk.blob=blob
    read_banks=resolve_event.banks_of
    started=time.time()
    def banks_of(pck):
        print('reading',os.path.basename(pck),int(time.time()-started),'s',file=sys.stderr,flush=True)
        yield from read_banks(pck)
    resolve_event.banks_of=banks_of
    resolve_event.main()

if __name__=="__main__": main()
