# Kenshiro: beat by beat, and what the game still needs

> **Read this first.**
> - A helper wrote this on 30 December 2026, on the owner's order. **The owner may change any of it.** Who he is and why each move is
>   the way it is: `pipeline/kenshiro/briefs/Kenshiro_design.md`.
> - Kit numbers are placeholders, copied from Gintoki and Jotaro.
> - **None of his four moves is built.** Today he plays Mydei's movements as a stand-in, and players can't meet him yet
>   (`pending_roster = true` in `content/characters/kenshiro.tres`). All four below are new.
>
> Words used here: a **clip** is one recorded movement of the body. The **timeline** is a move's script, and a **cue** is one timed
> instruction in it (play a sound, shake, change the light). A **form** is the filled-in building sheet of one move, a **shot card** the
> same for an ultimate with its camera shots. A **preset** is a saved effect, such as a burst or a crack. A **silhouette** is a black
> outline filled with black. A **hidden point** is a spot on the body his school strikes. To **vanish home** is to disappear and
> stand in his own place again. **Slice** = one piece of work for one helper.

| Move | Form or card (new) | Today | Still to do |
|---|---|---|---|
| Basic, Hidden Point Strike | `Kenshiro_Basic_OneFinger` | Mydei's clip | everything (slice 1) |
| Light, Thousand Kicks | `Kenshiro_Light_ThousandKicks` | Mydei's clip | everything (slice 2) |
| Heavy, Splitting Wave | `Kenshiro_Heavy_SplittingWave` | Mydei's clip | everything (slice 3) |
| Ultimate, You Are Already Dead | `Kenshiro_Ultimate_AlreadyDead` | Mydei's clip | the seven points, the fists, the sky, then the ultimate (slices 4 to 7) |

**In every move:** he stands upright, moves only what he needs, and has lowered his hand before anybody looks. He never checks the
result. One moment where nothing moves; never shorten it to save time. No blood: light, cracks, silhouettes.

**The late hit needs no code.** The damage falls when the enemy's body gives in, not when he touches it. So the touch is only a
picture, and the one real hit in the timeline sits at the later moment. The enemy must not flinch at the touch.

In the tables, seconds count from the main hit: -0.5 is half a second before it.

## Basic: Hidden Point Strike (2.4 s, one enemy, 1 hit)

Look at: `clips/s_one_finger_tv` 12 to 16 s (calm), 28.7 to 35 s (the finger), 36 to 40 s (hand down, nothing happens);
`clips/i_walk_in_cloak` 26 to 28 s; stills `basic_calm_front`, `basic_finger_on_temple`, `basic_hand_lowered`.

| Seconds | Kenshiro | Face | Effect | Camera | Sound | Enemy |
|---|---|---|---|---|---|---|
| -1.80 to -1.15 | glides over, body upright, arms down; the last step is a plain walking step | calm | a little dust | goes in with him, no cut | two boots on stone; voice from -1.80: 死ぬのはお前だ, "You're the one who will die." | idle |
| -1.15 to -0.95 | right arm rises, one finger out, no wind-up | calm | none | the same | cloth | sees the finger, too late |
| -0.95 to -0.55 | **fingertip on the forehead, nothing moves** | calm, eyes on the enemy | none | still | a very small tap; he goes on speaking until about -0.26 | **doesn't flinch**, stares |
| -0.55 to -0.35 | takes the finger away, lowers the hand, turns his shoulder to go | the same | none | still | the end of the line | puzzled |
| -0.35 to 0 | stands half turned away | doesn't look | none | still | after the last word (-0.26) nothing | looks at itself |
| 0 | doesn't move | the same | small bright point at the forehead, thin rays out of it | tiny shake | deep dull thud from inside | jolts from the inside, head back |
| 0.10 to 0.60 | vanishes home, idle | calm | gone | eases back | | staggers, straightens |

The line is not said every time; each sound in the game has a "chance" setting for that. No face shot: this is the move you see most. Big enemies: the finger goes to the chest if the forehead is out of reach.

## Light: Thousand Kicks (2.7 s, one enemy, 3 hits, shared 1 to 1 to 2)

Look at: `clips/u_thousand_kicks_tv_720` 13 to 18 s; sheet `k3_thousand_kicks_tv`; stills `light_hangs_in_air`, `light_arms_wide`,
`light_kick`; `clips/f_thousand_kicks` 15 s (the foot goes through the ground).

| Seconds | Kenshiro | Face | Effect | Camera | Sound | Enemy |
|---|---|---|---|---|---|---|
| -2.10 to -1.45 | three fast steps | eyes narrow | dust | low beside him | steps | guard up |
| -1.45 to -1.25 | left foot **stamps**, the floor cracks under it | the same | small crack, dust ring | tiny shake | stone cracks | looks down |
| -1.25 to -0.85 | straight up, knees loose | the same | dust falls off his boots | low, looking up at him | air | looks up |
| -0.85 to -0.60 | **hangs, upright, both arms spread wide** | calm | a dark red wash behind him, streaks running down, as in the anime | still | nothing | guard goes up |
| -0.46 | left foot, sideways across the head | shouts | small burst | still | hit; voice from -0.50: cry, "Atatata!" | thrown to one side |
| -0.23 | right foot, the other way | shouts | small burst, other side | still | hit | thrown to the other side |
| 0 | **both knees up, then one foot straight into the chest** | shouts | the biggest burst, red wash gone | hard little shake, short stop | the deepest hit | slides back two steps, feet on the ground |
| 0.10 to 0.35 | lands upright, arms come down | silent | dust | sinks with him | boots | bent over |
| 0.35 to 0.60 | vanishes home | calm | none | eases back | | straightens |

The arms stay wide the whole time he is in the air. That is the picture people know; arms at the body would make it any flying kick.
His head stays level while the legs work.

## Heavy: Splitting Wave (4.3 s, one enemy, 1 hit)

Look at: `clips/t_splitting_wave_tv_720` 14 s (hand before his face), 19 to 26 s (up, down), 27 to 31 s (line of light);
`clips/k_lostparadise_kamiya` 57.5 to 61 s; `clips/e_overhead_chop` (the same blow on the Fang King, with the thumb folding in); stills
`heavy_hand_before_face`, `heavy_hand_up`, `heavy_chop_lands`, `heavy_chop_from_above`, `heavy_line_of_light`.

| Seconds | Kenshiro | Face | Effect | Camera | Sound | Enemy |
|---|---|---|---|---|---|---|
| -3.20 to -2.60 | walks the last steps, stops | calm | none | from the side, wide | boots, wind | guard up |
| -2.60 to -1.70 | **open right hand rises between his eyes and the enemy** | one eye beside the hand | none | cut: close, past the hand on his eyes | the wind dies | leans in |
| -1.70 to -1.20 | the thumb folds in; **nothing else moves** | the same | light on the edge of the hand | creeps closer, very slowly | nothing at all | swallows, half a step back |
| -1.20 to -0.40 | the hand goes up, slowly, arm straight | eyes stay on the enemy | the picture gets a little darker | cut: low behind the enemy, he stands over it | a long breath in | arms up in front of the head |
| -0.40 to -0.10 | **hand at the top, still** | the same | none | still | nothing | frozen in fear |
| -0.10 to 0 | falls, straight down, knees bend with it | shouts | thin upright line of light behind the edge of the hand | still | voice from -0.12: cry, "Wataa!" | |
| 0 | hand stays at the end of the blow | the same | the line runs from top to bottom through the picture | short stop, then a hard shake | one dry, heavy crack | head and knees dip |
| 0.12 to 0.30 | still down | eyes hidden | **nothing** | still | nothing | nothing |
| 0.30 | still down | the same | **the floor behind the enemy splits in one straight line, towards us**, dust jumps out of it | second, deep shake | rock breaking, long | knees give way |
| 0.45 to 0.90 | rises, turns his back | calm | dust drifts | slowly back | small stones | on its knees |
| 0.90 to 1.10 | vanishes home | calm | none | eases back | | gets up |

One blow, one number. The splitting floor is only a picture; it brings no second damage number.

## Ultimate: You Are Already Dead (8.0 s, every enemy, 1 hit)

Look at: `clips/v_hundred_fist_tv_720` (the whole scene in the 1984 anime); `clips/l_hundred_fist_2026` 6 to 14 s (the fists) and 31 to 34 s
(over his shoulder); `clips/k_lostparadise_kamiya` 64 to 74 s (turned away, light breaks out behind him); `clips/o_seven_points_devil_rebirth`
48 to 52 s; `clips/p_death_star_pachislot` 14 to 18 s; stills `ultimate_*`.

| Shot, seconds | Kenshiro | Effect and light | Camera | Sound and voice | Enemies |
|---|---|---|---|---|---|
| **1.** -6.75 to -5.20 | walks towards them, slowly, arms down | the arena goes dark; **above him the seven stars light up, one after another, then a small reddish eighth** | low behind the enemies, he is small, a lot of sky | wind; one soft deep tone for each star | from behind; they raise their guard, nobody looks up |
| **2.** -5.20 to -4.70 | stops, cracks his knuckles | cold light on his edges | close on the fists, his eyes above them | knuckles; then nothing | not seen |
| **3.** -4.70 to -3.20 | the pose, then **fists everywhere** | all black, cold blue-white edges; **fists fly at the camera from all sides**; between them, for a few frames each, the enemies' bodies, where small points of light appear | in front of him, slowly closer; short looks at the enemies in between | fast blows in the air; voice from -4.70: あたたたた…, a cry without a meaning; it **breaks off with the picture** | tremble a little, **no flinch** |
| **4.** -3.20 to -2.60 | stands in their midst, his back to them, arms down | hard cut to daylight, no points to be seen | wide, still | **nothing at all** | look at themselves, unhurt; raise their guard again |
| **5.** -2.60 to 0 | walks one slow step towards us, eyes ahead | daylight; behind him **the points light up one after another, in the shape of the Dipper** | close on his face, the enemies out of focus behind his shoulder | from -2.55: お前はもう死んでいる, "You are already dead."; from -0.45 an enemy: なにっ!?, "What?!" | out of focus; stop in the middle of a step |
| **6.** 0 to 0.70 | doesn't turn round | **all points burst at once**: black silhouettes on red for a few frames, then light breaks out of the bodies | the same shot, nobody moves the camera; one hard shake | on 0, cutting off the enemy's word: one very deep blow, then rays like tearing cloth | thrown back, down |
| **7.** 0.70 to 1.25 | closes his eyes, then home, idle | light comes back, sparks drift | slowly back to the battle view | wind | lie, get up |

- **Shot 4 is the move.** If the barrage gets a big last punch, a flash or a shake at its end, the joke and the chill are both gone.
- **The enemies don't react to the fists.** Their bodies tremble a little, no hit flinch, no damage numbers. All numbers come at 0.
- **The line fits, but only just.** I measured the recording: 2.0 s of speech. It runs from -2.55 to about -0.55, the enemy's word (0.4 s) starts at -0.45, and the burst cuts it off.
- **The eighth star** is small, reddish, beside the second star from the end of the handle. It gets no subtitle: who knows it, knows it.
- **Colour stays and nobody is frozen in shot 4.** The grey, stopped world is Jotaro's.
- **It must read without the subtitle:** a storm of fists, nothing happens, he turns his back, they burst into light.

## References

All in `inbox/kenshiro/references/`; `NOTES.md` there lists every film with its link and which second to look at.

| For | Best one | How good |
|---|---|---|
| Basic | `clips/s_one_finger_tv` | good for the hand and the calm. **Weak:** the finger is seen as one still drawing at the side of the head, and the move whose burst comes three seconds later (episode 38) was not found as a film |
| Light | `clips/u_thousand_kicks_tv_720` | good, the scene itself |
| Heavy | `clips/t_splitting_wave_tv_720`, `clips/k_lostparadise_kamiya` 57.5 s | good, once drawn and once in 3D. No reference shows a floor splitting; that is ours |
| Ultimate, fists | `clips/l_hundred_fist_2026` 7 to 14 s | very good |
| Ultimate, turned away and burst | `clips/k_lostparadise_kamiya` 71.5 to 74 s | very good, 3D and nearly our camera |
| Ultimate, seven points | `clips/o_seven_points_devil_rebirth` | medium: small picture, the points are joined by a line, not lit one by one |
| Ultimate, stars | `clips/p_death_star_pachislot`, `clips/q_trailer_2026` 4 s and 114 s | **weak:** old slot-machine graphics, and two short looks in a trailer |
| His walk | `clips/i_walk_in_cloak` | medium: no whole step from the side |

## The kit in our game

| Move | What the rules need | Before today |
|---|---|---|
| Basic, gives 1 skill point | 1 hit on one enemy | the same |
| Light, costs 1 | 3 hits on one enemy, the last twice as strong | 2 hits, and called "Hokuto Hyakuretsu Ken" |
| Heavy, costs 1 | 1 hit on one enemy | 3 hits |
| Ultimate, full energy | 1 hit on every enemy | 2 hits |

The new counts are already in `content/moves/kenshiro_*.tres`. Until each move is built, Mydei's stand-in clip shows a different number
of blows than the numbers on the screen. Only test battles can see that.

## What the game cannot do yet

| Needed | What it does now | Smallest way to add it |
|---|---|---|
| **Seven points of light on a body**, in the shape of the Dipper, lit one after another, then all bursting | Effects can sit on an enemy's body; none has several points that switch on in turn | One new preset in `content/presentation/fx_presets/` with a small scene: seven points, and one value from 0 to 1 that says how many are lit. No change to the battle code |
| **Fists all round him, flying at the camera** | The `set` cue can show a scene that plays by itself | One scene: about 14 copies of his own forearm and fist, taken from his model, each on its own path, plus drawn streaks. No change to the battle code |
| **Night sky with seven stars and one more** | The `takeover` cue replaces the arena's light and sky; there is a black sky (`sky_void`) | One scene with eight points of light that switch on in turn, and his own `content/lighting/kenshiro_ultimate.tres` and `kenshiro_ultimate_takeover.tres` |
| Red wash behind him in the light | The `takeover` and `overlay` cues can colour the picture | Nothing to add; settings only |
| One straight split in the floor (heavy) | `ground_crack` cracks in all directions | One more preset: the same crack as one long line. Settings and a texture |
| Thin upright line of light (heavy) | Streaks exist (`air_streaks`, `launch_streak`, `slash_arc`) | One preset, thin and upright |
| Black silhouettes on red | The drawing exists (`game/battle/impact_frame.gd`): black fighters on white paper for a moment. Its two colours are one setting for the whole game (`impact_ink`, `impact_paper` in `content/presentation/feedback.tres`) | **The one small code job:** let a move name its own paper colour in its data, everybody else stays white. Without it: black on white, which also works |
| The late hit | A contact can sit at any second | Nothing to add |

Jacket bursting off: not possible with this model (no belly under the jacket) and not planned.

## Sounds still to find

Real recordings only, from games or free libraries: knuckles cracking, a fingertip tap, a dull thud from inside a body, a dry heavy chop,
rock splitting in a long line, a deep soft tone for a star lighting up, many fast fists in the air. Not searched in this job.
Wind, boots, cloth and hits are already used by other heroes.

## Voices

All Japanese, by Akira Kamiya, his voice in the 1984 anime. The files are in `inbox/kenshiro/references/voice/`; none is in the game yet.
A small speech-to-text program wrote the text down and I compared it with the known lines. **Nobody has listened to them:**
whoever puts a line into the game checks it first, above all that it is really Kenshiro speaking.

| When | Line | File | Length |
|---|---|---|---|
| Basic, not every time | 死ぬのはお前だ, "You're the one who will die." | `you_are_the_one_who_dies.wav` | 1.75 s (speech 1.5) |
| Light, on the three kicks | cry, "Atatata!" | `cry_atatata_short.wav`, cut to about 1.1 s | 1.48 s |
| Heavy, on the blow | cry, "Wataa!" | `cry_uwataa.wav` | 1.40 s |
| Ultimate, shot 3 | cry, "Atatatata!" | `cry_atatata_long.wav`, the first 1.5 s | 4.50 s |
| **Ultimate, shot 5** | お前はもう死んでいる, "You are already dead." | `already_dead_tv_1984.wav`, from episode 1 itself | 2.26 s (speech 2.0) |
| Ultimate, the enemy | なにっ!?, "What?!" | `enemy_nani.wav`, not Kenshiro; speaker unknown | 0.55 s |
| His turn | 死ぬ者に教える名などない, "I have no name to give a man about to die." | `no_name_for_the_dying.wav` | 2.70 s |
| His turn, second line | 貴様には地獄すら生ぬるい, "Even hell is too good for you." | `even_hell_is_too_good.wav` | 2.35 s |
| Ultimate ready | 貴様は長く生き過ぎた, "You have lived too long." | `lived_too_long.wav` | 2.28 s |
| He is hit | a short breath | `breath.wav`, speaker not proven | 0.40 s |
| Spare | the names of two techniques, two more cries, and 悲しい男よ、誰よりも愛深きゆえに ("Sad man, because your love was deeper than anyone's") | `name_hundred_fists.wav`, `name_splitting_wave.wav`, `cry_uwataa_2.wav`, `cry_ata.wav`, `sad_man.wav` | 0.9 to 3.9 s |

A cry has no meaning, so its subtitle is only the sound, "Atatata!". Sources: the slot-machine game "Hokuto no Ken" for PlayStation 2
(clean, no music), the 1984 anime itself, and a comparison of his actors. Links in `docs/assets/kenshiro.md`. The program could
not write down the cries, which is normal. For winning and falling no line was found.

## Build order (one helper each)

| Slice | Files | Done when |
|---|---|---|
| 1. The basic | form `Kenshiro_Basic_OneFinger`, clip, `content/presentation/timelines/kenshiro_basic.tres`, one small point-of-light preset | In the film the enemy stands still while the finger is on it, his hand is down before the jolt, and you can name the move without the subtitle |
| 2. The light | form `Kenshiro_Light_ThousandKicks`, clip, timeline, crack and burst settings | He hangs for a readable moment with both arms wide, three separate kicks can be counted, the enemy's feet stay on the ground |
| 3. The heavy | form `Kenshiro_Heavy_SplittingWave`, clip, timeline, the straight crack and the line of light | The hand before his eyes is readable, the blow takes at most 6 frames (at 60 a second), the floor splits after the blow and not with it |
| 4. The seven points | one new preset with its scene | A film shows them light one by one on a small and on a big enemy, in the shape of the Dipper, then burst |
| 5. The flying fists | one new scene | A film shows him in front of black with fists coming at the camera; no fist looks cut off at the elbow, his face stays visible |
| 6. The night and the stars | light and takeover files, the star scene | A still from behind the enemies shows him small below the seven stars and the red one, with all of it on the screen |
| 7. The ultimate | the paper colour per move (`game/battle/impact_frame.gd` and the setting it reads, with a test), then the **shot card** `Kenshiro_Ultimate_AlreadyDead`, then clips, camera, timeline, voice rows | The card has no FAIL line; the blow falls after the last word; in shot 4 nothing moves but the enemies' guard |
| 8. Small moments | turn, win, hurt, fall, voice rows | Each plays once in a test battle and he never takes a fighting stance |

What waits for what: **every slice that films him waits until his hair and cloth bones have been joined** (another helper is on them
today). **4 can go at once,** it needs only enemies. **1, 2, 3, 5 and 6 can go side by side** after that. 7 needs 4, 5 and 6. 8 needs nothing but his model. Slice 1 first
if there is a queue.

If there is only time for one, take slice 1: it shows who he is, and it is the move people see most.

## Decided

- The Hundred Fists moved from the light into the ultimate, because it needs the silence after it. The light became the Thousand Kicks.
- One finger in the basic, not two and not a fist.
- The delay is used twice only: short in the basic, long in the ultimate. Light and heavy hit at once.
- The ultimate strikes every enemy in the same instant, not one after another.
- Akira Kamiya's recordings for all his lines. The enemy's "What?!" is heard once, in the ultimate.
- The assist keeps the name "Hokuto Zankai Ken", the support skill stays as it was.

## Questions for the owner (nothing waits for them)

1. **The enemy's "What?!"** (なにっ!?) after his sentence is loved by fans and close to a joke by now. Keep it? **My pick:** yes, once, short, cut
   off by the burst. In the 1984 episode the enemy answers like that too.
2. **The voice.** Akira Kamiya (1984) or the actor of the 2026 anime, Shunsuke Takeuchi? **My pick:** Kamiya. Everybody knows the sentence
   in his voice, and we have clean recordings of him.
3. **The light is the Thousand Kicks,** a move from the anime that is not in the manga. All right? **My pick:** yes. It is the only move of
   his that looks different from the first moment, and the Hundred Fists have a better place in the ultimate.
4. **The jacket that bursts off.** Shall somebody give the model a body under the jacket later, for a second form? **My pick:** yes, but
   only after his four moves.
