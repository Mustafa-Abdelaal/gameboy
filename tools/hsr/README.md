# tools/hsr: Honkai: Star Rail effect export helpers (local learning use)

Step 1 and 2 of the Welt effects plan (`docs/art/welt-effects-ingredients.md`). Run python with `-I`.

- `dump_effect_prefabs.py`, `build_asset_id_index.py`, `dump_effect_materials.py`: step 1 helpers that dumped the effect prefabs and materials (kept as written; the id index is wrong for path ids that repeat between blocks, so do not reuse it for exporting).
- `build_welt_effects_manifest.py`: finds, for every texture/mesh path in the ingredients doc, which game block file holds it. Result: `welt_effects_manifest.tsv`.
- `export_welt_effects.py <raw_out_dir>`: exports textures as PNG and meshes as OBJ with AnimeStudio.CLI, one call per block (meshes filter by name, because the container filter finds nothing for most meshes).
- `objs_to_fbx.py`: Blender script that packs the OBJ files into one FBX per original game file (see its header for the command).

## Any hero's effects: `export_effects.py`

`python3 -I tools/hsr/export_effects.py <hero> --moves skill03[,skill02] [--steps prefabs,materials,assets,clips,timeline]`

Exports one hero's move effects: prefab objects (JSON and Raw) and materials into `Downloads/hsr/<hero>/effects_dump/`, the textures and meshes they name into `assets/effects/<hero>/` (hero's own) or `assets/effects/hsr_common/` (shared), effect clips and the camera timeline into the dump. It skips what is already there, so it is safe to rerun. It writes `manifests/<hero>_effects.tsv` (every object and where it is) and prints what it could not read and which ids were ambiguous. Then decode with `decode_particles.py` (needs UnityPy 1.25.4).

`ult_audio_names.py <hero> <empty out dir>` prints the sound event names inside the ultimate's effect prefabs.

AnimeStudio quirks the script works around:
- `Shader:None` in `--types` skips shader parsing. Without it block `69ed5fc9b2b6961bd0e25397d9f86353.block` loops and uses over 8 GB (it exports fine with it).
- The `--containers` filter finds nothing for some meshes, clips and textures; those are exported by name.
- Many different meshes in one block share a name (`Plane001`). Never pick one by name alone.
- Objects with a duplicate name are dropped unless `allowDuplicates` is True in `AnimeStudio.CLI.dll.config`; the script turns it on for those calls and restores the file.
- A second object of the same FBX found later is written to `<fbx>__<object name>.fbx`.
