"""Share of frames per window where the pose is missing or upside down. Usage: pose_windows.py tsv a-b c-d ..."""
import sys, csv, math
R = {int(r["frame"]): r for r in csv.DictReader(open(sys.argv[1]), delimiter="\t")}
for w in sys.argv[2:]:
    a, b = map(int, w.split("-")); bad = 0
    for i in range(a, b + 1):
        r = R[i]
        try:
            f = lambda k: float(r[k])
            sx, sy = (f("l_sh_x")+f("r_sh_x"))/2, (f("l_sh_y")+f("r_sh_y"))/2
            hx, hy = (f("l_hip_x")+f("r_hip_x"))/2, (f("l_hip_y")+f("r_hip_y"))/2
            if math.isnan(sx) or abs(math.degrees(math.atan2(sx-hx, hy-sy))) > 90: bad += 1
        except ValueError: bad += 1
    print("%s %s bad %d of %d (%.0f%%)" % (sys.argv[1].split("/")[-1], w, bad, b-a+1, 100*bad/(b-a+1)))
