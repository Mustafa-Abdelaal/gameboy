# Camera plan: the golden battle

> **Read this first**
> Every camera shot of the golden battle (four heroes, two small enemies, then the Flame Reaver boss), with numbers a builder can type into the `.tres` files. Written for slice G12; slices G13 (turn start, target pick, the way home) and G14 (light, heavy and enemy moves) build it, G27 builds the ultimate part.
> The owner picked idle shot A (`idle_shoulder_a.tres`) because it leaves room for big or oddly shaped models. Everything below starts from it and keeps that room.

## Words used here

- **Shot**: a resting framing, a `CameraShot` file in `content/presentation/camera/`. The camera glides into it and stays.
- **Move**: a short scripted camera path, a `CameraMove` file in `content/presentation/camera/moves/`, made of keys (`CameraKey`). A `camera_move` cue in a move timeline starts it.
- **Glide**: the camera travels to the new framing. **Cut**: it jumps there in one frame.
- **The line**: the imaginary line from the hero to who they hit. Staying on one side of it keeps the hero on the left of the screen and the enemy on the right; crossing it flips them and confuses the eye.
- **Units**: distances in metres, angles in degrees, `fov` is the vertical field of view in degrees (Godot's default), `blend_time` in seconds. Key `frame`s count at the move's `fps` (30 here) from the moment the cue fires. Cue `frame`s count from the hit's contact at the timeline's fps (30 for normal moves, 100 for the ultimate), negative means before the blow.
- **Size scale `s`**: how big the framed fighter is next to a normal hero, see rule 4.

## Why the camera feels stiff today

**1. Two camera heights that don't match.** The idle shot stands low over the hero's shoulder (`content/presentation/camera/idle_shoulder_a.tres:8`, height 1.5 m, look_height 1.3), but every action shot stands high (`attack_track.tres:8`, height 3.4 m, look_height -0.5 at line 11; `contact_punch`, `target_pick`, `enemy_turn`, `actor_idle` the same). So every action starts with a 1.9 m crane jump up (`game/battle/battle.gd:2359` blends to `attack_track` the moment the action starts), and every move ends by gliding to `actor_idle` (`content/presentation/timelines/light_melee.tres:110`, same in the other four timelines), a third framing that isn't the idle one, before the next turn glides back down.
*Rule:* one family. Every shot on the hero's side is idle A plus small offsets, and every move comes home to the rig's `idle_shot`, never to a named shot.

**2. Every glide starts from a standstill and stops dead.** `_start()` in `game/battle/camera_director.gd:127-130` begins each new shot from the current pose with no speed, and most shots use `ease = 1` (quad in-out: slow start, slow stop). When shots follow each other quickly (pick a target, switch, confirm, the move starts), the camera stops and starts again each time. Between shots it holds still except a 4 cm sway.
*Rule:* glides between shots are a spring that keeps its speed when the goal changes (new ease `SPRING`, below). Only scripted moves use the fixed eases.

**3. The camera aims at empty home spots, not at bodies.** `_homes()` and `show_actor()` (`camera_director.gd:350-355` and `:370`) and the move keys (`_anchor_point`, `:457-481`) all use `home_position`. When a hero dashes about 6.9 m to the target (`lunge_fraction` 0.6 of the 11.5 m gap), the camera keeps staring at where they stood, and on the way home it doesn't follow them. Heights are fixed metres too, so a 1.5x boss gets the same framing as a minion.
*Rule:* shots follow the live body (new `track_live`), and moves anchor contact keys on the target, where the hero is going. Every framing scales with the size of who it frames (new `size_from`).

## Rules every shot follows

1. **One family.** Hero-side shots stay within: height 0.9 to 1.6 m, side +1.5 to +2.6 m, fov 31 to 40. The big crane shots (`overview`, `attack_track`, `contact_punch`, `actor_idle`) stay in the rig only because `CameraRig.REQUIRED_SHOTS` names some of them; nothing in the golden battle plays them.
2. **Glide by default, cut on purpose.** Glides use `SPRING`. Cut only when the camera would travel more than `glide_max_metres` (7.0) or turn more than `glide_max_degrees` (75), at the ultimate's first frame (hidden by the takeover wipe), at a wave start (hidden by the "WAVE" banner), and at victory.
3. **Never cross the line** during play: `side` stays positive on every hero-side and enemy-side framing. Only the ultimate takeover and victory may show faces from the front.
4. **Headroom for any size.** `s` = framed fighter's measured height / `reference_height` (1.7 m), clamped to 0.85..1.6. A shot or key scales `back`, `side`, `height`, `look_height` and `push` by `s` (uniform scale around its anchor, so a 1.5x boss looks exactly as well framed as a 1x minion). `size_from` picks whose height: `ACTOR`, `FOCUS` (the target) or `TALLEST` (the tallest of actor and targets). The top of the tallest head in frame must sit below the top HUD boxes (`content/presentation/hud_boxes.tres`).
5. **Lens moves are small.** Outside a contact punch, fov changes at most 6 degrees in one glide. Roll stays within `max_total_roll_degrees` (8). Positive roll on the hero's side, negative on the enemy's.
6. **Beats overlap.** The camera starts home on the last hit + 15 frames (0.5 s) while the number still floats, not after the hero arrives.

## The resting shots

All in `content/presentation/camera/`. New fields: `ease = 6` (SPRING), `track_live`, `size_from` (see "What the code lacks").

| Shot | back | height | side | look_share | look_height | push | focus_share | roll | fov | blend_time | ease | track_live | size_from |
|---|---|---|---|---|---|---|---|---|---|---|---|---|---|
| `idle_shoulder_a` | 4.6 | 1.5 | 1.9 | 0.55 | 1.3 | 0 | 0.1 | 2 | 38 | 0.5 | SPRING | true | ACTOR |
| `target_pick` | 4.6 | 1.5 | 1.9 | 0.55 | 1.3 | 0.5 | 0.35 | 2 | 36 | 0.25 | SPRING | true | ACTOR |
| `enemy_turn` | 5.0 | 1.7 | 2.2 | 0.8 | 1.4 | 0 | 0 | -2 | 36 | 0.5 | SPRING | true | ACTOR |

`idle_shoulder_a` keeps its drift (0.05 m, 0.3 degrees, 7 s). `target_pick` and `enemy_turn` get the same drift so a held pick or an enemy wind-up still breathes. The old numbers of these three shots are replaced; the other shots stay as they are.

## The moments

Key tables: anchor / look_at use the `CameraKey.Anchor` names. "-" under look_share means anchor and look_at are the same point, so the share does nothing. All moves: `fps = 30`. Each key also gets `size_from` as listed.

### Turn start (a hero's turn)
- **Start frame:** wherever the camera is (the last move's end, the enemy turn, the previous hero's idle). **End frame:** `idle_shoulder_a` behind the new hero, enemies across the right two thirds.
- **Movement:** spring glide, settles in 0.5 s, keeps any speed it already had. Sideways between party slots (about 2.1 m), so it reads as a slide along the line of heroes.
- **Eye follows:** the new hero's back and head, then the enemies. **Cut or glide:** glide (cut only past the rule 2 limits).
- **Hook:** `battle.gd` TURN_STARTED (around line 1134) already calls `show_turn`; no change beyond the shot file.

### Picking a target
- **Start:** idle A. **End:** `target_pick`, the look slides 35% toward the picked enemy and the camera pushes 0.5 m along the view, fov 38 to 36.
- **Movement:** spring, settles in 0.25 s. Switching targets retargets the same spring, so it never stops between enemies. Cancel glides back to idle A (0.5 s).
- **Eye follows:** the target bracket. **Action start:** confirming keeps `target_pick` (no new shot), the move's own camera cue takes over. `_stage_action` (`battle.gd:2359`) changes from `attack_track` to `target_pick` for heroes and `enemy_turn` for enemies.

### Basic attack (move `basic_strike`, cue `camera_move` at frame -6, scope MOVE)
Timeline `basic_melee.tres`: travel at -6, contact at 0. The camera rushes forward with the hero's dash, so the hero stays put on screen while the floor streams past, then a small punch at contact.

| key | frame | anchor / look_at | back | side | height | look_share | look_height | roll | fov | path, ease | size_from |
|---|---|---|---|---|---|---|---|---|---|---|---|
| 0 | 6 | TARGET / TARGET | 8.4 | 2.1 | 1.45 | - | 1.1 | 2 | 37 | LINE, CUBIC_OUT | TALLEST |
| 1 | 8 | TARGET / TARGET | 8.0 | 2.1 | 1.45 | - | 1.1 | 3 | 35 | LINE, EXPO_OUT | TALLEST |
| 2 | 20 | TARGET / TARGET | 8.3 | 2.2 | 1.45 | - | 1.1 | 2 | 36 | LINE, SINE_IN_OUT | TALLEST |

- **Length:** 0.67 s, `return_shot` empty (holds key 2 with sway). **Eye follows:** the hero in the left foreground (about 16 degrees left of centre), the target centred. **Way home:** the timeline's LAST_HIT cue at +15 becomes `camera_shot` named `idle` (the rig's idle shot), spring glide following the hero as they walk back.
- In `basic_melee.tres`, `whip_pan` is replaced by `basic_strike` and the contact `contact_punch` cue is removed (a `camera_shot` cue cancels a running move).

### Light attack (move `light_strike`, cue at -6, scope MOVE)
Same path as basic, a stronger punch: the target fills more of the frame and the tilt kicks.

| key | frame | anchor / look_at | back | side | height | look_share | look_height | roll | fov | path, ease | size_from |
|---|---|---|---|---|---|---|---|---|---|---|---|
| 0 | 6 | TARGET / TARGET | 8.0 | 2.0 | 1.4 | - | 1.1 | 3 | 36 | LINE, CUBIC_OUT | TALLEST |
| 1 | 9 | TARGET / TARGET | 7.4 | 2.0 | 1.4 | - | 1.1 | 5 | 33 | LINE, EXPO_OUT | TALLEST |
| 2 | 20 | TARGET / TARGET | 7.8 | 2.2 | 1.4 | - | 1.1 | 3 | 35 | LINE, SINE_IN_OUT | TALLEST |

- `light_melee.tres`: replace the -6 `attack_track` cue with this move, delete the EACH_HIT `contact_punch` cue, rename the +15 LAST_HIT cue to `idle`. A multi-hit light holds key 2 (with sway and the per-hit shake) until the last hit + 15.

### Heavy attack (move `heavy_strike`, cue at -12, scope MOVE)
A breath in, then the blow: the camera first eases back and down while the hero winds up, then drives in low with a hard tilt, then slowly circles while the target is thrown back.

| key | frame | anchor / look_at | back | side | height | look_share | look_height | roll | fov | path, ease | size_from |
|---|---|---|---|---|---|---|---|---|---|---|---|
| 0 | 6 | ACTOR / TARGET | 5.4 | 2.1 | 1.1 | 0.5 | 1.4 | 0 | 40 | LINE, SINE_IN_OUT | ACTOR |
| 1 | 12 | TARGET / TARGET | 7.2 | 1.8 | 0.9 | - | 1.2 | 7 | 31 | LINE, EXPO_OUT | TALLEST |
| 2 | 32 | TARGET / TARGET | 7.9 | 2.6 | 1.0 | - | 1.2 | 4 | 34 | ORBIT, SINE_IN_OUT | TALLEST |

- **Length:** 1.07 s. **Eye follows:** the hero's wind-up, then the contact point, then the target flying back. `heavy_melee.tres`: same cue edits as light, but the move cue sits at -12 (start of the wind-up beat).

### Ranged versions (moves `light_shot` and `heavy_shot`)
The hero doesn't dash, so the camera stays behind them and leans the look down the shot's path. Same cue frames and cue edits as the melee versions, in `light_projectile.tres` and `heavy_projectile.tres`.

| move, key | frame | anchor / look_at | back | side | height | look_share | look_height | roll | fov | path, ease | size_from |
|---|---|---|---|---|---|---|---|---|---|---|---|
| light_shot 0 | 6 | ACTOR / TARGET | 3.4 | 1.6 | 1.35 | 0.75 | 1.2 | 3 | 36 | LINE, CUBIC_OUT | ACTOR |
| light_shot 1 | 9 | ACTOR / TARGET | 3.1 | 1.6 | 1.35 | 0.75 | 1.2 | 4 | 34 | LINE, EXPO_OUT | ACTOR |
| light_shot 2 | 20 | ACTOR / TARGET | 3.3 | 1.7 | 1.35 | 0.8 | 1.2 | 3 | 35 | LINE, SINE_IN_OUT | ACTOR |
| heavy_shot 0 | 6 | ACTOR / TARGET | 5.2 | 2.0 | 1.1 | 0.55 | 1.4 | 0 | 40 | LINE, SINE_IN_OUT | ACTOR |
| heavy_shot 1 | 12 | ACTOR / TARGET | 3.0 | 1.5 | 0.9 | 0.85 | 1.2 | 6 | 32 | LINE, EXPO_OUT | ACTOR |
| heavy_shot 2 | 32 | ACTOR / TARGET | 3.4 | 1.9 | 1.0 | 0.85 | 1.2 | 4 | 34 | LINE, SINE_IN_OUT | ACTOR |

### Enemy turn
- **Turn start:** spring glide (0.5 s) to `enemy_turn`: behind the party (behind the hero it will hit once the action is known), looking 80% of the way to the enemy, tilted -5 degrees so the picture says "their turn". `size_from = ACTOR` (the enemy), so a boss pushes the camera back and up and stays whole in frame.
- **The attack** (move `enemy_strike`, cue at -6, scope MOVE, in the enemy timelines G19 writes): the camera sits behind the hero being hit and the enemy rushes into frame toward the lens.

| key | frame | anchor / look_at | back | side | height | look_share | look_height | roll | fov | path, ease | size_from |
|---|---|---|---|---|---|---|---|---|---|---|---|
| 0 | 6 | TARGET / ACTOR | 3.6 | 2.0 | 1.4 | 0.55 | 1.3 | -3 | 38 | LINE, CUBIC_OUT | TALLEST |
| 1 | 9 | TARGET / ACTOR | 3.2 | 2.0 | 1.4 | 0.55 | 1.3 | -5 | 35 | LINE, EXPO_OUT | TALLEST |
| 2 | 20 | TARGET / ACTOR | 3.5 | 2.1 | 1.4 | 0.55 | 1.3 | -3 | 37 | LINE, SINE_IN_OUT | TALLEST |

- `return_shot` = `enemy_turn`. **Eye follows:** the enemy's wind-up, then the hero flinching in the foreground (and their card shaking in the HUD). The whole turn stays within G19's 1.2 to 1.5 s.

### Stagger (move `stagger_hit`, played when the layers break)
Fired from LAYERS_BROKEN (`battle.gd` around line 1286), it replaces whatever move is running. Low, close, a slow circle while the enemy reels.

| key | frame | anchor / look_at | back | side | height | look_share | look_height | roll | fov | path, ease | size_from |
|---|---|---|---|---|---|---|---|---|---|---|---|
| 0 | 3 | TARGET / TARGET | 9.0 | 2.6 | 1.0 | - | 1.2 | 6 | 33 | LINE, EXPO_OUT | FOCUS |
| 1 | 36 | TARGET / TARGET | 9.6 | 3.2 | 1.1 | - | 1.2 | 4 | 35 | ORBIT, SINE_IN_OUT | FOCUS |

- `holds_camera = true`, `return_shot` = `idle`. Length 1.2 s, the same as G21's slow motion. **Eye follows:** the broken enemy.

### Kill
- **Any kill that doesn't end the wave:** no new framing; an fov kick of `kill_fov_kick` (-3) settling over `kill_fov_time` (0.35 s) on top of the running move.
- **The last enemy of a wave** (move `kill_finish`, from UNIT_DEFEATED, around `battle.gd:1302`): `holds_camera = true`, `return_shot` empty (the wave change or victory takes it).

| key | frame | anchor / look_at | back | side | height | look_share | look_height | roll | fov | path, ease | size_from |
|---|---|---|---|---|---|---|---|---|---|---|---|
| 0 | 2 | TARGET / TARGET | 9.5 | 3.0 | 0.8 | - | 1.0 | 5 | 35 | LINE, EXPO_OUT | FOCUS |
| 1 | 45 | TARGET / TARGET | 9.0 | 4.2 | 1.2 | - | 1.0 | 2 | 37 | ORBIT, SINE_IN_OUT | FOCUS |

- **Eye follows:** the body dissolving (G22). 1.5 s.

### Wave change and battle opening (move `wave_arrival`)
Replaces the `show_turn(null, false)` cut to `overview` in `_start_wave()` (`battle.gd:784`). It plays at the start of wave 1 and when the boss walks in (G33). Key 0 on frame 0 is a cut, hidden by the "WAVE" banner.

| key | frame | anchor / look_at | back | side | height | look_share | look_height | roll | fov | path, ease | size_from |
|---|---|---|---|---|---|---|---|---|---|---|---|
| 0 | 0 | PARTY_CENTRE / ENEMIES_CENTRE | 3.0 | 2.6 | 2.0 | 0.75 | 1.6 | 0 | 40 | LINE, LINEAR | TALLEST |
| 1 | 75 | PARTY_CENTRE / ENEMIES_CENTRE | 2.2 | 2.3 | 1.6 | 0.8 | 1.5 | 2 | 37 | LINE, SINE_IN_OUT | TALLEST |

- 2.5 s slow push while the enemies walk in; `return_shot` empty, the first TURN_STARTED glides to idle A. `TALLEST` here means the tallest unit on the field, so the boss sets the room.

### Victory (move `victory_pose`)
After `kill_finish` ends, a cut to the front of the party, as on Star Rail's win screen. The living heroes are moved side by side facing the camera (`victory_spacing`, `victory_step_back` in the rig; looks only), the fallen are hidden, and they play their victory clips (a skin's `victory_fx` with it). The shot starts on the hero who landed the last hit and pulls out to all of them by 1.2 s, left of the result panel, which appears 1.0 s in. Capture: `--golden --startwave=2 --autoplay=1 --endnow=<living heroes>`.

| key | frame | anchor / look_at | back | side | height | look_height | fov | path, ease | screen_place x |
|---|---|---|---|---|---|---|---|---|---|
| 0 | 0 | ACTOR / ACTOR | -3.6 | 0.35 | 1.35 | 1.2 | 30 | LINE, LINEAR | -0.12 |
| 1 | 36 | PARTY_CENTRE / PARTY_CENTRE | -5.9 | 0.45 | 1.15 | 1.0 | 30 | LINE, SINE_IN_OUT | 0.055 |

### Ultimate (G27; timeline `ultimate_template.tres` runs at 100 fps, contact at frame 169)
Today only the field of view moves (`effects_player.gd`, the `zoom` tween); G27 sets `ult_fov_zoom` to 0 in `content/presentation/vfx.tres` so it doesn't shrink every key below. Three moves, `return_shot` empty; a LAST_HIT `camera_shot` cue `idle` at +50 (0.5 s) brings it home.

| move, key | frame | anchor / look_at | back | side | height | look_share | look_height | roll | fov | path, ease | size_from |
|---|---|---|---|---|---|---|---|---|---|---|---|
| `ult_face` 0 (cue -169) | 0 | ACTOR / ACTOR | -1.7 | 0.35 | 1.55 | - | 1.5 | -3 | 26 | LINE, LINEAR | ACTOR |
| `ult_face` 1 | 15 | ACTOR / ACTOR | -1.45 | 0.35 | 1.55 | - | 1.5 | -4 | 24 | LINE, SINE_IN_OUT | ACTOR |
| `ult_sweep` 0 (cue -119) | 14 | ACTOR / ACTOR | 0.0 | 3.2 | 1.0 | - | 1.3 | 0 | 34 | ORBIT, SINE_IN_OUT | ACTOR |
| `ult_sweep` 1 | 29 | ACTOR / TARGETS_CENTRE | 3.4 | 2.2 | 0.45 | 0.3 | 1.7 | 5 | 40 | ORBIT, SINE_IN_OUT | ACTOR |
| `ult_impact` 0 (cue -22) | 4 | TARGETS_CENTRE / TARGETS_CENTRE | 9.0 | 3.0 | 1.2 | - | 1.2 | 6 | 37 | LINE, CUBIC_OUT | TALLEST |
| `ult_impact` 1 | 7 | TARGETS_CENTRE / TARGETS_CENTRE | 8.0 | 3.0 | 1.2 | - | 1.2 | 7 | 32 | LINE, EXPO_OUT | TALLEST |
| `ult_impact` 2 | 22 | TARGETS_CENTRE / TARGETS_CENTRE | 9.8 | 3.6 | 1.6 | - | 1.2 | 3 | 40 | LINE, SINE_IN_OUT | TALLEST |

- **Face** (0.5 s, the charge): cut in front of the hero, head and shoulders, slow push. Crossing the line is fine here because G26's wipe hides the cut. G28 later swaps `look_height` for a face height from the skin.
- **Sweep** (1 s, the hold): circles the hero from the front, through a side profile, to low behind them looking up at hero and enemies. Each leg turns under 120 degrees so the orbit takes the right way round.
- **Impact** (0.7 s): rushes the targets, punches on contact, then pulls wide so every target's reaction (and G30's slow motion) shows.

## What the code lacks

**For G13** (turn start, target pick, the way home):
1. `CameraShot.Ease.SPRING` (value 6): the director glides to the shot as a critically damped spring with `omega = 5.8 / blend_time` (98% settled at `blend_time`), keeping the base pose's speed when a new shot starts. `camera_shot.gd`, `camera_director.gd` (`_start`, `advance`).
2. `CameraShot.track_live: bool` (default false): while the shot is current, its context (actor, focus) is re-read every frame from the views' live `global_position`; the enemy and party centres stay on home spots so the frame doesn't swim.
3. `size_from` enum (`NONE`, `ACTOR`, `FOCUS`, `TALLEST`; default NONE) on `CameraShot` and `CameraKey`; rig fields `reference_height` (1.7), `size_scale_min` (0.85), `size_scale_max` (1.6); a `CombatantView.body_height()` that measures the model once at spawn (falls back to capsule height x `body_scale`).
4. The cue name `idle` (in `camera_shot` cues and `return_shot`) means the rig's `idle_shot`, so switching A and B never leaves stale names in timelines.
5. Rig fields `glide_max_metres` (7.0) and `glide_max_degrees` (75): past either, a glide becomes a cut.
6. `_stage_action` (`battle.gd:2359`) uses `target_pick` for heroes and `enemy_turn` for enemies instead of `attack_track`.
7. The framing test (`tests/unit/battle/test_camera_framing.gd`) adds a 1.6x enemy and a 1.15x hero and checks the head-under-HUD rule.

**For G14** (light, heavy and enemy moves, plus the event moments):
8. `_facing()` (`camera_director.gd:485-495`): for a key whose anchor and look_at are both TARGET, face from the actor to that target, not to the enemies' centre.
9. `CameraMove.holds_camera: bool`: while such a move runs, `camera_shot` cues and `show_turn` wait until it ends (stagger, kill, victory).
10. Rig fields `stagger_move`, `kill_move`, `wave_move`, `victory_move` (move names), `kill_fov_kick` (-3), `kill_fov_time` (0.35), and `battle.gd` calls at LAYERS_BROKEN, UNIT_DEFEATED, `_start_wave` and the victory branch (around line 2091). Victory shows every front-row hero.
11. The new move files above and the timeline cue edits.

**Later:** G19 adds the `enemy_strike` cue to the enemy timelines; G27 builds the three ultimate moves, their cues and the `ult_fov_zoom` change.

## How to check

`tools/move_strip.sh` strips (12 frames) of: a turn start between two heroes, a target switch, Welt's basic, light and heavy, one enemy hit, and the boss's arrival. In each strip the camera never stops between two beats, the hero stays on the left and the enemy on the right, and the boss's head stays under the top HUD boxes.

## Owner's answers (2026-12-18)

- **Who is drawn:** as in Star Rail. Only the acting hero during their own turn; the whole team outside a single hero's turn.
- **Victory:** the camera swings round to face the four heroes.
- **Enemy-turn tilt:** -5, the stronger one (owner picked it 2026-12-18 from `docs/art/captures/enemy-tilt-compare.png`).
- **Hit jolts:** stay calm; tune later by playing.
