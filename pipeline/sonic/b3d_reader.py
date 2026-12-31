"""Blitz3D .b3d reader (from the model scout of 30 December); keeps the key values too. Data only, runs nothing from the file."""
import struct,sys
def chunks(d,s,e):
    while s+8<=e:
        t=d[s:s+4].decode("latin1"); n=struct.unpack_from("<i",d,s+4)[0]
        yield t,s+8,s+8+n; s+=8+n
def cstr(d,p):
    q=d.index(b"\0",p); return d[p:q].decode("latin1"),q+1
def load(path):
    d=open(path,"rb").read(); assert d[:4]==b"BB3D"
    m=dict(tex=[],brush=[],nodes=[],meshes=[],anim=None)
    def node(s,e,parent):
        name,p=cstr(d,s); v=struct.unpack_from("<10f",d,p); p+=40
        i=len(m["nodes"]); n=dict(name=name,parent=parent,pos=v[:3],scale=v[3:6],rot=v[6:],weights=[],keys=0,frames=set(),mesh=None,bone=False); m["nodes"].append(n)
        for t,a,b in chunks(d,p,e):
            if t=="NODE": node(a,b,i)
            elif t=="BONE": n["bone"]=True; n["weights"]+=[struct.unpack_from("<if",d,q) for q in range(a,b,8)]
            elif t=="KEYS":
                f=struct.unpack_from("<i",d,a)[0]; step=4+(12 if f&1 else 0)+(12 if f&2 else 0)+(16 if f&4 else 0)
                for q in range(a+4,b,step):
                    fr=struct.unpack_from("<i",d,q)[0]; n["frames"].add(fr); k=n.setdefault("values",{}).setdefault(fr,{}); o=q+4
                    if f&1: k["pos"]=struct.unpack_from("<3f",d,o); o+=12
                    if f&2: o+=12
                    if f&4: k["rot"]=struct.unpack_from("<4f",d,o)
            elif t=="ANIM": m["anim"]=struct.unpack_from("<iif",d,a)
            elif t=="MESH": mesh(a,b,i)
    def mesh(s,e,i):
        bid=struct.unpack_from("<i",d,s)[0]; g=dict(node=i,v=[],uv=[],tris=[])
        for t,a,b in chunks(d,s+4,e):
            if t=="VRTS":
                fl,sets,size=struct.unpack_from("<iii",d,a); q=a+12
                skip=(12 if fl&1 else 0)+(16 if fl&2 else 0)
                while q<b:
                    g["v"].append(struct.unpack_from("<3f",d,q)); u=q+12+skip
                    g["uv"].append(struct.unpack_from("<2f",d,u) if sets else (0,0)); q=u+4*sets*size
            elif t=="TRIS":
                tb=struct.unpack_from("<i",d,a)[0]
                for q in range(a+4,b,12): g["tris"].append((struct.unpack_from("<3i",d,q),tb if tb>=0 else bid))
        m["meshes"].append(g)
    for t,a,b in chunks(d,12,len(d)):
        if t=="TEXS":
            p=a
            while p<b:
                name,p=cstr(d,p); p+=28; m["tex"].append(name)
        elif t=="BRUS":
            nt=struct.unpack_from("<i",d,a)[0]; p=a+4
            while p<b:
                name,p=cstr(d,p); p+=28; ids=struct.unpack_from("<%di"%nt,d,p); p+=4*nt; m["brush"].append((name,ids))
        elif t=="NODE": node(a,b,-1)
    return m
if __name__=="__main__":
    for f in sys.argv[1:]:
        m=load(f); faces=sum(len(g["tris"]) for g in m["meshes"]); verts=sum(len(g["v"]) for g in m["meshes"])
        bones=[n for n in m["nodes"] if n["bone"]]; fr=set().union(*[n["frames"] for n in m["nodes"]])
        print(f.split("/")[-1],"tris",faces,"verts",verts,"nodes",len(m["nodes"]),"bones",len(bones),"weighted bones",sum(1 for n in bones if n["weights"]),"anim",m["anim"],"keyframes",len(fr),(min(fr),max(fr)) if fr else None)
        print("  tex",m["tex"]); print("  brush",m["brush"]); print("  bones",[n["name"] for n in bones])
