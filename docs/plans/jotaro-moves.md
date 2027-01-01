# Jotaro: beat by beat, and what the game still needs

> **Owner's answer, 26 December 2026:** build with the Part 4 model we have. The moves are the same for every version. Part 3 becomes the base later, with Part 4 and Part 6 as skins, so nothing in the moves may depend on the Part 4 body or outfit.

> **Read this first.** The 26 December plan for Jotaro's moves. The game went another way: since 1 January he plays real game clips
> (recorded body movements) from the downloaded JoJo pack. Next step: the owner looks at them; see "Where things stand".
>
> - The design is the owner's: `docs/handoffs/2026-12-26-owner-review/jotaro-output.md`. The tables below describe that design,
>   not what is in the game. The build forms are in `pipeline/jotaro/forms/`. Kit numbers are placeholders.

## Where things stand (1 January 2027)

Checked in the data; nothing was run or watched.

- He wears the black Part 3 school uniform by default. The white Part 4 coat is a second skin (a second look) with the same moves.
- Basic, light, heavy and ultimate use the pack's clips (`content/skins/jotaro_default.tres`). Star Platinum, his stand (the
  spirit fighter beside him), is in all four timelines (the move's script).
- The kit: basic is one punch by Jotaro himself; light is five punches by the stand; heavy is one uppercut; ultimate is nine hits
  on one enemy (`content/moves/jotaro_*.tres`). So the hit counts in the tables below are out of date.
- His mouth moves when he speaks (`content/presentation/faces/jotaro.tres`).
- His weapon's signature move, Star Finger, still uses an old clip of ours. His hit and stun reactions are borrowed from Mydei.
- He has no full-screen splash picture for the ultimate.
- Not checked: how far the camera shots, effects and sounds of the design below were followed.

Words used here: a **cue** is one timed instruction in a move's script (play a sound, shake, move the stand).
> That script is the **timeline**. The **companion**, or stand, is the second fighter beside a hero: Star Platinum.
> A **form** is the filled-in building sheet of one move; a **shot card** is the same for an ultimate, with its camera shots.
> **Slice** = one piece of game work for one helper, listed further down.

| Move | Form | What the checking tool says |
|---|---|---|
| Basic | `Jotaro_Basic_Punch` | passes |
| Light | `Jotaro_Light_StarPlatinumStrike` | passes |
| Heavy | `Jotaro_Heavy_OraOraOra` | refuses the ten quick hits: they come 4 frames apart, the tool wants 10 (slice 6) |
| Ultimate | `Jotaro_Ultimate_TheWorld` | one refusal: the ultimate tool can't move a stand yet (slice 7) |

**Retired, don't build from them:** `Jotaro_Basic_StarPlatinum` (the stand punched), `Jotaro_Light_Ora` (five hits and
"Ora"), `Jotaro_Heavy_OraUppercut` (one uppercut). Claude made them up before the owner's design. The files stay, and
the game still plays them until the new ones are built. The old ultimate had no card: it borrows Mydei's motion.

**In every move:** Jotaro stands a little turned, shoulders loose, head slightly lowered, eyes on the enemy, stern. He
never waves the stand on and never poses at the end. Star Platinum is not there in idle or in the basic, keeps his size
against a boss, and has no aura, lightning or weapon. Bursts are white with a dark outline; purple-blue is only an accent.
The camera stays on one side and goes back to the battle view.

**Part 4 or Part 3 on screen:** the model we have wears a long white coat and cap (Part 4); the design describes the long
dark coat, the cap that melts into the hair and the gold chain (Part 3). The forms only say "long coat and cap", so they
work on both.

In the tables, seconds count from the main hit: -0.5 is half a second before it.

## Basic: Jotaro's Punch (3.0 s, one enemy, 1 hit)

| Seconds | Jotaro | Star Platinum | Face | Effect | Camera | Sound | Enemy |
|---|---|---|---|---|---|---|---|
| -2.33 to -0.80 | runs in, last stride plants the left foot | not seen | calm | none | goes in with him, no cut | steps | idle, then sees him |
| -0.80 to -0.55 | weight on the rear foot, right shoulder and elbow back | not seen | stern, chin down | none | stands with him | quiet cloth | guard up |
| -0.55 to -0.12 | **holds the drawn-back fist** | not seen | eyes locked | none | still | quiet | leans away |
| -0.12 to 0.02 | short step, hips, shoulder, straight right | not seen | the same | white burst 0.6 m, short white light | 2-frame shake | one deep punch, no voice | hit in the chest |
| 0.02 to 0.27 | **arm stays straight** | not seen | the same | gone | still | none | small stagger, not thrown |
| 0.27 to 0.60 | back in his place, coat settles, no gesture | not seen | calm | none | eases back | none | straightens |

- **Silent in the design:** how he covers the 11.5 metres (he runs), which hand (the right), how he gets home.
- **Our rule wins:** a basic ends 0.6 s after its hit, too short to walk back, so he blinks home like Gintoki and Mydei.
  The design wants no visible teleport; this is the one spot that goes against it.

## Light: Star Platinum Strike (3.0 s, one enemy, 3 hits)

| Seconds | Jotaro | Star Platinum | Face | Effect | Camera | Sound | Enemy |
|---|---|---|---|---|---|---|---|
| -1.80 to -1.20 | shoulders square up a little, feet planted | appears beside and a little behind him: chest, arms, legs | stern | his appearing | slow push on both | low appearing sound | idle |
| -1.20 to -0.67 | still | goes over to the enemy, fists up | the same | none | goes with the stand | none | sees him come |
| -0.67 to -0.13 | still | **right shoulder back, fist ready** | the same | none | still | none | guard up |
| 0 | still | right fist, upper chest | the same | burst 0.7 m | very small shake | firm punch | upper body knocked back |
| 0.30 | still | left fist | the same | burst 0.75 m | tightens a little, slowly | a little deeper | knocked the other way |
| 0.60 | still | right fist, drawn back further, strongest, **held briefly** | the same | burst 1 m, purple-blue edge | the same | deepest | staggers back |
| 0.80 to 1.20 | still, then idle | draws back, fades out completely | the same | his fading | eases back | the appearing sound backwards | straightens |

- **Silent in the design:** how the stand crosses to the enemy (it glides).
- **Our rule wins:** a light ends 0.6 s after its last hit; the design leaves 1 s. The time went to the crossing, so the
  length is still 3 s.
- No voice, no "Ora".

## Heavy: ORA ORA ORA! (3.9 s, one enemy, 10 + 1 hits)

| Seconds | Jotaro | Star Platinum | Face | Effect | Camera | Sound | Enemy |
|---|---|---|---|---|---|---|---|
| -2.40 to -1.80 | shoulders square up | appears, whole before he moves | stern | his appearing | slow push on both | appearing sound | idle |
| -1.80 to -1.33 | still | goes over, lands in a wide firm stance | eyes locked | none | goes with the stand | none | sees him come |
| -1.33 to -0.85 | still | **both fists pulled back, weight on the rear foot** | the same | none | still | low tense tone | guard up |
| -0.80 to -0.20 | still | ten short punches, right and left in turn, feet planted | the same | one 0.6 to 0.8 m burst each | a few small shakes | "Ora ora ora!", growing | chest jerks, feet stay |
| -0.18 to -0.10 | still | stops dead, right arm all the way back | the same | none | still | voice cut off, low tone | hangs there bent |
| 0 | still | **one huge straight right** | the same | burst 1.8 m, white light, never red, small dust | 2-frame freeze, short strong shake | deep hit with bass, last "Ora!" | thrown back (boss: only the chest) |
| 0.03 to 0.70 | still | arm stays out | the same | fades | draws back a little | dies away | slides back |
| 0.70 to 1.50 | idle, no pose | goes back beside him and fades | the same | his fading | battle view | leaving sound | straightens |

- **Our rule wins:** it costs 1 skill point, not 2.
- **Silent in the design:** the way over ("steps forward"). The move starts 0.4 s earlier than the design for it.
- **Tight spot:** ten hits and the draw-back in 0.8 s means a punch every 4 frames. You see a flurry, you can't count ten.

## Ultimate: THE WORLD! (7.0 s, one enemy, 8 + 1 hits)

| Shot, seconds | Jotaro | Star Platinum | Face | Effect | Camera | Sound | Enemy |
|---|---|---|---|---|---|---|---|
| 1. The stare, -5.0 to -4.0 | head sinks | not there | calm, shadow under the cap, eyes on the enemy | splash picture (0.75 to 0.9 s) | close, pushes until -4.5, then stands | "Star Platinum..." | not seen |
| 2. The words, -4.0 to -3.0 | still, no big gesture | appears behind his shoulder, whole by -3.2 | both calm | his appearing | half figure, still | "The World!" at -3.2, short chord | not seen |
| 3. Time stops, -3.0 to -2.2 | still | lifts one hand | the same | at -2.5 colour drains, everything halts, thin dark veil | both left, enemy right, still | one deep sound, then almost nothing | stops in mid-movement |
| 4. First strike, -2.2 to -1.2 | not seen | one step up, fist back, **waits**, hits at -1.27 | not seen | burst 1 m **stays in the air** | from the side, stops at the end | one punch in the silence | does not move |
| 5. Seven more, -1.2 to -0.5 | not seen | seven punches from -0.93 to -0.53, feet planted | not seen | seven bursts, all stay | side, still | "Ora ora ora!" | does not move |
| 6. The last one, -0.5 to 0.5 | not seen | right fist drawn back **in silence**, then one huge punch at 0, arm stays out | not seen | burst 2 m, ring of bent air, stays | same picture, very slow push | silence, deep hit with bass, fades to nothing | does not move |
| 7. Time runs on, 0.5 to 2.0 | sets his cap straight with one hand (1.1 to 1.5), then idle | draws back and fades (0.7 to 1.1) | unchanged | colour back, all bursts let go, white flash | battle view | everything at once, music back | all damage shows, thrown back, gets up |

- **Decided by section 7:** the punch in shot 4 is hit 1, shot 5 has seven more, the last punch is separate.
- **The stillness is the effect.** It must be a real stop, not a colour filter.
- **Silent in the design:** how the splash picture and the push on his face share shot 1. The picture covers most of it.
  See it in the first film, then ask the owner if it bothers.
- "Good grief." after the cap is the design's own maybe. Leave it out unless a good recording turns up.
- Never add DIO, The World as a figure, or the road roller.

## References to collect before building

The Japanese anime decides; fighting games only help with readability. Nothing is in `inbox/jotaro/` yet. The links are
in the design, section 1.4. Put the stills beside our film and compare them.

| For | Where | What to look for |
|---|---|---|
| Basic | Stardust Crusaders, Jotaro's own fist fights before he relies on the stand (the design names no episode) | how he stands before a blow, how little the other arm moves, how fast he is calm again |
| Light | Episode 47, "DIO's World, Part 3": single punches against DIO | where Star Platinum stands next to him, how a single fist is drawn back, which way he fades |
| Heavy | Jojo wiki, Star Platinum's rush attack (`Steam_Roller`) | how right and left alternate, how many fists are drawn at once, how the "Ora" grows and stops, the last punch |
| Ultimate, face and words | Episodes 47 and 48 | the lowered head, the shadow of the cap, how calm the voice is |
| Ultimate, time stop | Episode 47, and its scene list (`SC_Episode_47`) to find the minute | how the colour changes, what still moves, what you hear, how it starts again |
| Ultimate, cap | any calm ending of a fight | which hand, which fingers, how small the movement is |
| Voices | the same scenes, Japanese | "Star Platinum", "The World!", "Ora" rush and single "Ora!", "Yare yare daze" |

## The kit in our game

| Move | What the rules need | Today | Design section (line) |
|---|---|---|---|
| Basic, +1 skill point | 1 hit by the hero himself, stand not shown | 1 hit by the companion | 123 |
| Light, costs 1 | 3 separate hits by the companion, the last biggest | 5 hits | 251 |
| Heavy, costs 1 (design says 2) | 10 quick hits and 1 big one, by the companion | 1 hit | 445 |
| Ultimate, full energy, any time | world freezes, one enemy, 8 hits and 1 big one, damage shows when it resumes | 2 hits on every enemy, borrowed motion | 690 |

Hit counts and weights are `hits` and `hit_weights` (`game/content_types/damage_effect.gd:9-10`), set in
`content/moves/jotaro_*.tres`. Calling an ultimate at any time already works (`game/combat/battle_sim.gd:345`).

**Trap.** The design counts 60 frames a second. Companion lines count 30
(`game/content_types/companion_path.gd:6`), so halve those numbers.

## What the game cannot do yet

| Needed | What the code does now | Smallest way to add it |
|---|---|---|
| Companion hidden until a move uses it | It comes when its hero first appears and stays all fight (`game/battle/companion_view.gd:2-5`) | A yes/no on the look (`game/content_types/companion_look.gd`): "only during moves". The `companion` cue then brings and removes it, using the existing appear and leave times |
| Everything freezes except hero and companion | **Built**, 28 December: the `world_stop` cue, see "Stopped time: how to use it" below | Nothing to add |
| Hits land, but reactions and damage show together later | **Built**, 28 December: `holds_hits` on the cue that stops time | Nothing to add |
| Grey world | **Built**, 28 December, plain version: the whole 3D picture turns grey, hero too; the screen texts and bars keep their colour | If hero and companion must keep colour (question 3), a screen shader with a mask (more work) |
| Inverted picture | None found. There is a black and white impact drawing (`impact_frame.gd`) | The design does not ask for it. Skip |
| Music stops | Exists: the `music` cue and `music out` rows (`game/audio/audio_hub.gd:190-198`) | Nothing to add |
| Time-stop sound, punch voice lines | The rows exist (slice 8, table below), no move plays them yet | Sound cues in the new move timelines (slice 9) |
| Companion appears, vanishes, moves, strikes many times | Exists: `go`, `rush`, `leap`, `blink` (`companion_path.gd:9`) | Nothing to add beyond the first row |
| Splash picture with title | The splash card exists (`game/battle/splash_card.gd`, `splash_card_look.gd`); Jotaro has no picture or look file | Owner supplies or approves a picture, then a `jotaro_ult_splash_look.tres`. Check how the title text is drawn before adding any |
| Star Platinum in an ultimate | The tool that builds ultimates (`tools/ult/ult.py`) doesn't read the stand's lines (`K` rows) | Let it read them and write the same `companion` cue the other moves use (`tools/anim/wire_move.py:696`) |
| A quick flurry, then one late big hit (heavy and ultimate) | Without hit marks on the hero's clip, a move has one single gap between its hits (`fallback_hit_gap_frames`); with marks each hit has its own time (`cue_player.gd:126-137`). The form check wants 10 frames for each hit | Write the hits as marks for Jotaro's own clip (`content/clip_marks/jotaro.tres`), and one word in the form that says "these hits are one flurry" |
| Bursts that hang still in the air | **Built**, 28 December, part of the world freeze | Nothing to add |
| White burst with a dark outline, purple-blue edge, ring of bent air | The shelf has white-gold, cold white, fire and crimson; no dark outline, no violet | One new colour set and one new burst in `content/presentation/fx_palettes` and `fx_presets` |

## Stopped time: how to use it (for whoever builds the new ultimate)

Two `world_stop` cues in the timeline: `start` (scope MOVE, on the frame time stops, with `holds_hits` on) and `end` (scope
LAST_HIT, on the frame it runs on). Both or neither, and only in a move with `hits_in_turn`. The old ultimate has them as an
example (`content/presentation/timelines/jotaro_ultimate.tres`). How grey, how fast and when bursts hang:
`content/presentation/world_stop.tres`.

- **Bursts that must hang** attach to TARGET, EACH_ENEMY, ENEMY_CENTRE or STAGE_CENTRE. What hangs on the hero, his bones,
  his weapon or the camera runs on.
- **Flinch, flash and the target's hit-stop always wait**, and only the last one shows. Without `holds_hits` the numbers and
  bars show at each blow.
- **All held numbers come in one frame.** With nine hits, look in the film whether they cover each other.
- **What still runs in stopped time:** the companion, stage lights and dimming, the jolt of the arena, props in flight, stage
  sets, the backdrop, sounds, and shaders that scroll by themselves. Keep those out of the frozen shots, or give the freeze
  a call for them.
- The black and white drawing of the last blow shows at the blow, not at the release. Move or drop that cue if it spoils the
  silence.
- A skip, fast autoplay, a break-off or a restart lets time run at once. Nothing to do for it in the timeline.

## Files on disk

- Models: `inbox/jotaro/Jotaro Kujo (Part 4)/` and `inbox/star_platinum/Star Platinum/` (already the Part 3 stand);
  converted copies in `assets/characters/`.
- Reference pictures and clips: `inbox/jotaro/references/` (NOTES.md). Voice recordings: `inbox/jotaro/voice/` (SOURCES.md).
- The skin file, `content/skins/jotaro_default.tres`, plays the JoJo pack's clips (1 January).

## Voices and sounds (slice 8)

Voices: Daisuke Ono, Japanese, files in `assets/audio/jotaro/voice/` (`jotaro_<name>.wav`), English subtitles in
`content/audio/subtitles.tres`. "ASBR" and "Last Survivor" are the two voice collections in `inbox/jotaro/voice/SOURCES.md`.
"Sure" means how sure we are that it is what it says; nobody has listened, only speech recognition and loudness pictures.
Sounds: `assets/audio/jotaro/sfx/`, made by `pipeline/jotaro/make_sounds.py`.

| Wanted | Sound key (files) | Source | Sure | Plays today? |
|---|---|---|---|---|
| Heavy: calm ORA | `jotaro_vo_ora` (`ora_01` to `ora_05`) | ASBR | high | no, for slice 9 |
| Heavy: the last, forceful ones | `jotaro_vo_ora_hard` (`ora_hard_01` to `ora_hard_05`) | ASBR | high | no, for slice 9 |
| Heavy: a rapid ORA ORA run | `jotaro_vo_ora_rush` (`ora_rush_01`, `ora_rush_02`) | `_01` Last Survivor, `_02` ASBR | high / medium | no, for slice 9 |
| Ultimate: 「スタープラチナ…」 | `jotaro_vo_star_platinum` | Last Survivor | high | no, for slice 9 |
| Ultimate: 「ザ・ワールド！」 | `jotaro_vo_the_world` | Last Survivor | good | no, for slice 9 |
| 「やれやれだぜ」 at battle start | `jotaro_vo_battle_start` | ASBR | high | yes |
| 「やれやれだぜ」 on victory | `jotaro_vo_battle_won` | ASBR | high | yes |
| Hurt | `jotaro_vo_hurt` (`hurt_01`, `hurt_02`) | ASBR grunts | medium-low: which grunt the game uses when hit is unknown | yes |
| Heavy hurt | `jotaro_vo_hurt_heavy` (`hurt_heavy_01`, `_02`) | ASBR grunts | medium-low, same reason | yes |
| Defeat | `jotaro_vo_die` (`die_01`) | ASBR grunt | low: not known to be a defeat line | yes |
| Basic and light: no voice | none | | | nothing added |
| Stand appears (low) | `jotaro_stand_appear` | own synthesis | made for this | no: the companion has no sound slot |
| Stand leaves (short, reversed) | `jotaro_stand_leave` | own synthesis | made for this | no: the same |
| Deep punch, deeper, deepest with a sharp end | `jotaro_punch_1`, `_2`, `_3` | Kenney impacts (CC0) with own layers | made for this | no, for slice 9 |
| Arm movement | `jotaro_arm_move` | own synthesis | made for this | no, for slice 9 |
| Time-stop build-up and hit | `jotaro_time_stop_build`, `jotaro_time_stop_hit` | own synthesis | made for this | no, for slice 9 |
| Quiet tone in the stopped world (4 s) | `jotaro_stopped_world_tone` | own synthesis | made for this | no, for slice 9 |
| Time running again | `jotaro_time_resume` | own synthesis | made for this | no, for slice 9 |

Left to do with slice 9: put these keys into the new moves' timelines, and give the companion look
(`game/content_types/companion_look.gd`) an appear and a leave sound.

## Build order (one helper each)

| Slice | Files | Done when |
|---|---|---|
| 1. Companion only during moves (**built**, 28 December; the four old moves bring the stand in, the old ultimate through `jotaro_ultimate.tres`) | `companion_look.gd`, `companion_view.gd`, `content/presentation/companions/star_platinum.tres` | `tests/test_companion_battle.gd` shows it absent at idle and in the basic, present in a move, gone after, and gone after a broken-off move |
| 2. World freeze, with hanging bursts (**built**, 28 December) | `game/battle/world_stop.gd`, `content/presentation/world_stop.tres`, small calls in the battle players | `tests/integration/test_world_stop_battle.gd`: other fighters' time factor is 0 in stopped time and 1 after, also when broken off; an effect started in it is still there at its end and then runs on |
| 3. Held hits (**built**, 28 December) | the same | The same test: health bars and numbers change only at release; totals equal the sim's |
| 4. Grey world (**built**, 28 December, whole picture, no mask) | `lighting_director.gd`, `world_stop.gd` | Tests show the grey coming and going. **Still open:** the two stills, `pipeline/jotaro_time_stop/stills.gd` (its steps run without drawing; no picture was made yet) |
| 5. Kit data | `content/moves/jotaro_*.tres` | `tools/validate_content.gd` passes with 1, 3, 11 and 9 hits, the heavy at 1 skill point and the ultimate on one enemy. Together with slice 9: the old scripts have other hit counts |
| 6. Flurry | `tools/anim/reading.py`, `check_form.py`, `wire_move.py`, `tools/ult/ult.py`, `content/clip_marks/jotaro.tres` | The heavy form passes the check, a form without the flurry word is as strict as before, and the heavy's hits land at -48 to -12 and 0, the ultimate's at -76, -56 to -32 and 0 |
| 7. Stand in the ultimate tool | `tools/ult/ult.py` | `tools/ult/ult.sh jotaro card` has no FAIL line, and `wire` writes the stand's lines |
| 8. References, voices, sounds (BUILT 28 December) | `inbox/jotaro/`, `content/audio/audio.tres`, `subtitles.tres` | The table above is filled with stills and times; Japanese lines cut and named; appearing, leaving, punch and time-stop sounds chosen |
| 9. Build the moves | the four forms, `content/skins/jotaro_default.tres`, `content/presentation/timelines/` | One move per helper: film beside the reference stills, broken things fixed, then the owner plays it |
| 10. Splash picture and look | picture and `jotaro_ult_splash_look.tres`, colour set and burst | The owner has approved the picture |

What waits for what: the basic only needs 8 (stills) and can go first. The light needs 1. The heavy needs 1 and 6. The
ultimate needs 1, 2, 3, 4, 6 and 7. Slices 1, 6 and 8 can run side by side; 7 comes after 6, and 2, 3 and 4 one after the
other, because they touch the same files.

Each slice also runs `tools/check_magic_numbers.sh`. New lengths and strengths go in `content/`.

## Decided

- **Ultimate targets:** one enemy, as designed. Today's hits everyone; slice 5 changes it.
- **Heavy timing and ultimate count:** section 7 of the design.

## Questions for the owner

1. **Which body?** The design describes Jotaro from Part 3 of the story (dark coat); our model is the Part 4 one (white
   coat). The moves work on either. Suggested: get a Part 3 model before the ultimate's close-up is built. Without an
   answer we go on with the white coat.
2. **Do the heavy's ten punches go by too fast?** They fit the design's 0.8 seconds, but each is on screen for a
   fifteenth of a second, so they read as one flurry. Suggested: keep it and judge the first film. The other way is a
   longer flurry, which makes the move about a second longer.
3. **Should Jotaro and Star Platinum keep their colour while the world is grey?** The design only says the battlefield loses
   its colour. Suggested: yes, if the plain version, where all turns grey, looks flat.
