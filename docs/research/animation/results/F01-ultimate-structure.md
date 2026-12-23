# F01: how anime game ultimates are built, beat by beat

Research date: 2026-12-23, against repo `main` at commit `d77c3d5`. Every web page in the source list was opened on that date (some through a stored copy, as the list says). Every measurement was run on that date in a scratch folder outside the repo, on the repo's own imported Star Rail clips and baked camera tracks, with Python. No Godot was run (it is not installed on this machine), so nothing here has been watched in the game. The scripts and their output are in [`F01-scripts/`](F01-scripts/README.md).

This report adds to [`../../results/12-ultimate-cinematics.md`](../../results/12-ultimate-cinematics.md), which already covers how Star Rail's ultimate *logic* works (hide the HUD, hide the arena, dim the light, slow the targets) and how to build the takeover in Godot. F01 covers what that report could not: the **timing of each beat**, **what the body does in each beat**, and the **full and short versions**.

## 1. Read this first

1. **The answer:** a great ultimate is five beats: a still **ready pose** under the name card, a **build-up** where the camera and effects do the work while the body barely moves, one short **climax strike**, the **big hit** at about 85% of the way through, and a held **aftermath** before the battle comes back. In Star Rail's four ultimates in the repo, the body is fully still for 32% to 63% of its clip and moves fast for only 10% to 35% of it. A short repeat version is the same move squeezed into about 2 seconds: gather, hold, strike, hold, return.
2. **How sure:** sure about what the Star Rail bodies and cameras do (I measured the clips and camera tracks myself). Fairly sure about where the big hit falls and how long the whole thing runs, because those times come from the project's earlier frame-by-frame study of real footage, which I did not redo. No studio has published beat-by-beat frame counts for an ultimate; every number for other games is a community count or a reported rule.
3. **Try this first:** build the short version of one ultimate from the worked example recipe [`F01-scripts/F01UltShort.json`](F01-scripts/F01UltShort.json) (it passes `lint_recipe.py --moment ultimate`) and play it on every ultimate after the first one in a battle, as Fate/Grand Order's "First Use of NP Normal Speed" option does. That shortens repeat turns from 8 to 12 seconds to 2 without new art.

**How to read the marks**

- **verified**: I read the original source, or I measured it myself in the repo's files.
- **reported**: somebody else says so, including the project's own earlier reports and notes when I did not redo their work.
- **guess**: my judgement. Test it before you trust it.

## 2. Findings

### 2.1 Words you need

| Word | Meaning |
|---|---|
| Ultimate | A hero's biggest move, played as a short film. Star Rail calls it Ultimate, Genshin Elemental Burst, Fate/Grand Order Noble Phantasm (NP), Naruto Storm *ougi* (奥義). |
| Beat | One part of the ultimate with one job, such as "the name card" or "the big hit". |
| Shot | The stretch between two camera cuts. |
| Cut | A jump from one camera view to another, with nothing in between. |
| Card | The flat picture of the hero with the move's name that opens a Star Rail ultimate. |
| Ready pose | The held pose while the player picks a target. Star Rail's clip for it is `Ani_Skill03_Ready`. |
| Full clip | `Ani_Skill03_Full`: the body's whole ultimate as one clip, imported 2026-12-19. |
| Lens (field of view) | How wide the camera sees, in degrees. A small number (10° to 20°) is a long lens for a close-up; 50° is a normal view. |
| Hold | A stretch where the body is still. Here: summed bone turning under 1° per frame, smoothed over 5 frames. |
| Fast | Summed bone turning over 8° per frame. Between the two is "slow". |
| Kime | The finishing pose an anime hero holds after the blow (from B11). |
| Big hit | The last and biggest damage moment, where the damage numbers come up. |
| Short version | A cut-down ultimate for repeat use: same damage, much less film. |
| Frame | 1/60 of a second, unless a line says otherwise. |

### 2.2 The four Star Rail ultimates, timed from real footage (reported)

The project already timed real Star Rail footage of all four imported ultimates, frame by frame, and decoded Welt's, Archer's, Saber's and Mydei's camera and effect timelines from the game files (`docs/research/results/hsr-ult-timing/*.json`, and the beat sheet in `docs/plans/welt-ultimate-demo-match.md` with hard cuts found by ffmpeg). I read those files but did not re-watch the videos, so these numbers are **reported**. Times are seconds from the start of the ultimate (for Welt, from the card's first frame, video 0.15 s).

| Hero | Card or wind-up | First hit | Big hit | Ultimate ends | Big hit as share of length | Time after the big hit |
|---|---|---|---|---|---|---|
| Welt | 0 to 1.0 (card) | about 3.5 (small hit inside the black hole) | 9.4 | about 10.4 (HUD back) | 90% | about 1.0 |
| Archer | 0 to 2.75 (aura while still) | — | 9.5 | about 11.0 (back in the arena) | 86% | about 1.5 |
| Saber | 0 to 1.0 | — | 9.5 | about 12.5 (white-out) | 76% | about 3.0 |
| Mydei | 0 to 1.25 | 6.0 | 13.5 | about 14.75 | 92% | about 1.25 |

What the four have in common (reported, from the same files):

- **The card or wind-up comes first and lasts 1.0 to 2.75 seconds.** In Welt's footage the card with shards sits over a dimmed battle for 1.0 s and fades from 0.75 to 1.0.
- **The arena is swapped or hidden for the middle.** Archer's sword world appears at 3.75 s, Saber's arena is "hidden; long still hold" from 0.75 to 4.5 s, Mydei grows a crystal throne and an arcade backdrop, and Welt's decoded timeline swaps in a close-view street set at 5.83 s. This matches the game data: 86 of 98 heroes hide the stage at the start and bring it back at a median of 0.80 of the way through (report 12, verified there).
- **The big hit is announced by a one-frame impact picture.** Welt, Archer and Mydei each have a black-and-white or black-on-white impact frame at the big hit (Welt at 9.5 s, Archer 9.5 s, Mydei 6.5 s).
- **Something keeps happening after the big hit.** Cracks, a fireball, a pillar or a meteor plays for 1.0 to 3.0 seconds with the damage numbers over it, before the battle returns.
- **Two-hit ultimates put a small hit about a third of the way in.** Welt's first number comes during the black hole, about 33% in; Mydei's first hit is at 41%.

Our own timelines (`content/presentation/timelines/*_ultimate.tres`) already run 5.8 s (Saber) to 11.65 s (Welt), and the owner has agreed that Welt's becomes about 11.4 s (`docs/plans/welt-ultimate-demo-match.md`). The art target (`docs/art/target.md`) still says 5.5 to 6.5 s and "skippable" (verified, read in the repo).

### 2.3 What the body does in each beat (verified, my measurement)

I split the four full clips, their ready clips and Welt's and Archer's shorter ultimate pieces into still, slow and fast stretches (`segments.py`), and lined them up with the camera cuts in the baked Star Rail camera tracks (`shots.py`, `beats.py`). Archer, Saber and Mydei have full camera tracks with cuts; Welt's track covers only its first 0.95 s and has no cuts.

**The ready pose is dead still.** All four `Ani_Skill03_Ready` clips (1.67 to 2.0 s) are 100% hold, with at most 0.8° of summed turning in a frame and no hand or foot movement at all. Star Rail does not breathe or sway during the card (verified).

**The full clips are mostly still.**

| Hero | Full clip | Hold | Slow | Fast | One-frame cuts in the body | Fastest hand or foot | Still at the end |
|---|---|---|---|---|---|---|---|
| Welt | 480 f (8.0 s) | 54% | 17% | 28% | 2 | 11.7 m/s at frame 429 | 30 f, plus a 157 f freeze at frames 76 to 232 |
| Archer | 488 f (8.13 s) | 44% | 45% | 10% | 1 | 17.5 m/s at frame 311 | 128 f (2.1 s) |
| Saber | 428 f (7.13 s) | 63% | 18% | 17% | 5 | 3.6 m/s at frame 62 | 196 f (3.3 s) |
| Mydei | 482 f (8.03 s) | 32% | 32% | 35% | 8 | 10.6 m/s at frame 372 | 106 f (1.8 s) |

Hand and foot speeds here are measured against the hips, with cut frames left out, so a teleport does not count as a swing.

**Shot by shot** (verified, `beats.txt`). The distance is from the camera to a point 1 m above the character's feet, so it is only a rough shot size when the body is moved for a shot.

| Hero | Shot (frames) | Lens | Distance | What the body does |
|---|---|---|---|---|
| Archer | 0 to 52 | 10° to 19° | 1.1 to 1.5 m | 74% hold; one small move (4.8 m/s) |
| Archer | 53 to 121 | 51° | 6 to 19 m | 70% hold, no fast frames |
| Archer | 122 to 287 | 51° | 27 to 37 m | 98% slow: drawing the bow over 2.75 s |
| Archer | 288 to 488 | 46° to 51° | 9 to 23 m | the strike: 42 fast frames, 17.5 m/s, then 128 still frames |
| Saber | 0 to 62 | 14° to 44° | 1.5 to 2.6 m | raises the sword: 46% fast, 3.6 m/s |
| Saber | 63 to 137 | 76° to 77° | 4 to 9 m | 91% hold |
| Saber | 138 to 194 | 12° to 14° | 0.9 to 2.1 m | close-up: slow and fast hand moves, no hold |
| Saber | 195 to 295 | 51° | 30 to 128 m | 62% hold; sinks 9 cm |
| Saber | 296 to 428 | 51° | 45 to 101 m | 100% hold |
| Mydei | 0 to 157 | 17° to 53° | 1.5 to 16 m | stands, turns and sits on the throne: 67% fast, hips drop 59 cm |
| Mydei | 158 to 228 | 53° to 69° | 10 to 22 m | seated gestures, 52% fast but slow hands (1.8 m/s) |
| Mydei | 229 to 327 | 15° | 1.1 m | seated close-up: 70% slow |
| Mydei | 328 to 361 | 44° | 22 m | wind-up of the punch, 7.3 m/s |
| Mydei | 362 to 482 | 51° | 16 to 21 m | body lifted 9 to 11 m for the shot, then 93% hold |

What this adds up to:

1. **Every ultimate with a full camera track opens on a long-lens close-up**: 10° to 19° lens at about 1.1 to 1.5 m for Archer and Mydei, and a 14° to 44° push at 1.5 to 2.6 m for Saber, for 53 to 158 frames (0.9 to 2.6 s) (verified).
2. **When the camera is far away (20 m or more), the body is nearly still**: 62% to 100% hold, or a 98% slow bow draw. The effects and the camera carry those shots (verified).
3. **There is one main fast stretch, and it is late**: Archer's strike at frames 286 to 327 (59% to 67% of the clip), Welt's spinning sequence at frames 336 to 440 (70% to 92%), Mydei's punch wind-up at frames 350 to 360 (73% to 75%). Saber's body never moves faster than 3.6 m/s; her ultimate is carried by the sword effect (verified).
4. **The clip ends in a long freeze**: 1.8 to 3.3 s for Archer, Saber and Mydei. That freeze covers the big hit and the aftermath in the footage, which come after the body's last move (verified for the freeze; that it lines up with the big hit is **reported**, from 2.2).
5. **Pose changes happen on cuts.** Saber's body jumps at frame 63 (a cut at 63), Archer's at 122 (a cut at 122), Mydei's at 361 to 363 (a cut at 362). B01 found the same and calls it a camera cheat (verified here for these frames; B01's wider finding **reported**).
6. **Welt's body freezes for 157 frames (2.6 s) in the middle**, at frames 76 to 232. In the footage that is the black hole filling the screen (reported, 2.2), so the body is probably off screen (guess).

### 2.4 Other games

**Naruto Ultimate Ninja Storm (CyberConnect2).** The *ougi* is built for "派手さ" and "トドメ感" (flashiness and the feeling of a finishing blow), and the team's first rule for an ougi shown as a scene was "6秒まで" (up to 6 seconds), "so as not to hurt the game's pace"; the director said running times have been "slowly getting longer" as the source anime got flashier (verified, Famitsu, CEDEC 2013 [S2]). Another report of the same talk says ougi cutscenes run about 6 to 12 seconds (verified, GAME Watch [S3]).

**Persona 5 All-Out Attack.** A New Frame Plus video breaks it into nine parts: weapon swap, everyone leaps back, a 2D dust cloud hides a scene change, the party poses facing the camera on a flat red background, silhouettes, a staggered exit "about one second" long, the background shatters with portraits in the shards, the barrage on the darkened enemy, a flash, and a hand-drawn finishing card that shows only if the attack wins the fight. The whole thing is "within the span of like 8 seconds", and the 3D model swaps to pose-matched 2D art with a one-frame cross-fade (reported, video transcript [S7]). Its scene changes are hidden behind wipes and dust, never shown as cuts in the middle of a body move.

**Genshin Impact (action game, the short-version model).** Community frame counts in the gcsim simulator give total burst lengths of 82 to 125 frames (1.4 to 2.1 s) for ten characters, and the first damage lands at 56 to 104 frames for the seven that list it (median 98 frames, 45% to 88% of the burst, median 81%) (reported, gcsim at commit `e86d15d` [S8]; my medians verified). An action game cannot stop for 10 seconds, so its whole ultimate is a 2-second close-up, gather and blow.

**Fate/Grand Order (turn-based, full and short).** FGO has a game option, "First Use of NP Normal Speed", which plays each Servant's Noble Phantasm at normal speed the first time it is used, even when battle speed is set to high; the 25 October 2022 update extended it to support Servants and enemy NPs, and also shortened "the time after you press the Attack button until Noble Phantasm Cards are displayed" (verified, official notice [S4]). This is the clearest example of "full the first time, faster after".

**Honkai: Star Rail.** Ultimate animations cannot be skipped; Star Rail answers pacing with battle speed-up instead (reported, GINX, updated July 2024 [S5]; report 12 found no skip string in the game's text, verified there). When Seele's ultimate drew complaints that its flashing hurt players' eyes, HoYoverse said it was "actively working on finding the best solution" and planned a settings option rather than a one-off change (reported, GamesRadar [S6]).

**Granblue Fantasy Versus.** Its supers have a full cinematic version on a close hit and a "non-cinematic" version on a far hit with the same damage (reported in report 12).

**Zenless Zone Zero.** Its animation team says combat is "基本的にアニメーターが作り上げている" (basically built by animators) and that cinematic rigs get extra controls "アニメーションのカメラの需要に応じて" (to meet the needs of the animation camera), but gives nothing on the length or beats of an ultimate (verified, Game*Spark reprint of an Animedia interview [S9]). B04 found that ZZZ ends ultimates on a symmetrical framed pose (reported there).

### 2.5 The beat sheet that falls out of all this

Putting 2.2 to 2.4 together. The shares are the Star Rail medians; the frames are for a 6.0 s (360 frame) full ultimate, the owner's art target. For a longer one, keep the shares.

| # | Beat | Share of length | Frames at 6.0 s | Camera | What the body does | Marks |
|---|---|---|---|---|---|---|
| 1 | **Ready and card**: name card over a dimmed battle | 0% to 10% | 0 to 36 | flat card, or a still wide view | the ready pose, dead still (no breathing) | verified (clips), reported (footage) |
| 2 | **Close-up**: face, hands or weapon | 10% to 25% | 36 to 90 | long lens (10° to 20°) at about 1 to 1.5 m | one small gesture: eyes open, hand grips, weapon raised. Under 5 m/s. | verified |
| 3 | **Build-up**: the world changes, the power gathers | 25% to 65% | 90 to 234 | wide and far (20 m or more), moving | nearly still or slow. One big slow action (a bow draw, sitting on a throne), never a flurry. Change pose only on a cut. | verified |
| 4 | **Climax strike** | 65% to 80% | 234 to 288 | medium, on the hero | the one fast stretch: 10 to 60 frames, hands 10 to 17.5 m/s, torso leading the arm | verified |
| 5 | **Big hit**: impact frame, flash, numbers | 80% to 88% | 288 to 317 | on the target | the kime: freeze on the strike pose; targets slow to 0.2x for about 1 s | reported (footage), verified (report 12 for the slow-down) |
| 6 | **Aftermath and return**: cracks, pillar or smoke, then the arena and HUD come back | 88% to 100% | 317 to 360 | pull back | still in the kime, then the clip blends back to idle as the HUD returns | reported |

An optional small hit for a two-hit ultimate goes inside beat 3, about a third of the way in (reported, Welt and Mydei).

### 2.6 The short (repeat) version

No Star Rail clip is a short version, so this part rests on Genshin's counts, FGO's option and Granblue's non-cinematic supers (reported), and on my own recipe test (verified that it passes the linter; not watched in Godot).

- **Length:** about 2.0 s (120 frames), the top of Genshin's range (82 to 125 frames).
- **Big hit:** at about 0.9 s (frame 54), just before the earliest Genshin first damage (56 frames, range 56 to 104), because a turn-based game has no reason to delay it (guess).
- **Keep only beats 1, 4, 5 and 6, squeezed:** a 0.3 s gather into the wind-up pose, a 0.5 s loaded hold (the close-up and name banner go here if anything does), a strike of about 6 frames, a 0.5 s kime hold, and a 0.6 s return.
- **Use the same strike and kime poses as the full version**, so the two read as one move (guess).
- **When to play which:** full the first time per battle, short after that, with a setting to always play the full one. That is FGO's option (verified [S4]) applied to us.

## 3. Rules table

Numbers are frames at 60 a second unless marked. "Script" names the check to run; "eye" means look at a strip or video.

| # | Rule | Numbers | Which moves | How to check | Source | Mark |
|---|---|---|---|---|---|---|
| R1 | Build every full ultimate from six beats: ready and card, close-up, build-up, climax strike, big hit, aftermath. | shares 0-10%, 10-25%, 25-65%, 65-80%, 80-88%, 88-100% | full ultimates | read the timeline's beat names and frames | 2.2, 2.3, 2.5 | verified (body and camera), reported (footage) |
| R2 | Keep the ready pose dead still under the card. No breathing, no sway. | summed body turning at most 1° per frame; 60 to 165 frames (1.0 to 2.75 s) | ready loop, card beat | `segments.py <hero> Ani_Skill03_Ready` shows 100% hold; `lint_recipe.py --moment ready_loop` | four Ready clips; footage | verified |
| R3 | Open on a close-up with a long lens, and give the body one small gesture there. | lens starting at 10° to 20°, camera 1 to 2.6 m away, 53 to 158 frames; hands under 5 m/s | close-up beat | `shots.py`; `segments.py` peak hand speed in that shot | Archer, Saber, Mydei tracks | verified |
| R4 | When the camera is far away, keep the body nearly still and let effects and camera work. | camera 20 m or more away: at least 60% hold, or one slow action (98% slow) | build-up beat | `beats.py` hold and slow shares per shot | Archer, Saber, Mydei | verified |
| R5 | Change the pose, move the body or swap the scene only on a cut or under a wipe. | body pose jumps on the cut frame (Saber 63, Archer 122, Mydei 362) | all cinematic shots | compare `segments.py` cut frames with the track's `cuts` | B01 R12; 2.3; Persona 5 wipes | verified / reported |
| R6 | Put one main fast stretch late in the move, not a flurry all through it. | fast for only 10% to 35% of the clip; the main burst at 59% to 92% of the clip; hands 10 to 17.5 m/s | climax strike | `segments.py` FAST runs and peak hand speed | four full clips | verified |
| R7 | Lead the strike with the hips and chest and let the head follow. | hips 2 frames and chest 1 frame before the arm, head 2 frames after | climax strike, short version | read the recipe's key times | E02; worked example | reported (E02); guess for ultimates |
| R8 | Land the big hit about 85% of the way through, and mark it with a one-frame impact picture. | 76% to 92% (Welt 90, Archer 86, Saber 76, Mydei 92) | full ultimates | timeline: contact frame divided by total frames | footage timings | reported |
| R9 | After the big hit, hold the kime and keep something happening on screen before the battle returns. | 1.0 to 3.0 s after the big hit; body freeze at the clip's end 106 to 196 frames; targets at 0.2x speed for about 1 s | aftermath beat | eye; `segments.py` final hold length | footage; four full clips; report 12 | reported / verified |
| R10 | For a two-hit ultimate, put the small hit about a third of the way in, inside the build-up. | 33% to 41% | two-hit ultimates | timeline hit frames | Welt, Mydei footage | reported |
| R11 | Hide the arena for the middle and bring it back near the end. | hide at 0, back at a median of 0.80 of the way | full ultimates | timeline cues | report 12 (86 of 98 Star Rail heroes) | reported |
| R12 | Make a short version for repeats: gather, loaded hold, strike, kime, return. | 120 frames; hold 30, strike about 6, kime 30; big hit near frame 54 | short ultimate | `lint_recipe.py <recipe> --moment ultimate` | Genshin 82 to 125 frames, hit 56 to 104; worked example | reported / guess |
| R13 | Play the full version the first time per battle and the short one after, with a setting for always-full. | first use only | ultimate playback | play two ultimates in one battle | FGO option | verified (FGO); guess for us |
| R14 | Keep the full version between 6 and 12 seconds. | Naruto rule "up to 6 s", later 6 to 12 s; Persona 5 about 8 s; Star Rail 10.4 to 14.75 s; our target 5.5 to 6.5 s | full ultimates | total frames divided by 60 | CC2, Persona 5, footage | verified (CC2) / reported |
| R15 | Keep flashes inside the photosensitivity gate and give the player a setting. | `game/battle/flash_limiter.gd` stays (owner's decision) | all flashes | the existing flash gate | Seele complaint; owner plan | reported |

## 4. Symptoms table

| What looks wrong | Likely cause | Fix |
|---|---|---|
| The card feels nervous or cheap | The ready pose breathes or sways under the card | Hold it dead still (R2) |
| The close-up looks like a mannequin | No gesture, or a big move that leaves the frame at 1 m | One small move: eyes, grip, weapon up (R3) |
| The middle feels busy and nothing stands out | The body keeps swinging while the camera and effects are also moving | Freeze or slow the body in far shots (R4); save the speed for the climax (R6) |
| A visible pop in the middle of a shot | Pose or position changed without a cut | Move the change onto the cut frame, or hide it under a wipe (R5) |
| The blow does not feel big | The big hit comes too early, and nothing holds after it | Big hit at about 85% with an impact frame (R8), then a held kime and aftermath (R9) |
| The ultimate ends abruptly and the HUD snaps back | No aftermath beat | 1.0 to 3.0 s of aftermath, then blend to idle (R9) |
| The ultimate drags on the second and third use | The full film plays every time | Short version after the first use (R12, R13) |
| The short version feels like a basic attack | No loaded hold and no kime | Keep the 30-frame hold before and after the strike (R12) |
| The strike looks stiff | Everything turns at once | Hips and chest lead the arm, head follows (R7) |
| Players complain the flashes hurt | Too many full-screen flashes | Keep the flash gate and a setting (R15) |
| Damage lands in the game before it is shown | The clip's hit mark is used, but in Star Rail footage the big hit comes after the body's last move | Time the big hit from the film, not from the clip (see 6, first point) |

## 5. Worked examples

### 5.1 Welt's full ultimate, key frames (verified body, reported footage)

From `segments.py welt Ani_Skill03_Full` and `c02_keyposes.py`. Frames count from the start of the full clip, which starts after the 1.0 s card.

| Frames | Beat | What the body does |
|---|---|---|
| ready clip, 100 f | 1. ready and card | dead still |
| 0 to 33 | 2. close-up | still |
| 34 to 50 | 2. close-up | slow lift (6° per frame), chest turns 17° |
| 59 to 66 | 2. close-up | a quick flick of the cane, 5.9 m/s |
| 76 to 232 | 3. build-up | frozen for 157 frames while the black hole fills the screen (footage, reported) |
| 234 | 3. build-up | one-frame pose jump (a cut) |
| 235 to 250 | 3. build-up | hand burst, 9.2 m/s, hips turn 30° |
| 251 to 289 | 3. build-up | slow settle |
| 290 | 3. build-up | one-frame pose jump: the body is turned 155° for the next shot |
| 292 to 335 | 3. build-up | near-still |
| 336 to 440 | 4. climax | the one long fast stretch: a spinning slash, hips turning to 228°, hands up to 11.7 m/s at frame 429 |
| 441 to 480 | 5 and 6. kime | slow, then still for 30 frames |

In the footage the big hit comes at about 9.4 s, after this clip has ended (reported). So the body's job is finished before the blow lands; the impact frame, burst and numbers carry beats 5 and 6.

### 5.2 A short (repeat) version, as a recipe (verified passes the linter; not watched in Godot)

[`F01-scripts/F01UltShort.json`](F01-scripts/F01UltShort.json): 120 frames, right-handed weapon, built from the wind-up, strike and follow-through poses of the repo's own `tools/anim/recipes/HeavySlash.json`, retimed and eased.

| Frame | Time | Key | Ease word | What it is |
|---|---|---|---|---|
| 0 | 0.00 | base stance | — | standing |
| 18 | 0.30 | wind-up pose, crouched 18 cm, weapon drawn back | `out` | gather |
| 18 to 48 | 0.30 to 0.80 | same pose repeated | — | the loaded hold (the name banner or a close-up can go here) |
| 52 | 0.866 | hips forward 20 cm and down to 26 cm | `snap` | hips lead |
| 53 | 0.883 | spine and chest turn through | `snap` | chest leads |
| 54 | 0.90 | arm and weapon reach the strike pose; front foot lands 40 cm forward | `snap` (arm), `inout` (feet) | the big hit |
| 55 to 56 | 0.917 to 0.933 | neck, then head arrive | `snap` | head follows |
| 59 | 0.98 | follow-through, a little past and back | `over` | overshoot |
| 59 to 84 | 0.98 to 1.40 | same pose repeated | — | kime hold |
| 84 to 120 | 1.40 to 2.00 | the builder eases back to the stance | — | return |

`python3 tools/anim/lint_recipe.py F01UltShort.json --moment ultimate` gives **PASS, 0 FAIL, 1 WARN**: the right upper arm turns 94° in one frame at 0.82 s. That is inside what Star Rail's own strikes do (the full clips reach 86° to 111° of summed turning in a frame), so I left it, but it should be checked in a strip (verified that the linter says this; that it looks right is a guess). An earlier draft with the feet leading the strike by 2 frames failed the linter ("R_FootPos jumps 0.51 m in one frame"), so the feet now land with the arm.

To use it for a full version: keep frames 18 to 120 as beats 4 to 6, put the close-up and build-up in front of them, and move the big hit to about 85% of the new total.

## 6. What is unknown or disputed

- **The clip hit marks and the footage disagree.** The repo's hit marks put Welt's full-clip hits at 4.15 and 4.65 s, Archer's at 4.82 and 5.23, Saber's at 3.28 and Mydei's at 6.07 to 6.43 s (`content/clip_marks/*.tres`, verified). The footage puts the big hit 1.0 to 4.4 s later (reported, 2.2; `welt.json` notes that the old contact frame was "about 4.4 s earlier than the video"). The marks follow the fastest body moment; Star Rail lands the blow on the film's impact frame. Which one the game should use is a design choice; this report suggests the film.
- **The footage timings are someone else's.** They come from the project's earlier frame-by-frame study, and Saber's video is "a compilation, may be trimmed" (reported in `saber.json`). I could not re-watch them: video downloads are blocked from this machine (report 12).
- **Welt's camera track has no cuts**, so his body jumps at frames 234 and 290 could not be matched to cuts.
- **Why the body freezes** at the clip's end and in Welt's middle is a guess (off screen while effects play). It matches the footage but no developer says so.
- **No studio has published beat-by-beat frame counts for an ultimate.** CyberConnect2 gives only the total length rule, FGO only the option, ZZZ only how it works. Genshin's numbers are community counts.
- **Only four Star Rail ultimates** were measured, all from the repo. Other heroes, Wuthering Waves and ZZZ ultimates were not timed.
- **The short version** has no Star Rail model. Its numbers are Genshin's range plus my choice, and the recipe has not been watched in Godot.
- **Length is a real dispute.** Star Rail runs 10.4 to 14.75 s, CyberConnect2 started at 6 s and grew, Persona 5 is about 8 s, and the owner's target is 5.5 to 6.5 s but Welt's agreed length is about 11.4 s.

## 7. Sources

**This project's files** (commit `d77c3d5`, verified unless marked):

- `docs/research/results/hsr-ult-timing/{welt,archer,saber,mydei}.json` and `*_timeline_decoded.json`: footage timings and decoded Star Rail timelines (the timings themselves are reported; written by an earlier session).
- `docs/plans/welt-ultimate-demo-match.md`: Welt's beat sheet with ffmpeg hard cuts (reported).
- `content/presentation/camera/tracks/{archer,saber,mydei,welt}_ultimate.tres`: baked Star Rail camera tracks, cuts and lenses.
- `assets/characters/{welt,archer,saber,mydei}/*_imported.res`: the clips `Ani_Skill03_Ready`, `Ani_Skill03_Full`, `Ani_Skill03`, `Ani_Skill03_Start`, `Ani_Skill03_End`.
- `content/clip_marks/{welt,archer,saber,mydei}.tres`: hit marks. `content/presentation/timelines/*_ultimate.tres`: our timelines.
- `docs/art/target.md`, `tools/anim/lint_recipe.py`, `tools/anim/recipes/HeavySlash.json`, `docs/pipeline/authoring-animations.md`.
- Earlier reports: [`../../results/12-ultimate-cinematics.md`](../../results/12-ultimate-cinematics.md), [`B01`](B01-honkai-star-rail.md), [`B04`](B04-zenless-zone-zero.md), [`B07`](B07-naruto-storm.md), [`B11`](B11-sakuga.md), [`E02`](E02-procedural-polish.md) (reported where used).

**Web** (opened 2026-12-23):

- **S2** Famitsu, CyberConnect2 CEDEC 2013 talk, August 2013 (Japanese): https://www.famitsu.com/news/201308/24038898.html (verified)
- **S3** GAME Watch, the same CEDEC 2013 talk, 23 August 2013 (Japanese): https://game.watch.impress.co.jp/docs/news/612470.html (verified; stored copy)
- **S4** Fate/Grand Order official update notice, 25 October 2022: https://webview.fate-go.us/2022/1025_gameupdate_notice/ (verified)
- **S5** GINX, "Can You Skip Ultimate Animation In Honkai Star Rail?", 25 August 2023, updated 19 July 2024: https://www.ginx.tv/en/skip-ultimate-animation (reported)
- **S6** GamesRadar, Seele's ultimate flashes and HoYoverse's planned setting: https://gamesradar.com/honkai-star-rails-best-dps-does-so-much-damage-that-shes-damaging-players-eyeballs-so-her-animations-getting-nerfed (reported)
- **S7** New Frame Plus, "The Overwhelming Style of Persona 5's All-Out Attacks", English transcript: https://amara.org/subtitles/wIZbgZ3Jyy5D/en/1/download/The%20Overwhelming%20Style%20of%20Persona%205s%20All-Out%20Attacks.en.txt (reported; stored copy)
- **S8** gcsim, Genshin simulator, commit `e86d15dd460a02491ad4d9305525c434d0763de4`, `internal/characters/<name>/burst.go` for ayaka, eula, furina, ganyu, hutao, keqing, nahida, raiden, xiao, yoimiya: https://github.com/genshinsim/gcsim (reported community counts; my medians verified)
- **S9** Game*Spark, reprint of the Animedia interview with the Zenless Zone Zero design and animation team, 11 December 2024 (Japanese): https://www.gamespark.jp/article/2024/12/11/147674.html (verified; stored copy)
- **S10** Icy Veins, "How Zenless Zone Zero Build Its Storytelling and Cutscenes", 22 December 2025: https://www.icy-veins.com/zenless-zone-zero/news/how-zenless-zone-zero-build-its-storytelling-and-cutscenes/ (reported; nothing on ultimates; stored copy)

**Related topics:** F02 (camera in ultimates), F03 (camera cheats), F04 (screen effects), F05 (keeping animation, camera, effects, music and voice in step), F06 (timing reference video); C02 (skills and heavy attacks), C05 (showcase poses).
