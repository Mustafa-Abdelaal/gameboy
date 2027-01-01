#!/usr/bin/env python3
"""Writes the converter plans for Giorno and his Stand, Gold Experience (tools/storm/export.py reads them).

    python3 pipeline/giorno/plans.py <work folder> [--look]

It writes giorno.json, giorno_big.json, gold_experience.json and gold_experience_big.json there. Then, in one Blender start:
    tools/storm/blender.sh ../../pipeline/giorno/with_colours.py batch.py export.py <giorno.json> + \\
        export.py <giorno_big.json> + export.py <gold_experience.json> + export.py <gold_experience_big.json> + \\
        ../../pipeline/giorno/restand.py <work>/giorno_big.glb pipeline/giorno/source/giorno.glb + \\
        ../../pipeline/giorno/restand.py <work>/gold_experience_big.glb pipeline/gold_experience/source/gold_experience.glb
Run each restand once per export. The real bodies are in the Giorno mod (inbox/jojo_giorno); the clips only come in the
big "UmaJoJo" pack, which puts another body in place of the default one, so the clips are first put on that body and then
moved across. With --look only look_*.json is written: candidate clips on the big pack's bodies, for their still pictures.
"""
import json
import os
import sys

ROOT = os.path.dirname(os.path.dirname(os.path.dirname(os.path.abspath(__file__))))
INBOX = '/mnt/f/Projects/gameboy/inbox'
PACK = INBOX + '/jojo_giorno/data_win32/spc'
BIG = INBOX + '/jojo_all_animations/data_win32/spc'


def clips(code, table):
    return {name: ['%s_%s' % (code, p) for p in parts.split()] for name, parts in table.items()}


# His heal (Life Giver) is the clip where he kneels down, holds and stands up again. The ultimate is the Stand's own start
# and then its punch rush twice over: its "hha_01_hit" sinks under the floor on this body.
GIORNO = clips('5grn01', {
    'idle': 'bas_nut', 'basic': 'atk_5m', 'light': 'atk_rush_st atk_rush_lp atk_rush_ed',
    'heavy': 'spa_s_03_st spa_s_03_lp spa_s_03_ed', 'ultimate': 'hha_01_str', 'hit': 'dmg_nut_gh', 'stagger': 'dmg_stan_lp',
    'victory': 'dem_win_01_st dem_win_01_lp'})
GOLD = clips('5gex01', {
    'idle': 'bas_s_nut', 'basic': 'atk_s_5m', 'light': 'atk_rush_st atk_rush_lp atk_rush_ed', 'heavy': 'sty_s_in spa_s_01_lp',
    'ultimate': 'hha_01_str atk_rush_st atk_rush_lp atk_rush_lp atk_rush_ed'})
LOOK = {
    '5grn01': 'spa_01 spa_02 spa_03_str spa_04 spa_05 spa_s_01_st spa_s_02_02 spa_s_03_st special_01 hha_01_str hha_01_end '
              'atk_5m atk_5h atk_s_5h dem_appeal_01_st dem_appeal_02_st dem_appeal_03_st bas_jojo_01_st bas_crouch_nut',
    '5gex01': 'atk_s_5m atk_s_5h atk_s_8h hha_01_str hha_01_hit hha_01_end spa_02 spa_s_01_lp spa_s_02_02 sty_s_in'}

work = os.path.abspath(sys.argv[1])
look = '--look' in sys.argv
for name, code, table in (('giorno', '5grn01', GIORNO), ('gold_experience', '5gex01', GOLD)):
    out = os.path.join(ROOT, 'pipeline', name, 'source', name + '.glb')
    os.makedirs(os.path.dirname(out), exist_ok=True)
    open(os.path.join(os.path.dirname(out), '.gdignore'), 'w').close()
    plans = [(name, PACK, table, out), (name + '_big', BIG, table, os.path.join(work, name + '_big.glb'))]
    if look:
        plans = [('look_' + name, BIG, {p: ['%s_%s' % (code, p)] for p in LOOK[code].split()},
                  os.path.join(work, 'look_' + name + '.glb'))]
    for plan, folder, anims, target in plans:
        stills = os.path.join(work, plan + '_stills')
        os.makedirs(stills, exist_ok=True)
        json.dump(dict(dir=folder, model=code + 'bod1.xfbin', anims=['%s/%smot1.xfbin' % (BIG, code)],
                       list=os.path.join(work, plan + '_clips.tsv'), stills=stills, out=target, clips=anims),
                  open(os.path.join(work, plan + '.json'), 'w'), indent=1)
