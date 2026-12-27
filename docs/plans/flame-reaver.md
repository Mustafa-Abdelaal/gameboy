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
| D | Recut the big move so he is in view, or gone on purpose | Yes |
| E | Add his sink-and-drop attack (`Skill05`) to phase 2. **The owner said yes on 27 December** | Yes |

## What Star Rail's version looks like (from the footage, 27 December)

1. **Body:** a clean, near-black shape with no fire around it. What the names call fire is violet energy on his blade and hands. Ours is washed out and wrapped in orange-pink flames.
2. **Backdrop:** bright teal or blue behind him, so he reads. Ours is a black arena.
3. **Size:** 1.5 to 2 times a hero's height on screen.
4. **Attacks:** huge flat violet and black slash discs, crossing rings, a tall slam pillar. Ours are candle flames, thin pillars and plain rings.
5. **Second phase:** he keeps his colours and summons grey copies of himself. Ours turned lilac. The summoned copies are not planned: the owner agreed to the extra attack (job E), and the copies are a bigger job.

Big move: `footage/15_ingame_big_move_coliseum.jpg` (black space, violet frames, he towers over the team, violet burst, white flash).

**Not proven:** which `skillNN` file belongs to which attack; the lists mark guesses. **Missing:** one shape of the big move, about 10 pictures, one material, all shaders.

**Trap:** the game update of 23 December made the shared asset map (`hsr_map.map`) and `~/.cache/hsr-export/*.json` partly out of date. The next Star Rail export needs a new map; a fresh one for him is in `inbox/flame_reaver/effects/_map/`.
