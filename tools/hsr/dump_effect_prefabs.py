import json,subprocess,sys,os,re
ANIME="/mnt/c/Users/Mustafa/Downloads/AnimeStudio-net10-76234e9f6f5a839504f41f9612719529fe2309a5"
ASB=r"E:\Games\Star Rail\Games\StarRail_Data\StreamingAssets\Asb\Windows"
OUT="/mnt/c/Users/Mustafa/Downloads/hsr/welt/effects_dump"
es=json.load(open(os.path.expanduser('~/.cache/hsr-export/welt.json')))['entries']
pre={}
for e in es:
    c=e['container']
    if 'eff_prefab/eff_avatar/' in c and c.endswith('.prefab'):
        pre[c]=e['block']
print(len(pre),"prefabs")
def w(p): return subprocess.check_output(["wslpath","-w",p],text=True).strip()
for c,b in sorted(pre.items()):
    name=os.path.basename(c)[:-7]
    for kind,et,types in (("json","JSON",["GameObject","Transform","MonoBehaviour"]),("raw","Raw",["ParticleSystem","ParticleSystemRenderer","MeshFilter","MeshRenderer"])):
        out=os.path.join(OUT,"prefabs",name,kind); os.makedirs(out,exist_ok=True)
        cmd=[ANIME+"/AnimeStudio.CLI.exe",ASB+"\\"+b,w(out),"--game","SR","--map_op","Load","--map_name","hsr_map","--map_type","MessagePack","--types",*types,"--containers",re.escape(c)+"$","--export_type",et,"--group_assets","ByType"]
        r=subprocess.run(cmd,cwd=ANIME,capture_output=True,text=True)
        last=[l for l in r.stdout.splitlines() if "Finished" in l or "Nothing" in l]
        print(name,kind,last[-1:] )
