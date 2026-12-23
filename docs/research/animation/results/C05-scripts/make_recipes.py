#!/usr/bin/env python3
"""C05: write the worked-example recipes for entrance and victory.
Usage: python3 -I make_recipes.py <out_dir>
Times are seconds; the comments give frames at 60 per second."""
import json, os, sys
F = lambda f: round(f / 60.0, 4)          # frames -> seconds

def entrance_bold():
    # 0 land (already crouched) -> 10 absorb -> 28 rise into the showcase beat -> 34 overshoot settles
    # -> 50 end of the held beat -> 75 back on the idle stance (the builder adds the return key)
    k = {
        "Hips_pos":  [[0, 0, -0.14, 0.02], [F(10), 0, -0.16, 0.03, "snap"], [F(28), 0, -0.01, 0, "out"], [F(50), 0, -0.012, 0]],
        "Hips":      [[0, 8, -6, 0], [F(10), 10, -6, 0, "snap"], [F(28), -2, 10, 0, "out"], [F(34), -2, 10, 0, "over"], [F(50), -2, 10, 0]],
        "Spine":     [[0, 16, 0, 0], [F(10), 18, 0, 0, "snap"], [F(28), -4, 6, 0, "out"], [F(34), -4, 6, 0, "over"], [F(50), -4, 7, 0]],
        "Chest":     [[0, 8, 0, 0], [F(10), 10, 0, 0, "snap"], [F(28), -6, 4, 0, "out"], [F(34), -6, 4, 0, "over"], [F(50), -6, 5, 0]],
        "Neck":      [[0, -6, 0, 0], [F(10), -8, 0, 0], [F(28), -4, 6, 0, "out"], [F(50), -4, 6, 0]],
        "Head":      [[0, -10, 0, 0], [F(10), -12, 0, 0], [F(28), -8, 14, 4, "out"], [F(34), -8, 14, 4, "over"], [F(50), -8, 15, 4]],
        "R_UpperArm": [[0, -12, 0, 28], [F(10), -14, 0, 24, "snap"], [F(28), -24, 0, 6, "out"], [F(34), -24, 0, 6, "over"], [F(50), -24, 0, 8]],
        "R_LowerArm": [[0, -24, 0, 0], [F(10), -28, 0, 0], [F(28), -8, 0, 0, "out"], [F(50), -10, 0, 0]],
        "R_curl":    [[0, 0.6], [F(28), 0.9, "out"], [F(50), 0.9]],
        "L_UpperArm": [[0, -12, 0, -28], [F(10), -14, 0, -24, "snap"], [F(28), 4, 0, -44, "out"], [F(50), 4, 0, -44]],
        "L_LowerArm": [[0, -24, 0, 0], [F(10), -28, 0, 0], [F(28), -70, 0, 10, "out"], [F(50), -70, 0, 10]],
        "L_curl":    [[0, 0.5], [F(28), 0.7], [F(50), 0.7]],
    }
    return {"name": "C05EntranceBold", "length": F(75), "loop": False, "hold_end": False,
            "interp": "eased", "side": "right", "base": "stance_relaxed", "keys": k}

def victory(name, beats):
    return {"name": name, "length": F(120), "loop": False, "hold_end": True,
            "interp": "eased", "side": "right", "base": "stance_relaxed", "keys": beats}

def victory_calm():
    # 0 battle stance -> 14 exhale, look down -> 34 hips, 40 arms, 46 head reach the pose (the head arrives last)
    # -> 120 moving hold (drift only)
    k = {
        "Hips_pos":  [[F(14), 0, -0.03, 0, "out"], [F(40), 0, -0.015, 0, "out"], [F(120), 0, -0.018, 0, "linear"]],
        "Hips":      [[F(14), 2, 0, 0, "out"], [F(34), 0, 8, -2, "out"], [F(120), 0, 8, -2]],
        "Spine":     [[F(14), 6, 0, 0, "out"], [F(40), -2, 4, 0, "out"], [F(120), -2, 4, 0]],
        "Chest":     [[F(14), 4, 0, 0, "out"], [F(40), -3, 3, 0, "out"], [F(120), -4, 3, 0, "linear"]],
        "Neck":      [[F(16), 8, 0, 0, "out"], [F(44), 2, 6, 0, "out"], [F(120), 2, 6, 0]],
        "Head":      [[F(18), 10, 0, 0, "out"], [F(46), 4, 12, -3, "out"], [F(120), 3, 13.5, -3, "linear"]],
        "R_UpperArm": [[F(14), -4, 0, 50, "out"], [F(40), -18, 0, 40, "out"], [F(120), -18, 0, 40.5, "linear"]],
        "R_LowerArm": [[F(14), -20, 0, 0, "out"], [F(40), -62, 0, 0, "out"], [F(120), -62, 0, 0]],
        "R_curl":    [[F(40), 0.8, "out"], [F(120), 0.8]],
        "L_UpperArm": [[F(14), 4, 0, -52, "out"], [F(40), 22, 0, -50, "out"], [F(120), 22, 0, -50]],
        "L_LowerArm": [[F(14), -18, 0, 0, "out"], [F(40), -34, 0, 0, "out"], [F(120), -34, 0, 0]],
        "L_curl":    [[F(40), 0.5], [F(120), 0.5]],
    }
    return victory("C05VictoryCalm", k)

def victory_cheerful():
    # 0 stance -> 10 quick dip (anticipation) -> 24 up, arm high -> 30 overshoot -> 44 settle into pose
    # -> 120 moving hold (drift only)
    k = {
        "Hips_pos":  [[F(10), 0, -0.07, 0, "out"], [F(24), 0, 0.0, 0.01, "out"], [F(44), 0, -0.02, 0.01, "out"], [F(120), 0, -0.022, 0.01, "linear"]],
        "Hips":      [[F(10), 6, 0, 0, "out"], [F(22), -4, -8, 4, "out"], [F(40), -2, -8, 5, "out"], [F(120), -2, -8, 5]],
        "Spine":     [[F(10), 10, 0, 0, "out"], [F(22), -8, -4, 4, "out"], [F(28), -10, -4, 5, "over"], [F(42), -6, -4, 4, "out"], [F(120), -6, -4, 4]],
        "Chest":     [[F(10), 6, 0, 0, "out"], [F(24), -8, 0, 0, "out"], [F(44), -6, 0, 2, "out"], [F(120), -7, 0, 2, "linear"]],
        "Neck":      [[F(12), 8, 0, 0, "out"], [F(26), -6, 6, 0, "out"], [F(46), -4, 8, 4, "out"], [F(120), -4, 8, 4]],
        "Head":      [[F(12), 10, 0, 0, "out"], [F(26), -8, 10, 6, "out"], [F(48), -6, 12, 10, "out"], [F(120), -6, 13, 11, "linear"]],
        "R_UpperArm": [[F(10), 10, 0, 40, "out"], [F(24), -14, 0, -100, "out"], [F(30), -16, 0, -112, "over"], [F(44), -14, 0, -104, "out"], [F(120), -14, 0, -105, "linear"]],
        "R_LowerArm": [[F(10), -40, 0, 0, "out"], [F(24), -14, 0, 0, "out"], [F(44), -22, 0, 0, "out"], [F(120), -22, 0, 0]],
        "R_curl":    [[F(10), 0.9], [F(24), 0.4], [F(44), 0.5], [F(120), 0.5]],
        "L_UpperArm": [[F(10), 8, 0, -44, "out"], [F(24), 6, 0, -44, "out"], [F(44), 6, 0, -42, "out"], [F(120), 6, 0, -42]],
        "L_LowerArm": [[F(10), -30, 0, 0, "out"], [F(24), -72, 0, 12, "out"], [F(44), -72, 0, 12, "out"], [F(120), -72, 0, 12]],
        "L_curl":    [[F(24), 0.7], [F(120), 0.7]],
    }
    return victory("C05VictoryCheerful", k)

if __name__ == "__main__":
    out = sys.argv[1]
    for r in (entrance_bold(), victory_calm(), victory_cheerful()):
        with open(os.path.join(out, r["name"] + ".json"), "w") as f:
            json.dump(r, f, indent=1)
            f.write("\n")
        print("wrote", r["name"])
