# C07 scripts

Own code for research item C07 (ranged and magic moves), written and run on 2026-12-23. No Godot needed: Python 3 with numpy.

| File | What it does |
|---|---|
| `c07_tables.py` | Prints every clip number the C07 report cites (tables T1 to T7). Its output from 2026-12-23 is `tables_out.txt`. |
| `c07_lib.py` | Loads a clip as standard humanoid bones and works out per-frame signals: hand speed, arm straightness, where the arm points, finger bend, torso turn and lean. |
| `gltf_fk.py` | Reads a `.glb` file and samples its animations at 60 frames per second (used for the Quaternius UAL clips and for converted Mixamo clips). |
| `events.py` | Finds the fast hand moves and the holds in one clip. |
| `zoom.py` | Prints one hand and the torso frame by frame between two frames. |
| `holds.py` | How much a held pose or a ready loop still moves. |
| `C07_PalmBolt.json` | The worked-example recipe (section 5 of the report). It passes `tools/anim/lint_recipe.py --moment basic`. It has **not** been built or looked at in a strip yet. |

Star Rail clips are read with the B03 copies of `fk.py`, `anims.py`, `glbskel.py` and `gdres.py` (`../B03-scripts/`), the same reader A06 used.

How to run (from any folder):

```
GAMEBOY_REPO=<repo> python3 -I docs/research/animation/results/C07-scripts/c07_tables.py [<folder with Mixamo glbs>]
GAMEBOY_REPO=<repo> python3 -I docs/research/animation/results/C07-scripts/zoom.py hsr:archer:Ani_Skill02 Right 50 70
GAMEBOY_REPO=<repo> python3 -I docs/research/animation/results/C07-scripts/events.py "glb:<repo>/assets/animations/ual1/UAL1_Standard.glb:Pistol_Shoot"
```

Sources are written `hsr:<character>:<clip>` (from `assets/characters/<id>/<id>_imported.res`) or `glb:<file>:<animation>`.
The Mixamo FBX files were turned into glb with `assimp export "<name>.fbx" <name>.glb -f glb2` (assimp 5.3.1, from the Ubuntu package `assimp-utils`). Their finger bones did not come through, so the report uses them very little.

Units: "hip metres" (hm). Each character is scaled so its hips stand 1.0 above its ankles in frame 0. For a person about 1.75 m tall, 1 hm is close to 1 m.
