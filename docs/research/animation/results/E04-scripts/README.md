# E04 scripts

Research code for `../E04-automatic-quality-checks.md`. Python 3 and NumPy only; no Godot. They read the repo's
imported Star Rail clips (`assets/characters/<id>/<id>_imported.res`, `<id>_reset.res`, `<id>.glb`) and never write
into the repo unless you point `E04_OUT` there.

| File | What it is |
|---|---|
| `gdres.py`, `anims.py`, `glbskel.py`, `fk.py` | Clip reader and forward kinematics, written for the A06 report, copied unchanged |
| `clipdata.py` | Samples clips at 60 frames a second and plants the eight test faults |
| `metrics.py` | The 20 candidate numbers (test X1) |
| `experiments.py`, `summarize.py` | Test X1: numbers on clean and faulty clips; writes and reads `x1_metrics.json` |
| `quality_checks.py` | The reference checker with the report's rules (R1, R2, R4 to R7, R10, R13 to R15) |
| `sweep.py` | Test X2: the checker on every clip, clean and faulty |
| `x1_*.txt`, `x2_*.txt`, `x3_example.txt`, `x1_metrics.json` | Output of the runs on 2026-12-23 |

Run from any folder (keep scripts and data apart, as the repo's safety notes ask):

    export GAMEBOY_REPO=/path/to/gameboy E04_OUT=/tmp/e04
    python3 -I experiments.py && python3 -I summarize.py
    python3 -I sweep.py
    python3 -I quality_checks.py welt Ani_Skill01 basic --fault=pop
