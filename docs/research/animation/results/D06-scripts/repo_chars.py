"""D06: Star Rail sound and voice events for the characters whose clips are in the repo, in clip
frames at 60 a second, using the repo clip lengths (which B01 found trimmed 0.05-0.08 s at import).
Usage: python3 -I repo_chars.py <tbgd_d06_audio.json> <tbgd_d05_compact.json>"""
import json, sys
audio = json.load(open(sys.argv[1])); hits = json.load(open(sys.argv[2]))
LEN = {  # seconds, read from assets/characters/<c>/<c>_imported.res with D05-scripts/anims.py
 'Avatar:Avatar_Welt_00': {'Skill01': 2.5, 'Skill02': 3.433, 'Hit_H': 2.033, 'Die': 1.433, 'Skill01_Ready': 1.5},
 'Avatar:Avatar_Saber_00': {'Skill01': 2.71, 'Skill02': 3.75, 'Hit_H': 2.1, 'Die': 1.95, 'Skill01_Ready': 1.333},
 'Avatar:Avatar_Archer_00': {'Skill01': 2.867, 'Skill02': 4.467, 'Hit_H': 2.28, 'Die': 1.833, 'Skill01_Ready': 1.333},
 'Avatar:Avatar_Mydeimos_00': {'Skill01': 1.95, 'Skill02': 3.333, 'Hit_H': 2.167, 'Die': 1.95, 'Skill01_Ready': 3.333},
 'Avatar:Avatar_Phainon_00': {'Skill01': 2.25, 'Skill02': 3.833, 'Hit_H': 2.167, 'Die': 1.95, 'Skill01_Ready': 3.333},
 'Monster:Monster_AML_Minion02_00': {'Skill01': 3.217, 'Skill02': 3.95, 'Die': 2.033},
}
for key, lens in LEN.items():
    ev = audio.get(key, {})
    print('==', key)
    for st, L in lens.items():
        dmg = hits.get(key + ':' + st, {}).get('hits', []) if st.startswith('Skill0') else []
        dmgf = [round(d * L * 60) for d in dmg]
        evs = ev.get(st, [])
        line = f'  {st} ({round(L*60)} f) damage at {dmgf}: '
        line += '; '.join(f'{n} @{round(t*L*60)}f' + (f' ({round(t*L*60)-dmgf[0]:+d} to 1st hit)' if dmgf else '') for t, n in evs)
        print(line)
