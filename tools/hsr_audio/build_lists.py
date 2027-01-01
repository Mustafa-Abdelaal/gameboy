"""Turn pulled .wem files into .wav files plus a LIST.md per hero.

Inputs:
  --names, --voice-list, --sfx-list   names.json, voice_names.txt and sfx_names.txt from find_voice_names.py
  --pull LOG FOLDER                   a pull_sounds.py output log and its .wem folder; give it again for a later
                                      retry run, which then wins for the names it covers
  --vgmstream                         path to the vgmstream-cli converter
  --out                               base folder; writes <out>/<hero>/audio/  (will not replace a LIST.md without --replace,
                                      because people add notes to those by hand)
  heroes                              the hero ids, for example acheron kafka

  python3 -I tools/hsr_audio/build_lists.py --names /tmp/names/names.json --voice-list /tmp/names/voice_names.txt \\
    --sfx-list /tmp/names/sfx_names.txt --pull pull.log /tmp/pull --vgmstream /path/to/vgmstream-cli --out inbox/hsr_exports acheron
"""
import argparse,array,datetime,json,os,re,subprocess,wave

def lines(path):
    with open(path,encoding='utf-8') as f: return f.read().split('\n')

def read_log(path):
    """name -> (count pulled, source ids) or None if not found; name -> ids that were in no pack"""
    res={};missing={}
    for l in lines(path):
        m=re.match(r'(\S+) wems: (\d+) \[([^\]]*)\]',l)
        if m: res[m[1]]=(int(m[2]),[int(x) for x in m[3].split(',') if x.strip()])
        elif l.strip().endswith('NOT FOUND'): res[l.split()[0]]=None
        elif ' source ' in l and l.strip().endswith('missing'):
            a=l.split();missing.setdefault(a[0],set()).add(int(a[2]))
    for n,ids in missing.items():
        if res.get(n): res[n]=(res[n][0],[i for i in res[n][1] if i not in ids])
    return res,missing

def info(path):
    with wave.open(path) as w:
        frames=w.getnframes();rate=w.getframerate();a=array.array('h',w.readframes(frames))
    return frames/rate,(max(map(abs,a))/32768 if a else 0),os.path.getsize(path)

def clean(s):
    return re.sub(r'\{RUBY_[BE]#[^}]*\}|<[^>]*>','',s).replace('|','/').replace('\n',' ').replace('\\n',' ')

def main():
    ap=argparse.ArgumentParser(description=__doc__,formatter_class=argparse.RawDescriptionHelpFormatter)
    for name in ('--names','--voice-list','--sfx-list','--vgmstream','--out'): ap.add_argument(name,required=True)
    ap.add_argument('--pull',nargs=2,action='append',required=True,metavar=('LOG','FOLDER'))
    ap.add_argument('--replace',action='store_true')
    ap.add_argument('heroes',nargs='+')
    args=ap.parse_args()
    with open(args.names,encoding='utf-8') as f: names=json.load(f)
    results={};missing={};where={}
    for log,folder in args.pull:
        res,miss=read_log(log)
        for n in res:
            results[n]=res[n];where[n]=folder
            missing.pop(n,None)
            if n in miss: missing[n]=miss[n]
    def wem(event,k): return os.path.join(where[event],f'{event}_{k+1:02d}.wem')
    # the same sound can be pulled under several names; keep the largest copy (the others may be cut short)
    best={}
    for n,r in results.items():
        for k,i in enumerate(r[1][:r[0]] if r else []):
            p=wem(n,k)
            if i not in best or os.path.getsize(p)>os.path.getsize(best[i]): best[i]=p
    voice_list=lines(args.voice_list);sfx_list=lines(args.sfx_list)
    today=datetime.date.today()
    for h in args.heroes:
        out=os.path.join(args.out,h,'audio');listing=os.path.join(out,'LIST.md')
        if os.path.exists(listing) and not args.replace: raise SystemExit(listing+' exists; pass --replace to overwrite it')
        os.makedirs(out,exist_ok=True)
        x=names[h];text={}
        for ev,t in x['voice'].items():
            for i in (results.get(ev) or (0,[]))[1]: text.setdefault(i,(ev,t))
        listed={'voice':[n for n in voice_list if n in x['voice'] or
                         (n.lower().startswith('ev_vo_') and re.search(h+r'(_\d+)?$',n.lower()))],
                'sfx':[n for n in sfx_list if n in x['sfx'] or (n and h in n.lower())]}
        rows={};not_found={}
        for kind in ('voice','sfx'):
            seen={};not_found[kind]=[]
            for ev in listed[kind]:
                r=results.get(ev)
                if r is None:
                    if ev in results and (ev in x['voice'] or ev in x['sfx']): not_found[kind].append(ev)
                    continue
                count,ids=r
                if count!=len(ids): print('MISSING sources in',ev)
                for k,i in enumerate(ids[:count]):
                    if i in seen: seen[i][3].append(ev);continue
                    dst=os.path.join(out,f'{ev}_{k+1:02d}.wav')
                    p=subprocess.run([args.vgmstream,'-i','-o',dst,best[i]],capture_output=True,text=True)
                    if p.returncode: print('CONVERT FAIL',best[i],p.stderr[:200]);continue
                    seconds,peak,size=info(dst)
                    seen[i]=[os.path.basename(dst),seconds,i,[ev],peak,size]
            rows[kind]=list(seen.values())
        L=[f'# {h.capitalize()}: pulled Star Rail audio','',
           f'Pulled on {today.day} {today:%B %Y} from the installed game (Japanese voices), converted to .wav with vgmstream. Nothing is wired into the game. Nobody has listened to these yet.',
           'An "event name" is the name the game uses to call a sound; each file is named after it, plus the take number. Lengths are in seconds.','',
           f'## Voice lines ({len(rows["voice"])} files)','',"| File | What it is | Seconds | Japanese | English (the game's own text) |",'|---|---|---|---|---|']
        for f,sec,i,evs,peak,size in rows['voice']:
            if i in text: what,t=text[i][1]['title'],text[i][1];j=t['jp'];e=t['en']
            else:
                what='in-battle take of "%s" (no text for this take in the game data)'%evs[0].split('vo_avatar_')[-1];j=e=''
            if 'himekonova' in evs[0]: what+=' (line used with the other Himeko, "Himeko Nova")'
            if peak<0.01: what+=' (NEAR SILENT, check)'
            L.append(f'| `{f}` | {clean(what)} | {sec:.2f} | {clean(j)} | {clean(e)} |')
        L+=['',f'## Move sounds ({len(rows["sfx"])} files)','',
            '"When the game plays it" comes from the game\'s move settings (public copy, TurnBasedGameData). The number after "at" is how far through the animation (0 = start, 1 = end).','',
            '| File | When the game plays it | Seconds |','|---|---|---|']
        for f,sec,i,evs,peak,size in rows['sfx']:
            uses=[]
            for ev in evs:
                for u in x['sfx'].get(ev,['name guessed from the usual pattern']):
                    if u not in uses: uses.append(u)
            extra='' if len(evs)==1 else ' Also under: '+', '.join(evs[1:])
            note=' (NEAR SILENT, check)' if peak<0.01 else ''
            L.append(f'| `{f}` | {"; ".join(uses[:3])}.{extra}{note} | {sec:.2f} |')
        L+=['','## Names the game asks for that were not found in the packs searched','']
        L+=[f'- `{n}` ({"; ".join(x["sfx"].get(n,[x["voice"].get(n,{}).get("title","")])[:2])})' for n in not_found['voice']+not_found['sfx']] or ['- none']
        both=listed['voice']+listed['sfx']
        empty=[n for n in both if n in x['sfx'] and results.get(n) and results[n][0]==0]
        partial=[n for n in both if n in missing]
        L+=['','## Names found but with nothing pulled, or only partly pulled','']
        L+=([f'- `{n}`: the game has the name, but the script got no sound out of it' for n in empty]+
            [f'- `{n}`: {len(missing[n])} of its sounds are not in the packs searched' for n in partial]) or ['- none']
        with open(listing,'w',encoding='utf-8') as f: f.write('\n'.join(L)+'\n')
        bad=[r[0] for k in rows for r in rows[k] if r[1]<0.05 or r[5]==0 or r[4]<0.01]
        print(h,'voice',len(rows['voice']),'sfx',len(rows['sfx']),'not found',not_found,'bad',bad)

if __name__=="__main__": main()
