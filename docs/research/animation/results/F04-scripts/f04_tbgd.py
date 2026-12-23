"""F04: read Star Rail's screen-effect steps (radial blur, scene dimming, colour grading, screen overlays,
slow motion) and damage steps for every playable hero's basic (Skill01), skill (Skill02) and ultimate
(Skill03) from Dimbreath/TurnBasedGameData ability JSON. Own code, standard library only.

Clock: the last WaitAnimState NormalizedTimeEnd seen in the phase (0..1 of the skill's animation state),
plus seconds from WaitSecond steps after it. Phases of one skill run side by side, so their events are
merged on that clock.
usage: python3 -I f04_tbgd.py <Config/ConfigAbility/Avatar> <out.json>"""
import json, glob, os, re, sys

KEEP = {'RadialBlurEffect': 'blur', 'GlobalMainIntensityEffect': 'dim', 'GlobalMainIntensityEffectAutoRevert': 'dim_auto',
        'RPGColorGradingCurveEffect': 'grade', 'ShowBattleScreenEffect': 'screen', 'PlayScreenTransfer': 'transfer',
        'TargetTimeSlow': 'slow', 'GlobalTimeSlow': 'gslow', 'RemoveGlobalTimeSlow': 'gslow_off',
        'ShowBattleUI': 'hud', 'HideLevelStage': 'stage'}

def num(v):
    if isinstance(v, dict):
        return v.get('FixedValue', {}).get('Value') if 'FixedValue' in v else None
    return v

def walk(tasks, st, ev):
    for t in tasks or []:
        if not isinstance(t, dict):
            continue
        ty = t.get('$type', '').split('.')[-1]
        if ty == 'WaitAnimState' and str(t.get('AnimStateName', '')).startswith('Skill'):
            v = num(t.get('NormalizedTimeEnd'))
            if v is not None:
                st['clock'] = v; st['sec'] = 0.0
        elif ty == 'WaitSecond':
            v = num(t.get('WaitTime'))
            if isinstance(v, (int, float)):
                st['sec'] += v
        elif ty.startswith('DamageByAttackProperty'):
            ev.append({'k': 'hit', 't': st['clock'], 's': st['sec']})
        elif ty in KEEP:
            p = {k: num(v) for k, v in t.items() if k not in ('$type', 'TargetType')}
            tt = t.get('TargetType')
            if isinstance(tt, dict):
                p['target'] = tt.get('Alias')
            ev.append({'k': KEEP[ty], 't': st['clock'], 's': st['sec'], 'p': p})
        for v in t.values():
            if isinstance(v, list) and v and isinstance(v[0], dict):
                walk(v, st, ev)
            elif isinstance(v, dict):
                for vv in v.values():
                    if isinstance(vv, list) and vv and isinstance(vv[0], dict):
                        walk(vv, st, ev)

rows = {}
for f in sorted(glob.glob(os.path.join(sys.argv[1], 'Avatar_*_00_Ability.json'))):
    hero = os.path.basename(f)[7:-16]
    if '_' in hero:  # mode-only copies and minions
        continue
    d = json.load(open(f, encoding='utf-8-sig'))
    for ab in d.get('AbilityList', []):
        n = ab.get('Name', '')
        m = re.search(r'_(Skill\d\d)(_|$)', n)
        if not m or 'Camera' in n or 'EnterReady' in n or 'Maze' in n:
            continue
        ev = []
        walk(ab.get('OnStart', []), {'clock': 0.0, 'sec': 0.0}, ev)
        if ev:
            rows.setdefault(hero, {}).setdefault(m.group(1), []).extend(dict(e, ph=n) for e in ev)
json.dump(rows, open(sys.argv[2], 'w'), indent=0)
print(len(rows), 'heroes')
