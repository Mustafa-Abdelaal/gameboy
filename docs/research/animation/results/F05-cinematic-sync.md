# F05: Keeping animation, camera, effects, music and voice in step

> **Read this first**
> 1. **The answer:** write each cinematic as **one sheet on one clock**: frames at 60 a second counted from the cinematic's first frame, cut into named beats, with every body clip, camera move, effect, sound, voice line and blow placed as "beat + frames". Play it from **one playhead** that every part reads. Today Welt's ultimate runs on four clocks that are started together and then left alone, and they drift apart.
> 2. **How sure:** high that the drift is real. I read it in the code and replayed the clocks in a model built from Godot 4.8's own timer code: after Welt's first blow his body runs **16 frames behind** everything else, and on the second ultimate of a battle the 10.6 s sound mix plays on for **about 8 s after the picture ends**. Not watched in Godot. Medium on the sheet format, which is a design I tested only as a script. High that big engines and Star Rail itself use one timeline per cinematic.
> 3. **Try first:** inside an ultimate, stop the hit-stop from freezing only the bodies, and stop or fade the ultimate's long sounds when the skip button is pressed or a short replay plays. Then run `python3 -I docs/research/animation/results/F05-scripts/sync_check.py` from the repo root to see what is left.

Research for brief [`F05-cinematic-sync.md`](../F05-cinematic-sync.md). Written 2026-12-23 against repo `main` at `d77c3d5`. All web pages, engine source files and repo files were read on 2026-12-23.

Every claim carries a mark:

- **verified**: I read the original source (engine docs and source code, Star Rail's decoded timeline files, this repo's code and data), or measured or ran it myself.
- **reported**: someone else says so.
- **guess**: my judgement, with the reason given.

Nothing in the game was changed. All tests were Python scripts that read the repo's files. Godot itself was not run: no Godot program is on this machine, and downloading and running one needs the owner's yes. So every number about what the game does on screen comes from reading the code and replaying it in a model, not from watching it.

---

## Words used here

| Word | Meaning |
|---|---|
| **Cinematic** | A short scripted scene where the game takes over the camera: here, a hero's ultimate. |
| **Timeline** | A list of things that happen at set times. In this game: `content/presentation/timelines/*.tres` (`MoveTimeline`). |
| **Cue** | One line on a timeline: "at frame N, do this" (`TimelineCue`). |
| **Beat** | A named stretch of the timeline, like "wind-up" or "slash" (`TimelineBeat`). |
| **Track** | One row of a timeline that holds one kind of thing: body clips, camera, effects, sound. |
| **Clock** | Whatever a part of the game counts time with. Two parts on two clocks can drift apart. |
| **Playhead** | The one "now" that a timeline player keeps. Every track asks the playhead what time it is. |
| **Game time** | The game's own seconds. Slow motion stretches them and a pause stops them (`Engine.time_scale`). |
| **Sound clock** | The sound card's own seconds. Godot plays a started sound on this clock, not on game time. |
| **Hit-stop** | The short freeze when a blow lands. In this game it freezes only the attacker's and target's bodies (`CombatantView.freeze_body`). |
| **Effect schedule** | This game's list of effect scenes, each with a start second (`content/presentation/fx_schedules/*.tres`). |
| **Recorded camera** | A camera path saved frame by frame that follows a clip (`CameraTrack`, linked in the skin's `clip_cameras`). |
| **Short replay** | A hero's second and later ultimate in one battle, sped up to about 2 s (`UltimatePace`, `short_seconds`). |
| **Baked mix** | One sound file that already holds music, effects and hits mixed together, like `welt_ult_demo`. |
| **Anchor** | A named point a cue is measured from, like "the start of the slash beat". |

---

## 1. Findings

### 1.1 How engines do it: one timeline, one clock per timeline

**Unity Timeline** (the tool Star Rail is built with). A Timeline asset holds tracks: animation tracks, "control" tracks that start effects (both verified in Star Rail's own files, section 1.2), marker tracks that call code (verified, Unity docs) and audio tracks (reported). Its player, the `PlayableDirector`, picks **one** clock for the whole timeline. Unity's docs list four: `DSPClock` ("Use this for graphs that need to be synchronized with Audio"), `GameTime` ("synchronized on gameplay, and ... paused when the game is paused"), `UnscaledGameTime`, and `Manual`, where you step it yourself, "for example, localized bullet time" (verified). A marker that calls code can be set to `retroactive`: "emit the signal if playback starts after the SignalEmitter time" (verified). So jumping ahead still runs it.

**Unreal Sequencer.** Also one clock per sequence, chosen from a list. Epic's own notes on them (verified): `Tick` "Honors world and actor pause state, but is susceptible to accumulation errors"; `Audio` "Use the audio clock for timing"; `Play every frame` holds each frame and "audio will be out of sync". In plain words: if you count time by adding up frame lengths, small errors pile up; if you follow the sound card, sound stays in step but a game pause is ignored.

**Godot 4.8.** The nearest built-in tool is one `Animation` in an `AnimationPlayer`. Besides bone and value tracks it has **method tracks** (call a function at a key), **audio tracks** (play a sound at a key) and **animation tracks** (start another `AnimationPlayer`) (verified, `Animation.xml`). What its audio tracks do, read in Godot's source (`scene/animation/animation_mixer.cpp`, 4.8-stable, verified):

- After a jump (seek), the sound starts from the middle at the right place: `start_ofs += time - key_time`.
- The sound always plays at speed 1.0 (`play_stream(stream, start_ofs, 0, 1.0, ...)`). So if the animation is sped up, the sound is not.
- A trimmed sound is stopped when its length has passed **on the animation's clock**.

Godot's `seek()` skips method keys in between: "Events between the current frame and [param seconds] are skipped" (verified, `AnimationPlayer.xml`). This game's skip button does not jump: it runs everything 12 times faster, so every cue still fires and the move cleans up the usual way (verified, `ultimate_pace.gd`). That choice is right and should stay.

**Why sound is its own clock.** Godot's own page on syncing to music says sound is mixed in chunks, mixed chunks are not played at once, and the screen shows frames two or three late. "As the sound hardware clock is never exactly in sync with the system clock, the timing information will slowly drift away" (verified, Godot docs `sync_with_audio`). `Engine.time_scale` "does not affect audio playback speed"; that is `AudioServer.playback_speed_scale`, which is "independent" (verified, `Engine.xml`, `AudioServer.xml`).

**How much drift people notice.** The broadcast standard ITU-R BT.1359-1 says people start to notice when sound is **45 ms early or 125 ms late**, and find it unacceptable at **90 ms early or 185 ms late** (verified). At 60 frames a second, 45 ms is under 3 frames.

### 1.2 How Star Rail does it

The B01 research decoded Star Rail's ultimate timelines from the game files (`docs/research/results/hsr-ult-timing/*_timeline_decoded.json`). I counted their tracks (`F05-scripts/hsr_tracks.py`, verified):

| Ultimate | Length | Clips | What the one timeline holds |
|---|---|---|---|
| Welt | 8.00 s | 37 | the body clip (3 animation tracks), 17 effect clips, camera, lights, radial blur, colour split, colour grading, lens distortion, tone mapping, vignette, scene changes |
| Archer | 8.13 s | 21 | camera, camera shakes, lights, blur, speed lines, colour split, vignette, scene changes |
| Mydei | 8.03 s | 16 | camera, camera shake, lights, blur, speed lines, colour split, grading, scene changes |
| Saber | 7.13 s | 11 | camera, depth of field, lights, fog, blur, speed lines, colour split, vignette |

- All clips run at time scale 1.0 and every time is in seconds from 0 (verified).
- In Welt's, 5 of 18 start moments are shared by clips of two or more kinds, for example an effect and a post effect starting on the same frame (verified). That is what one clock makes easy.
- **No sound track** is in any decoded timeline, and the damage is not on it either: Welt's notes say "the hit at 9.5 in the video is not on the timeline" (verified). The ability script starts the timeline, waits for it to end (`WaitTimelineFinish`) and deals the damage itself (verified in result 12, section 3). The D06 research, finished the same day, found that Star Rail fires attack sounds from per-animation sound tables at a fraction of the clip's length (`*_Audio_AnimEvent.json`), so its sounds ride the body clip's clock, and the clip rides the timeline (reported here, verified in D06 for basics and skills). I did not check ultimates in those tables.

So Star Rail splits the work in two: **one presentation timeline per ultimate** (body, camera, effects, screen effects) and the game rules outside it. Our `MoveTimeline` plus the battle sim is the same split. What we lack is the "one clock" part.

### 1.3 How our ultimates keep time today

Read in `cue_player.gd`, `fx_schedule_player.gd`, `camera_director.gd`, `combatant_view.gd`, `battle_clock.gd`, `audio_hub.gd` and `ultimate_pace.gd` (verified). A party ultimate (`hits_in_turn`) runs on **four clocks**:

| Part | Its clock | What can stop or change it |
|---|---|---|
| The opening cues (charge, clips, banner, camera moves, sound starts) | A chain of engine timers on game time: one timer per cue frame, each made after the one before fires | each step can fire up to one screen frame late, and the lateness adds up |
| Effect schedules | Their own game-time counter from the moment their cue fired | nothing but pause and slow motion |
| The hero's body clip | The clip's own position | **hit-stop holds it**; the effects do not wait |
| Sounds | The sound card's clock, at `playback_speed_scale` | slowed by debug slow motion, **not** sped up in a short replay or skip |

Two more clocks hide inside these:

- The recorded camera follows the **clip's position**, so a hit-stop would hold it too. Today every hero's recorded camera ends before the first blow (Welt 1.95 s, Saber 4.10 s, Archer 3.02 s, Mydei 6.33 s), so it is not hit by this yet (verified, `sync_check.py`).
- A sound's `delay` (used by layered sounds) waits on game time, but the sound then plays on the sound card's clock (verified, `audio_hub.gd` line 195). The music dip (`duck_seconds`) counts real milliseconds (verified, line 180).

### 1.4 What drifts, and by how much

`F05-scripts/clock_replay.py` replays Welt's ultimate with the timer rules copied from Godot 4.8's `scene_tree.cpp`: a timer counts down by each frame's length and fires when it reaches 0, and the leftover is thrown away (verified in the source). The model is mine; the numbers are what that code does on paper.

| Case | Opening late at blow 1 | Sound vs blow 2 | Effects vs blow 2 | Body vs the rest after blow 1 |
|---|---|---|---|---|
| Full, 60 Hz screen | 33 ms | 33 ms early | 33 ms early | **267 ms late** (16 frames) |
| Full, 60 Hz, uneven frames (±10%) | 43 ms | 31 ms early | 43 ms early | 267 ms late |
| Full, 144 Hz screen | 15 ms | 11 ms early | 15 ms early | 267 ms late |
| Full, slow PC at 30 frames a second | 83 ms | 67 ms early | 83 ms early | 267 ms late |
| Short replay (sped up 5.8 times) | 210 ms of game time | **8.1 s late** | 36 ms early | 46 ms late |
| Skip pressed at once (12 times) | 550 ms of game time | **9.0 s late** | 46 ms early | 22 ms late |

What this means:

1. **Hit-stop splits the body from everything else.** An ultimate blow freezes the bodies for 8 frames at 30 a second (`feedback.tres` `ultimate_frames = 8`), which is 267 ms. Welt's clip `Ani_Skill03_Full` is still playing at blow 1 (it runs until 7.35 s), so from 4.45 s on, his body is 16 frames behind the camera moves, the effect schedules and the baked sound. The "straightens up, cane in hand" moment of the demo (game 8.65 s) lands 16 frames late. Saber's and Archer's clips are also playing at their first blow (verified, `sync_check.py`). If several enemies are hit, each blow restarts the freeze (verified, `freeze_body`), so it can be longer (guess: I could not count how long each blow's effect holds up the next).
2. **The baked sound does not follow a short replay or a skip.** `BattleClock._write` sets the sound's speed to `time_scale / cinematic`, which is 1.0 during a short replay or skip (verified). Nothing stops `welt_ult_demo` when the skip button is pressed or the move ends (verified: `stop_sfx` is only called for the victory sound). So the 10.6 s mix keeps playing over the next turn.
3. **The opening runs late, a little.** On a 60 Hz screen it ends 2 frames late, on a slow PC 5 frames. That is under the 45 ms you can notice on a fast PC and over it on a slow one. It matters because the effects and sound were started earlier and are not late.
4. **Some things that should land together are on different clocks.** Blow 1 (sheet clock) and the black hole effect `welt_ultimate_hole` (schedule clock, 4.45 s) are meant to be the same instant. So are blow 2 and the final burst entry at 10.65 s, and the slash camera cut (timed from blow 1) and the slash effect (timed from the move start), both meant for 7.27 s. Any lateness of the blow shows as the effect appearing first (verified by `sync_check.py` and `one_sheet.py`).

### 1.5 Why "frames from the contact" is hard to retime

Today a cue's frame counts from the first blow (negative = before it), but effect schedules count seconds from their own start, and sounds count from whenever their cue fired. `F05-scripts/retime_history.py` reads every version of `welt_ultimate.tres` in git (verified):

- When the ultimate was rebuilt to match the demo (commit `54483b4`), the contact moved from frame 309 to 267. **14 of the 18 cues** kept from before had to get new numbers, and **9 of those 14** still happen at the same moment. They changed only because the zero point moved.
- When the timeline went from 100 to 60 frames a second (`3d6413c`), all 28 cues were rewritten.
- `retime_test.py`: making one beat 42 frames longer in today's files means editing **33 numbers in 5 files** (16 cue frames, 16 effect start seconds and the contact frame). In an anchored sheet it is **9 beat starts in 1 file**, and the 27 items follow by themselves.
- The sound plan (`docs/plans/welt-ultimate-sound-cues.md`) had to tell the next agent the formula `round((0.85 - contact_game) * 60)`, because the sound's time and the cue's zero point are on different clocks.

### 1.6 What an AI model can author reliably

- **Picking from named options works better than inventing numbers.** FilmAgent, a research system where AI agents film scenes in a 3D engine, gives its camera agent a fixed list of shots: 9 shot types and 272 set-up shots across 15 places (verified, arXiv 2501.12909). With agents checking each other, people rated the camera choices 3.53 out of 5, against 2.07 for one agent alone (verified, its Table 2).
- **Adding up durations is where models fail.** In Google's "Test of Time" benchmark, three large models got only 13.5 to 16% of duration questions right, but 74 to 90% of time-zone questions; a common error was being off by exactly one unit (verified, arXiv 2406.09170, Table 8). Facts given in shuffled order also lowered scores (45.7 to 63.0%, Table 7). A cinematic sheet in time order, with no adding up by hand, avoids both (guess, from those two findings).
- **This repo already shows the cost of hand-worked times:** the formula note above, and the 9 cue edits that changed nothing on screen (verified, section 1.5).

So a small model should write **beat names and small offsets, from fixed lists of shots, effects and sounds**, and a script should turn them into frames and refuse mistakes. `F05-scripts/resolve_sheet.py` does exactly that for a sheet file, and `F05_WeltSheet.json` is Welt's ultimate written that way. It resolves with no errors, 27 items on one clock (verified).

---

## 2. Rules table

Frames are at 60 a second. "Cinematic" means a party ultimate (`hits_in_turn` timeline) and anything like it later.

| # | Rule | Numbers | Which moves | How to check | Source | Mark |
|---|---|---|---|---|---|---|
| R1 | Put every part of a cinematic on one sheet with one zero: frame 0 is the cinematic's first frame, not the contact. Effects, sounds, camera, body clips and blows all count from it. | frames at 60 | every cinematic | `sync_check.py`: no effect entry, sound or hit cue measured from another zero | Unity, Unreal one clock per timeline; Star Rail timelines start at 0 | verified (engines, Star Rail); guess (for us) |
| R2 | Cut the sheet into named beats with no gaps or overlaps. Write every item as "beat", "beat+n" or "beat-n". Never type a raw time on an item. | n usually 0 to 90 | every cinematic | `resolve_sheet.py` refuses raw times, unknown beats, overlaps | retime cost in this repo | verified (cost); guess (rule) |
| R3 | To retime, move beat starts only. | one number per beat | every cinematic | diff of the file shows only `beats` lines changed | `retime_test.py`: 9 numbers in 1 file against 33 in 5 | verified |
| R4 | Play the sheet from one playhead: add each frame's game time to one counter and fire every item whose frame the playhead has passed. Do not chain timers. | each item within 1 screen frame of its frame; no build-up | the opening of every cinematic | log each cue's fire time (`tools/measure_ultimate.gd`) and compare with the sheet: largest gap 1 frame | Godot `scene_tree.cpp` throws away timer overshoot; Unreal warns `Tick` builds up errors | verified (cause); guess (fix) |
| R5 | Keep sound and picture within what people notice: aim for sound no more than 1 frame from its picture moment on hits and voice starts. Never let it pass 45 ms early or 125 ms late. | 17 ms aim; 45 / 125 ms limit | every sound, voice line, music hit in a cinematic | play with the slow-motion key (F6, developer mode) and listen, or log fire times against the sheet | ITU-R BT.1359-1 | verified (limits); guess (1 frame aim) |
| R6 | A sound longer than about 1 s belongs to the sheet: it starts at its frame, and it stops (fade 0.1 to 0.2 s) when the cinematic ends or is skipped. | over 1 s; fade 6 to 12 frames | baked mixes, voice lines, music stings | `sync_check.py` flags sounds over 1 s and sounds that run past the end | `welt_ult_demo` keeps playing (this report) | verified (bug); guess (1 s and fade numbers) |
| R7 | In a short replay or after skip, do not play a long sound at normal speed over sped-up pictures. Play a short version, or nothing but the voice start. | short replay 2 s; skip 12 times | every cinematic | listen to a second ultimate in one battle | `battle_clock.gd` keeps sound at speed 1 | verified (cause); guess (fix) |
| R8 | No body-only hit-stop inside a cinematic. If a blow should hold, write a "hold" on the sheet that holds every track for the same frames, and bake the same pause into the sound. | today 16 frames on bodies only | blows inside cinematics | `sync_check.py`: a clip playing at a blow with a hit-stop cue | `freeze_body` holds only bodies | verified (cause); guess (fix) |
| R9 | An effect, camera cut or sound meant for a blow sits on that blow's anchor, on the same clock as the blow. | same frame | every blow in a cinematic | `sync_check.py` flags effect entries on a blow's planned moment but on another clock | `welt_ultimate_hole`, `welt_ultimate_slash` (this report) | verified |
| R10 | A recorded camera reads the sheet's playhead, not the clip's position, inside a cinematic. | none | clips with `clip_cameras` | if a hold is added: the camera holds with the body | `camera_director.gd` follows the clip | verified (today); guess (rule) |
| R11 | Things that last as long as the cinematic take their length from the sheet, not a typed number: music dip, slowed targets, takeover. | `duck_seconds` 11.6 against a move of 11.65 s, counted in real ms | every cinematic | compare `duck_seconds` with the sheet length | `audio_hub.gd` line 180 | verified (mismatch); guess (rule) |
| R12 | Effect schedule files hold only the look of an effect (which scenes, where they sit, how long). Their start times live on the sheet. | none | every cinematic | no `start` above 0 in a schedule used by a cinematic, except inside one effect | today's schedules carry start seconds | guess |
| R13 | Every "on" item has its "off" before the end frame, and the end frame is the last item. | last frame = end | every cinematic | validator pairs (already in `move_timeline.gd`) plus sounds | `move_timeline.gd` already checks pairs | verified (exists) |
| R14 | Skip runs the sheet fast; it never jumps. Every item, including the clean-up at the end, must still fire. | skip 12 times | every cinematic | skip a cinematic and check HUD, lights and music come back | Godot `seek()` skips method keys; `ultimate_pace.gd` already runs fast | verified |
| R15 | A small AI model writes only beats, offsets and names from fixed lists (shots in `camera_rig.tres`, effects in `fx_schedules/`, sounds in `audio.tres`). A script turns them into frames and refuses errors. | none | every cinematic an agent writes | `resolve_sheet.py` exit code 0 | FilmAgent, Test of Time | verified (studies); guess (rule) |

---

## 3. Symptoms table

| What looks wrong | Likely cause | Fix |
|---|---|---|
| After the first blow, the hero's body is a little behind the effects and the camera for the rest of the ultimate | body-only hit-stop (R8) | no hit-stop on bodies inside cinematics, or a hold on every track |
| The ultimate's music and booms keep playing into the next turn | long sound not tied to the sheet (R6) | stop or fade it at the end and on skip |
| On the second ultimate of a battle the sound is way behind the picture | sound plays at speed 1 while the picture runs 5.8 times faster (R7) | short sound version for short replays |
| The black hole or the final burst appears a frame or two before the number and flash | effect on the schedule clock, blow on the sheet clock (R9) | put both on the blow's anchor |
| The camera cuts to the slash a frame after the slash effect is already there | camera cut timed from blow 1, effect timed from the move start (R9) | both on the "slash" beat |
| On a slow PC the cues near the blow feel late against the sound | chained timers lose time at each step (R4) | one playhead |
| A layered sound comes late during a slow-motion punch | the layer's delay waits on game time, the sound plays on the sound clock | give layers their own sheet item, or count the delay on the sound clock |
| The music stays quiet a little after the ultimate, or comes back too early | `duck_seconds` typed by hand in real time (R11) | take the dip's length from the sheet |
| After retiming one beat, half the effects are early | contact-relative frames and schedule seconds were not all updated (R2, R3) | anchors: move the beat start only |
| A skipped ultimate leaves the HUD hidden or the stage dark | a jump (seek) skipped the clean-up items (R14) | skip by running fast, never by jumping |

---

## 4. Worked example: Welt's ultimate as one sheet

The file is `F05-scripts/F05_WeltSheet.json`; `resolve_sheet.py` prints it with no errors. Beats and their start frames are the ones already in `welt_ultimate.tres` (60 a second, counted from the first frame). Each row says which beat the item hangs on.

| Beat (start frame) | Body | Camera | Effects | Sound | Blows and screen |
|---|---|---|---|---|---|
| windup (0) | clip `Ani_Skill03_Ready` at windup | stays on battle shot | `welt_ultimate` glow at windup | | takeover on at windup |
| card (60) | clip `Ani_Skill03_Full` at card | recorded push-in at card | | baked mix at **card-9** (frame 51), so the file's own 0 s is the demo's 0 s | banner in, dim in at card |
| gather (117) | | move `welt_ult_wide` at gather | `welt_ultimate_cane` at gather, `welt_ultimate_smear` at gather+4 | | banner out, dim out at gather |
| surge (200) | | move `welt_ult_low` at surge | `welt_ultimate_void` at surge | | |
| hole (267) | (no body freeze) | move `welt_ult_hole` at hole | `welt_ultimate_hole` at hole, `welt_ultimate_dive` at hole+78 | | **blow 1** at hole: number, flash, hit effect |
| slash (436) | | move `welt_ult_slash` at slash | slash part of `welt_ultimate_slash` at slash | | |
| vision (486) | | move `welt_ult_face` at vision | | | |
| scar (519), release (621) | | | | | |
| impact (639) | | | final burst part at impact | | **blow 2** at impact |
| return (684) | idle clip at return | idle shot at return | | | takeover off at return |
| end (699) | | | | mix ends at 11.46 s, inside the sheet's 11.65 s | |

What changes against today:

- Blow 1, the black hole effect and the hole camera move all hang on **hole**, so they cannot drift apart. Today they are on three clocks.
- The slash camera move and the slash effect both hang on **slash**. Today one counts from blow 1 and one from the move start.
- No body freeze at the blows, so Welt's body stays with the mix and the effects. If the owner wants a hold, it becomes a beat of its own that holds every track (R8).
- Making "gather" 42 frames longer edits 9 numbers in this one file (`retime_test.py`), against 33 numbers in 5 files today.

---

## 5. How to get there from today's code

Ordered by cost. Every step is a guess at the best order, based on the drift sizes in section 1.4. Effort is a guess too.

1. **Sounds that outlive the move** (small). In `UltimatePace.skip()` and `end()`, stop or fade the sounds the ultimate's sheet started. In a short replay, skip sound cues longer than about 1 s, or play a short version. Check: skip Welt's ultimate and listen; the mix must stop within 0.2 s.
2. **No body-only hit-stop in cinematics** (small). In `CuePlayer._blow`, leave out the `hitstop` cue when the timeline has `hits_in_turn`, or let the timeline opt in. Check: Welt's straighten-up lands at game 8.65 s, not 16 frames later.
3. **One playhead for the opening** (medium). Replace the chain of timers in `CuePlayer.opening()` with the move clock `_t` the class already keeps, firing every cue whose frame `_t` has passed. Check: `tools/measure_ultimate.gd` before and after, largest gap 1 frame (`tools/compare_ultimate.py` already compares two logs).
4. **Effect schedules and hit cues on the same clock** (medium). Let `FxSchedulePlayer` read the cue player's playhead instead of its own `_t`. Time the blows of `hits_in_rounds` from the sheet's planned frames, and keep "wait until the dash is over" only where a dash really happens. Check: `sync_check.py` reports no effect on another clock.
5. **Anchors in the timeline file** (medium). Give `TimelineCue` an optional `beat` name, with `frame` as the offset from that beat's start. `MoveTimeline.validate()` resolves them, as `resolve_sheet.py` does. Old files keep working. Then the cinematic guide tells the small model to write anchors only.

Godot's own `AnimationPlayer` could also be the one sheet (method, audio and animation tracks). I suggest not switching, because `MoveTimeline` already holds the validator, the rehearsal strip and the skip behaviour, and Godot's audio tracks would still not follow a short replay's speed (section 1.1). This is a guess.

---

## 6. What is unknown or disputed

- **Nothing here was watched in Godot.** The drift sizes come from code reading and a model of Godot's timer code. A run with `tools/measure_ultimate.gd` would confirm them.
- **How Star Rail times its ultimate sounds**: not on the decoded timelines. D06 shows attack sounds hang on the clip through sound tables; whether ultimates do the same I did not check.
- **Whether Star Rail freezes bodies on ultimate blows** inside the cinematic. Not on the decoded timelines; would need frame-by-frame video.
- **How long a multi-enemy round really freezes the attacker:** each blow restarts `freeze_body`, but I could not measure how long each blow's hit effect holds up the next (the `vfx` cue is awaited).
- **The 1 frame aim (R5)** is my own, tighter than the broadcast limits.
- **The 1 s line for "long" sounds (R6)** is a guess: long enough that a short replay or skip makes the mismatch obvious.
- **Whether the opening's lateness can be heard**: 33 ms at 60 Hz is under the 45 ms limit; 83 ms on a slow PC is over it. It depends on the owner's PC.
- Unity's and Unreal's docs describe their clocks but give no numbers for how big "accumulation errors" get.

---

## 7. Sources

Engine documentation and source (verified):

- Unity, `DirectorUpdateMode`: https://docs.unity.com/en-us/engine/6000.6/script-reference/unityengine/playables/directorupdatemode
- Unity Timeline, `SignalEmitter` (`emitOnce`, `retroactive`): https://docs.unity3d.com/Packages/com.unity.timeline@1.8/api/UnityEngine.Timeline.SignalEmitter.html
- Unreal Engine, `UpdateClockSource` (Sequencer clock sources): https://dev.epicgames.com/documentation/en-us/unreal-engine/python-api/class/UpdateClockSource
- Godot docs, "Sync the gameplay with audio and music": https://github.com/godotengine/godot-docs/blob/master/tutorials/audio/sync_with_audio.rst
- Godot 4.8-stable source, `scene/main/scene_tree.cpp` (`process_timers`): https://github.com/godotengine/godot/blob/4.8-stable/scene/main/scene_tree.cpp
- Godot 4.8-stable source, `scene/animation/animation_mixer.cpp` (audio tracks): https://github.com/godotengine/godot/blob/4.8-stable/scene/animation/animation_mixer.cpp
- Godot 4.8-stable class docs: `Engine.xml` (`time_scale`), `AudioServer.xml` (`playback_speed_scale`), `Animation.xml` (track types), `AnimationPlayer.xml` (`seek`), `AnimationMixer.xml`: https://github.com/godotengine/godot/tree/4.8-stable/doc/classes

Standards and studies (verified):

- ITU-R BT.1359-1, relative timing of sound and vision: https://www.itu.int/dms_pubrec/itu-r/rec/bt/R-REC-BT.1359-1-199811-I!!PDF-E.pdf
- Xu et al., "FilmAgent: A Multi-Agent Framework for End-to-End Film Automation in Virtual 3D Spaces" (2025): https://arxiv.org/abs/2501.12909
- Fatemi et al., "Test of Time: A Benchmark for Evaluating LLMs on Temporal Reasoning" (2024): https://arxiv.org/abs/2406.09170

Game data and this repo (verified):

- Star Rail decoded ultimate timelines from B01: `docs/research/results/hsr-ult-timing/*_timeline_decoded.json`; ability steps in `docs/research/results/12-ultimate-cinematics.md` section 3.
- Code: `game/battle/cue_player.gd`, `fx_schedule_player.gd`, `camera_director.gd`, `combatant_view.gd`, `battle_clock.gd`, `ultimate_pace.gd`, `game/audio/audio_hub.gd`, `game/content_types/move_timeline.gd`, `timeline_cue.gd`.
- Data: `content/presentation/timelines/{welt,saber,archer,mydei}_ultimate.tres`, `content/presentation/fx_schedules/`, `content/presentation/feedback.tres`, `content/presentation/*ultimate_takeover.tres`, `content/audio/audio.tres`, `content/skins/*_default.tres`, `content/presentation/camera/tracks/`.
- Plans: `docs/plans/welt-ultimate-demo-match.md`, `docs/plans/welt-ultimate-sound-cues.md`.
- D06 research (Star Rail's animation sound tables): `docs/research/animation/results/D06-sound-and-voice-sync.md`.

Scripts and outputs (`results/F05-scripts/`, all read-only, run from the repo root with `python3 -I`):

- `sync_check.py` → `sync_check.out`: what can drift in each party ultimate.
- `clock_replay.py` → `clock_replay.out`: Welt's four clocks replayed at 30, 60 and 144 Hz, short replay and skip.
- `retime_history.py` → `retime_history.out`: how many cue numbers changed in each git version of Welt's timeline.
- `one_sheet.py` → `one_sheet_welt.out`: Welt's ultimate printed on one clock, by beat.
- `hsr_tracks.py` → `hsr_tracks.out`: track kinds in Star Rail's ultimate timelines.
- `resolve_sheet.py`, `F05_WeltSheet.json` → `resolve_sheet_welt.out`: the anchored sheet format and its checker.
- `retime_test.py` → `retime_test.out`: cost of one retime, anchored sheet against today's files.
