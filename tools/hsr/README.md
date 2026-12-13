# tools/hsr: Honkai: Star Rail effect export helpers (local learning use)

Step 1 and 2 of the Welt effects plan (`docs/art/welt-effects-ingredients.md`). Run python with `-I`.

- `dump_effect_prefabs.py`, `build_asset_id_index.py`, `dump_effect_materials.py`: step 1 helpers that dumped the effect prefabs and materials (kept as written; the id index is wrong for path ids that repeat between blocks, so do not reuse it for exporting).
- `build_welt_effects_manifest.py`: finds, for every texture/mesh path in the ingredients doc, which game block file holds it. Result: `welt_effects_manifest.tsv`.
- `export_welt_effects.py <raw_out_dir>`: exports textures as PNG and meshes as OBJ with AnimeStudio.CLI, one call per block (meshes filter by name, because the container filter finds nothing for most meshes).
- `objs_to_fbx.py`: Blender script that packs the OBJ files into one FBX per original game file (see its header for the command).

Known problem: block `69ed5fc9b2b6961bd0e25397d9f86353.block` cannot be read by AnimeStudio (shader parsing loops and uses over 8 GB of memory). 14 textures and 7 meshes that live only there are not exported (list in the Step 2 report in the session log; compare the manifest against `assets/effects/welt/`).
