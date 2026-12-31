# Kurama: the build plan

> **Read this first.**
> - **Source:** `pipeline/kurama/briefs/Kurama_design.md`, written by a helper on the owner's order of 30 December 2026. The
>   owner may change any of it.
> - **Built so far:** his hero file and four moves with placeholder numbers. **He has no body in the game yet:** a golden capsule stands
>   in for him until the model is ready (queue row M15).
> - **Pictures and films:** `inbox/kurama/references/`; its `NOTES.md` says what is where and how sure we are.
> - **The idea:** how much of himself does he bother with? One tail, one hand, one gulp, and then all of him.

Times are seconds from the main hit (0.00). Enemies stand about 11.5 m away. He never walks to them.

## The kit in our game

| Button | Name | Who it hits | Hits | Length | Stand-in today |
|---|---|---|---|---|---|
| Basic (gains 1 skill point) | One Tail | one | 1 | 2.3 s | capsule leans, no clip |
| Light (costs 1) | One Hand | one | 5, last one hardest | 2.6 s | same |
| Heavy (costs 1) | Swallowed Tailed Beast Ball | one | 1 | 4.4 s | same |
| Ultimate | Six Paths: Ultra-Big Ball Rasenshuriken | all | 3, last one hardest | 9.0 s | same |

He is Fire and Wind, class Avenger (like Madara: both are built on hatred), and deals magical damage.

## His body

The model is one closed surface with no **skeleton** (the bones inside that make it move). Balls, hands, tails and heads are all grown together. So
what M15 builds decides which moves work.

### What M15 has to deliver

| Part | Bones | Why |
|---|---|---|
| Hips, two spine bones, chest | 4 | leaning, breathing, turning away |
| Belly | 1 | swells in the heavy |
| Three necks, three heads | 6 | the side heads sleep, wake and droop |
| One jaw, middle head only | 1 | the gulp and the roar. The side jaws stay half open as modelled |
| **One pair of arms that moves fully** (shoulder, upper arm, forearm, hand, one thumb, one bone for all fingers together) | 12 | arms crossed, chin on hand, hand into the ground, fist bump |
| **Four simple arms** (upper arm, forearm, hand; fingers stay as modelled) | 12 | only rise and hold in the ultimate, and rest at his sides otherwise |
| Two legs, four bones each | 8 | a fox leg has one more bend than a human one; they only carry weight |
| Nine tails, three bones each | 27 | swing by themselves as **spring chains** (bones that lag behind the body like a rope), the way skirts already do in `skirt_physics` |

That is about 71 bones, and only about 20 of them have to be moved by hand in most moves.

- **Cut both balls off the model** and save each as its own small scene. They have to appear, spin and fly. Close the holes left in the palms.
- **All three hands on the black ball's side touch it, and at least one on the gold side does** (`stills/model_ball_hands.png`). Check all six palms after the cut.
- **Repaint two mistakes:** a tiny extra fox face in the middle of the chest, under the neck (`stills/model_heads_low.png`), and stray orange
  and black marks on the black ball and one forearm.
- **Triangles:** the light file `kurama_godot.glb` (99,999) is the one to use. The full one has 2 million.
- **Clips he needs, about ten:** waiting, tail, hand, gulp, ultimate in four parts (rise, hold, throw, turn away), hurt, defeated, victory. Ready-made
  human clips won't fit three heads, six arms and fox legs, so they are made by hand. They are slow, simple poses, which keeps that possible.

### What the model does not allow

- **No eyelids.** The eyes are painted white. A sleeping head must be shown by hanging down; its eyes stay open. If that looks wrong in the first stills,
  paint closed eyes as a second face picture for the side heads.
- **No separate fingers** on five or more of the hands. The finger flick is done by the big golden hands, which are their own model.
- **No walking or running.** Nothing here asks for it.
- **The mouth may tear or stretch** when it opens wide, because nobody modelled the inside for it. Test the jaw first. The way out is in the heavy, below.

### How big he is

- **About 2.6 m to the top of the heads**, one and a half times a human hero. The battle camera pulls back for tall heroes only up to 1.6 times
  (`size_scale` in `game/battle/camera_rig.gd`), so this is close to the most it can frame without a code change.
- **The real trouble is width.** At this size the spread tails measure 3.4 m, and teammates stand 2.1 m apart. So outside the ultimate the tails are
  folded up behind his back, and he stands 0.8 m behind the row (`stand_forward = -0.8` in his skin; needs no code).
- **He looks bigger than he is** because of the camera: low shots from the enemy's side, and in the ultimate a camera on the floor. The great tail and
  the golden hands are separate models at any size we like, so the moves feel huge even if he is not.
- **What each move relies on:** basic the tail and the camera; light the hands and the camera; heavy his own head and belly plus the beam; ultimate
  his own pose plus light and camera. **The heavy is the only one that asks a lot of his body.**

## What the game cannot do today

A **cue** is a line in a move's timetable that makes something happen at a set moment. A **prop** is a small extra model a cue can show. Most of what he needs exists.

| Needed | Where in the code | Smallest way |
|---|---|---|
| Great tail falling on the enemy | props with their own clips: `game/battle/prop_fx/creature_prop.gd` | no code: one tail cut from the model with 5 bones and one clip |
| Ring of golden hands | same | no code: one clawed forearm model, three clips (rise, punch, flick), placed five times |
| Black ball, golden ball | `prop` cue, verbs `grow`, `spin`, `fly` | no code: the two balls cut off the model |
| Beam and far dome | Welt's beam looks (`content/presentation/welt_ult_beam_look.tres`), an effect schedule that reaches to the target (`stretch_to_target`) | no code: new look files in his colours |
| Two golden copies of him | `game/battle/frozen_copy.gd`, used by the Flame Reaver | no code: a still second body in a tint |
| Black sphere that swallows light | Welt's `content/presentation/fx_schedules/welt_ultimate_hole.tres` | no code: a copy with purple edges |
| Red bars, seal and eyes | stage sets, as Madara's `madara_tengai.tscn` | no code: one new set scene |
| Side heads sleeping while the middle one acts | a clip moves the whole body | no code: draw it into each clip |
| **"Teammate line"**: a line only when Madara is in the team | `game/content_types/voice_rules.gd` picks by moment only | **shared code, small:** an optional "only if this hero is in the team" field. The same job is in Raiden Mei's plan (slice 9); do it once |
| **"Teammate look"**: head turns away from Madara | nothing | left out; the extra line carries the joke |

## Move by move

### One Tail (basic), 2.3 s

| Seconds | Body | Effect, camera, sound, enemy |
|---|---|---|
| -1.30 to -0.90 | arms stay crossed, middle head turns **away** from the enemy | camera a little lower than usual, his tails in the picture |
| -0.90 to -0.50 | one tail leaves the fan and whips straight up, out of the picture; the other eight are still | a long rising whoosh |
| -0.50 to -0.15 | not seen | **cut:** on the floor beside the enemy, looking up. A round shadow grows; the enemy lifts its head |
| -0.15 to 0.00 | | the great golden tail falls into the picture from the top edge |
| 0.00 to 0.10 | | **the hit.** Tail lies flat across the enemy; freeze; deep thud; hard shake |
| 0.10 to 0.45 | | a row of rock spikes stands up behind the enemy, one after another, away from him |
| 0.45 to 0.70 | | the tail drags off sideways, dust rolls |
| 0.70 to 1.00 | he yawns, or snorts, and the tail drops back in the fan | battle view |

- Must read: he never looks; the blow comes from straight above.
- The cut at -0.50 hides that his real tail is far too short. The tail prop is about 1.2 m thick so it covers a human enemy, and on a boss it
  lands across the shoulders.
- Reference: `clips/storm3_naruto_vs_kurama_jp.mp4` 193.5 to 198, `sheets/basic_tail_slam_storm3.jpg`.

### One Hand (light), 2.6 s

0.00 is the first punch.

| Seconds | Body | Effect, camera, sound, enemy |
|---|---|---|
| -1.10 to -0.60 | chin on one hand, the other goes down to the floor | camera at his side, near the hand |
| -0.60 to -0.40 | hand sinks to the wrist, golden light round it | stone cracks; a glowing line runs away along the floor |
| -0.40 to 0.00 | | cut to the enemy, a little above. Five golden hands burst up in a ring; the enemy looks left, right |
| 0.00, 0.16, 0.32, 0.48 | | punch from left, right, back, front. Each pushes the enemy the other way; four short thuds, each a little higher |
| 0.48 to 0.95 | one eye opens a bit wider | everything stops. The enemy sways. The fifth hand lowers itself in front of its forehead and bends one finger |
| 0.95 | | **the flick.** Sharp crack, longest freeze of the move, the enemy's head goes back and it skids |
| 0.95 to 1.50 | "hmph"; pulls his hand out and shakes the dust off | hands sink back; battle view |

- Must read: four and one. If the wait before the flick is not clear, the joke is gone.
- Reference: `clips/chakra_arms.mp4` 18.7 to 23.7, `sheets/light_chakra_arms.jpg`. **There is no film for the flick;** it is our idea.

### Swallowed Tailed Beast Ball (heavy), 4.4 s

| Seconds | Body | Effect, camera, sound, enemy |
|---|---|---|
| -3.20 to -2.30 | leans forward, jaw opens | black and white specks stream in and become a black ball before his mouth; camera in front, low; a hum that rises |
| -2.30 to -2.00 | snaps it up, head back, throat lump goes down | the hum is cut off: **gulp** |
| -2.00 to -1.40 | belly swells, knees bend | the floor cracks and sinks under him in one jolt; dust ring; camera shakes once |
| -1.40 to -0.50 | holds, cheeks full, trembling | smoke leaks between his teeth; light shines through his belly; wind and music fade to nothing |
| -0.50 to 0.00 | head comes forward, jaw drops | **silence**, then two white frames |
| 0.00 | | **the hit.** One thin white-gold beam straight through the enemy; view from the side so we see its whole length; longest freeze of his kit |
| 0.00 to 0.35 | recoils half a metre, feet dug in | rings run along the beam; the enemy is carried backwards |
| 0.35 to 0.60 | mouth shuts | nothing. A dark line smokes in the floor |
| 0.60 to 1.00 | | **far behind the enemy a white dome rises** and lights everything from behind; the boom comes 0.2 s after the light |
| 1.00 to 1.20 | burps a puff of smoke, wipes his mouth | battle view |

- Must read: he ate it. Then: quiet, line, quiet, dome. Damage is on 0.00, never on the dome.
- If the jaw stretches badly: film from behind his head from -3.20 to -2.00. We see the ball, his head snap, and the ball gone.
- The burp is ours. Reference: `clips/bijudama_ep42_jp.mp4` 0.6 to 29 shows the whole attack in one go (picture: `sheets/heavy_whole_scene.jpg`);
  `clips/nine_tails_ball.mp4` 1.8 to 8 for the specks gathering; `clips/four_tails_vs_orochimaru.mp4` for a slower look.

### Six Paths: Ultra-Big Ball Rasenshuriken (ultimate), 9.0 s

0.00 is the golden ball landing.

| Seconds | Body | Camera | World, sound, enemy |
|---|---|---|---|
| -6.00 to -4.60 | only two red eyes and teeth | still, straight on | black; huge red bars, a paper seal on them. Water drips. 「忌々しい封印だ。」 starts at -5.90 and ends as the seal catches fire |
| -4.60 to -4.20 | | pushes forward | the seal burns, the bars burst toward us in gold light |
| -4.20 to -3.60 | stands up out of the light, side heads hanging | low, in front | two golden foxes slide in from left and right and sink into him. **The side heads snap awake** |
| -3.60 to -2.60 | all six hands rise, claws spread; nine tails open like a fan | on the floor, looking up | air spins together above the left hands into a gold ball |
| -2.60 to -1.60 | full pose, **exactly as the model stands** | far away and very low | the black ball swells on the right; four white blades open on each; scream like a turbine |
| -1.60 to -0.90 | twists back, then throws himself forward | he fills the picture, three open jaws | roar; everything else goes quiet |
| -0.90 to 0.00 | | far to the side; he is small now | two streaks, gold and black, wind round each other above the enemies |
| 0.00 | | wide on the enemies | **hit 1**, gold: white rings, enemies pushed back |
| 0.35 | | same | **hit 2**, black: two frames, one half gold, one half black |
| 0.35 to 1.30 | | slowly pulls back | sound drops out. Dust, light and loose stones are sucked into a black sphere with purple edges; the enemies lean toward it |
| 1.30 | | same | **hit 3**, the hardest: the sphere bursts into a red dome that fills the sky, then white |
| 1.30 to 2.20 | | behind the row, looking at the enemies | wind and stones blow past us |
| 2.20 to 3.00 | back to the blast, arms crossed, tails folding; side heads nod off, one after the other | battle view | embers rain; far rumble |

- Must read: the bars, the heads waking, the pose, two balls, silence, white.
- **Length check:** the table runs from -6.00 to 3.00, 9.0 s. If it has to be shorter, take it from the far-off streaks, not from the silence.
- On one enemy all three hits land on it. Bosses don't move toward the sphere; only dust and stones do.
- Skipping the ultimate must still land all three hits, as for every hero.
- Reference: `clips/ashura_vs_indra_60fps.mp4` 8.8 to 25.8 and 38.3 to 64, `clips/storm4_six_paths_ultimate.mp4` 2.7 to 15,
  `clips/partners_ep329.mp4` 93 to 160 (the gate). **`stills/ultimate_opening_bars.jpg` is the opening picture almost as it should look.**

### Waiting, winning, hurt

- **Waiting:** arms crossed, tails folded, side heads hanging. Every so often one jerks awake and drops again (`idle_variations` in the skin).
- **Winning:** looks away, one fist comes out to the camera and stops. Reference: `clips/fist_bump_short.mp4` 29 to 51.
- **Hurt:** middle head jerks, tails puff up. He does not step back. **Defeated:** sits down heavily, heads sink one by one, tails go flat.

## Voice

His voice actor in Japanese is Tesshō Genda. Eleven cuts are in `inbox/kurama/references/voice/`; `NOTES.md` there says how clean and how sure each one is.
**Nobody has listened to them yet.** The words come from captions and from two runs of a speech-to-text program, so slice 8 starts with a listen.

**Slice 8, state on 30 December.** In: the seven lines below as files, sound rows, subtitles and mouth timings (`pipeline/kurama/voice/lines.md`),
five of them on his skin's battle moments; paw, tail and fire sounds reused from real game sounds already in the repo (not wired to any move);
head picture `assets/icons/kurama.png`. Missing: snort, "hmph", gulp, growl and roar (silent). Still to run: `pipeline/kurama/voice/finish.sh`
(removes the music behind `weakness_break`, `battle_won` and `ult`, transcribes the cuts, imports, content check, audio tests). He stays hidden.

| When | Line | Subtitle | File |
|---|---|---|---|
| Battle starts | 「お前は馬鹿か。わしは九尾だぞ。」 | Are you stupid? I am the Nine-Tails. | `i_am_the_nine_tails` |
| Ultimate ready | 「わしは憎しみの塊だ。」 | I am a mass of hatred. | `mass_of_hatred` |
| Enemy's weakness broken | 「いい気になるなよ。」 | Don't get cocky. | `dont_get_cocky` |
| Ultimate, behind the bars | 「忌々しい封印だ。」 | This damned seal! | `damned_seal` |
| Healed | 「寂しくなんかねえよ。」 | I wasn't lonely! | `not_lonely_short` |
| Victory, fist out | 「そう……それがお前だ。」 | Yes... that is who you are. | `that_is_you` |
| Madara in the team, battle start | 「あれはマダラよりお前の方が…そうしただけだ！」 | I only did it because I liked you better than Madara! | `better_than_madara` |

- No words in the basic, the light or the heavy. A snort, a "hmph", a gulp and a growl say more. **I found no clean recording of those, nor of the
  roar in the ultimate**, so slice 8 has to look for them. Until then these moments stay without a voice, never with a made-up one.
- One line is spoken over the ultimate, not two, so the silence after the throw stays silent.

## If the owner prefers a plain orange fox

One head, two arms, nine tails, about 40 bones. M15 becomes much easier and the arms are free for good poses.

- Basic, light and heavy stay as they are.
- The sleeping heads go. One ear that keeps twitching could do the same job.
- Ultimate: he turns gold when the bars burst, and the two golden copies **stay** beside him, each holding a ball, as in
  `clips/storm4_six_paths_ultimate.mp4` at 5.0. The six-armed pose is lost.

## Build order (one helper each)

| Slice | What | Main files | Shared battle code? | Done when |
|---|---|---|---|---|
| 0. Model (this is queue row M15) | skeleton, balls cut off, two paint mistakes | `assets/characters/kurama/`, `pipeline/kurama/` | no | stills: arms crossed, six arms up, jaw open, belly swollen, tails folded; no holes, no tears |
| 1. Body in battle | waiting, hurt, defeated, victory; size and place in the row | his skin, `content/presentation/motion/kurama.tres` | no | stills of him in the middle and at each end of a full team: no tail inside a neighbour, heads not cut off |
| 2. Props and looks | great tail, clawed hand with three clips, two balls, his gold and black beam colours | `assets/effects/kurama/`, `content/presentation/props/`, `content/presentation/` | no | stills of each beside a small and a large enemy |
| 3. Basic | clip and timetable | `pipeline/kurama/recipes/`, `content/presentation/timelines/` | no | film judged at normal speed beside the reference; the cut hides the tail change |
| 4. Light | clip, ring of hands, flick | as above | no | same; four and one can be counted with the sound off |
| 5. Heavy | clip, swallow, beam, late dome | as above | no | same; someone who doesn't know the scene says "he ate it" |
| 6. Ultimate, first half | bars, copies, heads waking, pose (-6.00 to -1.60) | timetable, one stage set, splash card | no | film of the first half; ends in the model's own pose |
| 7. Ultimate, second half | throw, two landings, sphere, dome, after (-1.60 to 3.00) | same timetable | no | whole film, on one and on three enemies; skipping still lands three hits |
| 8. Voice, sounds, menu pictures | cut the lines, subtitles, sounds, portrait | `content/audio/sounds/kurama.tres`, `content/audio/subtitles/kurama.tres`, `content/presentation/faces/kurama.tres` | no | every line plays with its subtitle, and the hero is no longer hidden |
| 9. Line for Madara | "only if this hero is in the team" | `game/content_types/voice_rules.gd` and its reader, one test | **yes, small** | the line plays with Madara there and never without him; no other hero's lines change |

0 first, then 1 and 2. After those, 3, 4 and 5 can be done in any order, but not side by side (same hero files). 6 before 7. 8 can start any time.
**If the skeleton takes long:** slice 2 doesn't need it, except the great tail and the balls, which only need cutting from the model.

## What M15 built

The model has its skeleton (71 bones) and one waiting clip. Rebuild with `tools/heavy.sh
tools/blender/run_blender.sh pipeline/kurama/build.py`; bones and poses are in
`pipeline/kurama/rig.py`. He is still hidden from the character list.

- **Bone names** (`_L` is his left): `Hips`, `Spine`, `Spine1`, `Chest`, `Belly`; middle head
  `Neck`, `Head`, `Jaw`; side heads `Neck_L`, `Head_L`, `Neck_R`, `Head_R`.
- **The arms that move fully** (front pair, black rings): `Shoulder_L`, `Arm_L`, `ForeArm_L`,
  `Hand_L`, `Fingers_L`, `Thumb_L` and the same with `_R`.
- **Simple arms:** `Arm2_`, `ForeArm2_`, `Hand2_` (upper, raised) on both sides; `Arm3_L` (his
  left, middle) and `Arm3_R` (his right, low and back), each with forearm and hand.
- **Legs:** `Thigh_`, `Shin_`, `Hock_`, `Paw_`. **Tails:** `Tail1_1` to `Tail9_3`; 1 to 3 go to his
  left (top to bottom), 4 to 6 to his right, 7 to 9 are the low back ones.
- **Balls:** `content/presentation/props/kurama_ball_gold.tscn` and `kurama_ball_black.tscn`: round
  spheres made by script (radius 0.32 m, centred), painted by `assets/props/kurama/ball.gdshader` (a
  shader is a small program that colours a surface). No move uses them yet.
- **Hands:** all six are copies of one whole hand (four fingers and a thumb), so a palm may be shown
  close up. Each hand's palm direction is in `PALMS` in `rig.py`.
- **Safe limits** (`JAW_SAFE`, `BELLY_SAFE`): open the middle jaw at most 20 degrees (looked right up to
  22), swell `Belly` to at most 1.3 times its size (still round at 1.6, but the arms get close).
- **Writing a pose:** a bone takes a direction, or `(direction, degrees)` to also turn it about itself; a
  hand takes `(direction, palm direction)`. Upper arms need the turn `ROLL_L` / `ROLL_R` (110 and -110),
  or the elbows crease.
- **Folded tails** (`TAILS_FOLDED`) are an open fan about 2.9 m wide; all nine show from the front. A
  wider fan would reach the hero in the next place (2.1 m away).
- **A move must avoid:** a ball of full size in his left upper hand with closed fingers (the claws go
  into it). Hold it a little further out.

## Decided

- Three heads and six arms at all times. Taking the extra ones off outside the ultimate would leave holes to patch, and sleeping heads are funnier.
- He stays in place in every move. One target for basic, light and heavy, everyone for the ultimate. No status effects for now.
- Golden, as the model is, not orange.
- The class Beast would suit him, but in our rules only enemies may have it.
- He has no group tag (like "ninja" or "king"), because none fits. A "Tailed beast" tag would touch the shared balance file; not worth it for one hero.
- Numbers are copied from Raiden Mei and Madara and mean nothing yet.

## Questions for the owner

1. **How big should Kurama be next to your other heroes?** In the show he is as big as a hill. In our fights he stands in a row with people. My
   pick: one and a half times a human, about 2.6 m, set a little behind the row. Bigger means the camera must be changed for every hero and he
   covers his teammates. If you don't answer, he gets 2.6 m.
2. **Should he keep three heads and six arms all the time?** In the show he has them only for the last great attack; your model always has them. My
   pick: always, with the two side heads asleep until the ultimate. The other way needs a second model with one head. If you don't answer, he
   keeps them.
