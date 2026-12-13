"""Raw-export MonoBehaviours whose container path matches a regex (for one character json), then list strings
that look like Wwise event names (Ev_/Play_/Stop_/_Sfx_) or contain 'welt'.
  python3 -I tools/hsr_audio/scan_strings.py <character json> <container regex> <empty out dir>"""
import json,subprocess,sys,os,re,collections
ANIME="/mnt/c/Users/Mustafa/Downloads/AnimeStudio-net10-76234e9f6f5a839504f41f9612719529fe2309a5"
ASB=r"E:\Games\Star Rail\Games\StarRail_Data\StreamingAssets\Asb\Windows"
js,rx,out=sys.argv[1:4]
es=json.load(open(js))['entries']
by=collections.defaultdict(set)
for e in es:
    if e['classId']==114 and re.search(rx,e['container']): by[e['block']].add(e['container'])
def w(p): return subprocess.check_output(["wslpath","-w",p],text=True).strip()
for b,cs in by.items():
    for c in sorted(cs):
        o=os.path.join(out,re.sub(r'\W','_',c)); os.makedirs(o,exist_ok=True)
        subprocess.run([ANIME+"/AnimeStudio.CLI.exe",ASB+"\\"+b,w(o),"--game","SR","--map_op","Load","--map_name","hsr_map","--map_type","MessagePack","--types","MonoBehaviour","--containers",re.escape(c)+"$","--export_type","Raw","--group_assets","ByType"],cwd=ANIME,capture_output=True,text=True)
        for root,_,fs in os.walk(o):
            for f in fs:
                d=open(os.path.join(root,f),'rb').read()
                for m in set(re.findall(rb'[A-Za-z][A-Za-z0-9_]{5,}',d)):
                    s=m.decode()
                    if re.match(r'(?i)(ev_|play_|stop_)',s) or 'welt' in s.lower() and 'sfx' in s.lower(): print(c.split('/')[-1],f,s)
