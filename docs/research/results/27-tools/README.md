# Scratch tools from research 27

Small scripts written and run for [`../27-original-characters-and-art-style.md`](../27-original-characters-and-art-style.md) on 2026-12-14. They are research tools, not part of the game or the pipeline. Nothing here is wired into `tools/pipeline.sh`. Each file treats its input model as untrusted data and only reads it.

| File | What it does | Test in the report |
|---|---|---|
| `vrm_bonemap.py` | Reads the humanoid bone list a VRM 0.0 or 1.0 file already carries and writes it in `match_bonemap.py`'s format. Standard library only. | T6 |
| `bonemap_vroid.json`, `bonemap_rigify.json` | Templates in the format of `tools/anim/bonemaps/*.json` for VRoid exports and Rigify deform bones. Copy into `tools/anim/bonemaps/` to use. | T1b |
| `bake_smooth_normals.py` | Writes a smoothed normal into each primitive's TANGENT in a `.glb`, averaging only normals that face the same way. Needs numpy. | T3, T8 |
| `face_sdf_from_masks.py` | Builds a face shadow threshold map from painted masks (`--selftest` runs without files). Needs numpy, plus Pillow for PNG files. | T5 |
| `rigify_test.py` | Blender 5.3 script: generates a Rigify human rig, a crude body, and exports a `.glb` (`--fix` reparents deform bones, `--seg1` one segment per limb). | T2 |
| `measure_skins.gd` | Godot 4.8 `SceneTree` script: draw calls and switch times for outfit and colour-variant techniques on 4 characters. Expects `res://models/vroid.glb`. | T7 |
| `measure_tangents.gd` | Godot 4.8 `SceneTree` script: how far each vertex's tangent is from its normal after import. | T8 |

Run Python scripts with `python3 -I`. Run the Godot scripts with `godot --headless --path <scratch project> -s <script>` (the skins one needs a screen, for example `xvfb-run`). No model files are included; use your own or the public VRM samples named in the report.
