import json
D = '/mnt/f/Projects/gameboy/inbox/storm_naruto_last'
base = dict(dir=D + '/files', model='6kcmbod1.xfbin',
    anims=['6kcm%s.xfbin' % p for p in ('bod1l', 'bod1c', 'bod1s', 'skl1', 'skl2', 'spl1')],
    list=D + '/clips.tsv', stills=D + '/look/stills', out='', clips={})
json.dump(dict(base, out=D + '/proof.glb', clips={'proof': ['6kcmcmb00']}), open(D + '/proof.json', 'w'), indent=1)
# the clips the game uses now; to choose others, pick names from docs/pipeline/storm-clips-naruto_last.tsv
CLIPS = {'idle': ['6kcmnut0'], 'basic': ['6kcmcmb00'], 'light': ['6kcmcmb01'], 'heavy': ['6kcmcmb06_n'],
         'ultimate': ['6kcmskl2_atk2'], 'hit': ['6kcmght1'], 'stagger': ['6kcmghf0'], 'defeat': ['6kcmdow0'],
         'victory': ['9nrtwin10']}
json.dump(dict(base, out=D + '/naruto_last.glb', clips=CLIPS), open(D + '/full.json', 'w'), indent=1)
