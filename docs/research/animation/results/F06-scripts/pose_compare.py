"""Compares body angles from two pose TSVs frame by frame (spine lean = hip-mid to shoulder-mid angle,
shoulder line angle, head offset). Usage: pose_compare.py a.tsv b.tsv first last"""
import sys, csv, math
def load(p):
    return {int(r["frame"]): r for r in csv.DictReader(open(p), delimiter="\t")}
def ang(r):
    try:
        f = lambda k: float(r[k])
        sx, sy = (f("l_sh_x")+f("r_sh_x"))/2, (f("l_sh_y")+f("r_sh_y"))/2
        hx, hy = (f("l_hip_x")+f("r_hip_x"))/2, (f("l_hip_y")+f("r_hip_y"))/2
        lean = math.degrees(math.atan2(sx-hx, hy-sy))
        sh = math.degrees(math.atan2(f("l_sh_y")-f("r_sh_y"), f("l_sh_x")-f("r_sh_x")))
        tor = math.hypot(sx-hx, sy-hy)
        head = (f("nose_x")-sx)/tor
        return lean, sh, head, tor
    except (ValueError, ZeroDivisionError):
        return None
a, b = load(sys.argv[1]), load(sys.argv[2])
for i in range(int(sys.argv[3]), int(sys.argv[4])+1):
    x, y = ang(a.get(i, {})), ang(b.get(i, {}))
    if x and y:
        print("%3d lean %6.1f %6.1f d%6.1f | shoulders %6.1f %6.1f | head %5.2f %5.2f" % (i, x[0], y[0], x[0]-y[0], x[1], y[1], x[2], y[2]))
    else:
        print(i, "missing")
