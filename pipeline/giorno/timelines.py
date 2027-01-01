#!/usr/bin/env python3
"""Writes content/presentation/timelines/giorno_{basic,light,heavy,ultimate}.tres.

    python3 pipeline/giorno/timelines.py

Jotaro's Stand timings with his own face and effect cues taken out and Gold Experience's clips put in, as for Jolyne.
HITS says at which frame of each of the Stand's clips the first punch lands. The heavy heals an ally, so it also loses
everything that happens to an enemy (gust, flinch, shake, the dash): the Stand goes to the friend being healed and kneels there.
When Giorno heals himself the game skips the Stand (cue_player._aimed_at gives no target for a move on its caster).
"""
import os
import re

ROOT = os.path.dirname(os.path.dirname(os.path.dirname(os.path.abspath(__file__))))
FOLDER = os.path.join(ROOT, 'content', 'presentation', 'timelines')
HITS = {'basic': 6, 'light': 20, 'heavy': 20, 'ultimate': 30}
ALLY_DROP = ('&"gust"', '&"react"', '&"path"', '&"hitstop"', '&"shake"', '&"get_up"', '&"camera_move"')
DROP = ('&"fx_schedule"', '&"face"', '&"jotaro_arm_move"')


def lines(move):
    hit = HITS[move]
    home = {'basic': '12>26 go home', 'light': '30>44 go home', 'heavy': '18>36 go home',
            'ultimate': '52>68 go home'}[move]
    if move == 'heavy':
        return ['-30 blink front_of_target 0.8', '-20 stay front_of_target 0.8 clip heavy hit %d on 0' % hit, home]
    out = ['-30 rush front_of_target 1.0', '-%d stay front_of_target 1.0 clip %s hit %d on 0' % (min(hit, 20), move, hit)]
    return out + [home]


for move, template in (('basic', 'jotaro_heavy'), ('light', 'jotaro_light'), ('heavy', 'jotaro_heavy'),
                       ('ultimate', 'jotaro_light')):
    text = open(os.path.join(FOLDER, template + '.tres'), encoding='utf-8').read()
    head, resource = text.split('[resource]')
    blocks = re.split(r'(?=\[sub_resource )', head)
    kept = [blocks[0]]
    for block in blocks[1:]:
        if any(word in block for word in DROP + (ALLY_DROP if move == 'heavy' else ())):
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
    if move == 'heavy' and 'hits_in_turn' not in resource:
        # Only a move that hits plays its opening cues by itself: this one heals, so it must ask for the opening.
        resource = re.sub(r'^(contact_frame = .*)$', r'\1\nhits_in_turn = true', resource, flags=re.M)
    resource = resource.replace(', ])', '])').replace('id = &"%s"' % template, 'id = &"giorno_%s"' % move)
    open(os.path.join(FOLDER, 'giorno_%s.tres' % move), 'w', encoding='utf-8').write(''.join(kept) + '[resource]' + resource)
