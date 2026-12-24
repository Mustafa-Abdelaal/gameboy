#!/usr/bin/env python3
"""Count Wuthering Waves face entries in Arikatsu/WutheringWaves_Data.
Usage: python3 -I wuwa_face_names.py <path to faceexpressiondata.json>
A name is counted once per entry."""
import collections, json, re, sys
d = json.load(open(sys.argv[1], encoding="utf-8"))
names, kinds, index = collections.Counter(), collections.Counter(), collections.Counter()
for x in d:
    e = x.get("FaceExpression") or {}
    kinds[e.get("Type")] += 1
    if "FaceIndex" in e: index[e["FaceIndex"]] += 1
    for n in set(re.findall(r"/([A-Za-z0-9_]+)\.", json.dumps(x))):
        names[re.sub(r"^(AM_|A_|Face_|FE_)", "", n)] += 1
print("entries", len(d)); print("types", dict(kinds)); print("FaceIndex", sorted(index.items()))
print("entries that switch auto blink off", sum(bool(x.get("CloseAutoBlink")) for x in d))
print("names used 100+ times", [(n, c) for n, c in names.most_common() if c >= 100])
