#!/usr/bin/env python3
"""Writes the converter plans for Jolyne and Stone Free (tools/storm/export.py reads them).

    python3 pipeline/jolyne/plans.py <work folder> [--list]

It writes four plans there: jolyne.json and stone_free.json (the real bodies) and jolyne_big.json and
stone_free_big.json (the bodies the big pack puts in their place, which its clip files fit). Then, for each:
    tools/storm/blender.sh ../../pipeline/jolyne/with_colours.py export.py <colour file> <plan.json>
With --list the plans have no output file: the run only writes the list of every clip. More than one source clip
under a name plays them one after another. restand.py then moves the clips from a _big export onto the real body.
"""
import json
import os
import sys

ROOT = os.path.dirname(os.path.dirname(os.path.dirname(os.path.abspath(__file__))))
INBOX = '/mnt/f/Projects/gameboy/inbox'
PACK = INBOX + '/Jolyne Definitive Pack-1241-1-0-1743019704/data_win32/spc'
BIG = INBOX + '/jojo_all_animations/data_win32/spc'


def clips(code, idle, basic, **more):
    n = lambda *parts: ['%s_%s' % (code, p) for p in parts]
    out = {'idle': n(idle), 'basic': n(basic), 'light': n('atk_rush_st', 'atk_rush_lp', 'atk_rush_ed'),
           'heavy': n('atk_5h'), 'ultimate': n('hha_01_str', 'hha_01_hit')}
    out.update({k: n(*v) for k, v in more.items()})
    return out


work = os.path.abspath(sys.argv[1])
listing = '--list' in sys.argv
for hero, code, table in (
        ('jolyne', '6jln01', clips('6jln01', 'bas_nut', 'atk_5m', hit=['dmg_nut_gh'], stagger=['dmg_stan_lp'],
                                   victory=['dem_win_01_st', 'dem_win_01_lp'])),
        ('stone_free', '6stf01', clips('6stf01', 'bas_s_nut', 'atk_s_5m'))):
    out = os.path.join(ROOT, 'pipeline', hero, 'source', hero + '.glb')
    os.makedirs(os.path.dirname(out), exist_ok=True)
    open(os.path.join(os.path.dirname(out), '.gdignore'), 'w').close()
    for name, folder, target in ((hero, PACK, out), (hero + '_big', BIG, os.path.join(work, hero + '_big.glb'))):
        stills = os.path.join(work, name + '_stills')
        os.makedirs(stills, exist_ok=True)
        json.dump(dict(dir=folder, model=code + 'bod1.xfbin', anims=[BIG + '/' + code + 'mot1.xfbin'],
                       list=os.path.join(work, name + '_clips.tsv'), stills=stills, out='' if listing else target,
                       clips=table), open(os.path.join(work, name + '.json'), 'w'), indent=1)
