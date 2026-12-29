# Flame Reaver: why he doesn't look good yet, and what to build

> **Read this first.** The owner keeps him as the golden battle's boss (27 December 2026) and said the day before that he "REALLY doesn't look good". The model is real Star Rail art; the effects, sounds and second phase around it are our own stand-ins. Job B is done: footage, effects and sounds are in `inbox/flame_reaver/` (not in git), each folder with its own list.

## What falls short, worst first

1. **Second phase:** he turns into a flat lilac cut-out with flat purple blobs on the floor, for the rest of the fight. Picture: `docs/art/captures/g60-boss-phase-change.png`. Cause: `phase_tints`, `phase_glow` and `phase_floor` in `content/skins/flame_reaver_default.tres`.
2. **Wind-up warning:** a solid red ball covers him, and the warning box sits over his health bar (`reports/ui_audit/hud/boss_1920.png`). The battle display job may have moved the box already.
3. **Fire:** blurry pale candle flames pasted over his armour (`docs/art/captures/g65-boss-arrives.png`). Star Rail has 113 effect objects and 47 effect pictures for him; none was exported. List: `~/.cache/hsr-export/fireprowler.json`.
4. **Size and contrast:** he is shorter on screen than the heroes, and dark on a black arena (`model_scale` 0.5, `body_scale` 1.6).
5. **Big move (Falling Pyre):** black frames, a tiny figure, the camera inside his armour, flames left floating (`docs/art/captures/g60-boss-big-move.png`).
6. **Other attacks:** generic rings and pillars, and he stays far back.
7. **Sound:** 15 synthesised files, no voice. The music is real.

No outline on the staff, no glow or rim settings, and the three shine tables are not used. 21 of his 39 exported clips are unused.

## Jobs

| Job | What | Needs films? |
|---|---|---|
| A | Second phase, wind-up ball, size, contrast, material (points 1, 2, 4 and the line above) | Stills only |
| B | Export his real effects and pictures; find Star Rail footage, sounds and Japanese voice | No |
| C | Put the real effects and sounds on his moves and body (after B) | Yes |
| D | Recut the big move so he is in view, or gone on purpose (first run built 28 December, see "Job D" below) | Yes |
| E | Add his sink-and-drop attack (`Skill05`) to phase 2. **The owner said yes on 27 December** | Yes |

## Jobs A and C, point by point (28 December)

"Star Rail" names the picture in `inbox/flame_reaver/footage/`. "Ours" was looked at in stills after building; how it looked before is in `flame_reaver_phase1_before.png` and `flame_reaver_phase2_before.png` in `reports/morning/2026-12-28/`. The sounds were checked by name and moment, not by ear.

| Point | Star Rail shows | Ours shows | State |
|---|---|---|---|
| Phase 1, standing | `10_ingame_battle_start`: near-black shape, long sword low, no staff, no fire, teal behind him | Near-black cloth, grey bone, long blade low with a little violet along it, no loose staff, teal behind him | done |
| Phase 2, standing | `16_ingame_red_phase_entry`: keeps his own colours, violet light round him | Keeps his own colours; thin violet edge on the body and hood, stronger violet on the blade | done |
| Wind-up warning | `13_ingame_joint_attack_warning`: warning strip below the health bar, he stays visible | Red ring on the floor and a red edge on him, box below the bar | done |
| Size | `10`, `11_ingame_demises_storm`: 1.5 to 2 times a hero | About 1.8 times | done |
| Readable on the background | `10`: bright teal behind a dark figure | Teal glow behind him | done |
| Material | `01_entrance_and_idle`: near-black cloth, pale grey bone, violet only on the blade | Near-black cloth and trousers, darker bone. The cloak lining stays near-black in `light`, `special` and `heavy`. It turned pale because the glowing edge of his phases covered thin cloth seen from the side | done; `basic` was not filmed again |
| Energy on blade and hands | `01`, `06_summon_copies_with_crescent_staff` (92 to 96 s): violet streams along the whole blade | Violet along the whole blade and at the hands, calmer in phase 1. In `light` it moves with the blade and leaves no puffs in the air | done; `basic` was not filmed again |
| Crescent staff | `06`, `08_big_move_charge_moon`: only in his hands while he uses it | Drawn only in the moves where he holds it (`mesh_shown_in` in his skin) | done |
| Cinder Reap (`basic`) | `03_attack_sweeping_ground_ring`: flat violet disc with a white-hot end, then a black one with a white edge | The same two discs across the party | done |
| Ashen Sweep (`light`) | `03`, `11`: the same discs, crossed | The same | done |
| Dirge of Embers (`special`) | `04_attack_dark_orb_and_crossing_rings`: black orb with a violet rim and a light streak, then crossing black rings with white edges | Black orb with a violet rim and a light streak, then wide thin crossing arcs with dark smoke inside | mostly done: the nearest arc is still thicker than theirs, and the smoke is a little grey at the first hit |
| Third move (`heavy`) | `05_attack_leap_and_slam`: star flash, slam, tall violet pillar with a white core, cracked floor | The same move as the big move in job D below. After its white flash comes the slam: a thin leaning white slash in a violet pillar, a violet disc sweeping round its foot | big scene: see job D; slam partly open: their foot is a bowl of thick, bright violet discs with broad pink-white edges, ours is one flatter, dimmer sweep |
| Sounds | One cast, hit and voice sound per move, from the game's own files | Named per move and moment in his skin | done |

## Job D, the big move shot by shot (28 December)

The move is Falling Pyre (`flame_reaver_heavy`). Pictures: sheet 15 is
`inbox/flame_reaver/footage/15_ingame_big_move_coliseum.jpg` (real speed), sheet 09 is
`09_big_move_cry_not_for_the_discarded.jpg` (slowed down). "Before" is what our film showed
before this job.

| Moment | Star Rail shows | Ours showed before | State |
|---|---|---|---|
| 1. Staff before the chest | From the front, seen from the thighs up, nested violet squares behind him in black space (15 at 308 s, 09 at 139 s) | He shrinks to a tiny figure in the dark | done: from the thighs up, blade and staff burn bright violet, light on his arms and hood, about ten squares running into the depth. The squares are there from the first picture, he himself about a sixth of a second later. The staff stands beside him, not before his chest (his clip) |
| 2. From the side | Close from the side, the burning blade points left, the cloak spreads right with a bright violet edge (15 at 309 s, 09 at 151.8 s) | Tiny, then cut off at the picture's edge | half done: bright and readable now, but his pose differs: the empty hand reaches right, the blade glows behind his head and points up, and the cloak hangs instead of spreading (his clip) |
| 3. Blade across the picture | From the front, the long blade runs from low left to high right (15 at 310 s, 09 at 164.5 s) | The camera is inside his coat | mostly done: he fills the picture and the blade is a bright violet beam, but it runs to the upper right only, not from the low left (his clip) |
| 4. Black slats rush past | A row of about ten black slats with violet edges, close to the camera (15 at 311 s, 09 at 173 s) | Not there | done: a long row of thin black slats close together, with pale lower ends, he stays visible below them. Theirs come closer to the camera |
| 5. The giant | He towers over the tiny team, head at the top edge, on a violet star floor inside a ring of slats, with a hooded copy on each side (15 at 312 s, 09 at 177 s) | He floats in black at half the picture's height, the team far off to the left, no slats, no copies | mostly done: blue-violet light on the floor, on him and on the two hooded, bowed copies; a ring of 120 thin slats; all four heroes stand small and readable before the left copy. Still different: our camera is closer, he and the copies are paler and greyer than theirs, and his blade covers part of the right copy for a moment |
| 6. The cross | A six-pointed violet and white star of light fills the picture (15 at 313 s) | There, but small | done: six thinner points, many fine rays, flying shards and sparks on dark violet. Theirs has a pinker edge and coloured glints |
| 7. The black hole | A black hole with a white and violet rim, shards flying (15 at 314 s, 09 at 194 s) | There | mostly done: pink-white rim that frays into violet rays, fine lines inside, light streaks around. Still different: our rim and the lines inside are too even, and theirs has much more dark debris around it |
| 8. White | The picture is fully white for a moment (15 at 315 s) | There | done: no hero shows through any more |
| 9. Back in the battle | The normal battle, nothing left over (15 at 316 s) | Grey rings and a trailing flame stay behind | done: nothing stays behind, and the white goes straight to the battle without turning grey |

The camera of this move is our own work now (`content/presentation/camera/tracks/flame_reaver_heavy.tres`),
not the recorded one: that one was made for a scene of another size and lost him. It must cut at frames
99, 168 and 202, because the clip jumps to a new pose there.

## Job E: the sink and drop in his second phase (built 29 December)

The move is `flame_reaver_drop`, shown to the player as "Sunken Star". One script writes its timing, camera and effects:
`pipeline/flame_reaver/skill05/build.py`; the moments with their times are in `shot-table.md` beside it.

- **What happens:** the floor opens and takes him, a ring marks one hero, a star opens in the sky, he hangs in it and falls onto that hero. The blow comes 3.16 s after the start, everything stands still for 0.2 s, he holds his bent knees, the marked hero is thrown off her feet and the others are pushed back. The next turn begins at about 5.7 s.
- **Numbers:** 2 times his attack on the marked hero, 1 time on each hero as well. That sits between his light and his special. In phase 2 it is picked about 2 times in 11. In phase 1 never. His other moves kept their numbers.
- **Which files belong to it:** the clips `Ani_Skill05_Pre` (sink) and `Ani_Skill05_Attack` (drop) and film `05_attack_leap_and_slam`, which shows this very drop, slowed about 5 times. The clip named only `Ani_Skill05` is another attack, and so are films 02, 07 and 13.
- **Round two (29 December):** the landing got weight (standstill, one jump of the camera with a few slow swings, bent knees held, a second deep bass, a broken floor with slabs and stones), arcs that fill the picture, a burst that stands behind the fighters, and depth in the sky.
- **Still different:** no film shows the sink or the warning, so those two are our own work around his clip.
- **Shared change:** an enemy's `path` with a `for` line is now fitted to the real distance to his target, as a hero's always was (`game/battle/cue_player.gd`). No other enemy move has such a line. And a cue can say `marked_only`: it then acts only on the hero the move was aimed at (off for every other move).

## What Star Rail's version looks like (from the footage, 27 December)

1. **Body:** a clean, near-black shape with no fire around it. What the names call fire is violet energy on his blade and hands. Ours is washed out and wrapped in orange-pink flames.
2. **Backdrop:** bright teal or blue behind him, so he reads. Ours is a black arena.
3. **Size:** 1.5 to 2 times a hero's height on screen.
4. **Attacks:** huge flat violet and black slash discs, crossing rings, a tall slam pillar. Ours are candle flames, thin pillars and plain rings.
5. **Second phase:** he keeps his colours and summons grey copies of himself. Ours turned lilac. The summoned copies are not planned: the owner agreed to the extra attack (job E), and the copies are a bigger job.

Big move: `footage/15_ingame_big_move_coliseum.jpg` (black space, violet frames, he towers over the team, violet burst, white flash).

**Not proven:** which `skillNN` file belongs to which attack; the lists mark guesses. **Missing:** one shape of the big move, about 10 pictures, one material, all shaders.

**Trap:** the game update of 23 December made the shared asset map (`hsr_map.map`) and `~/.cache/hsr-export/*.json` partly out of date. The next Star Rail export needs a new map; a fresh one for him is in `inbox/flame_reaver/effects/_map/`.
