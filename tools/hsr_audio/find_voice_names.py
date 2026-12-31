"""Work out which event names to pull for some heroes.

Inputs:
  --text      folder with the game's VoiceAtlas.json, TextMapJP.json and TextMapEN.json (voice names and their lines)
  --settings  optional folder with Avatar_<Name>_00_{Audio_AnimEvent,Ability,Effect_AnimEvent}.json, the hero's move
              settings from the public TurnBasedGameData copy (move sound names). Without it, sound names are guesses.
  heroes      id:GameName:number, for example acheron:Acheron:1308 kafka:Kafka:1005 himeko:Himeko:1003 jingliu:Jingliu:1212
Writes into --out: names.json (per hero: voice names with title and text, sound names with when the game plays them),
voice_names.txt and sfx_names.txt (one name per line, for pull_sounds.py as @file).

  python3 -I tools/hsr_audio/find_voice_names.py --text ~/.cache/gameboy-study-scratch/hsr_text --settings /tmp/settings --out /tmp/names acheron:Acheron:1308
"""
import argparse,json,os,re

VOICE_GUESSES=('atk_cast','skill_cast','hit_light','hit_heavy','ultra_skill_cast','die')
SOUND_GUESSES=('atk_cast','atk_cast_hit','skill_cast','skill_cast_hit','ultra_skill_cast','ultra_skill_hit',
               'ultra_skill_select','skill_select','turn_begin','atk_select')
EVENT=re.compile(r'(?i)^ev_(sfx|vo)_')

def load(path):
    with open(path,encoding='utf-8') as f: return json.load(f)

def voice_names(atlas,en,jp,number):
    out={}
    for row in atlas:
        if row['AvatarID']!=number or not row.get('AudioEvent') or not row.get('IsBattleVoice'): continue
        text=lambda table,key:table.get(str((row.get(key) or {}).get('Hash')),'')
        out[row['AudioEvent']]={'title':text(en,'VoiceTitle'),'en':text(en,'Voice_M'),'jp':text(jp,'Voice_M')}
    return out

def sound_names(folder,name):
    out={}
    def path(kind): return os.path.join(folder,f'Avatar_{name}_00_{kind}.json')
    def add(event,why): out.setdefault(event,[]).append(why)
    for state in load(path('Audio_AnimEvent'))['AnimatorStateEvents']:
        for e in state['EventList']:
            if e.get('SoundName'):
                add(e['SoundName'],f"animation {state['AnimatorStateName']} at {round(state.get('NormalizedTime',0) or 0,3)}")
    def walk(x,ability):
        if isinstance(x,list):
            for y in x: walk(y,ability)
        elif isinstance(x,dict):
            for y in x.values(): walk(y,ability)
        elif isinstance(x,str) and EVENT.match(x): add(x,'move logic '+ability)
    for ability in load(path('Ability'))['AbilityList']: walk(ability,ability.get('Name',''))
    for state in load(path('Effect_AnimEvent'))['AnimatorStateEvents']:
        for e in state['EventList']:
            for v in e.values():
                if isinstance(v,str) and EVENT.match(v): add(v,'effect event '+state['AnimatorStateName'])
    return out

def unique(names):
    seen=set()
    return [n for n in names if not (n.lower() in seen or seen.add(n.lower()))]

def main():
    ap=argparse.ArgumentParser(description=__doc__,formatter_class=argparse.RawDescriptionHelpFormatter)
    ap.add_argument('--text',required=True);ap.add_argument('--settings');ap.add_argument('--out',required=True)
    ap.add_argument('heroes',nargs='+')
    args=ap.parse_args()
    atlas,en,jp=[load(os.path.join(args.text,n)) for n in ('VoiceAtlas.json','TextMapEN.json','TextMapJP.json')]
    names={};voice=[];sfx=[]
    for spec in args.heroes:
        hero,game,number=spec.split(':')
        x={'voice':voice_names(atlas,en,jp,int(number)),'sfx':sound_names(args.settings,game) if args.settings else {}}
        names[hero]=x
        voice+=list(x['voice'])+[n for n in x['sfx'] if n.lower().startswith('ev_vo_')]
        voice+=[f'Ev_vo_avatar_{k}_{hero}' for k in VOICE_GUESSES]
        sfx+=[n for n in x['sfx'] if n.lower().startswith('ev_sfx_')]
        sfx+=[f'Ev_sfx_avatar_{k}_{hero}' for k in SOUND_GUESSES]
        for k in ('Skill01','Skill02','Skill03'):
            sfx+=[f'Ev_sfx_avatar_{k}_Hit_{game}',f'Ev_sfx_avatar_{game}_{k}_Hit',f'Ev_sfx_avatar_{k}_Hit_01_{game}']
        print(hero,'voice names with text:',len(x['voice']),'sound names from settings:',len(x['sfx']))
    os.makedirs(args.out,exist_ok=True)
    def save(file,text):
        with open(os.path.join(args.out,file),'w',encoding='utf-8') as f: f.write(text)
    save('names.json',json.dumps(names,ensure_ascii=False,indent=1))
    save('voice_names.txt','\n'.join(unique(voice))+'\n')
    save('sfx_names.txt','\n'.join(unique(sfx))+'\n')
    print(len(unique(voice)),'voice names,',len(unique(sfx)),'sound names')

if __name__=="__main__": main()
