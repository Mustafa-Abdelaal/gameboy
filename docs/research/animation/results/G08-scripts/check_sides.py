import json,sys,re
rows=json.load(open(sys.argv[1])); ok=bad=0
for e in rows:
    m=re.search(r'(Jab|Cross|Hook|Uppercut|Backfist|BodyHook|BodyCross|BodyJab|Roundhouse|RoundhouseBody|Crescent|PushKick|Sidekick|RoundhouseLeading|SidekickLeading|ReverseSpinCrescent)(Leading)?(Left|Right)',e['id'])
    if not m: continue
    kick=any(k in m[0] for k in ['Round','Cresc','Kick','kick']); part='foot' if kick else 'hand'
    c=[b for b in e['blows'] if part in b['limb'] and b['kind']!='step']
    if not c: print('NO BEAT',e['id']); bad+=1; continue
    b=max(c,key=lambda b:b['speed']); good=b['limb'][0]==m[3][0]; ok+=good; bad+=not good
    if not good: print('WRONG',e['id'],b['limb'],b['speed'])
print(ok,'right',bad,'wrong')
