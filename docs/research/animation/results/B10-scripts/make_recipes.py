#!/usr/bin/env python3
"""B10 test: build two basic-attack recipes from A03's slash poses.

  control  = A03's light timing (follow-through then a soft hold, all 'out')
  kime     = Persona-style: the same strike, a short follow-through, then a fast
             'snap' into a new display pose (chest and head turned to the camera
             side, free hand up), held almost still, then home.

Usage: python3 make_recipes.py <out_dir>
Writes B10Control.json and B10KimeBasic.json. Poses are A03's heavy slash poses
(docs/research/animation/results/A03-timing-and-spacing.md section 5); the
kime pose and all timings are this test's own choices (guess).
"""
import json, os, sys

# A03 poses per channel: wind-up, wait, contact, follow-through (hold = follow), home.
P = {
 "Hips_pos":  [(-0.02,-0.06,-0.08),(-0.02,-0.07,-0.09),(0,-0.11,0.12),(0.02,-0.14,0.15),(0,-0.012,0)],
 "Hips":      [(0,-22,0),(0,-22,0),(4,6,0),(5,20,0),(0,0,0)],
 "Spine":     [(-2.1,-9.1,0),(-2.4,-10.5,0),(3.5,4.2,0),(4.9,10.5,0),(2,0,0)],
 "Chest":     [(-2.1,-9.1,0),(-2.4,-10.5,0),(3.5,4.2,0),(4.9,10.5,0),(1,0,0)],
 "UpperChest":[(-1.8,-7.8,0),(-2.1,-9.0,0),(3.0,3.6,0),(4.2,9.0,0),(0,0,0)],
 "Neck":      [(0,22,0),(0,25,0),(-2,-8,0),(0,-22,0),(-2,0,0)],
 "Head":      [(0,22,0),(0,25,0),(-2,-8,0),(0,-22,0),(-1,0,0)],
 "L_UpperArm":[(-42,0,-48),(-42,0,-48),(5,0,-44),(18,0,-40),(-4,0,-54)],
 "L_LowerArm":[(-38,0,0),(-38,0,0),(-32,0,0),(-32,0,0),(-16,0,0)],
 "L_FootPos": [(0.06,0,0.08),(0.06,0,0.08),(0.1,0,0.2),(0.1,0,0.2),(0,0,0)],
 "L_Foot":    [(0,-5,0),(0,-5,0),(0,0,0),(0,0,0),(0,0,0)],
 "R_Shoulder":[(0,0,-10),(0,0,-10),(0,14,0),(0,14,0),(0,0,5)],
 "R_UpperArm":[(-22,0,-70),(-25,0,-74),(-22,74,0),(34,108,0),(-4,0,54)],
 "R_LowerArm":[(-65,0,0),(-65,0,0),(-6,0,0),(-14,0,0),(-16,0,0)],
 "R_Hand":    [(-20,0,0),(-20,0,0),(0,0,45),(0,0,60),(0,0,0)],
 "R_FootPos": [(-0.04,0,-0.16),(-0.04,0,-0.16),(-0.04,0,-0.14),(-0.04,0,-0.14),(0,0,0)],
 "R_Foot":    [(0,-30,0),(0,-30,0),(0,-25,0),(0,-25,0),(0,0,0)],
}
CURL = {"L_curl":[0.3,0.3,0.3,0.3,0.25], "R_curl":[1.0,1.0,1.0,1.0,0.25]}

# Kime ("finishing") pose: changes on top of the follow-through pose (guess).
# Negative y on the back and head turns them to the hero's own right, where our
# strike camera stands (A05 2.5: 2.1 m to the hero's right, behind).
KIME = {
 "Hips":      (3,12,0),          # hips turn back a little: a settled base
 "Hips_pos":  (0.02,-0.12,0.13),  # rise 2 cm and draw back 2 cm: a settled stance
 "Spine":     (2,-4,0),          # chest opens toward the camera side
 "Chest":     (2,-4,0),
 "UpperChest":(1,-3,0),
 "Neck":      (-3,-14,0),        # head turns to the camera side (back + neck = -35)
 "Head":      (-3,-14,0),
 "L_UpperArm":(-30,0,-22),       # free hand comes up in front of the chest
 "L_LowerArm":(-95,0,0),
 "R_UpperArm":(20,95,8),         # blade arm drops a little and stops
 "R_LowerArm":(-10,0,0),
 "R_Hand":    (0,0,50),
}

LEAD = {"Hips":-2,"Hips_pos":-2,"L_FootPos":-2,"R_FootPos":-2,"L_Foot":-2,"R_Foot":-2,
        "Spine":-1,"Chest":-1,"UpperChest":-1}
LATE_HOME = {"R_UpperArm":2,"L_UpperArm":2,"R_LowerArm":3,"L_LowerArm":3,"R_Hand":4,"Neck":4,"Head":4}

def key(t, v, ease):
    return [round(t/60.0,4)] + [round(x,4) for x in (v if isinstance(v,(list,tuple)) else [v])] + [ease]

def build(name, frames, kime, kime_ease="inout"):
    """frames: windup, wait, contact, follow, [kime], hold_end, home, end."""
    out = {}
    for ch, poses in list(P.items()) + list(CURL.items()):
        lead = LEAD.get(ch, 0)
        wu, wa, co, fo = poses[0], poses[1], poses[2], poses[3]
        home = poses[4]
        ks = [key(frames["windup"]+lead, wu, "out"), key(frames["wait"]+lead, wa, "inout"),
              key(frames["contact"]+lead, co, "in"), key(frames["follow"], fo, "out")]
        held = fo
        if kime:
            held = KIME.get(ch, fo)
            if ch in KIME or not ch.endswith("curl"):
                ks.append(key(frames["kime"], held, kime_ease))
        # hold with a tiny drift on the back and head (A03 3b)
        drift = held
        if ch in ("Spine","Head") and not ch.endswith("curl"):
            drift = (held[0]+0.6, held[1], held[2])
        ks.append(key(frames["hold_end"], drift, "inout"))
        ks.append(key(frames["home"]+LATE_HOME.get(ch,0), home, "inout"))
        out[ch] = ks
    return {"name":name,"length":round(frames["end"]/60.0,4),"loop":False,"hold_end":False,
            "interp":"eased","side":"right","base":"stance_relaxed","keys":out}

if __name__ == "__main__":
    d = sys.argv[1]
    ctrl = build("B10Control", dict(windup=16,wait=22,contact=26,follow=33,hold_end=48,home=74,end=80), False)
    kime = build("B10KimeBasic", dict(windup=16,wait=22,contact=26,follow=31,kime=39,hold_end=60,home=84,end=90), True)
    for r in (ctrl, kime):
        with open(os.path.join(d, r["name"]+".json"),"w") as f:
            json.dump(r, f, indent=1)
        print("wrote", r["name"], r["length"], "s")
