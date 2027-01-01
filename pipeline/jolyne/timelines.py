#!/usr/bin/env python3
"""Writes content/presentation/timelines/jolyne_{basic,light,heavy}.tres. The ultimate's file is kept by hand: it has
its own cameras and banner, and its companion cue sends Stone Free in (this script would throw that away).

    python3 pipeline/jolyne/timelines.py

They are Jotaro's Stand timings (same kind of fighter) with his own face and effect cues taken out and Stone Free's
clips put in. HITS says at which frame of each of Stone Free's clips the first punch lands (the REACH lines that
with_colours.py prints after an export); the numbers in the lines below are frames at 30 a second, 0 = the hit.
"""
import os
import re

ROOT = os.path.dirname(os.path.dirname(os.path.dirname(os.path.abspath(__file__))))
FOLDER = os.path.join(ROOT, 'content', 'presentation', 'timelines')
HITS = {'basic': 7, 'light': 22, 'heavy': 9}
DROP = ('&"fx_schedule"', '&"face"', '&"jotaro_arm_move"')


def lines(move):
    hit = HITS[move]
    out = ['-30 rush front_of_target 1.0', '-%d stay front_of_target 1.0 clip %s hit %d on 0' % (min(hit, 20), move, hit)]
    home = {'basic': '12>26 go home', 'light': '30>44 go home', 'heavy': '18>36 go home'}[move]
    return out + [home]


for move, template in (('basic', 'jotaro_heavy'), ('light', 'jotaro_light'), ('heavy', 'jotaro_heavy')):
    text = open(os.path.join(FOLDER, template + '.tres'), encoding='utf-8').read()
    head, resource = text.split('[resource]')
    blocks = re.split(r'(?=\[sub_resource )', head)
    kept = [blocks[0]]
    for block in blocks[1:]:
        if any(word in block for word in DROP):
            name = re.search(r'id="(\w+)"', block).group(1)
            resource = re.sub(r'SubResource\("%s"\)(, )?' % name, '', resource)
            continue
        if 'kind = &"companion"' in block:
            path = ', '.join('"%s"' % line for line in lines(move))
            block = re.sub(r'^path = .*$', 'path = PackedStringArray(%s)' % path, block, flags=re.M)
            block = re.sub(r'^frame = .*$', 'frame = -30', block, flags=re.M)
        if move == 'basic':
            block = block.replace('tier = &"ultimate"', 'tier = &"light"').replace('&"launch"', '&"light"')
            if '&"get_up"' in block:
                name = re.search(r'id="(\w+)"', block).group(1)
                resource = re.sub(r'SubResource\("%s"\)(, )?' % name, '', resource)
                continue
        kept.append(block)
    resource = resource.replace(', ])', '])').replace('id = &"%s"' % template, 'id = &"jolyne_%s"' % move)
    open(os.path.join(FOLDER, 'jolyne_%s.tres' % move), 'w', encoding='utf-8').write(''.join(kept) + '[resource]' + resource)
