# E03 scripts

Research files for `../E03-ai-motion-tools.md`. They only read or write files in folders you give them; none changes the game.

| File | What it does |
|---|---|
| `bonemaps/soma_kimodo.json` | Bone map for NVIDIA Kimodo's SOMA BVH (`kimodo_gen --bvh`). SOMA's `LeftLeg` is the thigh. Use with `tools/anim/import_clip.sh <id> <file>.bvh --bonemap <this file>`. Checked 2026-12-23 on Saber (22 bones mapped). |
| `bonemaps/mlib_100style.json` | Bone map for ML Motion Inbetweener's BVH (23 joints; `RightShoulder` is the upper arm). |
| `fix_bvh_hips_rest.py in.bvh out.bvh` | Gives an ML Inbetweener BVH a hips rest height, so the import does not float the character about 1 m up. |
| `auto_table_sim.py file.bvh` | Shows which bones `import_clip.gd` would recognise by name alone (no bone map). |
| `kimodo_sample_to_bvh.py <examples dir> <out dir>` | T1: rebuilds Kimodo's shipped sample outputs into SOMA-77 BVH with Kimodo's own code and measures hand speed and foot sliding. Needs a Kimodo clone on `PYTHONPATH`, PyTorch, SciPy, bvhio. Output: `data/kimodo_samples.json`. |
| `mlib_attack.py <package dir> <out dir>` | T2: runs ML Motion Inbetweener v1.0.0's ONNX model on the CPU with a slash's six key poses and measures the result. `<package dir>` is the unzipped Blender release folder `ml_inbetweener/`. Needs NumPy, SciPy, onnxruntime. Output: `data/inbetweener_slash.json` (and BVH files). |
| `images/` | `tools/anim/sheet.sh` strips of both imports on Saber (front and side). |

Run Python with `-I` when a script reads downloaded files.
