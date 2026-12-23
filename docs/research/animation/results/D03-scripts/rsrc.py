"""Minimal reader for Godot 4 binary .res files (RSRC), enough for AnimationLibrary."""
import struct, sys

class R:
    def __init__(s, b): s.b=b; s.p=0
    def u32(s): v=struct.unpack_from('<I',s.b,s.p)[0]; s.p+=4; return v
    def i32(s): v=struct.unpack_from('<i',s.b,s.p)[0]; s.p+=4; return v
    def u64(s): v=struct.unpack_from('<Q',s.b,s.p)[0]; s.p+=8; return v
    def i64(s): v=struct.unpack_from('<q',s.b,s.p)[0]; s.p+=8; return v
    def f32(s): v=struct.unpack_from('<f',s.b,s.p)[0]; s.p+=4; return v
    def f64(s): v=struct.unpack_from('<d',s.b,s.p)[0]; s.p+=8; return v
    def u16(s): v=struct.unpack_from('<H',s.b,s.p)[0]; s.p+=2; return v
    def ustr(s):
        n=s.u32(); v=s.b[s.p:s.p+n]; s.p+=n; return v.rstrip(b'\0').decode('utf8','replace')
    def pad(s):
        r=s.p%4
        if r: s.p+=4-r

def load(path):
    r=R(open(path,'rb').read())
    assert r.b[:4]==b'RSRC'; r.p=4
    be=r.u32(); r64=r.u32(); maj=r.u32(); mi=r.u32(); fmt=r.u32()
    typ=r.ustr(); imd=r.u64(); flags=r.u32()
    if flags&2: r.u64()
    if flags&8: r.ustr()
    for _ in range(11): r.u32()
    real = r.f64 if (flags&4) else r.f32
    st=[r.ustr() for _ in range(r.u32())]
    ext=[]
    for _ in range(r.u32()):
        t=r.ustr(); pth=r.ustr()
        if flags&2: r.u64()
        ext.append((t,pth))
    ints=[]
    for _ in range(r.u32()):
        pth=r.ustr(); off=r.u64(); ints.append((pth,off))
    def var():
        t=r.u32()
        if t==1: return None
        if t==2: return bool(r.u32())
        if t==3: return r.i32()
        if t==40: return r.i64()
        if t==4: return r.f32()
        if t==41: return r.f64()
        if t in (5,44): return r.ustr()
        if t==10: return (real(),real())
        if t==11: return tuple(real() for _ in range(4))
        if t==12: return tuple(real() for _ in range(3))
        if t==13: return tuple(real() for _ in range(4))
        if t==14: return tuple(real() for _ in range(4))
        if t==15: return tuple(real() for _ in range(6))
        if t==16: return tuple(real() for _ in range(9))
        if t==17: return tuple(real() for _ in range(12))
        if t==18: return tuple(real() for _ in range(6))
        if t==20: return tuple(r.f32() for _ in range(4))
        if t==45: return (r.i32(),r.i32())
        if t==46: return tuple(r.i32() for _ in range(4))
        if t==47: return tuple(r.i32() for _ in range(3))
        if t==50: return tuple(real() for _ in range(4))
        if t==51: return tuple(r.i32() for _ in range(4))
        if t==52: return tuple(real() for _ in range(16))
        if t==22:
            nn=r.u16(); sn=r.u16(); absf=bool(sn&0x8000); sn&=0x7fff
            names=[st[r.u32()] for _ in range(nn)]; subs=[st[r.u32()] for _ in range(sn)]
            return ('NodePath','/'.join(names)+(':'+':'.join(subs) if subs else ''))
        if t==24:
            ot=r.u32()
            if ot==0: return None
            if ot==2: return ('int',r.u32())
            if ot==3: return ('ext',r.u32())
            if ot==1: return ('extpath',r.ustr(),r.ustr())
            raise ValueError('obj %d'%ot)
        if t==26:
            n=r.u32()&0x7fffffff; return {var(): var() for _ in range(n)}
        if t==30:
            n=r.u32()&0x7fffffff; return [var() for _ in range(n)]
        if t==31:
            n=r.u32(); v=r.b[r.p:r.p+n]; r.p+=n; r.pad(); return v
        if t==32:
            n=r.u32(); v=struct.unpack_from('<%di'%n,r.b,r.p); r.p+=4*n; return v
        if t==48:
            n=r.u32(); v=struct.unpack_from('<%dq'%n,r.b,r.p); r.p+=8*n; return v
        if t==33:
            n=r.u32(); v=struct.unpack_from('<%df'%n,r.b,r.p); r.p+=4*n; return v
        if t==49:
            n=r.u32(); v=struct.unpack_from('<%dd'%n,r.b,r.p); r.p+=8*n; return v
        if t==34:
            n=r.u32(); return [r.ustr() for _ in range(n)]
        if t in (35,37,36,53):
            k={35:3,37:2,36:4,53:4}[t]; n=r.u32()
            fn=r.f32 if t==36 else real
            return [tuple(fn() for _ in range(k)) for _ in range(n)]
        raise ValueError('variant type %d at %d'%(t,r.p))
    res=[]
    for pth,off in ints:
        r.p=off; t=r.ustr(); n=r.u32(); props={}
        for _ in range(n):
            name=st[r.u32()]; props[name]=var()
        res.append((pth,t,props))
    return typ,ext,res

if __name__=='__main__':
    typ,ext,res=load(sys.argv[1])
    print(typ,len(res))
    for pth,t,p in res[:3]:
        print(pth,t,list(p.keys())[:12])
