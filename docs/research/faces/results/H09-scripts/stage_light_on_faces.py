"""H09 test: where each stage's key light really falls on a hero who faces the enemies.
   Reads content/lighting/*.tres and content/presentation/battle_presentation.tres. Then draws Alice and Welt under some of them.
   stage_light_on_faces.py REPO [SHEET.jpg]"""
import sys, re, glob, math, os
import numpy as np
repo = sys.argv[1]
s = open(repo + "/content/presentation/battle_presentation.tres").read()
vec = lambda k: np.array([float(x) for x in re.search(k + r" = Vector3\(([^)]*)\)", s).group(1).split(",")])
f = vec("enemy_center") - vec("party_center"); f[1] = 0; f /= np.linalg.norm(f)
left = np.cross([0, 1, 0], f)
print("hero faces", np.round(f, 2))
L = {}
for p in sorted(glob.glob(repo + "/content/lighting/*.tres")):
    t = open(p).read(); m = re.search(r"key_angle_degrees = Vector2\(([-\d.]+), ([-\d.]+)\)", t)
    pitch, y = float(m.group(1)), math.radians(float(m.group(2)))
    src = np.array([math.sin(y), 0, math.cos(y)])          # Godot: a light shines along its -Z, so it comes from +Z
    yaw = math.degrees(math.atan2(src @ left, src @ f)); L[os.path.basename(p)[:-5]] = (yaw, -pitch)
import face_render as fr
heroes = {n: fr.Hero(repo, n) for n in ("welt", "saber")}
view = {n: fr.View(h, None, 0, 0, 1.2, 10.5, size=(300, 300), only=("Face",)) for n, h in heroes.items()}
al = fr.Hero(repo, "alice"); E = fr.expressions(repo)
print("%-16s %18s %8s  lit share of the face: %6s %6s   Alice in cast shadow: face skin" % ("stage", "light from (+ left)", "height", "welt", "saber"))
for n, (yaw, h) in L.items():
    lit = []
    for k, v in view.items():
        v.shade((yaw, h)); m = v.mask("Face"); lit.append(np.nanmean(v.lit[m]))
    a = fr.View(al, E["neutral"], 0, 0, 1.2, 12, size=(300, 300), light=(yaw, h)); m = a.mask("Face")
    print("%-16s %14.0f deg %6.0f    %24.2f %6.2f   %27.0f%%" % (n, yaw, h, *lit, 100*(1-a.shadow[m]).mean()))
if len(sys.argv) > 2:
    from PIL import Image
    rows = []
    W = heroes["welt"]
    for hero, e in ((W, None), (heroes["saber"], None)):
        row = []
        for y, h in (L["plain"], L["welt_ultimate"], (60, 15), (-60, 15), (20, 10)):
            v = fr.View(hero, e, -20, 0, 1.2, 13, size=(500, 500), light=(y, h))
            c = fr.picture(v.shade((y, h), key=.8, ambient=(.05, .05, .06))); c[v.id < 0] = (.2, .21, .26); row.append(c)
        rows.append(np.concatenate(row, 1))
    im = Image.fromarray((np.concatenate(rows)*255).astype(np.uint8)); im.resize((im.width//2, im.height//2), Image.LANCZOS).save(sys.argv[2], quality=85)
