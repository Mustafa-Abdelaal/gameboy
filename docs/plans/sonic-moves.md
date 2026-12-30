# Sonic: beat by beat, and what the game still needs

> **Read this first.**
> - The design is `pipeline/sonic/briefs/Sonic_design.md`. A helper wrote it on the owner's order of 30 December 2026. The
>   owner has not read it yet and may change any of it.
> - Kit numbers are placeholders. The four moves are in the game data already and play rough old clips as stand-ins.
> - Nothing here is built or seen in the game yet.
>
> Words used here: a **clip** is one recorded movement of the body. A **cue** is one timed instruction in a move's script (play a
> sound, shake, move the camera); that script is the **timeline**. A **prop** is a thing a timeline puts in the scene for a
> moment, like a thrown sword. A **bone** is one movable part of the model's skeleton.
> **Slice** = one piece of game work for one helper, listed further down.

**In every move:** he grins and is never tense. Cameras stand at his height, about 0.5 m. His hands never carry the meaning,
because his head hides them. Each dash starts from a pose held for at least 0.3 s and leaves a line in the air. The spines lag
behind. No move ends with a pose for the camera, except the last beat of the ultimate.

**The ball is a second model.** Where a table says *ball*, his body is hidden and the ball model spins in its place (slice 2).

Seconds count from the main hit: -0.5 is half a second before it. The enemy stands 11.5 m away.

## Basic: Homing Attack (2.9 s, one enemy, 1 hit)

In one sentence: a hop, a ball hanging in the air, a mark that snaps shut, and one blue line down into the enemy.

| Seconds | Sonic | Face | Effect | Camera | Sound | Enemy |
|---|---|---|---|---|---|---|
| -2.30 to -1.95 | drops into a deep crouch, spines swing forward | grin, eyes on the enemy | none | low, behind his shoulder, enemy big above | shoe squeak | idle |
| -1.95 to -1.35 | springs up and forward, 3 m high, body one long line | the same | small dust ring where he left | tips up with him, no cut | jump sound | looks up |
| -1.35 to -0.45 | **ball, hangs in the air and spins** | not seen | thin blue arcs round the ball. **-1.05: a green ring round the enemy, closes on the chest until -0.55, and turns red** | cut to the side: ball top left, enemy bottom right, both in the picture | lock-on sound at -0.55 | guard up |
| -0.45 to -0.10 | ball draws back 0.4 m, away from the enemy | not seen | arcs pull tight | still | quiet | leans away |
| -0.10 to 0 | ball drops at a slant into the chest | not seen | blue ribbon from the top to the chest, stays 0.4 s | drops with him | rush | the same |
| 0 to 0.10 | **freeze** | not seen | white and blue burst, 0.9 m | small shake | one hard, round hit | folded over the ball |
| 0.10 to 0.60 | bounces up off the enemy, opens, turns over once, and is home | bored already | ribbon fades | eases back | none | staggers back two steps |

- **Our rule wins:** a basic ends 0.6 s after its hit, so he can't fly all the way home. He bounces out of the top of the
  picture and lands at home in the cut back to the battle view.
- **Body:** hop and landing are the only parts that need a new clip. Ball time is 1.35 s of 2.9.
- **Shadow skin:** red mark, black and red ball, shoe flames in place of the dust ring.
- **Look at:** `stills/basic_ball_ready_smash.jpg`, `stills/basic_hit_smash.jpg`, `stills/basic_lockon_mark.jpg`;
  `clips/ssbu_moveset.mp4` 3:34 to 3:36; `clips/generations_modern_demo.mp4` 1:14 to 1:17.

## Light: Light Speed Dash (3.6 s, one enemy, 3 hits)

In one sentence: rings appear and show the way, he turns to light, and three crossings later he is home and the rings are gone.

| Seconds | Sonic | Face | Effect | Camera | Sound | Enemy |
|---|---|---|---|---|---|---|
| -3.00 to -2.60 | drops into a runner's start, one hand on the floor | grin | none | close, at his height | shoe | idle |
| -2.60 to -1.70 | **holds it**, spines slowly rise | eyes on the first ring | violet and blue lights stream into him on thin arcs. **-2.40 to -1.80: gold rings pop up one by one, zigzag, left and right past the enemy** | cut at -2.40 to the wide side view, high enough to see the whole row. It stays there | each ring a small chime, climbing | looks at the rings, turns its head |
| -1.70 to -1.45 | whole body bright cyan | not readable | one ring of light at his feet | still | one clear high note | the same |
| -1.45 to -1.10 | crosses the enemy from left to right | not seen | blue ribbon, 3 m long; rings vanish as he takes them | still | ring sounds, quick | guard up |
| -1.10 | **hit 1**, does not stop | | blue spark at the enemy, 0.5 m | still | short hit | knocked to the right |
| -1.10 to -0.55 | turns wide round the far end, comes back right to left | | the first ribbon is still there | slow push in, 5% | ring sounds | the same |
| -0.55 | **hit 2**, does not stop | | spark, 0.6 m | still | short hit, higher | knocked to the left |
| -0.55 to 0 | turns wide at the near end, then straight at the enemy | | all of the zigzag shows once | still | ring sounds, then quiet for 0.1 s | the same |
| 0 to 0.10 | **hit 3, freeze**: stretched line through the chest | | white and gold burst, 1.1 m; the last three rings burst with it | small shake | full hit and ring crash | thrown back off its feet |
| 0.10 to 0.60 | slides into his place on both feet, idle | grin | ribbon breaks into sparkles from its start to its end | eases back | shoe slide | gets up |

- **Readable:** about 0.55 s between hits. The eye follows the ribbon and the vanishing rings, not him.
- **Body:** two poses and a slide. The dash is one held, stretched pose; the path does the rest.
- **Shadow skin:** no rings and no lights. Seven stripes of cyan bars stand on the same path; he blinks from one to the next, is
  seen for 0.1 s in each, and hits on the same three beats. Torn red and black behind him.
- **Look at:** `stills/light_charge_lights.jpg`, `stills/light_turns_cyan.jpg`, `stills/light_ribbon_flight.jpg`;
  `clips/sadx_light_speed_dash.mp4` 2:13 to 2:17; for Shadow `stills/shadow_chaos_control_colours.jpg`.

## Heavy: Spin Dash (3.9 s, one enemy, 1 hit)

In one sentence: a ball that spins on the spot and climbs in pitch until the sound stops, then one straight line through the enemy.

| Seconds | Sonic | Face | Effect | Camera | Sound | Enemy |
|---|---|---|---|---|---|---|
| -3.10 to -2.70 | looks up at the enemy, thumb across the nose | cocky | none | front, at his height | none | idle |
| -2.70 to -2.45 | drops forward into the ball | not seen | puff of dust | cut: on the floor behind him. Ball at the bottom, enemy huge above | thud | the same |
| -2.45 to -1.75 | ball spins on the spot, **first rev** | | white dust sprays out behind | still, a light tremble | rev, low | shifts its feet |
| -1.75 to -1.05 | sinks 5 cm, spins faster, **second rev** | | dust lies flat and long, blue glow comes | slow push in | rev, higher | guard up |
| -1.05 to -0.45 | leans back, pebbles jump, **third rev** | | glow turns white-blue, floor lights up | tremble grows | rev, highest | leans back |
| -0.45 to -0.25 | **stands still in the air, 5 cm up** | | dust hangs | dead still | **silence** | the same |
| -0.25 to 0 | ball goes straight ahead | | yellow line on the floor, dust wall behind it | is swept along behind him | launch | the same |
| 0 to 0.12 | **freeze**, ball in the enemy's belly | | white and yellow burst, 1.4 m, dust ring on the floor | strong shake, 2 frames of tilt | the loudest hit of the three | folded, off the floor |
| 0.12 to 0.55 | goes through, comes out behind | | the line burns out from its start | cut: from behind the enemy, low | long slide | thrown up, turns over |
| 0.55 to 0.80 | **slides backwards to a stop**, legs wide, one hand on the floor | grin | dust overtakes him | still | shoe squeak | lands on its back |

- **The difference from the basic** must be felt in the wait: 2.2 s of rev against 0.9 s of hanging.
- **If the rev feels long** in play, take out the second rev, never the silence.
- **Body:** the way into the ball and the slide need clips. The slide is his best standing pose, so hold it 0.25 s.
- **Shadow skin:** the shoes throw orange sparks in the rev, glow and line are red.
- **Look at:** `stills/heavy_rev_blue_glow.jpg`, `stills/heavy_launch_yellow_line.jpg`, `stills/heavy_hit.jpg`;
  `clips/ssbu_moveset.mp4` 4:31.6 to 4:33.

## Ultimate: Super Sonic (9.0 s, all enemies, 2 hits)

In one sentence: seven lights go into him, he comes out gold, draws a cross of light over everyone, waits with his back to them,
and goes through once more.

| Seconds | Sonic | Face | Effect | Camera | Sound | Enemies |
|---|---|---|---|---|---|---|
| splash card | | | picture of him with the emeralds, title "Super Sonic" | | voice | |
| -7.60 to -5.90 | stands relaxed, arms down | eyes shut, calm | field goes dark. **Seven emeralds light up one after another in a circle, 1.2 m round him**: green, red, blue, yellow, white, cyan, violet | starts at his feet, rises slowly to his face | one clear note for each | idle, in the dark |
| -5.90 to -5.20 | lifts off the floor, arms open a little | the same | circle turns faster and closes | slow pull back | notes run together | look up |
| -5.20 to -4.85 | hidden by the light | | **all white for 0.2 s**, gold shock ring along the floor. Under the white the gold model takes his place | still | silence, then a deep burst | shield their eyes |
| -4.85 to -4.00 | **floats, gold, spines straight up**, fists low | opens red eyes, grins | gold flames, sparks | close-up of the eyes at -4.60, then the whole figure | flames, voice | the same |
| -4.00 to -3.70 | leans forward, gone | | gold flash where he was | cut: high above the field, everyone small | crack | search for him |
| -3.70 to -2.40 | **four gold lines, one after another, 0.3 s apart**, corner to corner through all enemies | | each line stays: a gold cross on a nearly black field | still, high above | four rushes, each higher | dark shapes |
| -2.40 | **hit 1, all enemies** | | the whole cross flashes at once | shake | broad hit | staggered together |
| -2.10 to -0.90 | **hangs in the air behind them, back turned, arms crossed** | not seen, then looks over his shoulder | lines fade slowly, sparks drift | low, from in front of the enemies, him small and gold above | nearly quiet, flames only | can't move, breathe |
| -0.90 to -0.15 | turns, pulls in, flames sucked into him | grin gone, for once | dark round him | slow push to his face | rising | turn round |
| -0.15 to 0 | one gold bolt towards the camera | | bolt as wide as the picture | he goes past the lens | rush | the same |
| 0 to 0.15 | **hit 2, all enemies, freeze** | | white, then gold bursts on each enemy, shock ring | strong shake | the loudest sound he has | thrown apart |
| 0.15 to 0.90 | lands softly in his place, gold goes out from the feet up, blue | relaxed | last gold sparks | cut: his height, from the front | flames go out | fall |
| 0.90 to 1.40 | **a ring drops, he catches it without looking, flicks it away** | one eyebrow up | one gold ring | still | one ring sound | on the floor |

- **Two of three:** in the cross the camera and body rest and only the light moves; in the stop everything rests but the enemies.
- **The catch at the end needs his hand.** It is the only time in the whole kit. Arm out to the side, away from his head, or it
  won't be seen. If it doesn't read, the ring lands on the floor, spins and falls over: also fine.
- **Super Sonic skin:** already gold. No model swap, and the last beat is only the landing.
- **Shadow skin:** in place of the emeralds he takes off the four limiter rings, wrists then ankles, and each falls with a heavy ring. Then the same
  beats in pale gold and red. At the end the rings close round his wrists.
- **Look at:** `stills/ultimate_emeralds_circle.jpg`, `ultimate_golden_first_look.jpg`, `ultimate_eye_close_up.jpg`,
  `ultimate_gold_beams.jpg`, `ultimate_held_pose.jpg`; `clips/brawl_final_smash.mp4` 0:21 to 0:23.5;
  `clips/frontiers_supersonic2_grand_slam.mp4` whole; `clips/sonicx_transformations.mp4` 3:45 to 4:07; for Shadow
  `stills/shadow_rings_drop.jpg`, `stills/shadow_chaos_control.jpg`.

## Waiting

A light bounce on his feet. Now and then: arms crossed, foot tapping, a look over his shoulder. Two clips: the bounce, and the
impatient one as an idle variation (something a fighter does now and then while he waits; the game has these already).
**Look at:** `clips/frontiers_idles.mp4` 0:34 to 0:52, `clips/soniccd_outta_here.mp4`, `stills/idle_looks_back.jpg`.
Built 30 December: `custom/Sonic_Idle_Bounce` (2.4 s loop) is how he waits, and `custom/Sonic_Idle_Impatient` (6 s) plays every
7 to 14 s. Both are written by `pipeline/sonic/make_idles.gd` (shots in `pipeline/sonic/idle_shots.md`), and Super Sonic plays the
same clips. Running `tools/pipeline.sh idle sonic` again sets his idle back to the Mixamo stand-in: put the bounce back after it.

## What the game cannot do yet

| Needed | What the code does now | Smallest way to add it |
|---|---|---|
| **Ball in place of the body** (basic, heavy) | A `companion` cue can bring a second model for one move, and `hide` / `show` can hide the hero. Its verbs go along the ground or leap; not checked whether it can spin, or follow the hero's own path | Try it first with what is there: hide him, ball as companion, on his path. If it slips off his path: let `show` name a second model that hangs on his hips |
| **Gold model in the middle of a move** (ultimate) | `transform_effect.gd` changes his moves for some turns, and `changed_look.gd` his look, but neither swaps the model | The same way as the ball: hide blue under the white picture, show the Super Sonic model on the same clip, swap back at the end. One job with the ball |
| **Rings on a path that vanish one by one** (light) | A `prop` is one thing at one place, or flying | A small prop scene: a row of rings laid along points given in its data, appears one by one, each one goes at its given time |
| **Seven emeralds in a circle** (ultimate) | A prop can `appear`, `hover` and `burst` around the hero | No code: one prop scene with seven gems on a turning ring, lit up one after another by its own clip |
| **Mark that closes on the enemy** (basic) | `game/battle/target_marks.gd` draws the choosing marks, not one for a move | A flat ring effect on the target that shrinks and changes colour. No new code if an effect preset can shrink; not checked |
| **Ribbon that stays** (all four) | Weapon trails and an afterimage preset for blades exist (`fx_presets/blade_afterimage.tres`) | A trail hung on his hips with its own look. Look at the weapon trail first |
| **Spines, ears and tail that swing** | Nothing moves them. The motion plan (`docs/plans/motion-layers.md`, row MO7) has Sonic on its list | Do his row early: six chains of two bones. Plus one pose "spines up" for Super Sonic |
| Splash picture | The splash card exists; he has no picture or look file | Picture for the owner to approve, then `sonic_ult_splash_look.tres` |
| Sound of its own for each rev, ring and launch | He has none | Real sounds from the games, found by the sound helper. Nothing home-made |

## The models: what to repair first

1. **Real Shadow and Super Shadow.** The two skins with those names are rough copies of Sonic himself (details in the design file).
   Until they are replaced they stay off his list of skins.
2. ~~Nose and mouths~~ fixed 30 December for blue and Super Sonic. The rip's face pieces are unposed (the game's face animation
   places them): `pipeline/sonic/repair.py` pushes the noses back, and the model setting `model_fixes.hide` keeps the right-side
   mouth hidden (`MouthR`, a spare that can be shown instead). The two false Shadow skins have no separate mouth pieces and were
   not changed.
3. ~~A waiting pose the move tools can start from~~ done: `tools/pipeline.sh idle sonic` is accepted.

## Voices

Japanese voices with English subtitles, as for the other heroes. Sonic is Junichi Kanemaru, Shadow is Koji Yusa.
**Nobody has listened to these.** The words come from speech recognition, the times from it and from the pauses in the sound. "Sure"
says how certain the words are. The English is our own translation of the Japanese, not the text of the English games.
All files are in `inbox/Sonic/references/voice/`, times in seconds.

**Cut on 2026-12-30:** all 16 lines of the two tables below (10 Sonic, 6 Shadow), in `assets/audio/sonic/voice/`, by
`pipeline/sonic/voice/build.py`. Their data is in `content/audio/sounds/sonic.tres` and `content/audio/subtitles/sonic.tres`.
Nothing plays them yet: Sonic has no skin, moves or timelines to ask for them.
**Checked with speech recognition on 2026-12-30** (`ears.py`): 13 of the 16 cuts came back as the words in the tables, all 6 Shadow
lines among them. Three to listen to first: the splash line 「決めてやる！」 is followed by about 2 seconds of shouting in the same file;
the ring line was heard as 「また遊んであるぜ」, one sound away from what we wrote; "Ouch" (0.2 s) was not recognised. The heavy has a
pause of 0.8 s in the middle (0.98 to 1.82 s). The times of the
basic, light and other Smash lines sit in the pauses; the heavy and all Shadow cuts are rough (there are no clean pauses).

**Effect sounds:** 27 files from Sonic Adventure 2 in `assets/audio/sonic/sfx/` (`pipeline/sonic/sounds.py`). The names were picked
from the pack's file names, not by ear; lock-on is its "beep ding alert" and the flames are a stand-in of the same kind.
**Still missing:** rising pitch for the ring chimes, the emerald notes and the repeated cross rushes (one file each; only the rev has
three speeds), and any sound a person has confirmed.

| When | Line | English subtitle | File and time | Sure |
|---|---|---|---|---|
| Basic, as he lands at home | 「遅すぎだぜ」 | Too slow! | `ssbu_sonic_jp.m4a` 3.56 to 4.49 | high |
| Light, while the lights stream in | 「もたもたしてると置いてくぜ！」 | Dawdle and I'll leave you behind! | `ssbu_sonic_jp.m4a` 7.27 to 8.59 | high |
| Heavy, before he drops into the ball | 「さぁて、一気に行くぜ！」 | All right, let's do this in one go! | `sa1_sonic_jp.m4a` about 175.5 to 178.3 | good, cut points rough |
| Ultimate, splash card | 「決めてやる！」 | I'll finish this! | `ssbu_sonic_jp.m4a`, somewhere in 27.0 to 30.1 | medium: the sound there is longer than the words |
| Ultimate, gold, eyes open | 「今度は本気で行くぜ！」 | This time I'm going all out! | `sa2_sonic_jp.m4a` 658.40 to 659.85 | high |
| Ultimate, as he flicks the ring | 「また遊んでやるぜ！」 | I'll play with you again sometime! | `ssbu_sonic_jp.m4a` 14.43 to 15.52 | high |
| Battle starts, or waiting too long | 「とにかくじっとしちゃいられない！」 | Anyway, I just can't sit still! | `sa1_sonic_jp.m4a` 13.15 to 14.76 | high |
| His turn | 「カモン！」 | Come on! | `ssbu_sonic_jp.m4a` 5.67 to 6.03 | good |
| Won | 「楽勝だぜ！」 | That was easy! | `ssbu_sonic_jp.m4a` 11.24 to 12.11 | high |
| Hit | 「アウチ！」 | Ouch! | `ssbu_sonic_jp.m4a` 42.52 to 42.68, or `sa2_sonic_jp.m4a` near 583 | low |

Shadow's lines, for the Shadow skin, all from `shadow_yusa_jp.m4a`. This recording has no quiet pause around any of them, so there may be
music or noise under the voice: listen first. `sa2_shadow_jp.m4a` is a second recording; it was not transcribed.

| When | Line | English subtitle | Time | Sure |
|---|---|---|---|---|
| Basic | 「消えろ」 | Disappear. | about 50.4 to 51.0 | good |
| Light, at the first blink | 「カオスコントロール！」 | Chaos Control! | about 51.0 to 52.2 | high |
| Heavy, before the rev | 「遊びは終わりだ」 | Playtime is over. | about 49.1 to 50.0 | high |
| Ultimate, as the rings come off | 「そろそろ本気を出させてもらうよ」 | It's about time I got serious. | about 61.7 to 64.2 | high |
| Ultimate, gold | 「これが究極の力だ」 | This is the ultimate power. | about 218.7 to 221.0 | high |
| Won | 「口ほどにもない」 | All talk. | about 199.6 to 201.8 | good |

## Build order (one helper each)

| Slice | Files | Done when |
|---|---|---|
| 1. Model repair: nose, mouths, waiting pose | `pipeline/sonic/`, `assets/characters/sonic/` | Stills from front, side and close show a normal face; the move tools accept his idle |
| 2. Second model during a move (ball, gold) | companion or `show` code, `content/presentation/` | A test shows ball and gold model come, follow him, and are gone after the move, after a skip and after a broken-off move |
| 3. Spines, ears, tail | his row in the motion plan | They lag in a dash, settle after a stop, and stand up in the Super pose |
| 4. Effects: rings on a path, emeralds, closing mark, ribbon | `content/presentation/`, `assets/effects/sonic/` | Each one seen alone in the effect viewer beside its still |
| 5. Voices and sounds | `content/audio/sounds/sonic.tres`, `content/audio/subtitles/sonic.tres`, `assets/audio/sonic/` | Lines from the table cut and heard by a person; real game sounds for rev, launch, ring, lock-on, Super |
| 6. Waiting clips | his skin | Bounce and impatient variation play |
| 7. Heavy | move form, clip, timeline | Film beside the reference; the wait and the blow can both be felt |
| 8. Basic | the same | the same; put next to the heavy, nobody mixes them up |
| 9. Light | the same | the zigzag can be drawn on paper after one look |
| 10. Ultimate with splash picture | the same, with a shot card | the change of model is not seen |
| 11. Real Shadow | models, two skins, colours of the effects | Shadow looks like Shadow, and his four moves wear his colours |

What waits for what: 1 goes first. 2, 3, 4 and 5 can run side by side. The heavy needs 2 and is the best first move, because the
ball carries it. The light needs 4 but not 2, so it can go before 2 is done. The ultimate needs 2, 3 and 4. Slice 11 can be done
whenever the models are found.

## Decided

- **Light is the ring dash, not the Phantom Rush** of *Sonic Frontiers*: that is a flurry, and other heroes have those.
- **No light-speed attack on everybody**: in *Sonic Adventure* it hits all enemies near him. That is now the gold cross in the ultimate.
- **No ring rule.** Rings are only looks; a second supply would be new battle rules.
- **Super Sonic lasts only for the ultimate**, not for some turns, so the numbers stay as simple as for the others.
- **He is a rider.** The class table has it and no hero uses it yet. One word in `content/characters/sonic.tres`.
- **The two false Shadow skins are not on his list.** Their files are untouched.
- **Ultimate hits twice** (cross, last pass), one part and two parts of the damage.

## Questions for the owner

1. **May a helper look for a real Shadow and Super Shadow model?** What we have is a rough Sonic with that name. If you say
   nothing: yes, and the two false skins stay hidden until then.
2. **Is the falling ring at the end right for you?** It makes the end of the ultimate a small joke in place of a big pose. If
   you say nothing, it stays.
