#!/usr/bin/env python3
"""Writes the converter plans for Josuke and his Stand (tools/storm/export.py reads them).

    python3 pipeline/josuke/plans.py <work folder>

It writes josuke.json and crazy_diamond.json there. Then, for each:
    tools/storm/blender.sh ../../pipeline/josuke/with_colours.py export.py <colour file> <plan.json>
The colour files are in PACK (4jsk01col0.xfbin, 4crd01col0.xfbin). More than one source clip under a name plays them
one after another.
"""
import json
import os
import sys

ROOT = os.path.dirname(os.path.dirname(os.path.dirname(os.path.abspath(__file__))))
INBOX = '/mnt/f/Projects/gameboy/inbox'
PACK = INBOX + '/Josuke Higashikata 4 Grand Anime mod 2 stand col-1025-1-31-1737947736/data_win32/spc'
BIG = INBOX + '/jojo_all_animations/data_win32/spc'


def clips(code, idle, basic, **more):
    n = lambda *parts: ['%s_%s' % (code, p) for p in parts]
    out = {'idle': n(idle), 'basic': n(basic), 'light': n('atk_rush_st', 'atk_rush_lp', 'atk_rush_ed'),
           'heavy': n('atk_5h'), 'ultimate': n('hha_01_str', 'hha_01_hit', 'hha_02')}
    out.update({k: n(*v) for k, v in more.items()})
    return out


work = os.path.abspath(sys.argv[1])
for hero, code, anims, table in (
        ('josuke', '4jsk01', PACK + '/4jsk01mot1.xfbin',
         clips('4jsk01', 'bas_nut', 'atk_5m', hit=['dmg_nut_gh'], stagger=['dmg_stan_lp'],
               victory=['dem_win_01_st', 'dem_win_01_lp'])),
        ('crazy_diamond', '4crd01', BIG + '/4crd01mot1.xfbin', clips('4crd01', 'bas_s_nut', 'atk_s_5m'))):
    out = os.path.join(ROOT, 'pipeline', hero, 'source', hero + '.glb')
    stills = os.path.join(work, hero + '_stills')
    os.makedirs(os.path.dirname(out), exist_ok=True)
    os.makedirs(stills, exist_ok=True)
    open(os.path.join(os.path.dirname(out), '.gdignore'), 'w').close()
    json.dump(dict(dir=PACK, model=code + 'bod1.xfbin', anims=[anims], list=os.path.join(work, hero + '_clips.tsv'),
                   stills=stills, out=out, clips=table),
              open(os.path.join(work, hero + '.json'), 'w'), indent=1)
