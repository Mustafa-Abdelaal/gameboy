"""1) Godot 4.8 far/near blur on a face  2) face height of every camera move key that is close to the head"""
import sys, glob, re, os, math
repo = sys.argv[1]
ss = lambda a, b, x: (lambda t: t*t*(3-2*t))(min(max((x-a)/(b-a), 0), 1))
def blur(depth, begin, trans, amount): return ss(begin, begin+trans, depth)*amount*64
print("blur radius in px at 1080p lines; face at D, near eye at D, far ear D+0.09 m")
for D in (.7, 1.0, 1.6):
    for begin_off, trans, amount in ((.0, .5, .1), (.10, .5, .1), (.10, 2, .1), (.25, 2, .1), (.10, 2, .05), (.25, 1, .15)):
        print("  D %.1f begin D+%.2f transition %.1f amount %.2f: eyes %.2f px, far ear %.2f px, wall 3 m behind %.1f px" % (D, begin_off, trans, amount, blur(D, D+begin_off, trans, amount), blur(D+.09, D+begin_off, trans, amount), blur(D+3, D+begin_off, trans, amount)))
print("\nmove  frame  dist_to_head  yaw  pitch  fov  roll  face_px(0.165 m)  % of frame height")
for f in sorted(glob.glob(repo + "/content/presentation/camera/moves/*.tres")):
    t = open(f).read()
    for k in re.split(r"\[sub_resource", t)[1:]:
        g = lambda n, d=0.: float(m.group(1)) if (m := re.search(r"^%s = ([-\d.]+)" % n, k, re.M)) else d
        if "from_head = true" not in k: continue
        b, s, h, fov = g("back"), g("side"), g("height"), g("fov", 50)
        d = math.sqrt(b*b + s*s + h*h); px = .165*1080/(2*d*math.tan(math.radians(fov/2))) if d else 0
        if px > 150: print("%-24s f%-4d %.2f m  yaw %4.0f  pitch %4.0f  fov %4.1f roll %4.1f  %4.0f px  %3.0f%%" % (os.path.basename(f)[:-5], g("frame"), d, math.degrees(math.atan2(s, -b)), math.degrees(math.atan2(h, math.hypot(b, s))), fov, g("roll_degrees"), px, px/10.8))
