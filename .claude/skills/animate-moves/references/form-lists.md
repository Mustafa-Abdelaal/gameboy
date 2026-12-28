# The move form: rows and allowed words

Shared by `describe-move` (fills the form) and `animate-moves` (builds from it). The checker,
`tools/anim/check_form.py`, is the judge: if it and this page disagree, the checker is right.
Real filled forms: `pipeline/*/forms/`.

## Reading the numbers

- 60 frames are one second. **Frame 0 is the main contact** (the hit, or the buff reaching the ally).
- `-32>-26` means from frame -32 to frame -26. Before the hit is minus.
- The short freeze on impact is not on this clock. The game adds it.
- The owner writes 30 frames a second. To convert: double his frame, subtract twice his contact
  frame, and after the hit also subtract the freeze.
- The game's timeline counts 30 a second: form frame divided by 2.

## Rows

The form is one fenced block that starts with ` ```form `. First these lines, all needed: `MOVE HERO
KIND TARGET SENTENCE FEEL REFERENCE MUST_READ_AS MUST_NOT WEAPON COLOUR`. `MUST_READ_AS` has at most 3
points, split by `;`.

One more line is optional: `REPEAT: yes` says this form is what a move looks like from its second use in a battle
on (the full joke plays only the first time). `wire` then writes `<hero>_<kind>_repeat` timeline and effect schedule
and fills `repeat_timelines` and `repeat_move_anims` in the skin, never the normal lines; the first use must already be
wired. Sounds are per move, so both looks share them. `watch` cannot film a repeat.

| Row | Fields, split by a vertical bar | Needed |
|---|---|---|
| `A` hero's body | frames, verb, lead, way, stance, lean, feet, speed, pose sentence, source clip | always |
| `E` other body | frames, verb, sentence | always |
| `C` contact | frame, what touches, where, kind, gap in metres, level, freeze (`-` = the level's own), effect, sound | always |
| `G` places | frame, hero x, enemy x, enemy height, hero height, in metres | always |
| `F` face | frames, expression, eyes on, head | if a face is seen |
| `H` hands | frames, right, left. Shapes only the hands of a `recipe` beat: a clip keeps its own fingers (`form` warns) | bare hands, casters |
| `P` prop | frames, name, state, place or path, size, note | if there is one |
| `K` sidekick | frames, verb, place, metres and clip, note | if the hero has a companion that acts |
| `V` effect | frames, shelf name and picks, colour role, place, size ([effects](effects.md) 3) | one or more |
| `M` camera | frames, shot, move, amount, what must be in frame | at most 4 |
| `W` surroundings | frames, what changes, note | rare |
| `T` time | frames, speed, note | slow motion only |
| `N` sound | frame, sound of content/audio/, what it is | a spoken line, or a sound on its own frame |
| `D` loose parts | frames, part (hair, coat), what it does | one or more |
| `X` exception | `hits` or `end`, the reason | only when the owner wants a light with one hit, or a basic or light that ends slowly |

Effect names, colour roles and how to mark a missing one: [effects](effects.md), section 3. **An enemy that dodges, flies, falls or gets
launched**, and a hero who leaves the ground: pick a name such as `V_LEAN` or `H_LAUNCH_HIGH` from
[two-bodies](two-bodies.md). It starts the row's sentence, and the row's verbs and frames come from there.

## Lists

- **KIND**, whole length: `basic` 1.5 to 3 s; `light`, `heavy`, `followup`, `buff` 2 to 4 s; `ultimate` 5 to 8 s
  (not for animate-moves). Guidelines: the checker only warns.
- **Lead**: R_hand, L_hand, both_hands, R_finger, L_finger, R_foot, L_foot, blade, body, head, none.
- **Way**: forward, back, up, down, left, right, up_forward, down_forward, left_forward, right_forward,
  none. Left and right are always the **character's own**.
- **Stance**: upright, bent, deep, kneel, air, lying. **Lean**: back, none, slight, lean, deep, flat.
- **Feet**: planted, step_L, step_R, run, slide, off_floor, hidden.
- **Face**: neutral, half_smile, wide_smile, grin, focused, cold, angry, pain, surprised, innocent, smug, oh, pleased, comic_pause, effort, calm_menace, relief, determined, wink. Also allowed in an F row: `blink`. (`innocent` is a big smile with eyes shut; `blink` is one slow blink. `smug` to `wink` in this list are Alice's: another hero needs the same names in their face data. `oh` is the small round mouth of a penny dropping; `pleased` a smile that lifts; `comic_pause` a blank stare that falls; `effort` a squeeze and shout; `calm_menace` low lids and a slow smirk; `relief` eyes shut, a breath, a soft smile; `determined` a quick blink, then a hard look.)
  **Eyes on**: target, hand, prop, ally, up, down, camera, closed, away, ahead.
- **Hands**: relaxed, open, claw, fist, grip, point, flick, pinch, cup, flat.
- **Prop states**: appear, grow, rattle, spin, held, fly, open, hover, lock, burst, fade.
  **Places and paths**: R_hand, L_hand, between_hands, straight, low_arc, high_arc, drift_off,
  above_target, around_target, on_target, floor, behind_hero, beside_hero,
  front_of_target, above_hero.
  `drift_off` leaves slowly and arrives fast. `beside_hero` floats next to her, on the side away from the camera:
  for a thing too big to hold (a `grow` there glides over from the hands).
  **A creature** (a prop with a skeleton, like a dragon that comes for one move) stands on the floor at these places and
  flies between them. Its size field is "times its own size" (`1` = as built), then the clip it plays:
  `1 clip Ani_Skill01 hit 32` puts frame 32 of the clip (30 a second) on the hit; `on 14` behind it puts it on form frame
  14 instead; `x1.5` plays it faster. No `clip` = it goes on with the one before. Example:
  `P | -60>-20 | blue_dragon | appear | beside_hero | 1 clip Ani_Appear | rises out of light`, then `hover` at
  `front_of_target` with the attack clip, then `fade`. Its scene: `game/battle/prop_fx/creature_prop.gd`.
- **The companion** (`K` rows): the figure that always stands at the hero's side (the skin's `companion`) does the
  hitting while the hero stands. **Verbs**: stay, go (glides), rush (faster and faster, for the attack), leap (a high arc),
  blink (gone here, back there). **Places**: home (its place at the hero's side), front_of_target, behind_target,
  above_target, between_enemies, front_of_hero, beside_hero. Fourth field: metres from the enemy if the usual distance is
  wrong, then the clip as for a creature, or `-`. Rows follow each other without a gap; the last one is `home`.
  The hero's `A` rows stay on `planted` feet with his own clip; the hit's `C` row touches with `companion`:
  `K | -40>-6 | rush | front_of_target | 0.9 clip Ani_Skill01 hit 32 | flies at the enemy, fist back`
  `K | -6>16 | stay | front_of_target | - | the blow and its follow-through`
  `K | 16>46 | go | home | - | glides back behind him`
  `C | 0 | companion | chest | hit | 0.00 | L3 | 12 | ...`. A camera key that goes with it has `follow = &"companion"`.
- **Shots**: neutral, hand, shoulder, low_wide, wide, target, face, behind, high.
  **Camera moves**: still, push, pull, follow, whip, orbit, cut, return, shake.
  The first moving `M` row picks the whole camera move of a normal attack (table: `tools/anim/camera_moves.json`).
  Thrown or cast: `hand` or `face` push = front three-quarter, then with the shot; `shoulder` = over the shoulder,
  high arc, snap to the target; `low_wide` push = low front, wide for the blast. With a weapon or fist: the same
  words film from the side. `neutral` or `behind` push = the old view from the back (hides hands and face).
  **Reaction shots** (a face that carries the idea), any kind of move, before or after the hit: `face`, with "close-up" =
  her face alone, else waist to hat, both from the front; `low_wide` with "front" = her and something big beside her,
  with "from his right side" = his pose, crown to hands (a clip that turns his chest to that side: `watch` says so);
  `wide` `cut` = the blast from far away; `target` `follow` with "cuts behind the orb, goes with it" = with the thing that flies, up to the enemy. Gaze `camera` in the `F` row turns the head to the player, in a `face` shot only. `cut` jumps there; `push` or `pull` glides. `watch` measures if the face reads.
  A row nothing fits is printed by `plan` and `wire`: change its words, never leave it.
- **Several hits** (every light, 2 to 5): one `C` row each, the first at 0, the same even gap (10 to 24), the last the
  strongest. Each has its own level, freeze and sound words, an `E` row that starts on it, and `V` rows. A prop needs a `P` row
  `lock` that ends on each hit, with `hover` between. Example: `Alice_Light_PrototypeB`. `hits` in `content/moves` must say the same number.
- **Contact kinds**: `hit`, `miss`, `give` (a buff arrives), `release` (the thing leaves the hand).
  **Where**: head, chin, chest, waist, legs, floor, body.
- **A `release` row**: "what touches" is the hand (the `strike` or `toss` row leads with it), "where" is the
  **prop's name**, and a `P` row of that prop starts `fly` on that frame.
- **A thrown prop's `hit`**: "what touches" is the prop's name, and its `P` row with state `fly` or `lock` (the
  only two that count as arriving) ends on that frame.
- **Level**: none, L1 light, L2 heavy, L3 finisher, L4 last hit of an ultimate.

## Flurry

Very fast hits, then a stop, then one big one. Without the head line every hit needs 10 frames.
- Head line `FLURRY: -48>-12`: the frames of the first and last quick hit. Only `heavy`, `followup`, `ultimate`.
- 4 or more hits, 3 to 6 frames apart, freeze field `0`, no IMPACT_DRAWING. Each still has its `C` and `E` row.
- Then 12 frames or more with no hit, then one hit at 0 with a higher level. Numbers: `move_limits.json`, "flurry".
- `wire` saves every hit's time in `content/clip_marks/<id>.tres` and warns while the kit has another hit count.

## Source clip (last field of an `A` row)

- `ready`, `settle`, `home`: leave it empty. `plan` always plays the hero's idle and ignores the field.
- `vanish`: empty. `wire` hides the hero. The hit may show late, up to 60 frames after he is back behind the enemy
  (the late wound), as long as he still stands there.
- Other verbs: a clip name, or `recipe` (poses from the gesture library), or empty so `find` chooses. A field with
  the word `recipe` in it is a recipe, also when it names a clip. "her idle" means nothing.
- A strike row's clip seconds must put the clip's own hit on frame 0. Its hit time is `contact` under `blows` in the clip's json in
  `tools/anim/index/`: start second + (frames before 0) / 60 x speed = contact. Contact 0.45, strike `-6>2`, clip 0.35-0.48, speed 0.98:
  0.35 + 6/60 x 0.98 = 0.45. The `wait` row ends before the clip starts moving down.
- Feet `planted` but `find` says the piece is "in the air" (the clip hops): take another clip.
- Write a clip with its folder and seconds: `stock/Stock_Martelo_2 0.28-0.54`. Only the hero's own clips (`HSR_...`, `Mix_...`, `Shared_...`) have no folder.
- The stop after a cut is a `hold` row with about 0.07 s of the clip, not a slow `follow` (`try` refuses slow motion).
- Palette in `V` rows: `steel` is cold white-blue (blades, fists, speed), `light` is white-gold.
- After a kick, stay in the kick's own clip until the leg is down, or the standing foot jumps.
- A recipe beat needs a gesture word in its pose sentence, for each hand that acts: [gestures](gestures.md).
  `form` prints which one it read, or `FAIL` with the two nearest.

## Words with no form word

| Owner says | Write | Built? |
|---|---|---|
| bounce | "a small bounce back" in the `strike` or `follow` pose sentence | yes, the body |
| turns away | "turned a little away" in the pose sentence | yes, a small turn only; no back to the enemy |
| snaps fingers | "snaps her fingers"; `H` rows `pinch`, then `flick` (there is no `snap` hand) | yes |
| claps, waves, shrugs, bows... | a `gesture` row with that word ([gestures](gestures.md) has all) | yes |
| spins it on a finger | `P` state `spin` on `R_hand`, `H` shape `point` | no: the spinning is game code |

**Words `wire` turns into battle cues** (it prints what it wrote, and `NOT IN THE GAME YET` for a row it cannot):

| Row | Write | The battle shows |
|---|---|---|
| `C` effect | `IMPACT_DRAWING`, with a freeze above 0 | the black and white drawing for the whole freeze, on the main hit only; blast, shake and light wait for it |
| `C` sound | "silent", with a drawing | the boom comes after the freeze |
| `W` | a colour of the effects + "light" or "glow" | that light on the floor and the bodies around the enemy ("her hand": around the hero), fading out |
| `W` | "dim", "darker", or "night", "black" for more | the arena goes darker, and comes back by the last frame |
| `D` | "pushed back", "blown", "blast", "gust" | wind on hair and cloth, away from the enemy |
| `D` | "swing", "settle", "sway" | one soft swing |
| `D` | "lift", "float", "updraft" | wind from below |
| `D` | "trails", "follows" | nothing to write: the springs do it |
| `D` | part `soot` | comic smudges on her face, gone at the row's last frame |
| `D` | part `blades`, `left blade` or `right blade`: "traced" | lines of light draw the hero's blades in the hands, then they fill in, over the length of the row; they fade when the move ends. Skins with a `traced_pair` only (Shirou, Archer) |
| `D` | the same parts: "shatters", "breaks" | the blade bursts into shards that turn to light; trace it again for a new one |
| `D` | part `shield` (or `weapon`): a hold and, if you like, an ease: "bash in" | a big weapon is steered by itself: over the frames of the row it moves into that hold and stays there until the next `shield` row, whatever the clip does with the hand; the right arm follows the grip. The last row must be "free", which gives it back to the hand. The holds are in `content/presentation/weapon_holds/<hero>.tres` (place, which way its face looks, left hand on it, standing on the floor); eases: in_out (none written), in, out, linear, cut. Skins with `weapon_holds` only (Mash) |
| `D` | part `hat`, "crooked" | her hat sits askew, straight again at the row's last frame |
| `W` | `jolt` ("strong", "weak") | the arena itself jumps, twice, and rolls out; its lamps swing |
| `N` | a frame, a sound of content/audio/, what it is | a spoken line or a sound on its own frame, for example frame -30, `alice_vo_heavy_oh`, "...Oh." (the names: `voice-lines` skill) |
| `E` | `notice` | the enemy's head follows the thing the sentence names (the hero if none) |
| `E` | `brace` | leans away before the hit and flows into the hit |

Sounds for a hero with none of his own, from `content/audio/` (`audio.tres` and `sounds/<hero>.tres`): blade `swing`, `slash`, `saber_light_hit`; wood or fist
`hit_heavy_body`, `mydei_light_hit`, `mydei_heavy_hit`, `knuckle_crack`; ground `mydei_ult_quake`, `mydei_layer_heavy_stone`; magic
`layer_lattice_ring_a`, `layer_lattice_chime`, `buff_up`. A voice line not recorded gets no `N` row: write it above the form.

**The swing sound** plays when the move starts. `wire` reads it from the last field of the `C` row `release`; else the move gets the
usual `swing` (a heavy `swing_heavy`). An `N` row comes on top of it. None wanted, or an `N` row does it: write "no swing sound" in
the last field of a `C` row.

"weak", "soft" or "strong", "bright" in a `W` or `D` row changes how much. At least 4 frames of light, 8 in the form.

## Hero verbs: allowed frames and the speed word each needs

| Verb | Frames | Speed | Verb | Frames | Speed |
|---|---|---|---|---|---|
| ready | 6-60 | any | hold | 10-90 | drift |
| draw | 6-60 | any | gesture | 12-60 | any |
| gather | 8-40 | build or ease | rise | 8-30 | rise |
| wait | 6-30 | drift | air | 4-60 | any |
| cast | 12-90 | any | hover | 12-200 | drift or ease |
| walk, run | 20-90, 16-90 | even | fall | 8-40 | fall |
| step | 10-24 | any | land | 3-12 | any |
| pounce | 6-20 | even | sheathe | 16-60 | any |
| vanish | 2-10 | even | settle | 20-60 | ease |
| strike | 3-8 | burst | home | 20-60 | ease |
| toss | 6-14 | burst or ease | follow | 6-16 | brake |

All speed words: build, burst, brake, drift, ease, even, rise, fall, freeze.

## Other body: allowed frames

- **Enemy**: stand 1-400, unaware 6-60, notice 6-30, brace 6-60, sway 8-24, duck 8-24, hop_back 11-24,
  jolt 4-30, stagger 30-90, skid 8-30, launch 12-32, hang 4-24, fly 14-40, tumble 10-40, lie 10-400,
  recover 16-70, dissolve 20-60.
- **Ally**: stand, notice, receive 8-40, power_up 20-80.

## Rules the checker applies

1. `A` rows touch end to start, with no gap. `E` rows too. Both lanes start and end together.
2. The main `hit` or `give` is at frame 0.
3. A `hit` has a gap of 0.05 m or less, and an enemy reaction row (jolt, stagger, skid, launch, fly,
   tumble) starts on that frame. Before the first hit the enemy never reacts.
4. A `miss` has a gap of 0.08 to 0.25 m and level `none`. The dodge starts 3 to 14 frames before it.
5. A `give` needs `receive` or `power_up` starting on that frame.
6. A `release` and a thrown thing's hit need their `P` rows as described under Lists.
7. The lead of the strike row is the thing that touches in the `C` row.
8. Hero and enemy travel at most 0.30 m a frame, and 0.45 in `launch`, `fly` and `tumble` rows. The hero never travels on `planted` feet.
9. No `wait` between `gather` and `strike`: a warning. Add one.
10. **Reading time** (not for `ultimate`): every new thing stays long enough to be seen, one after the other, with no fast
    camera meanwhile. Table: [timing](timing.md), first section. The `FAIL` line says which row to move to which frame;
    all rows on that side of it move along. `form` then prints `What the viewer sees`, with seconds: read it as the player would.
11. **Calm body** (not for `ultimate`): at most so many arm actions, and one arm that rests, by the hero's temper. Table:
    [timing](timing.md), "Calm body". Say in every pose sentence where the resting hand is: "right hand on her hip", "left
    hand loose by her side", "left hand on the sheath". The `FAIL` line says what to drop; the `Arms:` line counts.
