"""Makes the two Voidrangers' sounds (cold blade cuts for the Reaver, warped pulses for the
Distorter) with the same synthesis as tools/make_boss_sounds.py. Own work, deterministic.
Run from the repo root: python3 -I tools/make_minion_sounds.py"""
import os, sys

sys.path.insert(0, os.path.dirname(os.path.abspath(__file__)))  # -I leaves the script's folder out
import make_boss_sounds as synth

BLADE = (1.0, 0.0, 0.4, 0.0, 0.2, 0.0, 0.12)
RING = (1.0, 0.2, 0.55, 0.0, 0.35, 0.2)
HUM = (1.0, 0.7, 0.3, 0.2)


def reaver():
    synth.OUT = "assets/audio/sfx/aml_minion02"
    m = synth.make
    m("cast_slash", 401, 0.55, 0.6, [(0.5, ("roar", 900, 7000, 40), 0.8, 0.0, 0.3, 2.0), (0.45, ("tone", 700, 1500, BLADE), 0.25, 0.0, 0.25, 2.0)])
    m("cast_rend", 402, 0.85, 0.7, [(0.8, ("roar", 400, 5200, 30), 0.85, 0.0, 0.55, 2.0), (0.8, ("tone", 320, 960, BLADE, 0.03), 0.35, 0.0, 0.55, 2.0), (0.7, ("tone", 90, 180, HUM), 0.3, 0.05, 0.4, 1.5)])
    m("hit_slash", 403, 0.45, 0.8, [(0.12, ("roar", 9000, 2500, 45), 0.9, 0.0, 0.003, 2.5), (0.35, ("tone", 2100, 1850, BLADE), 0.3, 0.0, 0.002, 3.0), (0.3, ("tone", 190, 60, HUM), 0.65, 0.0, 0.004, 2.5)])
    m("hit_rend", 404, 0.95, 0.92, [(0.18, ("roar", 9500, 1500, 45), 0.9, 0.0, 0.003, 2.0), (0.8, ("tone", 1320, 1180, BLADE), 0.3, 0.0, 0.002, 2.5), (0.7, ("tone", 130, 34, HUM), 0.95, 0.0, 0.004, 2.0), (0.7, ("crackle", 220), 0.4, 0.03, 0.005, 1.5)])
    m("appear", 405, 1.25, 0.75, [(1.2, ("roar", 250, 4500, 14), 0.6, 0.0, 0.8, 1.8), (1.1, ("tone", 160, 640, BLADE, 0.02), 0.4, 0.0, 0.75, 1.8), (0.6, ("tone", 1760, 1720, BLADE), 0.22, 0.6, 0.003, 2.5)])
    m("die", 406, 1.4, 0.8, [(1.3, ("roar", 6000, 200, 25), 0.7, 0.0, 0.01, 1.6), (1.2, ("tone", 900, 110, BLADE, 0.05), 0.45, 0.0, 0.01, 1.5), (1.1, ("crackle", 260), 0.45, 0.1, 0.02, 1.4), (0.5, ("tone", 120, 40, HUM), 0.6, 0.0, 0.004, 2.0)])


def distorter():
    synth.OUT = "assets/audio/sfx/aml_minion03"
    m = synth.make
    m("cast_pulse", 501, 0.65, 0.6, [(0.6, ("tone", 180, 520, RING, 0.12), 0.7, 0.0, 0.4, 2.0), (0.55, ("roar", 700, 2200, 12), 0.3, 0.0, 0.35, 1.5)])
    m("cast_warp", 502, 1.0, 0.7, [(0.95, ("tone", 110, 440, RING, 0.16), 0.65, 0.0, 0.65, 2.0), (0.95, ("tone", 117, 466, RING, 0.09), 0.4, 0.0, 0.65, 2.0), (0.9, ("roar", 300, 3000, 9), 0.35, 0.05, 0.6, 1.5)])
    m("hit_pulse", 503, 0.55, 0.8, [(0.5, ("tone", 620, 140, RING, 0.1), 0.6, 0.0, 0.003, 2.2), (0.4, ("tone", 150, 45, HUM), 0.75, 0.0, 0.004, 2.2), (0.2, ("roar", 5000, 800, 35), 0.45, 0.0, 0.004, 2.0)])
    m("hit_warp", 504, 1.1, 0.92, [(1.0, ("tone", 480, 55, RING, 0.14), 0.65, 0.0, 0.004, 1.8), (0.9, ("tone", 100, 28, HUM), 0.95, 0.0, 0.004, 1.8), (0.9, ("roar", 4200, 150, 20), 0.5, 0.02, 0.03, 1.8), (0.7, ("crackle", 120), 0.3, 0.08, 0.01, 1.4)])
    m("appear", 505, 1.25, 0.75, [(1.2, ("tone", 70, 420, RING, 0.15), 0.6, 0.0, 0.85, 1.8), (1.2, ("roar", 200, 2600, 8), 0.45, 0.0, 0.8, 1.8), (0.6, ("tone", 932, 880, RING), 0.25, 0.6, 0.003, 2.5)])
    m("die", 506, 1.5, 0.8, [(1.4, ("tone", 520, 40, RING, 0.2), 0.7, 0.0, 0.02, 1.4), (1.3, ("roar", 2600, 100, 11), 0.55, 0.0, 0.15, 1.5), (0.9, ("crackle", 90), 0.3, 0.25, 0.05, 1.4)])


if __name__ == "__main__":
    reaver()
    distorter()
    print("wrote assets/audio/sfx/aml_minion02 and aml_minion03")
