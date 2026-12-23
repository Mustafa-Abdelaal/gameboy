"""Minimal reader for Godot 4 binary resources (.res), enough for Animation / AnimationLibrary.
Own code, written for the A06 research. Reads only; never executes anything from the file."""
import struct, sys

class R:
    def __init__(s, b): s.b=b; s.p=0
    def u32(s): v=struct.unpack_from('<I',s.b,s.p)[0]; s.p+=4; return v
    def i32(s): v=struct.unpack_from('<i',s.b,s.p)[0]; s.p+=4; return v
    def u16(s): v=struct.unpack_from('<H',s.b,s.p)[0]; s.p+=2; return v
    def u64(s): v=struct.unpack_from('<Q',s.b,s.p)[0]; s.p+=8; return v
    def i64(s): v=struct.unpack_from('<q',s.b,s.p)[0]; s.p+=8; return v
    def f32(s): v=struct.unpack_from('<f',s.b,s.p)[0]; s.p+=4; return v
    def f64(s): v=struct.unpack_from('<d',s.b,s.p)[0]; s.p+=8; return v
    def fs(s,n): v=struct.unpack_from('<%df'%n,s.b,s.p); s.p+=4*n; return v
    def ustr(s):
        n=s.u32(); v=s.b[s.p:s.p+n]; s.p+=n
        return v.rstrip(b'\0').decode('utf8','replace')
    def vstr(s):
        n=s.u32(); v=s.b[s.p:s.p+n]; s.p+=n
        return v.rstrip(b'\0').decode('utf8','replace')

class ExtRef:
    def __init__(s,i): s.i=i
    def __repr__(s): return 'ExtRef(%d)'%s.i
class SubRef:
    def __init__(s,path): s.path=path
    def __repr__(s): return 'SubRef(%s)'%s.path

def load(path):
    b=open(path,'rb').read(); r=R(b)
    assert r.b[:4]==b'RSRC'; r.p=4
    big=r.u32(); real64=r.u32(); assert big==0
    vmaj,vmin,fmt=r.u32(),r.u32(),r.u32()
    rtype=r.ustr(); imd=r.u64(); flags=r.u32(); uid=r.u64()
    if flags & 8: r.ustr()
    for _ in range(11): r.u32()
    st=[r.ustr() for _ in range(r.u32())]
    exts=[]
    for _ in range(r.u32()):
        t=r.ustr(); pth=r.ustr(); u=r.u64() if flags&2 else 0; exts.append((t,pth))
    ints=[(r.ustr(),r.u64()) for _ in range(r.u32())]
    def var():
        t=r.u32()
        if t==1: return None
        if t==2: return bool(r.u32())
        if t==3: return r.i32()
        if t==40: return r.i64()
        if t==4: return r.f32()
        if t==41: return r.f64()
        if t in (5,44): return r.vstr()
        if t==10: return r.fs(2)
        if t==11: return r.fs(4)
        if t==12: return r.fs(3)
        if t==13: return r.fs(4)
        if t==14: return r.fs(4)
        if t==15: return r.fs(6)
        if t==16: return r.fs(9)
        if t==17: return r.fs(12)
        if t==18: return r.fs(6)
        if t==20: return r.fs(4)
        if t==45: return (r.i32(),r.i32())
        if t==47: return (r.i32(),r.i32(),r.i32())
        if t==50: return r.fs(4)
        if t==22:
            nn=r.u16(); ns=r.u16(); absol=ns&0x8000; ns&=0x7fff
            names=[st[r.u32()] for _ in range(nn)]; subs=[st[r.u32()] for _ in range(ns)]
            return '/'.join(names)+(':' if subs else '')+':'.join(subs)
        if t==24:
            ot=r.u32()
            if ot==0: return None
            if ot==1: r.ustr(); return ExtRef(r.ustr())
            if ot==2: return SubRef(r.u32())
            if ot==3: return ExtRef(r.u32())
            raise ValueError('obj %d'%ot)
        if t==26:
            n=r.u32()&0x7fffffff; d={}
            for _ in range(n):
                k=var(); v=var(); d[str(k)]=v
            return d
        if t==30:
            n=r.u32()&0x7fffffff; return [var() for _ in range(n)]
        if t==31:
            n=r.u32(); v=r.b[r.p:r.p+n]; r.p+=n; r.p+=(4-n%4)%4; return v
        if t==32: n=r.u32(); v=struct.unpack_from('<%di'%n,r.b,r.p); r.p+=4*n; return v
        if t==48: n=r.u32(); v=struct.unpack_from('<%dq'%n,r.b,r.p); r.p+=8*n; return v
        if t==33: n=r.u32(); return r.fs(n)
        if t==49: n=r.u32(); v=struct.unpack_from('<%dd'%n,r.b,r.p); r.p+=8*n; return v
        if t==34: n=r.u32(); return [r.vstr() for _ in range(n)]
        if t==35: n=r.u32(); return r.fs(3*n)
        if t==37: n=r.u32(); return r.fs(2*n)
        if t==36: n=r.u32(); return r.fs(4*n)
        raise ValueError('variant type %d at %d'%(t,r.p))
    res=[]
    for pth,ofs in ints:
        r.p=ofs; t=r.ustr(); n=r.u32(); props={}
        for _ in range(n):
            ni=r.u32(); name=st[ni&0x7fffffff]; props[name]=var()
        res.append((pth,t,props))
    return dict(type=rtype,ver=(vmaj,vmin,fmt),ext=exts,res=res)

if __name__=='__main__':
    d=load(sys.argv[1]); print(d['type'],d['ver'],len(d['res']))
    for pth,t,props in d['res'][:3]:
        print(pth,t,list(props)[:12])
