"""F04: the screen-effect clips (post effects, blur, speed lines, colour split, grading, vignette, shakes,
scene changes) of Star Rail's four decoded ultimate timelines in the repo, in frames at 60.
Run from the repo root: python3 -I f04_ult_post.py"""
import json, glob, collections
SKIP = ('ControlTrack', 'AnimationTrack', 'CinemachineTrack', 'ActivationTrack')
for f in sorted(glob.glob('docs/research/results/hsr-ult-timing/*_timeline_decoded.json')):
    for name, clips in json.load(open(f)).items():
        print('==', name)
        rows = [c for c in clips if c['track_class'] not in SKIP]
        kinds = collections.defaultdict(list)
        for c in sorted(rows, key=lambda c: c['start_s']):
            k = c['track_class'].replace('TimelineTrack', '').replace('Track', '')
            kinds[k].append((round(c['start_s'] * 60), round(c['end_s'] * 60), round(c['ease_in_s'] * 60), round(c['ease_out_s'] * 60)))
        for k, v in kinds.items():
            print('  %-28s %s' % (k, ' '.join('%d-%d%s' % (a, b, ('(in%d,out%d)' % (i, o)) if i or o else '') for a, b, i, o in v)))
