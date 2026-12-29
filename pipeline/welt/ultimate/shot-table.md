# Welt's ultimate: chain line and shot table (29 December, after run 2)

**Chain:** his cane gathers the light, he thrusts it at us, the flare from his hand becomes the black hole, it pulls the
enemy and then us in, we fall through into white, one slash cuts the hole open, the light of that cut is behind him as he
pushes his glasses up, the arena comes back with the same red line still in the air, he snaps the cane and the line
explodes on the enemy.

Times are game seconds. Hit 1 = 3.60 (the hole closes on the enemy). Hit 2 = 9.15 (the blast) on paper; in the film it lands at about 8.98
(`LANDS` in `build.py`), so everything of the blow hangs on the hit itself (scope LAST_HIT). `build.py` holds the same
times and writes the timeline, the effect schedules and the cameras from them: change a time there, never in two places.

| Shot | Time | Body (clip) | Camera | Effect and light on him | Carries over the cut |
|---|---|---|---|---|---|
| 1 Splash | 0.10-1.28 | drawn picture | creeps closer | lightning runs over the card | pink light |
| 2 Gather (side) | 1.18-2.45 | `Skill03_Ready`: hands on the planted cane | slides in along his side | one thin pink ribbon sweeps past twice, violet lightning at the cane, pink light on his coat | pink light |
| 3 Thrust (low, tilted) | 2.45-3.43 | `Skill03`: hand shoots out at 2.95-3.05 (release) | from below, sinks and rolls on | bolts from the hand, his real colours kept dark, the cane glows pink along its whole length (`cane_pink`, made by `build.py` from the red one) | cut on the brightest picture: the flare |
| 4 Hole | 3.43-4.85 | the enemy is dragged in | falls in, rolls | flare becomes the ring; rocks spiral in | the ring's middle |
| 5 Fall | 4.85-5.98 | none (us) | races down the tunnel | streaks, flame, white at most 0.15 s, black 3 pictures | white, black, first sliver of the cut |
| 6 Slash | 5.98-6.90 | none | small tremble | ragged cut, rock inside, sparks | the pink-white line |
| 7 Glasses to end | 6.90-9.75 | `Skill03_End` from 6.70: glasses 6.9-7.6, flourish 8.0-8.8, snap about 8.9 | ONE move: starts at his face, backs out to half body and stays there | cut's light behind him 7.1; he is black until 8.2; red line from 7.17; cane glows red from 7.8; black for 3 pictures, then the blast | red line |
| 8 Black | 9.75-10.2 | walks home unseen | jumps to the battle view under the black | none | the arena fades up |

Weight chain of the blast: coil = arm lifts the red cane 8.4-8.8, release = snap 8.85-8.9, a held breath in black 8.93, contact 8.98
(white burst, freeze of 6 frames, kick, number), torn shards on magenta 9.05, lightning 9.1-9.4, ribbons and crystals until 9.7.

What the clips really do (measured, `RightHand` speed): `Skill03_Full` keeps the body frozen from 1.4 to 3.8 s and thrusts
at 3.95 s. The old film started it so that the thrust came AFTER the cut to the hole, so nobody ever saw it. The short clips
`Skill02` (moves from its first picture), `Skill03` (thrust at 0.6-0.7 s) and `Skill03_End` (snap at 2.3-2.4 s) replace it.

## Still wrong after run 2

Judged from `reports/morning/2026-12-29/welt_ultimate_final.avi` beside the reference (`welt_ultimate_final_compare.png`).
Times: ours / reference, in film seconds.

| Shot | Time (ours / ref) | What is still different | What it would take |
|---|---|---|---|
| 7 Cane before the snap | 8.5-8.85 / 9.37-9.5 | He holds the glowing cane level at shoulder height; in the reference it stands upright beside him | the original moves the cane on its own there: a separate cane track, which our clips don't have |
| 7 Coat | 7.1-7.5 / 7.6-7.9 | The coat's tail hardly flies up behind the dark figure | cloth movement in the clip or a wind kick on his coat bones |
| 3 Thrust, end | 3.2-3.42 / 3.2-3.4 | His head is out of the picture and the arm hides the hand; the reference keeps face, hand and cane in view | another end for the `low` camera in `build.py` |
| 3 Thrust, start | 2.45-2.75 / 2.5-2.7 | The cane is still half behind his arm; from 2.8 s it comes big from the lower left corner, as in the reference | another start pose |
| 5 Fall, end | 5.85-6.05 / 5.93-6.3 | The white lasts about 0.1 s, then black about 0.1 s; the reference stays white about 0.3 s and is black for one picture | longer white in `plate_dive`, `blackbar` 0.06 s shorter |
| 8 Blast | 8.98-9.1 / 9.7-9.8 | Clean white spikes on black, then shards; the reference is one blurred magenta-white smear | blur in `welt_blast_plate.gdshader` |
| Arena | 1.3-2.4, 7.4-9.7 | Lighter and browner than the reference's night | the arena's own light; not changed for one move |
