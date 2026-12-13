import struct,sys,os
def parse(path):
    f=open(path,'rb')
    h=f.read(28)
    assert h[:4]==b'AKPK'
    hs,ver,ls,bs,ss,es=struct.unpack('<6I',h[4:28])
    body=f.read(hs-20)  # header size counts after the 8 byte prefix
    langs={}
    n=struct.unpack('<I',body[:4])[0]
    for i in range(n):
        o,i2=struct.unpack('<II',body[4+i*8:12+i*8])
        s=body[o:o+64].decode('utf-16le','ignore').split('\0')[0]
        langs[i2]=s
    def tab(off,size,esz,kind):
        t=body[off:off+size];c=struct.unpack('<I',t[:4])[0];out=[]
        for i in range(c):
            e=t[4+i*esz:4+(i+1)*esz]
            if esz==20: id,blk,sz,st,lg=struct.unpack('<IIIII',e)
            else: id,blk,sz,st,lg=struct.unpack('<QIIII',e)[0:1]+struct.unpack('<QIIII',e)[1:]
            out.append((id,blk,sz,st,lg))
        return out
    o=ls
    banks=tab(o,bs,20,'b'); o+=bs
    sounds=tab(o,ss,20,'s'); o+=ss
    ext=tab(o,es,24,'e')
    return langs,banks,sounds,ext
def blob(path,ent):
    id,blk,sz,st,lg=ent
    with open(path,'rb') as f:
        f.seek(st*(blk or 1));return f.read(sz)
if __name__=='__main__':
    p=sys.argv[1];l,b,s,e=parse(p);print(l,len(b),len(s),len(e))
    for x in (b[:3]+s[:3]+e[:3]):print(x)
