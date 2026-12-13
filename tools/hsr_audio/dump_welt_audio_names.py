"""Export raw MonoBehaviours of every Welt effect prefab and print the audio event names.
Run (no -I needed for AnimeStudio; this script itself is fine under -I):
  python3 -I tools/hsr_audio/dump_welt_audio_names.py <empty out dir>
Event names are the strings inside MonoEffectPluginAudio.dat (length-prefixed)."""
import json,subprocess,sys,os,re,collections
ANIME="/mnt/c/Users/Mustafa/Downloads/AnimeStudio-net10-76234e9f6f5a839504f41f9612719529fe2309a5"
ASB=r"E:\Games\Star Rail\Games\StarRail_Data\StreamingAssets\Asb\Windows"
out=sys.argv[1]
es=json.load(open(os.path.expanduser('~/.cache/hsr-export/welt.json')))['entries']
pre={}
for e in es:
    c=e['container']
    if 'eff_prefab/eff_avatar/' in c and c.endswith('.prefab') and '_lod' not in c: pre[c]=e['block']
byblock=collections.defaultdict(list)
for c,b in pre.items(): byblock[b].append(c)
def w(p): return subprocess.check_output(["wslpath","-w",p],text=True).strip()
for b,cs in byblock.items():
    for c in cs:
        name=os.path.basename(c)[:-7]
        o=os.path.join(out,name); os.makedirs(o,exist_ok=True)
        subprocess.run([ANIME+"/AnimeStudio.CLI.exe",ASB+"\\"+b,w(o),"--game","SR","--map_op","Load","--map_name","hsr_map","--map_type","MessagePack","--types","MonoBehaviour","--containers",re.escape(c)+"$","--export_type","Raw","--group_assets","ByType"],cwd=ANIME,capture_output=True,text=True)
        f=os.path.join(o,"MonoBehaviour","MonoEffectPluginAudio.dat")
        if os.path.exists(f):
            d=open(f,'rb').read()
            for m in re.finditer(rb'[A-Za-z][A-Za-z0-9_]{5,}',d): print(name,m.group().decode())
