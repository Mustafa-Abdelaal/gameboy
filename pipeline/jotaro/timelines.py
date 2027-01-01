#!/usr/bin/env python3
"""Points Jotaro's move timings at Star Platinum's own game clips (content/presentation/timelines/jotaro_*.tres).

    python3 pipeline/jotaro/timelines.py

basic is made from heavy (the Stand rushes in, punches once, goes home; Jotaro stays where he is), the other three
only get a new Stand line. "clip X hit 8 on 0" = frame 8 of the clip (30 a second) falls on move frame 0, the hit.
The punch frames are the REACH lines that with_colours.py prints after an export.
"""
import os
import re

FOLDER = os.path.join(os.path.dirname(os.path.dirname(os.path.dirname(os.path.abspath(__file__)))),
                      'content', 'presentation', 'timelines')
PATHS = {
    'basic': ['-30 rush front_of_target 1.0', '-5 stay front_of_target 1.0 clip Storm_Basic hit 5 on 0', '12>26 go home'],
    'light': ['-20 rush front_of_target 1.0', '-16 stay front_of_target 1.0 clip Storm_Light hit 16 on 0', '26>38 go home'],
    'heavy': ['-38 rush front_of_target 1.0', '-8 stay front_of_target 1.0 clip Storm_Heavy hit 8 on 0', '17>37 go home'],
    'ultimate': ['-80 stay home', '-58 stay home clip StarPlatinum_TheWorld', '-27.5 rush front_of_target 2.2',
                 '-27 go front_of_target 1.25', '-12 stay front_of_target 1.25 clip Storm_Light hit 22 on 0',
                 '58>71 go home'],
}


def read(move):
    return open(os.path.join(FOLDER, 'jotaro_%s.tres' % move), encoding='utf-8').read()


def with_path(text, move):
    path = 'path = PackedStringArray(%s)' % ', '.join('"%s"' % line for line in PATHS[move])
    blocks = re.split(r'(?=\[sub_resource |\[resource\])', text)
    for i, block in enumerate(blocks):
        if 'kind = &"companion"' in block:
            blocks[i] = re.sub(r'^path = .*$', path, block, flags=re.M)
            if move == 'basic':
                blocks[i] = re.sub(r'^frame = .*$', 'frame = -30', blocks[i], flags=re.M)
    return ''.join(blocks)


def lighter(text):
    # Jotaro's heavy with its own face, effect and arm sounds taken out, and the blow made a small one
    head, resource = text.split('[resource]')
    blocks = re.split(r'(?=\[sub_resource )', head)
    kept = [blocks[0]]
    for block in blocks[1:]:
        if any(word in block for word in ('&"fx_schedule"', '&"face"', '&"jotaro_arm_move"', '&"get_up"')):
            name = re.search(r'id="(\w+)"', block).group(1)
            resource = re.sub(r'SubResource\("%s"\)(, )?' % name, '', resource)
            continue
        kept.append(block.replace('tier = &"ultimate"', 'tier = &"light"').replace('&"launch"', '&"light"'))
    resource = resource.replace(', ])', '])').replace('id = &"jotaro_heavy"', 'id = &"jotaro_basic"')
    return ''.join(kept) + '[resource]' + resource


out = {move: with_path(read(move), move) for move in ('light', 'heavy', 'ultimate')}
out['basic'] = with_path(lighter(read('heavy')), 'basic')
out['ultimate'] = out['ultimate'].replace('&"custom/Jotaro_Ultimate_TheWorld"', '&"imported/Storm_Ultimate"')
for move, text in out.items():
    open(os.path.join(FOLDER, 'jotaro_%s.tres' % move), 'w', encoding='utf-8').write(text)
