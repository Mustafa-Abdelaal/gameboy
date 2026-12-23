# What the game still needs for cinematic ultimates

An **ultimate** is a hero's biggest move: 5 to 8 seconds, told in several camera shots. The recipe for building
one is the skill `.claude/skills/animate-ultimate/`. This list holds what the recipe asks for and the game cannot
do yet, best buys first. Nothing here is built yet. Numbers are (untested).

**Words.** *Cue*: a line in a move's timeline file that says "at this frame, do this". *Clip*: one saved body
animation. *Prop*: a thing that is not the body, like a book. *Shader*: a small program that colours a surface.
*Grey version*: body, camera and timing only, without effects.

**Sizes.** Small: one or two files, a few lines each. Medium: one new part plus its test. Large: several parts
that must work together.

**When an entry is finished**, whoever built it writes **done** in its row and adds the exact line to put in the timeline
or schedule under "How to use the finished ones" at the bottom. The skill stops until it finds that word.

## Decide first (owner)

- **Alice's ultimate hits each enemy twice today; your text has one big hit.** `hits = 2` in
  `content/moves/alice_ultimate.tres`. My pick: 1 hit with the same total damage, because one calm stamp cannot
  land twice. It is a combat number, so nobody changes it without your yes.

## Part 1. The smallest set for Alice's ultimate

Entries 1, 2 and 6, plus the owner's answer above, are enough for the grey version. After it, the owner can already judge pictures and rhythm.

| # | What | Why it matters | Files | Size | State |
|---|---|---|---|---|---|
| 1 | **Hero path cue**: the hero floats, sinks or glides along points given per frame. Plus Alice's floating clip | she hovers 2.6 m up for most of the move; today a cue can only slide a hero toward the target and back | `game/battle/cue_player.gd`, `game/battle/combatant_view.gd`, `game/content_types/timeline_cue.gd`; the clip is made beforehand by a stronger model with the skill `animate-moves` | medium | open |
| 2 | **Speed cue**: the world at 0.2 speed for chosen frames | the held breath before the seal drops. `punch()` in `game/battle/battle_clock.gd` already slows the game; it only needs a cue | `cue_player.gd`, `timeline_cue.gd` | small | open |
| 3 | **White-gold flash instead of the impact drawing** | the game always shows the hard black and white drawing on an ultimate's last hit; her text wants a flash. The flash must pass through `flash_limiter.gd`, which protects players with epilepsy and stays unchanged | `game/battle/battle.gd` (`_wants_impact`), `cue_player.gd` | small | open |
| 4 | **Enemy path cue**: thrown back 3 m, skid, walk back | without it the biggest hit in the game moves nobody | same as 1, for the targets | medium | open |
| 5 | **Dark stage and hidden arena between two chosen frames** | the real arena must snap back at frame 68; today both last the whole move | `game/battle/takeover_stage.gd`, `game/content_types/ultimate_takeover.gd`, `game/battle/fx_schedule_player.gd` | medium | open |
| 6 | **Her smile and narrowed eyes** | the first shot is nothing but her face. Her model has face sliders; the game's face player cannot move those | `game/battle/face_player.gd`, `content/presentation/face_expressions.tres` | medium | open |
| 7 | **Storybook arena**: folding walls, book sky with stars and gold cracks, shatter | this is the idea of the move | `assets/effects/alice/ult_storybook.tscn` and its script | large | open |
| 8 | **Wax seal star** | the thing that hits | `assets/effects/alice/ult_seal.tscn` | small | open |
| 9 | **Big grimoire and turning halo** | her outline in the first shot; the small book exists (`content/presentation/alice_grimoire_look.tres`) | `assets/effects/alice/ult_grimoire.tscn` | medium | open |
| 10 | **Three ready-made effects** (floor ring, big blast, smoke afterwards) **and a crimson colour set** | useful for every hero, not only Alice. Another session is adding ready-made effects now: check first | `content/presentation/fx_presets/shock_floor.tres`, `blast.tres`, `aftermath_smoke.tres`; `fx_palettes/crimson.tres`; names in `fx_picks.tres` | medium | open |
| 11 | **Paper pages and petals** | says "book" during the explosion | `assets/effects/alice/ult_pages.tscn` | small | open |
| 12 | **Four sounds**: snap, unfolding paper, stamp with glass, falling shards | half of the weight of a hit is sound | `content/audio/audio.tres`, a row each in `docs/assets.md` | small | open |

How to make 7 to 12 for free: `.claude/skills/animate-ultimate/references/worked-example-alice-build.md`.

Order: 1, 2 and 6; grey version; owner looks; 3, 4 and 5; 10; then 7, 8, 9, 11 and 12. If the owner changes
the shots after the grey version, no art was wasted.

## Part 2. Better for every hero

| # | What | Why it matters | Files | Size | State |
|---|---|---|---|---|---|
| 13 | **Card checker and builder**: checks the shot rows, then writes the camera and timeline files | today a small model copies these by hand, the most likely place for a mistake. Biggest saving here | `tools/anim/check_form.py`, a new script in `tools/anim/` | medium | open |
| 14 | **Effects light up bodies** | a blast that leaves the hero grey looks pasted on | `game/battle/fx_schedule_player.gd`, `game/content_types/fx_schedule_entry.gd` | medium | open |
| 15 | **Hero off-centre** in the picture | today the camera always looks straight at its subject, so most shots put the hero in the middle | `game/content_types/camera_key.gd`, `game/battle/camera_director.gd` | small | open |
| 16 | **Effects break apart at their end** | our own scenes vanish in one frame | `fx_schedule_player.gd` and each scene | medium | open |
| 17 | **Camera follows a chosen body part or the enemy in flight** | today it can only follow the hero's head | `camera_director.gd` | medium | open |
| 18 | **Impact drawing at a chosen frame** and for a chosen length | lets it sit before or after the hit | `game/battle/impact_frame.gd`, `cue_player.gd` | small | open |
| 19 | **Finger curls**: pointing, open, fist as a layer over any clip | hands fill the picture in close shots | `combatant_view.gd` | medium | open |
| 20 | **Prop cue with a path**: appear, float, fly, break | today every moving prop needs its own animated scene | new part beside `fx_schedule_player.gd` | medium | open |
| 21 | **Empty world**: any hero's fight in a coloured void with lines | a cheap version of Alice's own world | `takeover_stage.gd` | medium | open |
| 22 | **Choose who is seen in each shot** | hides allies or enemies who stand in the way | `cue_player.gd`, `combatant_view.gd` | small | open |
| 23 | **Camera ease that starts slowly and ends fast** | the crash toward a face; today a cut does that job | `camera_key.gd`, `camera_director.gd` | small | open |
| 24 | **Blur that streaks out from the hit** | adds speed for a few frames; the last polish | a shader and a cue | small | open |

## Part 3. Tools for checking

| # | What | Why it matters | Files | Size | State |
|---|---|---|---|---|---|
| 25 | **Capture at 60 pictures a second** | ours makes 30, so the flash check for epilepsy safety cannot be trusted yet. Do this before the first flashy ultimate is called finished | `tools/capture_clip.sh`, `tools/move_frames.sh` | small | open |
| 26 | **Capture with one effect switched off** | the effect checker needs a picture without it to measure one effect alone | same | small | open |

## How to use the finished ones

Nothing yet.
