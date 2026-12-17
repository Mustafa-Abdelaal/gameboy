# Result 16b: Star Rail monsters export, tested on the owner's PC

> **Read this first**
> It works. Two enemies came out of the game files with skeletons, colour maps, light maps and shadow ramps in about 12 seconds, and they open straight in Godot 4.8. They are the Antimatter Legion fighters from the owner's own reference still (`docs/art/reference/ref-01-hsr-idle-cam.png`).
> Next step: build items `M1.2` and `M1.3` in `docs/research/BUILD-ORDER.md`.

Tested 2026-12-17. This settles the "untested" parts of [result 16](16-enemy-and-creature-models.md). Picture: `16-scripts/legion-enemies-export-test.png` (plain material, rest pose; the right one is white because its body colour picture sits in another file that the test didn't pull).

## What came out

| Enemy folder | What it looks like | Bones | Battle clips in the game |
|---|---|---|---|
| `AML_Minion03_00` | silver, floating, wing-shaped shoulder (middle of the reference still) | 65 | idle, appear, 5 skills, hit from 4 sides, broken (start, loop, recover), death, flying death |
| `AML_Minion02_00` | horned helmet, twin blades (left in the reference still) | 60 | the same, 3 skills |
| `AML_Minion01_00` | not looked at | not checked | the same, 2 skills |
| `AML_Elite01_00` | not looked at | not checked | the same, 6 skills |

English names were not checked, so this page uses the folder names.

- The textures include `Body_LightMap`, `Warm_Ramp`, `Cool_Ramp` and the material table: the same set Welt's toon shader reads. So enemies can have the same look as the heroes.
- The raw FBX is 100 times too small (0.02 units tall), the same as Welt's.
- Five clips of `AML_Minion03_00` exported as `.anim` text (4 to 10 MB each). **Not tested:** playing them on the model, and the toon shader on an enemy.

## Result 16's first pick is wrong

`SW_Minion01_02` (Gnaw Sting, picked as the Mire Gnawer) has **one** battle clip of its own, `Skill01`. It is a recolour and borrows the rest. Its base model `SW_Minion01_00` has the full set. Check for this with every folder that doesn't end in `_00`.
`W1_Mecha03_00` (Automaton Grizzly) is fine: 15 skill clips, appear, broken, hits and death.

## How many enemies there are

184 monster folders hold a model. 90 of them have a complete battle set of their own (idle, hit, death and at least one skill), and 84 of those 90 also have a broken state. Number in brackets: skill clips.

`AML_Boss_00` (9), `AML_Elite01_00` (7), `AML_Minion01_00` (2), `AML_Minion02_00` (5), `AML_Minion03_00` (5), `SW_Boss_00` (11), `SW_Boss_01` (7), `SW_Minion01_00` (9), `W1_CocoliaP2_00` (16), `W1_Mecha01_00` (4), `W1_Mecha01_01` (1), `W1_Mecha02_00` (4), `W1_Mecha03_00` (15), `W1_Mecha04_00` (8), `W1_Soldier01_00` (4), `W1_Soldier03_00` (7), `W1_Soldier04_00` (4), `W1_SvarogPart_00` (7), `W2_Beast01_00` (3), `W2_Beast02_00` (4), `W2_Beast02_01` (3), `W2_FeixiaoPart_00` (15, no broken clip), `W2_Feixiao_00` (14), `W2_HuanlongPart_00` (4), `W2_Huanlong_00` (16), `W2_LycanKing_00` (9), `W2_LycanMecha_00` (5), `W2_Lycan_00` (2), `W2_Mecha01_00` (1), `W2_Mecha02_00` (2), `W2_Valkyrie01_00` (3), `W2_Valkyrie02_00` (6), `W2_Xuanlu_00` (9), `W2_Xuanlu_01` (1), `W2_Yanqing_00` (10), `W3_AventurinePart_00` (9, no broken clip), `W3_Aventurine_00` (7), `W3_Clock_00` (5), `W3_Death_00` (10), `W3_Dinosaur_00` (7), `W3_Figure_00` (6), `W3_Figure_01` (5), `W3_Figure_02` (7), `W3_Ghost_00` (1), `W3_Sam_00` (7), `W3_Sunday_00` (14), `W3_TV_00` (3), `W4_Claymore_00` (7), `W4_DawnsEyePart_00` (2), `W4_DawnsEye_00` (10), `W4_DawnsEye_01` (5), `W4_FireProwler_00` (20), `W4_Griffin_00` (7), `W4_Harpy_00` (2), `W4_Hearse_00` (4, no broken clip), `W4_IronTombCore_00` (28), `W4_Manta_00` (5), `W4_Nikadory_00` (10), `W4_PolluxPart_00` (3), `W4_Pollux_00` (7), `W4_Scholar_00` (2), `W4_Serpent_00` (7), `W4_Serpent_01` (11), `W4_Shooter_00` (1), `W4_Strongman_00` (2), `W4_Theoroi_00` (9), `W4_Turkey_00` (2), `W4_Unicorn_00` (4), `W5_AsatPramad_00` (9), `W5_AsatPramad_01` (8), `W5_AsatPramad_02` (6), `W5_Eater_00` (3), `W5_Fallen_00` (6), `W5_GluttonyPart01_00` (18, no broken clip), `W5_GluttonyPart02_00` (18, no broken clip), `W5_Gluttony_01` (7), `W5_Guardian_00` (3), `W5_JK_00` (3), `W5_Painter_00` (7), `W5_Pam_00` (9), `W5_Peacock_00` (5), `W5_Ranger_00` (7), `W5_RipperPart_00` (1, no broken clip), `W5_Ripper_00` (7), `W5_Snakeman_00` (5), `W5_Vtuber_00` (9), `W5_Witch_00` (2), `XP_Elite01_00` (8), `XP_Elite02_00` (12), `XP_Minion01_00` (2)

## The commands

The route is the `hsr-export` skill's, with another folder in the filter: `characters/monster/<folder in lower case>/` in place of `characters/avatar/<name>/avatar_NN/`. From the AnimeStudio folder:

```
AnimeStudio.CLI.exe "<Asb\Windows>\<block>" <out> --game SR --map_op Load --map_name hsr_map --map_type MessagePack
  --types Animator --containers "characters/monster/aml_minion03_00/model/" --export_type Convert --group_assets None
```

Use `--types Texture2D` for the pictures and `--types AnimationClip` for the clips. Assets of one enemy sit in several blocks, so run once per block:

| Enemy | Model block | Other blocks (clips, textures) |
|---|---|---|
| `aml_minion03_00` | `1feba3ab9178d2d517aec6943ba74488` | `42ff46167491034df24f369ae988ba5c` (textures); `8fe094ac5e4c47e35bcb87b6082ebca8`, `4cb244edfadca9e554376190678fef5b`, `cea53a2086177c3e127065d78404f431` (clips) |
| `aml_minion02_00` | `1feba3ab9178d2d517aec6943ba74488` | `cd2eeca44ca61cc12735d92043f52b84`, `8fe094ac5e4c47e35bcb87b6082ebca8`, `4cb244edfadca9e554376190678fef5b`, `cea53a2086177c3e127065d78404f431` (clips); `42ff46167491034df24f369ae988ba5c` (textures) |
| `aml_elite01_00` | `478ebe613b30c16c158aefd75724146c` | `2284b6eb1a1538dfbbf60759b1521aa0`, `c6ed7812bf0bc31d1a3071450a35e332` (clips); `cd2eeca44ca61cc12735d92043f52b84`, `eb06c8bb8f7da9806b257144591c0939` (textures) |

Block names change when the game updates. The test files are in `C:\Users\Mustafa\Downloads\hsr\monster_spike\`.

Converting the clips: `tools/anim/unity_anim_to_glb.py` needs `--strip-prefix '^Monster_.+?_(?=Ani_)'`; the pattern in result 16 matches nothing for these names.

## Also found in the game files

- **Portraits.** Hero icons (`spriteoutput/avatarroundicon`, `avatariconteam`), skill icons (`spriteoutput/skillicons/avatar/1004`, 13 pictures; 1004 should be Welt's id, not checked) and enemy round icons (`spriteoutput/monsterroundicon`, 234 pictures). The HUD shows letters today.
- **Stage pieces.** Thousands of set pieces per world (`stages/originalrespos/chapter00` to `chapter05`, 4,145 meshes in chapter 00 alone), and a few made for battles (`chap01_battlearea_01` and `_02`, which exported fine as `.obj`). They are loose pieces: the finished room layouts were not found. Useful later as props; not a faster route than the obsidian arena.
