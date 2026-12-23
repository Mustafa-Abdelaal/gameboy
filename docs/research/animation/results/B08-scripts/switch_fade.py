"""Our clip-switch fade (content/animation_map/motion_smoothing.tres) vs Strive's 1-frame snap into a hurt pose.
Formulas copied from game/content_types/motion_smoothing.gd (inertia_fade_time, inertia_weight)."""
mn,mx,per,powr=0.1,0.5,0.35,2.0
for gap in (0.05,0.1,0.2,0.3,0.5,0.8):
    T=min(max(mn+per*gap,mn),mx)
    shown=[1-(max(0,1-(f/60)/T))**powr for f in (1,2,3,4,6)]
    f80=next(f for f in range(1,200) if 1-(max(0,1-(f/60)/T))**powr>=0.8)
    print(f"gap {gap:.2f} m: fade {T*60:.0f} frames; share of the new pose shown on frames 1,2,3,4,6: "+", ".join(f"{100*s:.0f}%" for s in shown)+f"; 80% reached on frame {f80}")
