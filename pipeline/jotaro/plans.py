#!/usr/bin/env python3
"""Writes the converter plans for Part 3 Jotaro and Star Platinum with their own game clips.

    python3 pipeline/jotaro/plans.py <work folder> [--list]
    then for each of jotaro_part3 and star_platinum:
    tools/storm/blender.sh ../../pipeline/jotaro/with_colours.py export.py <PACK/3jtr01col0 or 3stp01col0.xfbin> <plan.json>

With --list the run only writes the list of every clip. More than one source clip under a name plays them one after
another. The bodies are the real JoJo All-Star Battle R ones, so the clips need no moving across (no "restand").
"""
import json
import os
import sys

ROOT = os.path.dirname(os.path.dirname(os.path.dirname(os.path.abspath(__file__))))
INBOX = '/mnt/f/Projects/gameboy/inbox'
PACK = INBOX + '/Jotaro Pack-1071-1-1-1720293566/data_win32/spc'
# the Eyes of Heaven time stop version of his and Star Platinum's clip files
ANIMS = INBOX + "/jojo_jotaro3_animations/Jotaro's EOH Time Stop-1113-1-0-1734243665"


def clips(code, idle, basic, **more):
    n = lambda *parts: ['%s_%s' % (code, p) for p in parts]
    out = {'idle': n(idle), 'basic': n(basic), 'light': n('atk_rush_st', 'atk_rush_lp', 'atk_rush_ed'),
           'heavy': n('atk_5h'), 'ultimate': n('hha_01_01_st', 'hha_01_02')}
    out.update({k: n(*v) for k, v in more.items()})
    return out


def find(name):
    for folder, _, files in os.walk(ANIMS):
        if name in files:
            return os.path.join(folder, name)
    sys.exit('not found: ' + name)


work = os.path.abspath(sys.argv[1])
listing = '--list' in sys.argv
for hero, code, table in (
        ('jotaro_part3', '3jtr01', clips('3jtr01', 'bas_nut', 'atk_5m', hit=['dmg_nut_gh'], stagger=['dmg_stan_lp'],
                                         victory=['dem_win_01_st', 'dem_win_01_lp'])),
        ('star_platinum', '3stp01', clips('3stp01', 'bas_s_nut', 'atk_s_5m'))):
    folder = 'jotaro' if hero == 'jotaro_part3' else 'star_platinum'
    out = os.path.join(ROOT, 'pipeline', folder, 'source', hero + '_storm.glb')
    os.makedirs(os.path.dirname(out), exist_ok=True)
    open(os.path.join(os.path.dirname(out), '.gdignore'), 'w').close()
    stills = os.path.join(work, hero + '_stills')
    os.makedirs(stills, exist_ok=True)
    json.dump(dict(dir=PACK, model=code + 'bod1.xfbin', anims=[find(code[:4] + '01mot1.xfbin')],
                   list=os.path.join(work, hero + '_clips.tsv'), stills=stills, out='' if listing else out,
                   clips=table), open(os.path.join(work, hero + '.json'), 'w'), indent=1)
