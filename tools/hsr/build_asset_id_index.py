import sys,mmap,pickle,importlib.util
spec=importlib.util.spec_from_file_location("hs","/home/mustafa/.claude/skills/hsr-export/hsr_scan.py"); hs=importlib.util.module_from_spec(spec); spec.loader.exec_module(hs)
MAP="/mnt/c/Users/Mustafa/Downloads/AnimeStudio-net10-76234e9f6f5a839504f41f9612719529fe2309a5/Maps/hsr_map.map"
f=open(MAP,"rb"); m=mmap.mmap(f.fileno(),0,access=mmap.ACCESS_READ); dec=hs.make_decoder(m)
o=2; n=hs.U(">I",m,o+1)[0]; o+=5
idx={}
for i in range(n):
    e,o=dec(o)
    if e[4] in (21,28,43,48):
        idx[e[3]]=(e[0],e[4],e[1],e[2].replace("\\","/").rsplit("/",1)[-1])
pickle.dump(idx,open("idx.pkl","wb")); print(len(idx))
