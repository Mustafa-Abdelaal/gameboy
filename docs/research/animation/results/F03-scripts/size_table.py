"""F03 M1c: if Star Rail's size-table keys are enemy heights in metres (a guess), what height does each shrunk enemy end up at?
Usage: python3 -I size_table.py cheats.json"""
import json, sys, statistics as st
d = json.load(open(sys.argv[1])); res = {}
for r in d:
    m = r["type"] == "ScaleCharacterModel" and r["params"].get("Multiplier")
    if not m: continue
    for k, x in m.items():
        k = float(k)
        if k >= 2: res.setdefault(k, []).append(round(k * x, 2))
for k in sorted(res):
    xs = sorted(res[k]); print(f"key {k:4g} m -> shown height: n={len(xs)} min {xs[0]} median {st.median(xs)} max {xs[-1]}")
