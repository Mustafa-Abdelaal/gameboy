# Archer import log (2026-12-13)

Second HSR character through `hsr-character-import`. Faster than Welt: about 25 tool calls, no look-and-fix loops.

## What was new compared with Welt
- **Bone map**: Welt's hand-fixed map worked unchanged (same HSR skeleton). A review agent checks it now, not the owner (owner rule 2026-12-13). The owner only looks at `pipeline/archer/work/inspect_renders/front.png`.
- **Body texture**: `apply_textures` found no match for `Body`; fix is `--map Body=Avatar_Archer_00_Body_Color_L.png`.
- **Dash clips**: `Ani_Skill01` flies 5 m forward and back; `Ani_MazeAttack01` 0.8 m. `root_motion: false` only removes net travel, not an out-and-back dash. New manifest list `"in_place": ["Ani_Skill01", "Ani_MazeAttack01"]` (read by `tools/anim/port_pack.py`) keeps the hips on the spot; the battle moves the hero itself.
- **Start snaps**: hips yaw jumps at 0.03 s in Hit_H, Hit_L, MazeAttack01, Skill01: trimmed 0.05.
- **Ultimate**: `Ani_Skill03` is 8.1 s; trimmed `3.4,6.6` (hits at 1.42 and 1.83 in trimmed time).
- **Coat**: the baked coat looks fine in sheets, so no spring physics was added.
- **Finding tool**: `tools/anim/hip_scan.gd` lists hips position and yaw jumps per clip.
- **Battle capture** loads the endless run (`content/endless/endless.tres`), not `sandbox.tres`. To capture a hero, swap the hero line in `endless.tres`, then restore from a copy (the file may hold other sessions' edits, so do not `git checkout` it).

## Toon look and 60 fps clips (2026-12-17)
- `python3 -I tools/pipeline/toon_setup.py archer inbox/archer/hsr_export/avatar_00/textures` copies the toon textures, sets their import settings and writes `content/presentation/toon/archer_toon.tres`; `content/skins/archer_default.tres` points at it.
- One body texture set (all UVs inside 0 to 1), so the shader needed no change. The face map is the adult male one, as for Welt (a guess).
- The 10 clips were re-imported at 60 fps with the manifest's trims, root motion and in-place lists. Fast keys on the straight line: `Ani_MazeAttack01` 74.9% before, 66.8% after; `Ani_Skill02` 57.6% to 52.2%. Hit marks did not move (same trims).
- Left out: `Model_Others.fbx` holds two knives (one per hand), a bow and a sword. They need two hands and swapping, which the skin's single weapon slot cannot do.
- Captures: `docs/research/captures/toon-archer/` (`before_*` and `after_*`).

## Open
- `ready_check`: `Ani_Skill01` FAILs on a 92 degree head bend at 0.2 s (the crouch before the dash). Looks like a stylised lunge in the sheet; the owner judges.
- Second hit mark of `Ani_MazeAttack01` (0.35) is a guess; detect_hits found one hit.
- No weapon model (swords are effects in the game), no effects.
- `tools/check_magic_numbers.sh` and two battle tests fail from the other session's uncommitted `game/battle/battle.gd`, not from Archer.
