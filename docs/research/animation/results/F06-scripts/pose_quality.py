"""Pose-track health per clip: share of frames found, frames where the torso is upside down (lean beyond 90 deg),
left/right swaps (shoulder line jumps > 120 deg between frames), and median wrist visibility."""
import sys, csv, math, statistics as st
for p in sys.argv[1:]:
    R = list(csv.DictReader(open(p), delimiter="\t")); n = len(R)
    found = flips = swaps = 0; prev = None; wv = []
    for r in R:
        try:
            f = lambda k: float(r[k])
            sx, sy = (f("l_sh_x")+f("r_sh_x"))/2, (f("l_sh_y")+f("r_sh_y"))/2
            hx, hy = (f("l_hip_x")+f("r_hip_x"))/2, (f("l_hip_y")+f("r_hip_y"))/2
            if math.isnan(sx): raise ValueError
        except ValueError:
            prev = None; continue
        found += 1
        if abs(math.degrees(math.atan2(sx-hx, hy-sy))) > 90: flips += 1
        sh = math.degrees(math.atan2(f("l_sh_y")-f("r_sh_y"), f("l_sh_x")-f("r_sh_x")))
        if prev is not None and abs((sh-prev+180) % 360 - 180) > 120: swaps += 1
        prev = sh; wv += [f("l_wr_v"), f("r_wr_v")]
    print("%s frames %d found %d upside_down %d lr_swaps %d wrist_vis_median %.2f" % (p.split("/")[-1], n, found, flips, swaps, st.median(wv)))
