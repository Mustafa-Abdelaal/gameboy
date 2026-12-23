# D06: Sound and voice timed to movement

> **Read this first**
> 1. **The answer:** start each sound on a body event, so its loudest moment lands where the eye expects it. The attack shout starts on clip frame 1. The whoosh starts so that its loudest point lands on the weapon hand's top speed, 1 to 5 frames before contact. The impact sound, and the target's grunt on a heavy hit, start on the contact frame. A light-hit grunt starts 6 frames after contact. Steps start on the frame a foot lands, and a death sound on the death clip's frame 0.
> 2. **How sure:** high for the shout, impact, grunt and death frames. They come from Star Rail's own animation sound tables (363 basics and skills, 247 monster files) and from measuring the repo's own Star Rail sound files. Medium for the whoosh rule: it is measured on our files and our clips, but Star Rail bakes most whooshes into one sound file per move, so its tables give few whoosh frames. Low for steps, which no source times in frames beyond "when the foot lands".
> 3. **Try first:** stop playing the swing whoosh when the move starts (`battle.gd` `_sfx_swing`, called at line 1479) and play it from the move timeline instead. Run `python3 -I docs/research/animation/results/D06-scripts/sound_cues.py <char> <clip>` to get the frame. Today the default light whoosh peaks about 19 clip frames (0.32 s) before a sword hit, which is past the point where people notice sound that comes early.

Research for brief [`D06-sound-and-voice-sync.md`](../D06-sound-and-voice-sync.md). Written 2026-12-23 against repo `main` at `d77c3d5`. All web sources and data were read on 2026-12-23 unless another date is given.

Every claim carries a mark:

- **verified**: I read the original source (game data files, the repo's code and sound files, the Godot 4.8 class reference, a standard), or measured or ran it myself.
- **reported**: someone else says so, for example a blog post by a sound designer.
- **guess**: my judgement, with the reason given.

Nothing in the game was changed. All tests ran in Python on copies of data, outside the game. Godot was not run: no Godot binary is on this machine, and downloading one needs the owner's yes. Scripts and their output are in [`D06-scripts/`](D06-scripts/).

---

## Words used here

| Word | Meaning |
|---|---|
| **Clip frame** | One frame of an animation at 60 a second. Every number in this report is in clip frames unless it says "timeline frame". |
| **Timeline frame** | One frame of a move timeline (`content/presentation/timelines/*.tres`). Timelines run at **30 a second**, so one timeline frame is two clip frames. Frame 0 is contact. Negative numbers are before it. |
| **Contact** | The frame the blow lands. In the game it is the clip's hit mark (`content/clip_marks/<char>.tres`). |
| **Top speed** | The clip frame where the weapon hand moves fastest, just before contact. Found with the D05 forward-kinematics reader. |
| **Fast part** | The frames where the weapon hand moves faster than a quarter of its top speed (the A06 and D05 measure). |
| **Hit-stop** | The short freeze on contact. In this game it freezes only the two bodies; sound and the timeline clock keep running. Light 6 clip frames, heavy 12, crit 16, kill 20 (D05, from `feedback.tres`). |
| **Whoosh** | The air sound of a swing. In the repo: `swing` and `swing_heavy` in `content/audio/audio.tres`, files in `assets/audio/sfx/swoosh/`. |
| **Impact** | The sound of the blow landing (`hit_light`, `hit_heavy`, a skin's own hit sound, the effect style's sound such as `slash`). |
| **Shout** | The attacker's voice line on an attack (`move_voice_sounds` in the skin). |
| **Grunt** | The target's voice when hurt (`hurt_sound`, `hurt_heavy_sound` in the skin). |
| **Loudest point** | The 10 ms stretch of a sound file with the most energy. A whoosh is quiet at its start and loud later, so its loudest point is what the ear ties to the motion. |
| **Transient** | The first few milliseconds of a hit sound, the "crack". |
| **Baked sound** | One long sound file for a whole move, with the whoosh, the impact and the rest already placed inside it. Star Rail does this for most moves. |
| **Layer** | One of several sounds played together for one event (whoosh, impact, body, tail). |
| **Wwise event** | Star Rail's sound engine is Wwise. The game never plays a file; it posts a named event (`Ev_sfx_...`, `Ev_vo_...`) and Wwise plays the files behind it. |
| **Normalized time** | A moment in a Star Rail animation as a fraction of its length, 0.0 to 1.0. Star Rail's sound tables use it. |

---

## What is already solved

| Brief's question | Status | Detail |
|---|---|---|
| Where should hits land? | **Solved in code** | The hit sound fires at the hit mark, the same moment as the damage number and hit-stop, and is not frozen by hit-stop (`battle.gd` `_sfx_hit`, called from the damage feedback at the mark; result 21 found the same). Star Rail does the same (finding 2). **verified** |
| Where should shouts land? | **Solved in code** | `_sfx_swing` plays the skin's `move_voice_sounds` line when the move starts (`battle.gd:2090-2092`). Star Rail starts its attack shout on frame 0 to 3 as well (finding 1). **verified** |
| Layering | **Mostly solved** | `AudioEntry` has `layers`, `variants`, pitch and volume spread and cooldown. Result 21 gives a layer count per hit tier. This report adds only where in time each layer starts (finding 6). **verified** |
| Where should whooshes land? | **Not solved** | The whoosh plays when the move starts, not near the swing (finding 4). |
| Steps | **Not started** | `audio.tres` has no step, dash or landing sound, and no timeline cue plays one. **verified** (searched `audio.tres` keys and `cue_player.gd`) |
| Marking clips so sounds follow | **Half solved** | The timeline's `sfx` cue already plays any sound key at a frame relative to contact, and it follows the hit mark, hit-stop and enemy clip fitting. Nothing yet marks steps, and nothing finds the frames from the clip (finding 8). **verified** |

---

## Findings

### 1. Star Rail starts the attack shout with the move, and it peaks during the wind-up

Star Rail's sound tables (`Config/ConfigAnimEvents/*/Audio/*_Audio_AnimEvent.json` in the public TurnBasedGameData repo) list, for each animation state, the normalized time and the Wwise event that fires. I joined them with the damage steps of the same move from D05's table of 363 basics and skills (`tbgd_d06.py`). **verified**

- 309 voice events sit in basic and skill clips. Their median start is normalized 0.0056 (frame 1 of a 2.5 s clip), the middle half between 0.0037 and 0.0367. **verified**
- Only 1 of the 309 starts after the move's first damage step. The median shout starts 0.27 of the clip before the first damage step. **verified**
- On the repo's four Star Rail heroes, using the repo's clip lengths: Saber, Archer, Mydei and Phainon start the shout on clip frame 0 to 3. Welt is the exception: frame 20 of his basic, frame 10 of his skill (`repo_chars_out.txt`). **verified**
- Measured on the repo's 23 attack shout files (`assets/audio/<hero>/voice/*atk_cast*`, `*skill_cast*`): the voice starts 1 to 27 frames into the file (basic-attack shouts 1 to 14) and is loudest 8 to 83 frames in (`sound_shape_out.txt`). Against the repo's hit marks, the basic-attack shouts are loudest 6 to 36 frames **before** contact: Saber 13 to 25 frames before, Archer 6 to 19, Mydei 21 to 29, Welt 13 to 36. **verified** (measured)

So a shout is a wind-up sound. It tells the player "here it comes", and it is mostly over or fading when the blow lands, so it does not fight the impact. **guess** (the reason; the timing itself is measured)

### 2. Star Rail fires the impact sound from the damage step itself, and its hit files are loud from the first frame

- Hit sounds are not in the animation tables. They are fields of the damage step in the skill logic (`Config/ConfigAbility/*`): `TriggerHitSound` (565 uses) and `SpecialHitSoundEvent` (520 uses), mostly on `DamageByAttackProperty` (328 and 311) and on `FireProjectile` (70 and 54, the projectile's arrival). So the impact sound and the damage happen in the same step, at zero offset. **verified**
- All 26 Star Rail hit files in the repo (Welt's 18 `*_hit_welt_*`, the Legion fighters' 8 `*_hit_*`) are within 6 dB of their loudest point by frame 0 to 4, and are loudest by frame 0 to 7 (`sound_shape_out.txt`). There is no rise to wait for, so the file must start on contact. **verified**
- Star Rail's `Config/AudioConfig.json` has one battle timing constant: `LightHitVODelayTime 0.1`. **verified** (read). What it does is a **guess** from its name: the grunt on a light hit starts 0.1 s (6 clip frames) after the hit. Heavy-hit grunts are in the animation tables at the hit-reaction clip's frame 0 to 2 (111 events, median normalized 0.0077). **verified**
- The repo's grunt files start 1 to 10 frames into the file and are loudest 4 to 45 frames in. Light grunts are loudest 4 to 14 frames in. **verified** (measured)

### 3. Star Rail bakes most of a move's sound into one file that starts on frame 0

- In 304 of the 363 basics and skills, every sound effect event of the clip sits at its very start (normalized below 0.01). 50 more have a later event, and 7 have no sound event. **verified**
- Newer heroes post one event per animation state on frame 0 (`Ev_sfx_avatar_Saber_Skill01`, `Ev_sfx_avatar_Mydeimos_Skill02`, ...). The whoosh, the steps and any extra impact are placed inside that event. Result 03 reached the same conclusion from the event names. **verified** (the frame-0 placement) / **reported** in result 03 (that the timing lives inside the Wwise event, which neither of us could open)
- The few split moves show what Star Rail times separately when it does split. Older soldier monsters fire three `walk` events during the dash, then a `whoosh` event, then a `_as` (after-strike) event during the recovery. The Horned Legion Fighter (`Monster_AML_Minion02_00`, in the repo as `aml_minion02`) fires `..._attack` 9 clip frames before its first damage step and `..._as` 74 frames after it. Several monsters fire a `Jump` event on the hop back. Data in `tbgd_d06_out.txt`. **verified**

What this means for us: a baked file only stays in sync when the clip starts on frame 0 and runs at normal speed. **verified** (by construction). Two places in the game break that:

- Enemy timelines with `fit_clip` (`enemy_melee.tres`, `aml_minion02_basic.tres` and the other enemy sheets) warp the clip: the Horned Fighter's basic starts 0.2 s into the clip, creeps through the wind-up at 0.35 speed, then runs at up to 2.2 times speed into the blow (`cue_player.gd` `fit_keys`, replayed by hand). Its contact moves from clip frame 49 to frame 32 of real time. A file started with the move keeps its own clock, so its inner whoosh lands about 4 to 17 frames off. **verified** (the warp) / **guess** (the size, by hand replay)
- The battle's 2x speed is not a problem: `AudioServer.playback_speed_scale` speeds sounds up with the clips (result 21). **verified** in result 21

### 4. The game plays the whoosh when the move starts, so it peaks long before the blow

- For every move that is not an ultimate opening, `battle.gd` calls `_sfx_swing(ev)` right after the attack clip starts (line 1479). It plays the shout, then either the skin's own swing sound or, for the SLASH effect style, the default `swing` or `swing_heavy` (lines 2090-2097). **verified**
- Measured on the files: the default light whooshes (`swing_light_a/b/c`) are loudest 5 to 7 frames into the file, the heavy ones 14 to 16 frames in (`sound_shape_out.txt`). **verified**
- The SLASH style is used by Ashbrand, Brann and Kiana. Their `Sword_Attack` hit mark is at 0.417 s, frame 25. So the light whoosh peaks about **18 to 20 frames (0.3 s) before contact**, and a heavy one about 9 to 11 frames (0.17 s) before. **verified** (computed from the files, the marks and the code)
- The broadcast sync standard ITU-R BT.1359-1, quoted in result 21, says people notice sound more than 45 ms early (2.7 clip frames) or 125 ms late (7.5 frames). 0.32 s early is far past it. **verified** in result 21 (standard), the comparison is mine.
- Welt's own swing, `welt_basic_swing`, picks `Ev_sfx_avatar_atk_cast_welt_01` or `_02` at random. Played from the move start, the first is loudest 30 frames before Welt's contact, the second 7 frames **after** it. These are two different shapes (120 and 163 frames long, loud parts at 34 and 71 frames), so they are probably two parts of one baked move sound that Wwise plays together, not two takes of one sound. Result 03 raised the same doubt about Welt's "variants". **verified** (measured) / **guess** (that they are layers)

### 5. Where the loudest point of a whoosh should land

- On the repo's Star Rail clips, the weapon hand reaches top speed 1 to 5 frames before the hit mark: Saber basic 5 frames, Saber skill 2, Archer basic 1, Welt basic 2 (`sound_cues_out.txt`). D05 found Star Rail's blade effect starts 1 to 7 frames before the damage step. **verified**
- A sound designer's guide puts the swoosh's peak 20 to 50 ms (1 to 3 frames) before the impact's peak, and the tail 10 to 30 ms after it [S6]. Another blog says to trigger the whoosh "a few frames before contact" and the impact "right on the contact frame" [S7]. **reported**
- Star Rail's Horned Legion Fighter fires its `..._attack` event 9 frames before its damage step. That file is not in the repo, so I could not see where its loudest point is. **verified** (event time) / unknown (its shape)

So the rule is: the whoosh's **loudest point** goes on the weapon hand's top speed. That is 1 to 5 frames before contact, which agrees with the blog numbers and with what the eye sees. Work the start frame back from the file: start frame = top speed frame − the file's loudest-point frame. **guess**, built on the measures above.

### 6. Layers: what starts when

- Layers in `AudioEntry.layers` all start at the same moment (result 21, `audio_hub.gd`). That is right for impact, body and crack, which all belong on the contact frame. It is wrong for the whoosh, which must start earlier. So the whoosh is its own cue, never a layer of the impact. **verified** (the code) / **guess** (the rule)
- Murch's "two and a half" rule, quoted in result 21: people follow about two and a half layers of the same kind; up to about five if they are spread from clear to rumbly. **verified** in result 21
- Per hit tier, result 21's table holds (light 2 layers, heavy 3, crit 3 to 4, kill 4). This report adds the start frames: whoosh before contact as above; impact, body and crack at contact; a crack may start 0 to 2 frames after contact to cut through [S7]; the tail is inside the impact file. **reported** (crack delay) / **guess** (the rest)
- In a multi-hit move: one whoosh per visible swing, one impact per hit, one shout per move, one grunt per target per hit with the hub's cooldown keeping fast hits from stacking. Star Rail posts one shout per attack state and one hit sound per damage step. **verified** (Star Rail) / **guess** (the whoosh per swing)

### 7. Steps, landings and death

- Unreal's sample project places step sounds with `AN_FootPlant_Left` and `_Right` notifies that "match when the character's feet touch the ground" [S3]. CryEngine documents "animation based footsteps and foley" the same way [S4]. No source I found gives an offset in frames. **verified** (Unreal page read) / **reported** (CryEngine; only the page title was readable)
- Star Rail's heroes bake steps into the move file. Its old soldier monsters fire one `walk` event per step during the dash (finding 3). **verified**
- D05's tool already finds the frame each foot lands. Its dust rule (dust on touchdown) is the same moment as the step sound. **verified** (D05)
- Death: Star Rail starts the death sound and death voice on the death clip's frame 0 to 2 (122 and 110 events, median normalized 0.001 and 0.0083). Revive, stagger and appear sounds also sit at their clip's start. The ready (turn start) sound sits at the ready clip's frame 0. **verified**

### 8. Marking clips so sounds follow on their own

Three ways exist. The first is already built.

| Way | How | Follows hit-stop | Follows enemy clip fitting | Cost |
|---|---|---|---|---|
| **A. Timeline `sfx` cue** (today) | A cue with `kind sfx`, `name <sound key>`, `frame` from contact, `scope` MOVE, EACH_HIT, FIRST_HIT or LAST_HIT. | Yes: cues after contact count from when contact was seen. | Yes: the sheet's frames are what the fitted clip is warped to. | None. Works for shout, whoosh, impact and anything near contact. |
| **B. Godot audio or method tracks in the clip** | Godot 4.8 animations can hold Audio Playback tracks (`Animation.TYPE_AUDIO`) and Call Method tracks (`TYPE_METHOD`); method calls run deferred by default (`ANIMATION_CALLBACK_MODE_METHOD_DEFERRED`) and each audio player can play 32 voices at once (`audio_max_polyphony`) [S1]. | Yes, the clip freezes. | Yes. | Every imported clip would need edits, and re-imports would lose them. Not worth it for this pipeline. **guess** |
| **C. "Sound marks" next to hit marks** (proposal) | Add a `sound_marks` dictionary to `ClipMarks` (clip → list of time and kind, such as `step_l`, `step_r`, `land`), filled by a script from the clip. The battle plays them as the clip passes each time, like `_wait_for_mark` does for hits. | Yes. | Yes. | A small code change. Worth it once steps are wanted on many clips. **guess** |

For the guide's AI model, way A is enough today: one `sfx` cue per sound, frames from `sound_cues.py`. **guess**

`sound_cues.py` reads the clip and the sound files and prints the frames for the shout, the whoosh (worked back from the whoosh file's loudest point), the impact, both grunts and each step. It reuses D05's reader and its foot rules. For a recipe, read the key times by hand: the shout on frame 1, the whoosh so its loudest point lands on the strike key, steps on the keys that place a foot. **verified** (the script runs on the repo's clips)

### 9. Delay between the call and the speaker

Godot mixes sound in chunks, so a sound starts at the next chunk, then waits for the output buffer. The project's preferred output latency defaults to 15 ms (`audio/driver/output_latency`), and the real delay can be read with `AudioServer.get_time_to_next_mix()` plus `AudioServer.get_output_latency()`. The same page says graphics are shown "two or three frames late" too [S2]. Neither this project's `project.godot` nor any code changes the latency. **verified**

So do not shift cues earlier to make up for sound latency: the picture is late as well, and the two roughly cancel. **guess**

---

## Rules table

Frames are clip frames at 60 a second, from contact unless the rule says otherwise. Divide by two (rounding toward earlier) for timeline frames.

| Rule | Numbers | Which moves | How to check it | Source | Mark |
|---|---|---|---|---|---|
| Start the attack shout with the move. | Clip frame 1 (0 to 3). Never after contact. | Basic, skill, heavy, enemy attacks | Script: `sound_cues.py`; Star Rail median 0.0056 normalized | Finding 1 | verified |
| Expect the shout to peak in the wind-up. | Loudest 6 to 36 frames before contact on our heroes | All attacks with a shout | Script: `sound_shape.py` on the voice file | Finding 1 | verified |
| Start the impact sound on the contact frame. | 0. Up to 2 early is unnoticeable; never after hit-stop. | Every hit | Eye and the code path (`_sfx_hit` at the mark) | Findings 2, 4; ITU-R BT.1359-1 via result 21 | verified |
| Start every impact layer (impact, body, crack) together on contact. A crack may come 0 to 2 frames later. | 0; crack 0 to +2 | Every hit | `audio.tres` layers start together | Finding 6; [S7] | verified / reported |
| Start the whoosh so its loudest point lands on the weapon hand's top speed. | Start = top-speed frame − loudest-point frame of the file. Our light whooshes: start about 6 before top speed; heavy: about 15 before. Top speed is 1 to 5 before contact. | Melee swings, kicks, thrown weapons | Script: `sound_cues.py` | Findings 4, 5; [S6] | guess (built on measures) |
| Never start a short whoosh with the move. | A whoosh loudest more than 3 frames before contact sounds early | Every move with a swing sound | Script: compare whoosh start with `sound_cues.py` | Finding 4; ITU limit 45 ms | verified (limit) / guess |
| Play one whoosh per visible swing, one impact per hit, one shout per move. | | Multi-hit moves | Eye | Finding 6 | guess |
| Start the target's grunt on contact for a heavy hit. | 0 | Hits the target survives | Eye | Finding 2 | verified |
| Start the target's grunt 6 frames after contact for a light hit. | +6 (0.1 s) | Light hits | Eye | Star Rail `LightHitVODelayTime 0.1` | verified (value) / guess (meaning) |
| Give grunts a cooldown so fast hits do not stack lines. | Hub `cooldown` 0.1 s or more | Multi-hit moves | `audio.tres` | Result 03; finding 6 | guess |
| Start a step on the frame a foot lands. Skip a step within 3 frames of contact. | 0 from the landing frame | Dashes, attack steps, returns, entrances | Script: `sound_cues.py` (same frames as D05's dust) | Finding 7; [S3] | verified (practice) / guess (skip window) |
| Start a death sound and death voice on the death clip's frame 0. | 0 to 2 | Defeat | Star Rail median 0.001 and 0.0083 normalized | Finding 7 | verified |
| Start a turn-start or ready sound on the ready clip's frame 0. | 0 | Turn start | Star Rail `Skill01_Ready` | Finding 7 | verified |
| Start a baked whole-move file on clip frame 0, and only on a clip that plays from frame 0 at normal speed. Split it or re-time it for warped enemy clips. | 0 | Star Rail exports used as one swing sound | Code: is the timeline `fit_clip`? | Finding 3 | verified (sync) / guess (fix) |
| Keep sounds playing through hit-stop. | | Every hit | Code (already true) | Result 21; finding 2 | verified |
| Do not shift cues for audio latency. | Godot default output latency 15 ms | All | `project.godot` | Finding 9; [S2] | guess |

---

## Symptoms table

| What looks or sounds wrong | Likely cause | Fix |
|---|---|---|
| The swing "whooshes" while the arm is still pulled back, and the blow lands in silence or on the impact only. | The whoosh plays when the move starts (`_sfx_swing`). | Play it from a timeline `sfx` cue at the frame `sound_cues.py` prints. |
| A sword hit sounds soft or late. | The whoosh peaked long before, so the ear hears no rush into the hit; or the impact file has a slow rise. | Whoosh peak on top hand speed; impact file loud in its first frame (trim leading silence). |
| Welt's basic sometimes swells after the blow. | `welt_basic_swing` picks one of two parts of a baked sound at random, and one peaks 7 frames after contact. | Listen to both; if they are parts, play `_01` and `_02` together from clip frame 0, or replace with a whoosh cue. |
| An enemy's own Star Rail swing sound drifts from its clip. | The enemy clip is warped to fit the sheet (`fit_clip`), but the baked file plays on its own clock. | Cut the file at its loud parts and cue each part on the sheet, or use a plain whoosh cue. |
| Two voice lines overlap on a fast multi-hit. | A grunt per hit with no cooldown, or the shout still playing when the grunt starts. | Cooldown on grunt keys; light-hit grunt 6 frames after contact. |
| The hit sound stops or stutters during the freeze. | Sound paused with the bodies. | Keep sounds on the game clock (already so). |
| A step sound blurs the impact. | A foot lands within a few frames of contact. | Skip steps within 3 frames of contact. |
| The shout cuts off the impact. | The shout is long and loud at contact. | Use the shout variants that peak before contact, or turn the shout down while the impact plays. |
| The death cry starts before the body falls. | The death sound fires on the damage event, not on the death clip. | Start it on the death clip's frame 0. |

---

## Worked example: Saber's basic attack, `Ani_Skill01`

Clip: 164 frames at 60 a second, hit mark 0.670 s = frame 40. Light hit. From `sound_cues.py saber Ani_Skill01` and `fx_timing.py` (D05). **verified** (the frames) / **guess** (the sound choices)

| Key pose or body event | Clip frame | Timeline frame | Sound to start | Why |
|---|---|---|---|---|
| Ready stance, move begins | 1 | -20 | Shout (`saber_vo_attack`) | Star Rail starts it here; it peaks at frame 15 to 27, during the wind-up |
| Push-off: both feet leave the floor | 9 to 10 | -16 | (none, or a quiet cloth rustle) | Saber jumps in; a scuff is optional |
| Just before the fast part | 29 | -6 | Light whoosh (`swing`) | Its loudest point is 6 frames in, so it lands on top speed at frame 35 |
| Fast part starts, right foot lands | 30 | -5 | Step | On the landing frame, with its dust |
| Top speed of the sword hand | 35 | -3 | (whoosh at its loudest) | 5 frames before contact |
| Left foot lands | 38 | -1 | (skip the step) | Within 3 frames of contact; the impact covers it |
| Contact | 40 | 0 | Impact (`saber_light_hit`) and effect style sound | Damage step; hit-stop of 6 frames starts, sound keeps playing |
| Contact | 40 | 0 | Target grunt, if this were a heavy hit | Heavy grunts start on contact |
| After contact | 46 | +3 | Target grunt (light hit) | 0.1 s after the hit |
| Feet leave the floor for the hop back | 98 to 101 | +29 to +31 | (optional push-off scuff) | |
| Both feet land at the start spot | 136 | +48 | Step (or a landing thump) | On the landing frame |

As timeline cues on `saber_light.tres` this would be: an `sfx` cue with name `swing`, frame -6, scope MOVE; an `sfx` cue with a step key (none exists yet), frame -5, scope MOVE; the existing contact `sfx` cue at frame 0. The grunts are played by the battle. The cue `frame` is always what `sound_cues.py` prints in its "timeline f" column. Note that Saber's styles are not SLASH, so today Saber plays no default whoosh at all; this example shows where one would go.

For Saber's skill (`Ani_Skill02`, heavy, contact frame 82, top speed 80) the script puts the heavy whoosh at clip frame 66 (timeline -8) and warns that it starts more than 4 frames before the fast part: the heavy whoosh files are long (14 to 16 frames to their loudest point), so pick a shorter one for a fast heavy swing.

---

## What is unknown or disputed

- **What is inside Star Rail's baked move files.** Where each whoosh, step and extra impact sits inside `Ev_sfx_avatar_<Hero>_Skill01` is set in Wwise, not in the tables. A wwiser dump of the owner's banks (result 03's plan) would show the delays. Not done: no game files here.
- **Star Rail's damage step versus the visible contact.** For Welt's basic the damage step is at clip frame 79, but the repo's hit mark (and the hand's top speed) is at 64. D05 met the same gap. So "Star Rail plays the hit sound on the damage step" does not prove it plays on the frame the eye sees contact. **verified** (the gap) / unknown (why)
- **Whether Welt's two `atk_cast` files are alternatives or parts.** My measure says parts (finding 4). Listening to both side by side would settle it.
- **The exact whoosh peak offset.** The 1 to 5 frames rests on our clips' top-speed frames and two blogs. No developer talk or document gives frame offsets for whooshes in anime games; I found none in English and did not find one in Chinese or Japanese either.
- **What `LightHitVODelayTime` does.** Only its name and value are public.
- **Steps.** No source gives a frame offset beyond "when the foot touches the ground". The 3-frame skip window near contact is my guess.
- **Latency.** Whether picture and sound delays really cancel on the owner's PC was not measured.

---

## Sources

Data and code (all read 2026-12-23):

- TurnBasedGameData (Dimbreath), commit `9e0b4bdad9cb742669d712f1b89569db39614746` (OSPRODWin4.8.0, 2026-12-23): `Config/ConfigAnimEvents/{Avatar,Monster}/Audio/*_Audio_AnimEvent.json`, `Config/ConfigAbility/{Avatar,Monster}/*_Ability.json`, `Config/AudioConfig.json`. https://gitlab.com/Dimbreath/turnbasedgamedata
- D05's damage-step table: [`D05-scripts/data/tbgd_d05_compact.json`](D05-scripts/data/tbgd_d05_compact.json).
- The repo: `game/battle/battle.gd`, `game/battle/cue_player.gd`, `game/content_types/timeline_cue.gd`, `game/content_types/clip_marks.gd`, `content/audio/audio.tres`, `content/skins/*.tres`, `content/clip_marks/*.tres`, `content/presentation/timelines/*.tres`, `assets/audio/**/*.wav`, `assets/characters/*/*_imported.res`.
- Earlier results: [`../../results/03-extract-audio-and-voice.md`](../../results/03-extract-audio-and-voice.md), [`../../results/21-sound-design-and-music.md`](../../results/21-sound-design-and-music.md) (ITU-R BT.1359-1 limits, Murch, layer tiers), [`D05-trails-and-effects-with-motion.md`](D05-trails-and-effects-with-motion.md).

Web:

- [S1] Godot 4.8-stable class reference: `Animation` (`TYPE_AUDIO`, `TYPE_METHOD`, `audio_track_insert_key`), `AnimationMixer` (`audio_max_polyphony`, `callback_mode_method`), `ProjectSettings` (`audio/driver/output_latency`, default 15). https://github.com/godotengine/godot/tree/4.8-stable/doc/classes **verified**
- [S2] Godot docs, "Sync the gameplay with audio and music" (source file in godot-docs master; docs.godotengine.org itself was not reachable from here). https://github.com/godotengine/godot-docs/blob/master/tutorials/audio/sync_with_audio.rst **verified**
- [S3] Epic Games, "Artist 11: Add footstep sounds to a character". https://dev.epicgames.com/documentation/en-us/unreal-engine/artist-11-add-footstep-sounds-to-a-character **verified**
- [S4] CryEngine 3 docs, "Animation Based Footsteps and Foley" (only the menu was readable). https://www.cryengine.com/docs/static/engines/cryengine-3/categories/1114113/pages/1048687 **reported**
- [S5] ITU-R BT.1359-1, via result 21. **verified** there
- [S6] Muzium, "DIY Sword SFX: Swing, Impact & Tail Layering Workflow". https://muzium.kr/en/blog/game-sfx-sword-three-sound-layers **reported**
- [S7] Lucas Vance, "Why Most Indie Combat Games Feel Weightless (And How Three Audio Tricks Fix It)", DEV Community. https://dev.to/lucasvancenotes/why-most-indie-combat-games-feel-weightless-and-how-three-audio-tricks-fix-it-md9 **reported**
