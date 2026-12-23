"""Minimal reader for Godot 4 binary resources (RSRC, uncompressed). Reads AnimationLibrary/Animation data only as data."""
import struct, sys
class R:
    def __init__(s,d): s.d=d; s.o=0
    def u32(s): v=struct.unpack_from('<I',s.d,s.o)[0]; s.o+=4; return v
    def i32(s): v=struct.unpack_from('<i',s.d,s.o)[0]; s.o+=4; return v
    def u64(s): v=struct.unpack_from('<Q',s.d,s.o)[0]; s.o+=8; return v
    def u16(s): v=struct.unpack_from('<H',s.d,s.o)[0]; s.o+=2; return v
    def f32(s,n=1):
        v=struct.unpack_from('<%df'%n,s.d,s.o); s.o+=4*n; return v if n>1 else v[0]
    def f64(s): v=struct.unpack_from('<d',s.d,s.o)[0]; s.o+=8; return v
    def ustr(s,n=None):
        if n is None: n=s.u32()
        b=s.d[s.o:s.o+n]; s.o+=n; return b.rstrip(b'\0').decode('utf8','replace')
def load(path):
    r=R(open(path,'rb').read())
    assert r.d[:4]==b'RSRC', r.d[:4]
    r.o=4; be=r.u32(); r64=r.u32(); vmaj=r.u32(); vmin=r.u32(); fmt=r.u32()
    typ=r.ustr(); imd=r.u64(); flags=r.u32()
    if flags&2: r.u64()
    if flags&8: r.ustr()
    r.o+=11*4
    st=[r.ustr() for _ in range(r.u32())]
    ext=[]
    for _ in range(r.u32()):
        t=r.ustr(); p=r.ustr()
        if flags&2: r.u64()
        ext.append((t,p))
    ints=[]
    for _ in range(r.u32()):
        p=r.ustr(); off=r.u64(); ints.append((p,off))
    def gstr():
        i=r.u32()
        if i&0x80000000: return r.ustr(i&0x7fffffff)
        return st[i]
    def var():
        t=r.u32()
        if t==1: return None
        if t==2: return bool(r.u32())
        if t==3: return r.i32()
        if t==40: v=struct.unpack_from('<q',r.d,r.o)[0]; r.o+=8; return v
        if t==4: return r.f64() if (flags&4) else r.f32()
        if t==41: return r.f64()
        if t in (5,44): return r.ustr()
        if t==10: return r.f32(2)
        if t==12: return r.f32(3)
        if t==14: return r.f32(4)
        if t==11: return r.f32(4)
        if t==13: return r.f32(4)
        if t==15: return r.f32(6)
        if t==16: return r.f32(9)
        if t==17: return r.f32(12)
        if t==18: return r.f32(6)
        if t==20: return r.f32(4)
        if t==45: r.o+=8; return struct.unpack_from('<2i',r.d,r.o-8)
        if t==47: r.o+=12; return struct.unpack_from('<3i',r.d,r.o-12)
        if t==50: return r.f32(4)
        if t==22:
            nc=r.u16(); sc=r.u16(); ab=bool(sc&0x8000); sc&=0x7fff
            names=[gstr() for _ in range(nc)]; subs=[gstr() for _ in range(sc)]
            return ('/' if ab else '')+'/'.join(names)+(':'+':'.join(subs) if subs else '')
        if t==24:
            ot=r.u32()
            if ot==0: return None
            if ot==1: return ('ext',r.ustr(),r.ustr())
            if ot==2: return ('int',r.u32())
            if ot==3: return ('extidx',r.u32())
            raise ValueError('obj %d'%ot)
        if t==26:
            n=r.u32()&0x7fffffff; return {str(var()):var() for _ in range(n)}
        if t==30:
            n=r.u32()&0x7fffffff; return [var() for _ in range(n)]
        if t==31:
            n=r.u32(); b=r.d[r.o:r.o+n]; r.o+=n+((-n)%4); return b
        if t==32:
            n=r.u32(); v=struct.unpack_from('<%di'%n,r.d,r.o); r.o+=4*n; return list(v)
        if t==33:
            n=r.u32(); v=struct.unpack_from('<%df'%n,r.d,r.o); r.o+=4*n; return v
        if t==34:
            n=r.u32(); return [r.ustr() for _ in range(n)]
        if t==35:
            n=r.u32(); v=struct.unpack_from('<%df'%(3*n),r.d,r.o); r.o+=12*n; return v
        if t==36:
            n=r.u32(); r.o+=16*n; return None
        if t==37:
            n=r.u32(); r.o+=8*n; return None
        raise ValueError('variant type %d at %d'%(t,r.o))
    res=[]
    for p,off in ints:
        r.o=off; t=r.ustr(); n=r.u32(); props={}
        for _ in range(n):
            k=gstr(); props[k]=var()
        res.append((p,t,props))
    return typ,res
def animations(path):
    typ,res=load(path)
    out={}
    lib=res[-1][2]
    data=lib.get('_data',{})
    for name,ref in data.items():
        if isinstance(ref,tuple) and ref[0]=='int':
            out[name]=res[ref[1]][2]
    return out
def tracks(props):
    i=0; out=[]
    while 'tracks/%d/type'%i in props:
        out.append((props['tracks/%d/type'%i],props['tracks/%d/path'%i],props.get('tracks/%d/keys'%i)))
        i+=1
    return out
if __name__=='__main__':
    a=animations(sys.argv[1])
    for n,p in list(a.items())[:400]:
        tr=tracks(p)
        kinds={}
        for t,_,_ in tr: kinds[t]=kinds.get(t,0)+1
        print(n,round(p.get('length',0),3),p.get('step'),kinds)
