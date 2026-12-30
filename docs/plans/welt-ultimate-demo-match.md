# Welt's ultimate: match the Star Rail demo (frames, timing, effects, sound)

> **Read this first**
> 1. Goal: make Welt's ultimate look and sound like the demo video `inbox/downloaded welt assets/Gameboy Welt Ultimate demo.mp4` (real Star Rail footage, 10.6 s, 60 fps). The owner said yes on 2026-12-21 to everything below, sound included.
> 2. The effect pictures and shapes are in `assets/effects/welt/` (restored on 2026-12-21; they are the same 338 files as the inbox folder `inbox/downloaded welt assets/`). Reference stills of the demo, 8 per second and named by video time: `reports/hsr_ref/welt/ult_demo/t_<seconds>s.jpg`.
> 3. Decisions already made by the owner (do not ask again): the ultimate becomes about 11.4 s long; the two hits are shown the way the demo does (small hit during the black hole, big hit at the end); the photosensitivity gate `game/battle/flash_limiter.gd` stays and the demo's flashes are shortened to fit it; HSR assets are allowed (`CLAUDE.md`, Assets).

## Clocks

- **Video time** is what you see scrubbing the mp4. The cut-in card appears at video 0.15 s.
- **Game clock** is seconds since the ultimate starts. In our timeline the card (banner in, cue at frame -249 at 60 fps) appears at game 1.0 s. So **game = video + 0.85**.
- Timeline `welt_ultimate.tres` runs at 60 fps; its cue `frame` values count from the contact frame (frame 0 = the hit, today game 5.15 s, `contact_frame = 309`). A cue at game second `g` has frame `round((g - contact_game) * 60)`.

## Beat sheet (video time, game clock, what is on screen)

Hard cuts measured with ffmpeg: video 2.48, 3.20, 3.45, 6.25, 7.57, 9.55 s.

| # | Video | Game | On screen | Camera |
|---|---|---|---|---|---|
| 1 | 0.15-1.10 | 1.00-1.95 | Cut-in card, banner "Synthetic Black Hole" | flat card (exists) |
| 2 | 1.10-2.48 | 1.95-3.33 | Real arena, wide. Magenta glow gathers at the cane. Enemy burning in the background. | wide, level |
| 3 | 2.48-3.20 | 3.33-4.05 | Hard cut. Welt seen from far below, strongly tilted (roll about 25-35 deg). Lightning crawls over Welt and cane. Black star space behind (not the arena). Red cape. | close, low, tilted |
| 4 | 3.20-3.45 | 4.05-4.30 | Magenta burst at his hand, pink screen with red/green/blue colour fringing at the edges, flying specks | close |
| 5 | 3.45-4.90 | 4.30-5.75 | Black hole fills the screen, seen close: thick glowing magenta-white crescent at lower left, two thin white rings, rocks flying past, bright four-point flare at left, red veins inside, the enemy (yellow outline) dragged across the lower right. First small hit number ("160" crit) at about video 3.6. | close, slow push-in |
| 6 | 4.90-5.80 | 5.75-6.65 | Dive into the hole: colour split grows, radial streaks rush out, an orange-white point grows at the centre | falling in |
| 7 | 5.80-6.25 | 6.65-7.10 | Orange turns to full white with white speed shards (about 0.45 s) | none |
| 8 | 6.25-6.42 | 7.10-7.27 | Black. A white diagonal bar flashes for about 2 frames. | none |
| 9 | 6.42-7.25 | 7.27-8.10 | Dark circle with a thin magenta ring cut by a big diagonal magenta-white slash with a ragged, debris edge. Held 0.85 s, sparkle glints. | slow drift |
| 10 | 7.25-7.57 | 8.10-8.42 | Welt in purple star space, hand on face, eyes glowing white, embers | close |
| 11 | 7.57-7.80 | 8.42-8.65 | White burst with magenta spikes; arena fades back from white | |
| 12 | 7.80-9.50 | 8.65-10.35 | Arena. Welt dark and rim-lit. A red scar hangs across the sky and fades. He straightens, cane in hand (Welt's body clip, last part). | tilts up, pulls back |
| 13 | 9.50-10.55 | 10.35-11.40 | Black frame with a white diagonal, magenta-white burst with lightning, the big "551" number, UI returns | close |

Today the move is about 7.2 s on the game clock and Welt's body clip `imported/Ani_Skill03_Full` (8 s long) is cut at 6.5 s by `clip_ends` in `content/skins/welt_default.tres`. A clip `imported/Ani_Skill03_End` also exists in `pipeline/welt/clips.json`.

## Hits

`content/moves/welt_ultimate.tres`: 2 hits on every enemy. Demo: hit 1 during beat 5 (video 3.6, game 4.45), hit 2 at beat 13 (video 9.8, game 10.65). Only the timing of what is shown changes; damage numbers stay in the data. Check how the two hit times are set (`contact_frame`, `fallback_hit_gap_frames` in the timeline, hit marks in the skin) before changing.

## Which asset serves which beat (my reading of `docs/art/welt-effects-ingredients.md`; confirm by test render)

All paths under `assets/effects/welt/textures/` or `meshes/`, prefix `Eff_` left off.

- Cane glow and lightning (2, 3): meshes Model_Lighting_03_01..04; textures Lightning_03/05/07, Spark_06, Spark_07, Glow_44.
- Star space (3, 10): Aura_82 (purple nebula), Aura_83, Symbol_114 (blue stars), Noise_51.
- Hand burst (4): Glow_25, Glow_40 (four-point flare), Glow_42 (starburst), Distortion_03 (screen bend).
- Black hole (5): meshes Avatar_Welt_00_Welt_Skill03_BkackBall_01/02/03, Model_Plan_06 (flat disc), Model_Ring_17, Model_Ring_20, Sphere001; textures Glow_05 (dark ring, red band, thin outer line: the thick crescent plus thin ring), Symbol_116, Symbol_115, Line_31 (inward streaks), Symbol_72 (red veins), Spark_07, Glow_36, Object_003..008 (rocks, as cards), Trail_81, Smoke_04_1.
- Dive (6): mesh Fx_Cylinde_05_3 (tube), Model_Trail_* ribbons; textures Line_31, Mask_55, Noise_56, Trail_81, Line_18.
- Whiteout (7): Aura_87 (white shards), a full-screen white (use the existing flash route and the flash limiter).
- White diagonal bar (8): Symbol_75 (diagonal band) on mesh Model_Plan_01.
- Slash circle (9): meshes Model_Trail_12, Model_Trail_16, Model_Ring_17; textures Trail_99, Mask_49 (ragged edge), Streak_08, Noise_17 (erode).
- Red scar (12): Model_Trail_12 ribbon, Trail_99, Mask_53/54 (red streak).
- Final burst (13): meshes Model_Player_M_Skill03_002..004 (bolts); textures Lightning_07, Glow_40, Streak_08, Star_01, Glow_25.

## What the engine cannot do yet (to build)

1. **Colour split** (red/green/blue shifted copies of the screen). Nothing in `game/` does it. Add it to `game/battle/gravity_fx_lens.gdshader` as a data-driven strength, or a small new screen shader.
2. **Scrolling textures** on effect layers (the dive's streaks). `SceneFxLayer` (`game/content_types/scene_fx_layer.gd`) has no scroll. Add a scroll setting to the mask shader (`game/battle/scene_fx_mask.gdshaderinc`) or build the dive from stretched shapes.
3. **Star space behind Welt** for beats 3 and 10 (today the starfield is attached to the enemies). The `fx_schedule` entry has `attach` CAMERA, which can hold a backdrop card behind everything.
4. Camera cuts and tilts: authored by hand from the beat sheet (`content/presentation/camera/moves/`, copy the style of `welt_ult_sweep.tres`). Star Rail's own camera clip only covers 1 s.

## Rules for every job

- Every look and timing number lives in a `.tres` under `content/` (project rule in `CLAUDE.md`). New shaders are fine; new numbers in `.gd` are not (use `# tune-ok` only for non-gameplay constants).
- Combat rules and damage numbers do not change.
- Invisible capture only (`docs/testing.md`, `tools/move_strip.sh`, `tools/move_video.sh`). Never open a Godot window. One Godot run at a time.
- Compare each beat with the stills in `reports/hsr_ref/welt/ult_demo/` and fix the differences. Purple, magenta and black are the colours; gold only on the number.
- Run `tools/verify.sh` (must print `RESULT: PASSED`) before reporting. Do not commit; the coordinator commits.
- Every third-party asset (including sound taken from the demo) gets a row in `docs/assets/welt.md`.

## Jobs, in order

1. Retime: timeline, clip ends, hit timing, camera shots. 2. Sound from the demo (in parallel with 1). 3. Effects for beats 2-5 (cane glow, star space, hand burst, new black hole). 4. Effects for beats 6-8 plus the colour split. 5. Effects for beats 9-13. 6. Final review and a full-move strip against the demo.

## Shot table, 28 December (queue item A3, run 1)

The 18 differences found on 26 December, sorted by how much each one shows. First the shots and where
Welt stands in the picture, then background and light, then effects. Times are the demo's seconds; ours
is 0.85 s later. "Head at 22 / 15" means 22% from the left edge and 15% from the top edge.
State: open, partly (made better on 26 December, still different), closed.

### Shots and framing

| Point | State | The film shows | Ours shows | Ours will show | After run 2 |
|---|---|---|---|---|---|
| 14 First arena shot (1.10-2.48) | open | Seen from behind his right side, thighs up, head at 22 / 15, face in profile, the enemy at 50-60% across | Exactly from behind, waist up, head at 27% | Camera moved round to his side, further back, head pinned at 22 / 15 | Better: head at about 23 / 11 (film 22 / 15), enemy at 64%, night darker. Still seen from behind, not from his side. At 1.2 our name card still shows him from the front, because the owner decided its length |
| 9 Casting shot (2.48-3.20) | open | Very close, from below, strongly tilted, head at 70 / 8 and cut by the edge, hand at 58 / 40, cane from the lower left corner, body cut at the thigh, dark red coat | Whole upper body to the thigh, smaller, pale pink coat | Camera closer and lower, more tilt, head pinned at 70 / 8, dark red light | Better: black star space, thin lightning, dark red coat. Still open: his body turns the other way and the cane points down to the right, as his body clip has it; the head is not cut by the edge |
| 13 Hand on the face (7.25-7.57) | open | Almost black figure, big head at 22 / 28, only the glasses glow, dark violet space with small red motes | Bright lilac coat and skin, red and blue star clouds | Same place in the picture, almost no light on him, dark violet space | Closed: nearly black figure, glowing glasses, dim space with motes, cut at the film's moment. The head sits a little higher and further left |
| 6 Black hole (3.45-4.90) | open | Bigger than the screen and off centre: inner circle at 66 / 24 running off the top, thin crescent from a flare at 31 / 23 to the bottom at 63 / 87, red lightning arcs | One whole ring, a thick white-pink crescent, red veins and white ticks in the middle | The film's sizes and places, thin crescent, no ticks, a few red arcs | Closed: sizes and places of the film, broken thin ring, crescent from the flare, black middle with three red arcs. The ring is more evenly dashed than in the film |
| 7 Enemy pulled in (3.6-5.1) | open | An enemy drawn in yellow lines at 87 / 67, lower right | Nothing | A yellow-lined figure at the same place, pulled inwards | Better: strong yellow at the right place, but shapeless pieces, not a readable enemy |
| 8 Rocks (3.8-4.9) | open | Many small rocks crowding the lower edge | Few large dark ones | More and smaller, along the lower edge | Closed: a crowd of dark rocks along the lower edge and over the ring |

### Background and light

| Point | State | The film shows | Ours shows | Ours will show | After run 2 |
|---|---|---|---|---|---|
| 1 Arena colour | open | Neutral dark night, dark blue sky, his coat grey-white | Everything violet and pink | A neutral dark night light; his coat keeps its colours | Better: dark and his coat is grey-white; the sky is still more violet than the film's blue |
| 17 Opening | open | The arena simply darkens into the card | A black band with a purple edge wipes across | No band, only the darkening | Closed: the arena only darkens into the card |

### Effects

| Point | State | The film shows | Ours shows | Ours will show | After run 2 |
|---|---|---|---|---|---|
| 10 Lightning (2.5-3.2) | open | Thick, branching, magenta-white, across the whole picture | Few thin short lines | Bolts two to three times as large that live longer | Closed: few long, branching magenta lines from the hand. Ours reach more evenly to all sides |
| 11 Hand burst (3.20-3.45) | open | White with blurred magenta rays and colour fringes, then hot pink-red | Flat pink | White first, then hot pink with rays and stronger colour split | Better: crisp magenta star on a dark round shape, hot pink edge on the left only; he stays visible behind it. At 3.45 his hand no longer glows, in the film it does |
| 15 Cane glow (1.2-2.4) | open | A long magenta sweep of light, low on the left | Faint pink specks | A long bright sweep in the same place | Better: a wide pink glow low on the left, softer than the film's sharp sweep |
| 12 Slash (6.42-7.25) | partly | Curved blade with a ragged grainy strip under it | Straight, smooth and pale | Torn, darker underside with many dark flecks | Better: same place, ring and dark flecks. The underside is a smooth pink blade, not grainy violet, and it starts about 0.08 s late |
| 5 Bar on black (6.30-6.42) | open | Pure white, thin, both ends visible | Grey, twice as wide, runs off the picture | Pure white, half as wide, both ends inside | Better: white with both ends visible, still thicker than the film's sliver |
| 2, 3 Dive (4.9-5.8) | partly | Dense streaks, torn flame pouring up and right | Round ball of fire, thin streaks | Run 2 | Closed: small light at 66 / 24 that grows into a white flame to the upper right, streaks, colour split, ring piece and yellow enemy flying past. The flame's edge is smoother than the film's |
| 4 Whiteout (5.8-6.25) | partly | Bright white with orange rays | Close, a little grey | Run 2 | Closed: clean white with orange streaks |
| 16 First number | open | 160 at the lower right, by the enemy | 176, left of the middle | Run 2: the numbers are placed by shared code | Open: 176 stands on the ring's right side. Shared code places the numbers for every hero, so it was not changed |
| 18 Splash card | partly | Small dark red ribbons | Larger, redder lightning | Run 2 | Better: the lightning is smaller and darker |
