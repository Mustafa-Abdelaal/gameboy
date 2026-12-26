# Jotaro, ultimate: THE WORLD!

7 seconds, as designed (60 frames a second; frame 0 = the last punch). One enemy. Seven shots, in the owner's order and at his frames.
Source: the owner's design, section 5, with the hit count of section 7: first strike 1 + seven more + one final punch = 9 hits.
There was no card before this one. Today's ultimate borrows Mydei's motion and hits every enemy; this card replaces that.

## The idea in plain words

Jotaro looks at the enemy, quite calm. His stand appears behind his shoulder and he says two words. Everything stops: colour, dust, cloth, the enemy, the sound. In that silence Star Platinum walks up, hits once, then seven times more, and each burst stays hanging in the air. One last punch, far bigger. Then time runs again and all of it lands at once. Jotaro sets his cap straight.

The stillness is the effect. If the world doesn't really stop, the move isn't finished, however good the punches are.

## Voice (Japanese; not recorded yet, so no `N` rows)

| Frame | Who | Line | Subtitle |
|---|---|---|---|
| -290 | Jotaro, low and calm | スタープラチナ… | "Star Platinum..." |
| -190 | Jotaro, firm, no shout | ザ・ワールド！ | "The World!" |
| -56 to -31 | Star Platinum | オラオラオラ | "Ora ora ora!" Stops dead at -30 |
| about 90 | Jotaro, may be left out | やれやれだぜ | "Good grief." |

The first two lines are the design's. The subtitle must say what the recording really says.

## Splash picture

45 to 55 frames inside shot 1 (about -300 to -250), not added to the 7 seconds. Wide picture: Jotaro left of the middle from the waist up, one eye visible under the cap; Star Platinum behind him to the right, fists ready; dark navy and purple. Text: 空条 承太郎, THE WORLD!, STAR PLATINUM, "A moment outside of time." No clocks, gears or runes. The picture doesn't exist: the owner supplies or approves it.
It covers most of shot 1, so his face is only free from about -250. The design doesn't solve this. Look at it in the first film: either the splash comes in later or shot 1 gets longer.

## Good to know while building

- **The ultimate tool can't move a stand yet.** `tools/ult/ult.py` reads no `K` rows. They stand here so that the plan is complete; until slice 7 of `docs/plans/jotaro-moves.md` is done, `wire` leaves Star Platinum out. The uneven hit times need slice 6.
- **The real time stop doesn't exist yet** (slices 2, 3 and 4): the world standing still, hits that show later, the grey world. The `B` rows name them. `stage dark` is not used in its place: the design wants colour drained, not a dark arena.
- **The enemy doesn't react between -150 and 30.** The checker wants a reaction on frame 0, so that `E` row says `jolt` with "frozen: does not move". The builder leaves that motion out once the world stop exists; what is seen is only the burst.
- **The one FAIL line of `ult.sh jotaro card`** ("no K row has the companion at the enemy") is the missing stand support above, not a fault of the card.
- Star Platinum crosses 11.5 metres in shot 4. The design says "one controlled step": the shot begins with him already near the enemy, so the long way isn't seen.
- The design puts shot 7 in the battle camera. The card does the same, so the cap is adjusted small in the picture. A closer camera would be a change of design.
- Star Platinum keeps his size, also against a boss. No DIO, no second stand called The World, no road roller.
- The 11.5 metres and where the stand stops are the battle's own; the picture must work for the Part 4 and the Part 3 model. In shot 1 the cap's shadow must fall over the eyes on either.

```form
MOVE: Jotaro_Ultimate_TheWorld
HERO: jotaro (bare hands, long coat, cap; his stand Star Platinum fights for him)
KIND: ultimate
TARGET: one enemy
SENTENCE: Jotaro lowers his head and names his stand; time stops and all colour and sound drain away; Star Platinum hits the frozen enemy eight times and then once with everything; time runs on, all the blows land together, and Jotaro sets his cap straight.
FEEL: calm, cold, absolutely still, then one huge release
REFERENCE: Stardust Crusaders episodes 47 and 48, the fight against DIO; the owner's design, section 5
MUST_READ_AS: his calm face, then his stand behind him; the whole world stands still while only the two of them move; everything lands at once when time runs on
MUST_NOT: an angry face or a shout; a big summoning gesture; an enemy that moves while time is stopped; clocks and gears; DIO; a giant stand
WEAPON: none
COLOUR: grey world with a thin dark blue-purple veil; white bursts with dark outlines
S | -300>-240 | cut | FACE@150 | push, slow_end, stand=30 | 0 | middle | not seen | his face under the cap: the head sinks, a shadow falls over the eyes, he looks straight at the enemy
S | -240>-180 | cut | HALF@150 | still | 0 | middle | not seen | Star Platinum comes out of the air behind his shoulder, two calm faces, he says the words
S | -180>-130 | cut | LOW_BEHIND@35 | still | 0 | left | right | both of them left, the enemy right: the stand lifts a hand, the colour runs out of the world and everything stops
S | -130>-70 | cut | T_WIDE@90 | push, stand=30 | 0 | not seen | right | from the side: the stand steps up to the frozen enemy and hits once, the burst stays in the air
S | -70>-30 | cut | T_HALF@90 | still | 0 | not seen | right | seven more punches, seven more bursts hanging there
S | -30>30 | runs on | T_HALF@90 | push, even | 0 | not seen | right | silence, the fist goes back, one huge punch; the burst and the enemy hang there
S | 30>120 | runs on | game idle | - | 0 | left | right | colour and sound come back, all blows land together, the enemy is thrown; Jotaro sets his cap straight
A | -300>-270 | gesture | none | none | upright | none | planted | ease  | stands a little turned, the head sinks slowly, eyes stay on the enemy; both hands hang loose | imported/Idle_Calm
A | -270>-180 | hold    | none | none | upright | none | planted | drift | quite still while the stand appears; both hands hang loose | imported/Idle_Calm
A | -180>-90  | hold    | none | none | upright | none | planted | drift | quite still, coat stopped in the air; both hands hang loose | imported/Idle_Calm
A | -90>0     | hold    | none | none | upright | none | planted | drift | quite still; both hands hang loose | imported/Idle_Calm
A | 0>66      | hold    | none | none | upright | none | planted | drift | quite still, coat falls when time runs on; both hands hang loose | imported/Idle_Calm
A | 66>90     | gesture | R_hand | up | upright | none | planted | ease  | tips his hat straight with the right hand, two fingers on the brim; left hand hangs loose | recipe
A | 90>120    | ready   | none | none | upright | none | planted | ease  | the hand sinks, his normal stand; both hands hang loose | imported/Idle_Calm
E | -300>-150 | stand | in its idle
E | -150>0  | stand | frozen in the middle of a movement; eight bursts stand on its chest and it does not move
E | 0>30    | jolt | frozen: does not move, the biggest burst stands on its chest
E | 30>40   | jolt | all nine blows land at once
E | 40>66   | skid | thrown back on both feet (a boss: only the chest is thrown back)
E | 66>120  | recover | straightens, back in its place
K | -300>-240 | stay | home | - | not there yet
K | -240>-130 | stay | home | - | appears behind his shoulder, head and shoulders first, whole by -190; from -180 lifts one hand; still from -150
K | -130>-101 | go   | front_of_target | 1.0 | one controlled step up to the enemy, right fist goes back
K | -101>-80  | stay | front_of_target | 1.0 clip Punch_Cross x0.15 | stands firm, right fist ready
K | -80>-58   | stay | front_of_target | 1.0 clip Punch_Cross hit 8 on -76 x4 | hit 1, right fist
K | -58>-54   | stay | front_of_target | 1.0 clip Punch_Jab hit 6 on -56 x5 | hit 2, left fist
K | -54>-50   | stay | front_of_target | 1.0 clip Punch_Cross hit 8 on -52 x5 | hit 3, right fist
K | -50>-46   | stay | front_of_target | 1.0 clip Punch_Jab hit 6 on -48 x5 | hit 4, left fist
K | -46>-42   | stay | front_of_target | 1.0 clip Punch_Cross hit 8 on -44 x5 | hit 5, right fist
K | -42>-38   | stay | front_of_target | 1.0 clip Punch_Jab hit 6 on -40 x5 | hit 6, left fist
K | -38>-34   | stay | front_of_target | 1.0 clip Punch_Cross hit 8 on -36 x5 | hit 7, right fist
K | -34>-18   | stay | front_of_target | 1.0 clip Punch_Jab hit 6 on -32 x5 | hit 8, left fist, then dead still
K | -18>-6    | stay | front_of_target | 1.0 clip Punch_Cross x0.15 | right fist all the way back, held
K | -6>40     | stay | front_of_target | 1.0 clip Punch_Cross hit 8 on 0 x2.5 | the last punch, right fist, the arm stays out
K | 40>66     | go   | home | - | draws back beside Jotaro and fades
K | 66>120    | stay | home | - | gone
C | -76 | companion | chest | hit | 0.00 | L2 | 0 | white burst with a dark outline, 1 m, stays hanging | hit_heavy_body, alone in the silence
C | -56 | companion | chest | hit | 0.00 | L1 | 0 | white burst, 0.6 m, stays hanging | hit_heavy_body, dry
C | -52 | companion | chest | hit | 0.00 | L1 | 0 | white burst, 0.8 m, stays hanging | hit_heavy_body, dry
C | -48 | companion | chest | hit | 0.00 | L1 | 0 | white burst, 0.7 m, stays hanging | hit_heavy_body, dry
C | -44 | companion | chest | hit | 0.00 | L1 | 0 | white burst, 0.9 m, stays hanging | hit_heavy_body, dry
C | -40 | companion | chest | hit | 0.00 | L1 | 0 | white burst, 0.6 m, stays hanging | hit_heavy_body, dry
C | -36 | companion | chest | hit | 0.00 | L1 | 0 | white burst, 0.8 m, stays hanging | hit_heavy_body, dry
C | -32 | companion | chest | hit | 0.00 | L1 | 0 | white burst, 1 m, stays hanging | hit_heavy_body, dry
C | 0 | companion | chest | hit | 0.00 | L4 | 2 | white burst with a dark outline, 2 m, a ring of bent air; stays hanging | hit_heavy with a deep bass, then the rumble fades to nothing
G | -300 | 0.0 | 11.5 | 0.0 | 0.0
G | 40   | 0.0 | 11.5 | 0.0 | 0.0
G | 66   | 0.0 | 13.5 | 0.0 | 0.0
G | 120  | 0.0 | 11.5 | 0.0 | 0.0
F | -300>120 | focused | target | sinks a little until -270, then the same calm look to the end
V | -80>30 | hit_blunt light M | CORE | target's chest | 1 m, hangs still until 30 (missing: a held effect)
V | -56>30 | hit_blunt light S | CORE | target's chest | seven bursts of 0.6 to 1 m next to each other, hang still until 30 (missing)
V | -2>30  | hit_burst light XL | CORE | target's chest | 2 m, dark outline and a ring of bent air (missing)
V | 30>60  | hit_burst light XL | CORE | target's chest | all bursts let go together, one white flash
W | -150>30 | world stands still: enemy, others, dust, cloth, lights (missing) | only Jotaro and Star Platinum move
W | -150>30 | colour drains out, thin dark blue-purple veil (missing) | colour comes back in one go at 30
W | -150>30 | music out, fade=0.2, back=0.3 | the battle music is gone while time stands still
N | -150 | layer_lattice_suck | one deep sound: the world stops (stand-in)
N | -6   | swing_heavy        | the last fist
N | 30   | break_layer_blast  | time runs on, everything lands (stand-in)
D | -300>-150 | coat | a light sway
D | -150>30   | coat | stands still in the air
D | 30>90     | coat | one gust, then settles
B | Star Platinum in the ultimate tool | grey | tools/ult/ult.py says K rows are read
B | world stop | surroundings | game/content_types/timeline_cue.gd says a cue `world_stop`
B | splash picture | surroundings | content/presentation/jotaro_ult_splash_look.tres
B | body clip | clip | pipeline/jotaro/recipes/Jotaro_Ultimate_TheWorld.move.json
```
