"""T9: a breathing layer that closes its loop exactly and keeps body parts out of step (A10 rules 1, 5, 6, 8, 9, 11).
breath(t): rises over 42% of the breath and falls over 58% (two half-cosines: smooth, no corner).
Each part follows the breath late by its own delay. A slow hip sway runs once per loop, a quarter loop
out of step. Checked: loop seam, peak spread, sizes. The values are degrees added on top of the idle pose."""
import numpy as np, json
FPS = 60
def breath(phase, rise=0.42):
    p = phase % 1.0
    return np.where(p < rise, 0.5 - 0.5*np.cos(np.pi*p/rise), 0.5 + 0.5*np.cos(np.pi*(p-rise)/(1-rise)))
# part: (axis index 0=x pitch, amplitude deg, delay frames). Chest chain tilts back slightly on the in-breath (x negative).
LAYER = {
  'Spine':      (0, -0.35, 0), 'Chest': (0, -0.45, 3), 'UpperChest': (0, -0.40, 5),
  'Neck':       (0, +0.35, 7), 'Head': (0, +0.30, 10),        # counter-tilt so the face stays steady; left and right differ by 3-4 frames (no twins)
  'L_Shoulder': (2, +0.6, 9),  'R_Shoulder': (2, -0.6, 12),    # shoulders lift a little (z, mirrored)
  'L_UpperArm': (2, +0.8, 15), 'R_UpperArm': (2, -0.8, 19),
  'L_LowerArm': (0, -0.6, 18), 'R_LowerArm': (0, -0.6, 22),
}
def make(loop_frames=144, breaths=1, sway_cm=0.7):
    t = np.arange(loop_frames + 1)
    ch = {}
    for name, (ax, amp, delay) in LAYER.items():
        v = np.zeros((len(t), 3)); v[:, ax] = amp * breath((t - delay) * breaths / loop_frames); ch[name] = v
    hp = np.zeros((len(t), 3)); hp[:, 0] = sway_cm / 100 * np.sin(2*np.pi*(t / loop_frames) - np.pi/2)  # x sway, quarter out of step
    ch['Hips_pos'] = hp
    return ch
if __name__ == '__main__':
    for L, nb in ((144, 1), (240, 2)):
        ch = make(L, nb)
        seam = max(np.abs(v[0] - v[-1]).max() for v in ch.values())
        # one-frame step at the seam vs the largest step inside
        seam_step = max(np.abs((v[1] - v[0]) - (v[-1] - v[-2])).max() for k, v in ch.items() if k != 'Hips_pos')
        peaks = {k: int(np.argmax(np.abs(v[:-1]).max(1))) for k, v in ch.items() if k != 'Hips_pos'}
        # A10's count (its recipe_eval.py): highest and lowest frame of every moving component, circular distance
        ex = []
        for k, v in ch.items():
            for c in range(3):
                col = v[:-1, c]
                if np.ptp(col) > (0.002 if k.endswith('_pos') else 0.2): ex += [int(np.argmax(col)), int(np.argmin(col))]
        ex = np.array(ex); best = max(int((np.minimum(np.abs(ex - f), L - np.abs(ex - f)) <= 3).sum()) for f in range(L))
        share = best / len(ex)
        chain = sum(abs(LAYER[k][1]) for k in ('Spine', 'Chest', 'UpperChest'))
        print(f"loop {L} frames, {nb} breath(s): seam gap {seam:.4f} deg, seam speed jump {seam_step:.4f} deg/frame, "
              f"A10 count: extremes within 3 frames of the busiest frame {share:.0%}, chest chain {chain:.1f} deg, "
              f"breath period {L/nb/FPS:.2f} s, in-breath {0.42*L/nb:.0f} frames")
        print('   peak frames:', peaks)
    json.dump({k: [[round(i/FPS, 4)] + [round(float(x), 3) for x in v[i]] for i in range(0, 145, 12)] for k, v in make().items()},
              open('out/breath_layer_keys.json', 'w'), indent=0)
