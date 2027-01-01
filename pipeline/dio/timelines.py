#!/usr/bin/env python3
"""Writes content/presentation/timelines/dio_{basic,light,heavy,ultimate}.tres.

    python3 pipeline/dio/timelines.py

They are Jotaro's Stand timings (same kind of fighter) with his own face and effect cues taken out and The World's
clips put in. HITS says at which frame of each of The World's clips the first punch lands (the REACH lines that
restand.py prints; the heavy kick is set from its
still pictures, and the ultimate's from a battle strip: its lunge reaches the enemy at clip frame 33); the
numbers in the lines below are frames at 30 a second, 0 = the hit.
"""
import os
import re

ROOT = os.path.dirname(os.path.dirname(os.path.dirname(os.path.abspath(__file__))))
FOLDER = os.path.join(ROOT, 'content', 'presentation', 'timelines')
HITS = {'basic': 5, 'light': 20, 'heavy': 12, 'ultimate': 34}
DROP = ('&"fx_schedule"', '&"face"', '&"jotaro_arm_move"')


def lines(move):
    hit = HITS[move]
    out = ['-30 rush front_of_target 1.0', '-%d stay front_of_target 1.0 clip %s hit %d on 0' % (min(hit, 20), move, hit)]
    home = {'basic': '12>26 go home', 'light': '30>44 go home', 'heavy': '18>36 go home', 'ultimate': '24>40 go home'}[move]
    return out + [home]


for move, template in (('basic', 'jotaro_heavy'), ('light', 'jotaro_light'), ('heavy', 'jotaro_heavy'),
                       ('ultimate', 'jotaro_heavy')):
    text = open(os.path.join(FOLDER, template + '.tres'), encoding='utf-8').read()
    head, resource = text.split('[resource]')
    blocks = re.split(r'(?=\[sub_resource )', head)
    kept = [blocks[0]]
    for block in blocks[1:]:
        early = move == 'ultimate' and 'frame = -' in block and ('&"gust"' in block or '&"react"' in block)
        if early or any(word in block for word in DROP):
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
    resource = resource.replace(', ])', '])').replace('id = &"%s"' % template, 'id = &"dio_%s"' % move)
    if move == 'ultimate':   # time stops around the blow, like Jotaro's ultimate; The World's own stop
        stop = ''.join('[sub_resource type="Resource" id="%s"]\nscript = ExtResource("3")\nframe = %d\nkind = &"world_stop"\n'
                       'scope = %d\nname = &"%s"\n%s\n' % (i, frame, scope, name, extra)
                       for i, frame, scope, name, extra in (('stop', -36, 0, 'start', 'holds_hits = true\n'), ('runs', 18, 2, 'end', '')))
        kept.append(stop)
        resource = resource.replace('fps = 30\n', 'fps = 30\nhits_in_turn = true\n')   # world_stop needs it
        resource = re.sub(r'(cues = .*)\]\)', r'\1, SubResource("stop"), SubResource("runs")])', resource)
    open(os.path.join(FOLDER, 'dio_%s.tres' % move), 'w', encoding='utf-8').write(''.join(kept) + '[resource]' + resource)
