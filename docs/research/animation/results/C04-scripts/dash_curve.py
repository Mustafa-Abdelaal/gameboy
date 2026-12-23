"""C04 M5: the game's dash and return, frame by frame at 60 a second, as CombatantView.move_to() builds them:
pull-back 12% of the dash over 0.08 s (sine out), then the dash with Godot's back ease-out (overshoot), home with quad in-out."""
import math
def back_out(t, s=1.70158):  # Godot Tween TRANS_BACK + EASE_OUT (Robert Penner's curve)
    t -= 1; return t*t*((s+1)*t + s) + 1
def sine_out(t): return math.sin(t*math.pi/2)
def quad_inout(t): return 2*t*t if t < .5 else 1-(-2*t+2)**2/2
for D in (5.67, 9.43):
    pull, pt, dt = 0.12*D, 5, 12   # 0.08 s = 4.8 frames
    xs = [-pull*sine_out(min(1, i/4.8)) for i in range(pt+1)]
    start = xs[-1]
    xs += [start + (D-start)*back_out(i/dt) for i in range(1, dt+1)]
    steps = [xs[i]-xs[i-1] for i in range(1, len(xs))]
    peak = max(xs)
    print(f'dash {D:.2f} m: pull-back {pull:.2f} m over 5 frames, then per-frame moves (m): ' + ', '.join(f'{s:.2f}' for s in steps[pt:]))
    print(f'   first dash frame covers {steps[pt]:.2f} m ({steps[pt]/(D-start)*100:.0f}% of the dash); overshoot {peak-D:.2f} m past the stop; frames over 0.30 m: {sum(abs(s)>0.3 for s in steps)}')
    for R, name in ((42, 'hero return 42 frames'), (12, 'enemy return 12 frames')):
        r = [D*(1-quad_inout(i/R)) for i in range(R+1)]
        rs = [abs(r[i]-r[i-1])*60 for i in range(1, R+1)]
        print(f'   {name}: mean {D/R*60:.1f} m/s, peak {max(rs):.1f} m/s')
