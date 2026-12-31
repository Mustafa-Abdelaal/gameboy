# Jujutsu Kaisen Cursed Clash mods: how far the route goes

Proven on Gojo (mod "Manga Outfit Gojo"), 31 December 2026 (run 1 of 2). The game is not on this PC and none of this needs it.

## Words
- Unreal Engine packs a game into `.pak`, `.utoc` (the table of contents) and `.ucas` (the data).
- A **skeletal mesh** (`SK_...`) is a body with its bones and the table saying which bone moves which point.
- A **mappings file** (`.usmap`) lists the fields of the game's data types. Only the running game can produce it.
- **ACL** is the squeezing method used for the animation files.

## Steps
Raw folder: `inbox/jjk_<hero>/`.

1. **Unpack** with `retoc` (github.com/trumank/retoc, release v0.1.5, MIT, by trumank; checksum checked; installed at
   `~/.local/opt/retoc/`): `retoc list <pack>.utoc --path`, then `retoc unpack <pack>.utoc <raw>/raw/<pack name>`.
2. **Body:** `python3 -I tools/jjk/sk_to_glb.py <SK_...>.uasset <out>.glb --texture "<material name regex>=<png>"`.
   It gives the mesh, the bones (with their resting pose) and the weights. No game files or mappings file needed.
3. **Texture:** `python3 -I tools/jjk/texture.py <T_...>.uasset <out>.dds`, then Blender
   `-b --python tools/jjk/dds_to_png.py -- <in>.dds <out>.png 2048` (through `tools/heavy.sh`).
4. **Look:** `tools/screenshot.sh <out>.png res://tools/viewer/viewer.tscn 30 --model=<out>.glb`.
   In a new work folder run `CAPTURE_GPU=1 tools/capture_mirror.sh` once first: the first copy of the project takes longer
   than the 6 minutes a still is allowed.

Result: `reports/morning/2026-12-31-demo/jjk_gojo/gojo.png`, Gojo standing in the character viewer (1.94 m tall).

## What the two packs hold
| Pack | Character | Holds |
|---|---|---|
| Manga Outfit Gojo | `CP_051` Satoru Gojo, the adult (`CP_050`, not in this pack, is the other Gojo) | body mesh, 7 colour textures (`T_CP_200_*`), materials. No animations |
| CC77 Four Fighters | `CP_092` Yuji Itadori (Modulo), `CP_095` Sukuna (Gojo Vessel), `CP_097` Megumi (Mahoraga), `CP_098` Toji Fushiguro (Shibuya) | 4 body meshes, 3 summon-like meshes (`CN_096`, `CN_098`, `CN_099`), a few textures, 11 animation clips (only for the ultimate and tag combos), montages (which clip plays when), camera sequences, data tables, some voice tables |

The four names come from the pack's English text table, in the order of its keys.
All 8 body meshes convert with `sk_to_glb.py`; only Gojo's was looked at.

## Gojo: what is in the .glb
187 bones; hair, face, face parts, eyes, clothes, shoes and bare skin. The outline, toon-line, decal and glasses-lens
shells are left out (the game draws them with its own effects).

## Where the route stops
1. **Hair, face and eye textures are not in the mod.** They are the game's own files, so those pieces are flat
   colours. What would open it: a mod that ships them, or the game's `Characters/CP_051` textures.
2. **Almost no animations.** The mods use the game's clips. The 11 clips in CC77 are ACL-squeezed and nothing here
   reads them (not tried). Gojo gets none, so he would need our own or shared moves.
3. **Bone names are the game's own** (`L_arm`, `L_elbow`, `spine`, `waist`...). A bone map is needed before shared
   animations fit him.
4. **Which texture goes on which piece is a guess by name** (the material files point at textures by number only);
   checked by eye. `T_CP_200_01` to `_04` are the colour variants.
5. The converter reads only what was seen in these files: one-size BC7 textures, 8-bit bone numbers, no vertex colours
   used. Another mod may need more.

Not used: CUE4Parse and FModel (github, Apache-2.0 and GPL-3.0). They read more, but need a .NET install here and, for
Unreal 5 games, usually the mappings file from the game.

## Sources
| File | Source | Author | Licence |
|---|---|---|---|
| `inbox/Manga Outfit Gojo-36-1-0-1758132799` | Nexus Mods, downloaded by the owner (file name says mod 36) | the mod's author (not named in the files) | not stated |
| `inbox/CC77 Four Fighters Mods Only V2 ...` | Nexus Mods, downloaded by the owner | CC77 (from the file name) | not stated |
| `retoc` 0.1.5 (tool, not in the repo) | github.com/trumank/retoc releases | trumank | MIT |
