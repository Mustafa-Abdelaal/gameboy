import sys, os, json, math
sys.path.insert(0, 'docs/research/animation/results/B01-scripts')
import godot_res as g, measure as m
HEROES=[c for c in sorted(os.listdir('assets/characters')) if os.path.exists(f'assets/characters/{c}/{c}_imported.res')]
out={}
for c in HEROES:
    try: lib=g.animations(f'assets/characters/{c}/{c}_imported.res')
    except Exception as e: print(c,'ERR',e); continue
    names=sorted(n for n in lib if n.startswith('Ani_'))
    if not names: continue
    out[c]={}
    for n in names:
        try: b,hp=m.load_clip(lib[n])
        except Exception as e: continue
        if 'Hips' not in b: continue
        t=b['Hips'][0]; N=len(t)
        out[c][n]={'frames':round((t[-1]-t[0])*60), 'samples':N}
    print(c, len(out[c]), sorted(out[c]))
json.dump(out,open('docs/research/animation/results/C08-scripts/m1_clips_out.json','w'),indent=1)
