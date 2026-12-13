import pickle,subprocess,os,re
ANIME="/mnt/c/Users/Mustafa/Downloads/AnimeStudio-net10-76234e9f6f5a839504f41f9612719529fe2309a5"
ASB=r"E:\Games\Star Rail\Games\StarRail_Data\StreamingAssets\Asb\Windows"
OUT="/mnt/c/Users/Mustafa/Downloads/hsr/welt/effects_dump/materials"
idx=pickle.load(open("idx.pkl","rb")); a=pickle.load(open("an.pkl","rb"))
ids=set(i for nodes in a.values() for n in nodes.values() for i in n.get('matids',[]))
print(len(ids),flush=True)
for p in sorted(ids):
    name,c,cont,b=idx[p]
    out=f"{OUT}/{name}"; os.makedirs(out,exist_ok=True)
    w=subprocess.check_output(["wslpath","-w",out],text=True).strip()
    cmd=[ANIME+"/AnimeStudio.CLI.exe",ASB+"\\"+b,w,"--game","SR","--map_op","Load","--map_name","hsr_map","--map_type","MessagePack","--types","Material","--containers",re.escape(cont)+"$","--export_type","JSON","--group_assets","None"]
    r=subprocess.run(cmd,cwd=ANIME,capture_output=True,text=True)
    print(name,[l for l in r.stdout.splitlines() if "Finished" in l or "Nothing" in l][-1:],flush=True)
