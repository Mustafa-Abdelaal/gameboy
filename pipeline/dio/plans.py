#!/usr/bin/env python3
"""Writes the converter plans for DIO and his Stand, The World (tools/storm/export.py reads them).

    python3 pipeline/dio/plans.py <work folder>

It writes dio.json, dio_big.json, the_world.json and the_world_big.json there. Then, in one Blender start each:
    tools/storm/blender.sh ../../pipeline/dio/with_colours.py batch.py export.py <dio.json> + \\
        export.py <the_world.json> + export.py <the_world_big.json> + \\
        ../../pipeline/dio/restand.py <work folder>/the_world_big.glb pipeline/the_world/source/the_world.glb
    (the same three words again with dio_big.json and restand.py <work>/dio_big.glb pipeline/dio/source/dio.glb)
The real bodies are in the DIO mod (inbox/jojo_dio); the clips only come in the big "UmaJoJo" pack, where The World's
default body is swapped for another one, and so is DIO's. So both sets of clips are first put on that body, then
moved across by restand.py.
"""
import json
import os
import sys

ROOT = os.path.dirname(os.path.dirname(os.path.dirname(os.path.abspath(__file__))))
INBOX = '/mnt/f/Projects/gameboy/inbox'
PACK = INBOX + '/jojo_dio/data_win32/spc'
BIG = INBOX + '/jojo_all_animations/data_win32/spc'


def clips(code, table):
    return {name: ['%s_%s' % (code, p) for p in parts.split()] for name, parts in table.items()}


DIO = clips('3dio01', {
    'idle': 'bas_nut', 'basic': 'atk_5m', 'light': 'atk_rush_st atk_rush_lp atk_rush_ed', 'heavy': 'atk_5h',
    'ultimate': 'hha_01_str hha_01_hit hha_02', 'hit': 'dmg_nut_gh', 'stagger': 'dmg_stan_lp',
    'victory': 'dem_win_01_st dem_win_01_lp'})
WORLD = clips('3wld01', {
    'idle': 'bas_s_nut', 'basic': 'atk_s_5m', 'light': 'atk_rush_st atk_rush_lp atk_rush_ed', 'heavy': 'atk_s_5h',
    'ultimate': 'hha_01_hit hha_02'})

work = os.path.abspath(sys.argv[1])
for name, folder, code, anims, table, out in (
        ('dio', PACK, '3dio01', '3dio01mot1', DIO, None),
        ('dio_big', BIG, '3dio01', '3dio01mot1', DIO, os.path.join(work, 'dio_big.glb')),
        ('the_world', PACK, '3wld01', '3wld01mot1', WORLD, None),
        ('the_world_big', BIG, '3wld01', '3wld01mot1', WORLD, os.path.join(work, 'the_world_big.glb'))):
    if not out:
        out = os.path.join(ROOT, 'pipeline', name, 'source', name + '.glb')
        os.makedirs(os.path.dirname(out), exist_ok=True)
        open(os.path.join(os.path.dirname(out), '.gdignore'), 'w').close()
    stills = os.path.join(work, name + '_stills')
    os.makedirs(stills, exist_ok=True)
    json.dump(dict(dir=folder, model=code + 'bod1.xfbin', anims=['%s/%s.xfbin' % (BIG, anims)],
                   list=os.path.join(work, name + '_clips.tsv'), stills=stills, out=out, clips=table),
              open(os.path.join(work, name + '.json'), 'w'), indent=1)
