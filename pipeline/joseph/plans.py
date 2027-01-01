#!/usr/bin/env python3
"""Writes the converter plans for young Joseph Joestar (tools/storm/export.py reads them). He has no Stand.

    python3 pipeline/joseph/plans.py <work folder>

It writes joseph.json and joseph_big.json there. Then, in one Blender start:
    tools/storm/blender.sh ../../pipeline/joseph/with_colours.py batch.py export.py <joseph.json> + \\
        export.py <joseph_big.json> + \\
        ../../pipeline/joseph/restand.py <work folder>/joseph_big.glb <repo>/pipeline/joseph/source/joseph.glb
The real body is in the Joseph mod (inbox/jojo_joseph); his clips only come in the big "UmaJoJo" pack, fitted to the
body that pack puts in his place. So the clips are put on that body first, then moved across by restand.py.
The mod and the big pack also hold clacker balls and a tommy gun, but the converter does not bring their movement
along, so he fights bare handed.
"""
import json
import os
import sys

ROOT = os.path.dirname(os.path.dirname(os.path.dirname(os.path.abspath(__file__))))
INBOX = '/mnt/f/Projects/gameboy/inbox'
PACK = INBOX + '/jojo_joseph/data_win32/spc'
BIG = INBOX + '/jojo_all_animations/data_win32/spc'

CLIPS = {
    'idle': 'bas_nut', 'basic': 'atk_5m', 'light': 'atk_rush_st spa_03_03', 'heavy': 'atk_6h',
    'ultimate': 'dem_appeal_05_st hha_01_02_hit', 'hit': 'dmg_nut_gh', 'stagger': 'dmg_stan_lp',
    'victory': 'dem_win_01_st dem_win_01_lp'}

work = os.path.abspath(sys.argv[1])
source = os.path.join(ROOT, 'pipeline', 'joseph', 'source', 'joseph.glb')
os.makedirs(os.path.dirname(source), exist_ok=True)
open(os.path.join(os.path.dirname(source), '.gdignore'), 'w').close()
for name, folder, out in (('joseph', PACK, source), ('joseph_big', BIG, os.path.join(work, 'joseph_big.glb'))):
    stills = os.path.join(work, name + '_stills')
    os.makedirs(stills, exist_ok=True)
    json.dump(dict(dir=folder, model='2jsp01bod1.xfbin', anims=[BIG + '/2jsp01mot1.xfbin'],
                   list=os.path.join(work, name + '_clips.tsv'), stills=stills, out=out,
                   clips={k: ['2jsp01_' + p for p in v.split()] for k, v in CLIPS.items()}),
              open(os.path.join(work, name + '.json'), 'w'), indent=1)
