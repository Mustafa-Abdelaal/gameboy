"""Counts the track kinds inside Star Rail's decoded ultimate timelines (docs/research/results/hsr-ult-timing/,
decoded by the B01 research from the game's own Unity Timeline assets) and how many clips start on the same
instant as another track's clip. Run from the repo root: python3 -I hsr_tracks.py"""
import json, glob, collections
for f in sorted(glob.glob("docs/research/results/hsr-ult-timing/*_timeline_decoded.json")):
    d = json.load(open(f))
    for name, clips in d.items():
        kinds = collections.Counter(c["track_class"] for c in clips)
        starts = collections.defaultdict(set)
        for c in clips:
            starts[round(c["start_s"] * 60)].add(c["track_class"])
        shared = sum(1 for s, k in starts.items() if len(k) > 1)
        scales = sorted({c["time_scale"] for c in clips})
        end = max(c["end_s"] for c in clips)
        audio = [k for k in kinds if "Audio" in k or "Sound" in k or "Wwise" in k or "Voice" in k]
        print("%s: %d clips, %.2f s, time scales %s, audio tracks %s" % (name, len(clips), end, scales, audio or "none"))
        print("   tracks:", ", ".join("%s x%d" % kv for kv in kinds.most_common()))
        print("   instants (at 60 fps) where clips of 2+ track kinds start together: %d of %d" % (shared, len(starts)))
