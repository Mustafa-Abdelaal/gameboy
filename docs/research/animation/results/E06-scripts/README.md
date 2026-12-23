# E06 scripts

Run with Blender 5.3.1 (`pip install bpy==5.3.1`, Python 3.13) or `tools/blender/run_blender.sh`.

- `arm_raise.py` (T1): for each `model.glb::bonemap.json` pair, the Blender bone rotation that raises the right upper arm 90° forward. Output: `t1_arm_raise.json`. `mixamo_colon_names.json` is `mixamo.json` with Blender's `mixamorig:` names.
- `t2_roundtrip.py` (T2): import a model, key a two-bone slash with Back easing on the strike, export GLB at 60 fps, render with the engines named in the last argument (use `CYCLES` on a machine without a graphics card).
- `t2_check.py`: re-import the GLB at 60 fps and print the right wrist every 2 frames (`t2_wrist_path.txt`).
- `images/t2_saber_frame26_cycles.png`: the headless Cycles picture from T2.
