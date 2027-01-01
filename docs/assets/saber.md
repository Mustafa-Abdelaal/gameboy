# Saber: third-party and made asset files that belong only to this hero

| File or folder | What it is | Source URL | Author | License | Added |
|---|---|---|---|---|---|
| `assets/characters/saber/` (model, textures, imported clips) | Saber, model, textures, battle clips (`Ani_*`) and toon textures (her face shadow map is the shared `W_160_Maid_FaceMap_00`) from the Honkai: Star Rail export (`inbox/saber/hsr_export/`), rigged glb made by `tools/pipeline.sh` | Honkai: Star Rail game files (exported from the owner's own install) | HoYoverse (game owner) | game art, local learning use only, not for distribution | 2026-12-17 |
| `assets/weapons/saber_sword/` (`saber_sword.glb`, `saber_sword.tscn`, the colour picture) | Saber's sword, one mesh with its colour texture, cut from the Honkai: Star Rail model file `Avatar_Saber_00_Model_Others.fbx` and exported to glb with Blender | Honkai: Star Rail game files (exported from the owner's own install) | HoYoverse (game owner) | game art, local learning use only, not for distribution | 2026-12-17 |
| `assets/ui/saber_ult_splash.png` | Saber full splash art (2048x2048, transparent background) for the ultimate opening card | StarRailRes on GitHub, `https://raw.githubusercontent.com/Mar-7th/StarRailRes/master/image/character_portrait/1014.png` | HoYoverse (game owner) | private project, HSR asset, owner rule 2026-12-19 | 2026-12-25 |

## Hit sounds (2027-01-01, no new files, nobody has listened)

The basic hit now uses her own light-attack sword hit (`saber_light_hit`, `content/audio/sounds/saber.tres`). Before, it played the enemy stomp.
