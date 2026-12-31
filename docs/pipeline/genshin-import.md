# Genshin Impact import: how far the route goes

Proven on Raiden Shogun, game version 7.3.0, 31 December 2026 (run 1 of 2). The game folder is only read; never start the game.

## What works
The Star Rail exporter (AnimeStudio.CLI, `--game GI`) reads the game. No keys or other tools are needed.

## Words
- A **block** (`.blk`) is one of the game's packed files. A **CABMap** lists which packed file needs which others.
- A **muscle clip** is a Unity animation that stores "how far each muscle is bent" (-1 to 1), not bone turns.
- An **Avatar** (Unity's meaning) is the model's table that turns those muscle values back into bone turns.

## Steps
Raw folder: `inbox/genshin_<hero id>/` (never C:).

1. **Find the hero's in-game name.** Genshin names are `Avatar_<Girl|Lady|Boy|Male|Loli>_<weapon>_<Name>`; Raiden is
   `Avatar_Lady_Pole_Shougun`, clips `Ani_Avatar_Lady_Pole_Shougun_*`.
2. **Name list** (about 85 minutes for the 59 GB game; give it no time limit under one and a half hours):
   `HEAVY_POOL=win HEAVY_WAIT=3000 tools/heavy.sh python3 -I tools/gi/gi_export.py map 'Shougun|Shogun|Raiden' --out <raw>`
   Trap: the list only holds names matching the pattern, so put every hero you want in one pattern (`a|b|c`) and build it once.
3. **Look:** `python3 -I tools/gi/gi_export.py list --out <raw> --grep <name>`.
4. **Clips:** `gi_export.py export --out <raw> --grep '^Ani_<name>_(...)$' --types AnimationClip --sub anim` (through heavy.sh).
5. **Model:** exporting the block that holds the `Animator` alone gives bones with no body (235 KB FBX). Its meshes live in
   other blocks. `tools/gi/gi_deps.py maps/streaming.bin <block>.blk` lists them. Copy the blocks of the hero's own file
   (the ones whose chain reaches the hero's texture block; about 20 blocks, 0.6 GB) into `<raw>/blocks_model/`.
   exporter on that folder. `tools/gi/gi_model.sh <raw> <name>` does this from `<raw>/maps/model_blocks.txt`.
   **Not yet run for Raiden**, so whether it gives a body with a skin is not proven.

## Raiden's moves (chosen clips, all `Ani_Avatar_Lady_Pole_Shougun_` + name)
| Move | Clips |
|---|---|
| basic | `Attack_01`, `Attack_02`, `Attack_03` |
| light (elemental skill) | `ElementalArt_AS`, then `ElementalArt` |
| heavy (charged attack) | `ExtraAttack_AS`, `ExtraAttack` |
| ultimate (burst) | `ElementalBurst_AS`, `ElementalBurst` |
| idle / hit / defeat | `Standby`, `Hit_L`, `Death` |

`_AS` is most likely the move and the clip without it the return to standing (not checked on screen).
The burst camera was **not found**: the name list has no `...Shougun...Camera` clip for the playable character (only the boss's).

## Where the route stops today
1. **Body movement is muscle clips.** The `.anim` files hold bone curves only for hair and cloth (`+HemB...`); the body is
   278 kinds of float curves such as `Left Arm Down-Up`, plus `RootT`/`RootQ` (where the body's middle is and how it is turned).
   `tools/anim/unity_anim_to_glb.py` cannot read them.
2. **Next step: `tools/gi/muscles.py`**, which adds bone curves to each `.anim` from the hero's Avatar, then the normal route.
   - Export the Avatar from `blocks_model/`: `--types Avatar --export_type JSON`.
   - Per bone the Avatar gives `preQ`, `postQ`, `sgn`, `limit.min/max`. Angle = muscle * max (if >= 0) else -muscle * min.
     With `t = tan(angle * sgn / 2)`: `q = normalize(x=tx, y=ty+tx*tz, z=tz-tx*ty, w=1)`, local turn = `preQ * q * inverse(postQ)`.
   - Muscle to axis (x, y, z): spine, chest, neck, head = twist, left-right, front-back; upper arm and leg = twist,
     front-back (leg: in-out), down-up (leg: front-back); forearm and shin = twist, none, stretch; hand = none, in-out,
     down-up; shoulder = none, front-back, down-up; foot = none, twist, up-down.
   - Hips: pose the skeleton, take its mass-weighted middle (`m_HumanBoneMass`) and facing (from hip and shoulder points),
     then move the hips so these equal `RootT * humanScale` and `RootQ`.
3. Then: `unity_anim_to_glb.py`, a bone map for the `Bip001 ...` names (`tools/anim/bonemaps/bip001.json` is a start),
   textures (`Avatar_Lady_Pole_Shougun_Tex_*`), `tools/anim/port_pack.sh`, skin, hit marks, pictures.
