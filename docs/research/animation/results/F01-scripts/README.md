# F01 scripts

Research code for `../F01-ultimate-structure.md`. Python 3 and NumPy only; no Godot. They read the repo's imported
Star Rail clips (`assets/characters/<id>/<id>_imported.res`, `<id>_reset.res`, `<id>.glb`) and the baked camera
tracks (`content/presentation/camera/tracks/<id>_ultimate.tres`). They never write into the repo.

| File | What it is |
|---|---|
| `gdres.py`, `anims.py`, `glbskel.py`, `fk.py`, `godot_res.py` | Clip reader and forward kinematics from the A06 and C02 reports, copied unchanged |
| `c02_measure.py` | C02's measuring script, copied unchanged; F01 uses only its bone lists |
| `segments.py` | Splits a clip into still holds, slow and fast stretches and one-frame cuts |
| `shots.py` | Lists the camera shots of a baked ultimate camera track: frames, lens and distance |
| `beats.py` | Puts the two together: what the body does inside each camera shot |
| `F01UltShort.json` | The worked example: a 2-second short (repeat) ultimate, built from `tools/anim/recipes/HeavySlash.json` poses |
| `segments.txt`, `shots.txt`, `beats.txt` | Output of the runs on 2026-12-23 at repo commit `d77c3d5` |

Run from any folder outside the repo:

    export GAMEBOY_REPO=/path/to/gameboy
    for c in welt archer saber mydei; do
      F01_OUT=/tmp/seg_$c.json python3 -I segments.py $c Ani_Skill03_Ready Ani_Skill03_Full Ani_Skill03 Ani_Skill03_Start Ani_Skill03_End
    done
    python3 -I shots.py $GAMEBOY_REPO/content/presentation/camera/tracks archer saber mydei welt
    python3 -I beats.py /tmp $GAMEBOY_REPO/content/presentation/camera/tracks archer saber mydei
    python3 $GAMEBOY_REPO/tools/anim/lint_recipe.py F01UltShort.json --moment ultimate
