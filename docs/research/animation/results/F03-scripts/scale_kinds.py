"""F03 M1b: what Star Rail's ScaleCharacterModel steps do, per hero. Usage: python3 -I scale_kinds.py cheats.json"""
import json, sys, collections
d = json.load(open(sys.argv[1]))
def v(x): return x.get("FixedValue", {}).get("Value") if isinstance(x, dict) else x
kinds = collections.defaultdict(set); mults = []
ENEMY = ("Enemy", "Dark", "AbilityTarget", "Target")
for r in d:
    if r["type"] != "ScaleCharacterModel": continue
    p = r["params"]; s = v(p.get("ModelScaleBase")); who = (p.get("TargetType") or {}).get("Alias") or "?"
    h = r["hero"].replace("Advanced_", "")
    if s is None or s == 1: kinds["reset to 1"].add(h); continue
    side = "caster" if who == "Caster" else "teammates" if "Teammate" in who or "Partner" in who else "enemies/targets"
    if s < 0.05: k = f"{side}: shrink to nearly 0 (hide)"
    elif s < 1: k = f"{side}: shrink 0.05-0.99"
    else: k = f"{side}: enlarge >1"
    kinds[k].add(h)
    if p.get("Multiplier"): mults.append(p["Multiplier"])
for k in sorted(kinds): print(f"{len(kinds[k]):3d} heroes  {k}: {', '.join(sorted(kinds[k]))}")
print("steps with a size table (Multiplier):", len(mults))
vals = collections.defaultdict(list)
for m in mults:
    for key, x in m.items(): vals[float(key)].append(x)
for key in sorted(vals): 
    xs = sorted(vals[key]); print(f"  key {key:6g}: n={len(xs)} min {xs[0]} median {xs[len(xs)//2]} max {xs[-1]}")
