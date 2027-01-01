"""Look for single sounds by their source id in every pack of the game, for the ids a pull reported as "missing".

Inputs: --game the StarRail_Data folder, --out a folder for found_<id>.wem, then the ids (or @file, one per line).
Only the pack indexes are read, so it takes seconds, not minutes. Tip: add one id you know exists, as a control.

  python3 -I tools/hsr_audio/find_sound_ids.py --game "/mnt/e/Games/Star Rail/Games/StarRail_Data" --out /tmp/found 433409527
"""
import argparse,glob,os,sys
sys.path.insert(0,os.path.dirname(os.path.abspath(__file__)))
import akpk

PACK_FOLDERS=('StreamingAssets/Audio/AudioPackage/Windows','StreamingAssets/Audio/AudioPackage/Windows/SFX',
              'Persistent/Audio/AudioPackage/Windows','Persistent/Audio/AudioPackage/Windows/Japanese')

def main():
    ap=argparse.ArgumentParser(description=__doc__,formatter_class=argparse.RawDescriptionHelpFormatter)
    ap.add_argument('--game',required=True);ap.add_argument('--out',required=True);ap.add_argument('ids',nargs='+')
    args=ap.parse_args()
    want=set()
    for a in args.ids:
        if a.startswith('@'):
            with open(a[1:]) as f: want|={int(l) for l in f if l.strip()}
        else: want.add(int(a))
    found={}
    for folder in PACK_FOLDERS:
        for p in sorted(glob.glob(os.path.join(glob.escape(args.game),folder,'*.pck'))):
            try: _,_,sounds,externals=akpk.parse(p)
            except Exception as e: print('skip',p,e);continue
            for en in sounds+externals:
                if en[0] in want and (en[0] not in found or en[2]>found[en[0]][1][2]): found[en[0]]=(p,en)
    os.makedirs(args.out,exist_ok=True)
    for i,(p,en) in found.items():
        with open(os.path.join(args.out,f'found_{i}.wem'),'wb') as f: f.write(akpk.blob(p,en))
        print(i,en[2],os.path.relpath(p,args.game))
    print(len(found),'of',len(want),'found')

if __name__=="__main__": main()
