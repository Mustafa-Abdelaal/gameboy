"""Brief 20 lab: damage-formula tables from the current numbers (no Godot needed).
Reads nothing from the repo; the numbers are copied from content/ on 2026-12-14 (b20_dump.gd output)."""
K = 200.0  # balance.tres defense_constant

def mult(d, k=K):
    return 1 - d / (d + k)  # = k / (d + k)

print("1) Damage taken after defense (ratio formula, K=200) and effective HP")
for name, hp, d in [("zephyra", 620, 30), ("tamsin", 800, 45), ("ashbrand", 950, 60), ("liora", 1050, 70), ("garrow", 1400, 110), ("brann", 1500, 120),
                    ("bog_spitter", 350, 20), ("mire_gnawer", 500, 30), ("marsh_brute", 1400, 60), ("hollow_sentinel", 900, 80), ("hollow_tyrant", 4000, 40)]:
    print(f"  {name:16s} def {d:3d}: takes {100*mult(d):5.1f}%  EHP {hp/mult(d):7.0f} (HP {hp})")

print("\n2) Each defense point adds the same EHP: EHP = HP * (1 + def/K)")
for d in (0, 50, 100, 200, 400):
    print(f"  def {d:3d}: x{1+d/K:.2f} EHP, takes {100*mult(d):.0f}%")

print("\n3) Subtraction formula (damage = atk*mult - def) for comparison, Gnawer gnaw 1.0 x atk vs Brann def 120")
for atk_growth in (1.0, 1.5, 2.6, 4.0):
    atk = 90 * atk_growth
    print(f"  enemy atk {atk:5.0f}: ratio {atk*mult(120):5.0f}   subtraction {max(atk-120,0):5.0f}")

print("\n4) Per-hit flat cut (Sentinel: def 80, cut 25; the x0.7 while layers last is left out). Raw per hit = atk * mult / hits (average hit)")
moves = [("tamsin light", 110, 1.40, 7), ("zephyra light", 175, 1.31, 8), ("dax light", 160, 1.50, 5), ("ashbrand light", 150, 1.60, 4),
         ("brann heavy (1:3 weights)", 120, 2.40, 2), ("ashbrand heavy", 150, 1.60, 2), ("dax heavy", 160, 1.80, 1)]
for name, atk, m, hits in moves:
    raw = atk * m / hits
    after = max(raw * mult(80) - 25, 0)
    print(f"  {name:26s} {hits} hits of {raw:5.1f} -> {after:5.1f} each, total {after*hits:6.1f} of {atk*m*mult(80):6.1f} without the cut ({100*after*hits/(atk*m*mult(80)):3.0f}%)")

print("\n5) Crit: expected multiplier = 1 + chance * (crit_mult - 1)")
for name, c, cm in [("base (balance.tres)", 0.10, 1.5), ("dax", 0.35, 2.2), ("HSR-like 50%/100%", 0.5, 2.0)]:
    print(f"  {name:22s} x{1 + c*(cm-1):.3f}")
