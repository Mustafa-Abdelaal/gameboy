# What arrived from the JoJo downloads (31 December 2026)

> **Read this first**
> All seven downloads arrived (rows 3 and 4 share one folder). Nothing contains a program file.
> Build Josuke and Crazy Diamond first. Don't use the `01` (first costume) models from the big pack: they are swapped for other characters.

## Words used here

- **Model**: the 3D body. **Skeleton** (also called a rig): the set of invisible bones that lets a model bend.
- **Animation** (or **clip**): one saved movement, such as a punch.
- **`.xfbin`**: the file type the game JoJo All-Star Battle R (**ASBR**) uses for almost everything.
  `bod1` in the name means a model, `mot1` means a fighter's animations, `col` is probably a costume colour.
- **Converter**: a script of ours that turns game files into `.glb`, the 3D file our game reads.
- **Stand**: the ghost-like fighter beside a JoJo hero.

## The seven downloads

| # | What we asked for | Arrived? | Folder in `inbox/` | Contents | Size on disk |
|---|---|---|---|---|---|
| 1 | UmaJoJo, animations for everyone | Yes | `jojo_all_animations` | 1 zip (1.1 GB), already unpacked: 2078 `.xfbin`, 2 text files | 5.6 GB |
| 2 | Eyes of Heaven intros | Yes | `jojo_eoh_intros` | 1 zip (37 MB), unpacked: 21 `.xfbin`, 1 text file | 123 MB |
| 3 | Jotaro time stop, Part 3 | Yes | `jojo_jotaro3_animations` | 2 `.rar` (plain and "Stand Proud"), unpacked: 4 `.xfbin`. Plus 1 extra "with Aura's" `.rar` | 45 MB (rows 3 and 4) |
| 4 | Jotaro time stop, Part 4 | Yes, **in row 3's folder** | `jojo_jotaro3_animations` | 1 `.rar`, unpacked: `4jtr01mot1.xfbin` | (counted above) |
| 5 | DIO mod | Yes | `jojo_dio` | 1 zip (152 MB), unpacked: 27 `.xfbin` | 1.4 GB |
| 6 | Giorno mod | Yes | `jojo_giorno` | 1 zip (43 MB), unpacked: 13 `.xfbin` | 404 MB |
| 7 | Joseph mod | Yes | `jojo_joseph` | 1 zip (17 MB), unpacked: 7 `.xfbin` | 203 MB |

No `.exe`, `.dll`, script or installer in any zip, or in the file lists of the `.rar` files. Nothing was run.

## Can our tools read them?

| Kind | Converter |
|---|---|
| `.xfbin` models and animations | `tools/storm/export.py` with the free Blender add-on `cc2_xfbin_blender` (already installed). **Never tried on a JoJo hero.** The animation lists were read here by a small script, without Blender |
| `.xfbin` sound files (row 2, `data_win32/sound`) | converter unknown |
| `.xfbin` menu pictures (row 1, `ui` and `spc_viewer`) and one stage file | converter unknown; not needed for a hero |
| `.zip` | already unpacked |
| `.rar` | already unpacked. Three more `.rar` files inside "with Aura's" are still packed. Windows' own `tar.exe` lists them; they hold the same file names with glow effects. Not needed |

There are no ready-made `.glb`, `.fbx`, `.dae`, `.blend` or plain sound files.

## Folder by folder

### `jojo_all_animations` (the big pack)

- **What it is:** a mod that swaps the fighters' looks for horse girls from another game (Uma Musume). The animations are the game's own, according to its readme.
- **Files:** 106 animation files (`3dio01mot1.xfbin`, `4jsk01mot1.xfbin`, `6jln01mot1.xfbin`), 65 small extra animation files (`0bao01mot1_4fgm01.xfbin`), 226 model files (`1jnt11bod1.xfbin`), 167 `bod1_f` files (`1jnt11bod1_f.xfbin`), 392 colour files (`0bao01col0.xfbin`).
- **Trap:** its readme says only the **default costume** (`01`) is swapped, humanoid Stands included. Other costumes (`11`, `21` and up) show the original characters. A Stand or hero with only `01` here (The World, Crazy Diamond, Part 4 Jotaro) needs its model from another folder.
- **Animations:** every hero we want, and their Stands.

### `jojo_eoh_intros`

- 12 animation files (`3dio01mot1.xfbin`, `5grn01mot1.xfbin`, `6jln01mot1.xfbin`) and 9 sound files (`3dio01_ev.xfbin`). No models.
- A second copy to compare with. For DIO, the only clip names that differ from the big pack are two stand-effect entries.

### `jojo_jotaro3_animations`

- `3jtr01mot1.xfbin` (Part 3 Jotaro), `3stp01mot1.xfbin` (Star Platinum), `4jtr01mot1.xfbin` (Part 4 Jotaro). No models.
- These are versions with the Eyes of Heaven time stop. The big pack has the normal ones.

### `jojo_dio`

- DIO, five costumes (`3dio01bod1`, `3dio11bod1`, `3dio41bod1`), and The World (`3wld01bod1.xfbin`). Models only. Usable body: yes, not yet looked at.

### `jojo_giorno`

- Giorno (`5grn01bod1`), Gold Experience (`5gex01bod1`) and Gold Experience Requiem (`5gxr01bod1`). Models only.

### `jojo_joseph`

- Young Joseph only (`2jsp01bod1`, `2jsp01bod1_f`, `2jsp01col0`). He has no Stand. Model only.

## Who has a body and who has animations

"Body" means an original-looking model. All these skeletons contain the 51 bones that our bone list for this game family (`tools/anim/bonemaps/storm.json`) asks for, where checked.

| Hero | Body | Animations (in the big pack) |
|---|---|---|
| Josuke + Crazy Diamond | `inbox/Josuke Higashikata 4 Grand Anime mod 2 stand col-.../data_win32/spc` (older download) | 197 and 93 |
| DIO + The World | `jojo_dio` | 203 and 85 |
| Giorno + Gold Experience | `jojo_giorno` | 205 and 92 |
| Young Joseph | `jojo_joseph` | 204 |
| Part 3 Jotaro + Star Platinum | `inbox/Jotaro Pack-1071-...` (older download) | 178 and 88 |
| Jolyne + Stone Free | `inbox/Jolyne Definitive Pack-1241-...` (older download) | 219 and 98 |
| Part 4 Jotaro (already in our game) | our own model | 184 |

The numbers count named entries in each file. A few of them are effects or face shapes, not body movements.

### What the names mean

The first part is the fighter's code (`4jsk` is Josuke). The meanings below are read from the names. **Nobody has watched any of these clips.**

| Name part | Probably | Example |
|---|---|---|
| `bas` | standing, walking, jumping, poses | `4jsk01_bas_nut` (standing still), `4jsk01_bas_jojo_01_st` (a JoJo pose) |
| `atk` | normal attacks. `l`, `m`, `h` = light, medium, heavy; `5` = standing (my guess) | `4jsk01_atk_5h`, `4jsk01_atk_rush_lp` (punch barrage) |
| `spa` | special moves | `4jsk01_spa_01_st` |
| `hha` | the big super move | `4jsk01_hha_01_str`, `4jsk01_hha_01_hit` |
| `dmg` | being hit, falling | `4jsk01_dmg_down` |
| `dem` | intros, taunts, wins | `4jsk01_dem_start_01_st`, `4jsk01_dem_win_01_st` |

`st`, `lp`, `ed` mean start, loop (the middle part that repeats) and end.

## Do the Jotaro animations fit our Part 4 Jotaro?

- **Bone names: yes.** All 52 bone names our Jotaro's bone list uses are in the Part 4 file (`4jtr01mot1`) and in the Part 3 file (`3jtr01mot1`). The only difference is spelling (`l clavicle` there, `l_clavicle` here).
- **Not checked:** whether the two skeletons rest in the same pose and have the same proportions, and how it looks in the game.
- To convert them, the converter needs an ASBR model to play them on. For Part 3, `3jtr11bod1` works. For Part 4 the only one downloaded is the swapped `4jtr01bod1`; use its skeleton only and keep our body.

## Build first: Josuke and Crazy Diamond

**Why:** this is queue row H51 (the trial run of the JoJo route). Model and animations are both original, and the converter's parts were already checked on his files. His model and main animation file sit in one folder. No other hero has fewer unknown steps.

**Still unknown:** whether the converter runs on JoJo files at all, whether the colours and textures come out with the model, and what each clip looks like.

Steps for a Sonnet helper (follow `docs/helper-brief.md` and `docs/pipeline/storm-import.md`; `inbox/` is read only):

1. Look at the model: `tools/storm/blender.sh look.py <out.png> <Josuke folder>/4jsk01bod1.xfbin`. Check that textures show. If not, try the `4jsk01col0.xfbin` file.
2. Write a plan file (a short list telling the converter what to read) with `dir` = the Josuke folder, `model` = `4jsk01bod1.xfbin`, `anims` = `["4jsk01mot1.xfbin"]`, and no `out`. Run `export.py` to get the list of all clips with their lengths.
3. Export **one** clip (`4jsk01_bas_nut`) and look at the still pictures. Stop and report if the body is broken.
4. Add the clips below under the game's names and export all of them. Several source clips under one name are played one after another.

| Game name | Josuke's clips | Crazy Diamond's clips (from the big pack's `4crd01mot1.xfbin`) |
|---|---|---|
| idle | `bas_nut` | `bas_s_nut` |
| basic | `atk_5m` | `atk_s_5m` |
| light (several quick hits) | `atk_rush_st`, `atk_rush_lp`, `atk_rush_ed` | the same three names |
| heavy (one big blow) | `atk_5h` | `atk_5h` |
| ultimate | `hha_01_str`, `hha_01_hit`, `hha_02` | the same three names |
| hit / stagger | `dmg_nut_gh` / `dmg_stan_lp` | idle |
| victory | `dem_win_01_st`, `dem_win_01_lp` | idle |

   Put `4jsk01_` or `4crd01_` in front of each name. If a clip looks wrong or carries him far across the floor, try `spa_06` or `spa_01_st` for the heavy.

5. Set up the kit first (copy a similar hero's files, keep `pending_roster = true`), then follow steps 1 to 6 of section 3 in `docs/pipeline/storm-import.md`.
6. Export Crazy Diamond the same way (`model` = `4crd01bod1.xfbin` from the Josuke folder, `anims` = the full path of the big pack's `4crd01mot1.xfbin`). Set him up as a companion, copying `content/presentation/companions/star_platinum.tres`. How Star Platinum was built is in `pipeline/jotaro/`; reusing that for a second Stand has not been checked.
7. Run the content check and `python3 tools/anim/ready_check.py josuke`, then film a short strip of each move and look at it.

The repo's own estimate for one hero through this route is about 3 hours, mostly waiting for the computer.

**After Josuke:** DIO with The World is the next best (both models and both animation files are here). Then Giorno, Jolyne and Joseph.
