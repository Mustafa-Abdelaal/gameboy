# Welt's ultimate: chain line and shot table (29 December, run 1)

**Chain:** his cane gathers the light, he thrusts it at us, the flare from his hand becomes the black hole, it pulls the
enemy and then us in, we fall through into white, one slash cuts the hole open, the light of that cut is behind him as he
pushes his glasses up, the arena comes back with the same red line still in the air, he snaps the cane and the line
explodes on the enemy.

Times are game seconds. Hit 1 = 3.60 (the hole closes on the enemy). Hit 2 = 9.15 (the blast). `build.py` holds the same
times and writes the timeline, the effect schedules and the cameras from them: change a time there, never in two places.

| Shot | Time | Body (clip) | Camera | Effect and light on him | Carries over the cut |
|---|---|---|---|---|---|
| 1 Splash | 0.10-1.28 | drawn picture | creeps closer | lightning runs over the card | pink light |
| 2 Gather (side) | 1.28-2.45 | `Skill02`: swings the cane down and up, then back (this is the coil) | slides in along his side | pink light runs along the cane; pink edge on his coat | the cane is still swinging at the cut |
| 3 Thrust (low, tilted) | 2.45-3.43 | `Skill03`: hand shoots out at 2.95-3.05 (release) | from below, sinks and rolls on | bolts from the hand, real colours, pink light grows | cut on the brightest picture: the flare |
| 4 Hole | 3.43-4.85 | the enemy is dragged in | falls in, rolls | flare becomes the ring; rocks spiral in | the ring's middle |
| 5 Fall | 4.85-5.98 | none (us) | races down the tunnel | streaks, flame, white at most 0.15 s, black 3 pictures | white, black, first sliver of the cut |
| 6 Slash | 5.98-6.90 | none | small tremble | ragged cut, rock inside, sparks | the pink-white line |
| 7 Glasses to end | 6.90-end | `Skill03_End` from 6.70: glasses 6.9-7.6, flourish 8.0-8.8, snap 9.0-9.1 | ONE move: starts at his face, backs out, kicks at the blast, eases home | cut's light behind him 7.1; arena and red line from 7.17; blast lights him and the floor | red line |

Weight chain of the blast: coil = arm drawn up 8.7-8.9, release = snap 8.95-9.1, travel = the red line snaps tight
9.05-9.15, contact 9.15 (freeze, kick, flash), the enemy is thrown at once, wave and dust 9.2-9.8, aftermath 9.8-10.6.

What the clips really do (measured, `RightHand` speed): `Skill03_Full` keeps the body frozen from 1.4 to 3.8 s and thrusts
at 3.95 s. The old film started it so that the thrust came AFTER the cut to the hole, so nobody ever saw it. The short clips
`Skill02` (moves from its first picture), `Skill03` (thrust at 0.6-0.7 s) and `Skill03_End` (snap at 2.3-2.4 s) replace it.

## Still wrong after run 1

Judged from the run 1 film (30 pictures a second, processor route), beside the reference film at matching moments:
`reports/morning/2026-12-29/welt_ultimate_run1_compare.png`. Times: ours / reference, in film seconds. Nothing below is fixed yet.

| Shot | Time (ours / ref) | What is wrong against the reference | Where to fix it |
|---|---|---|---|
| 1 Splash | 0.7 / 0.7 | Close match. The red lightning is thicker than the reference's | `welt_ult_splash_look.tres` |
| 2 Gather | 1.5-2.4 / 1.8 | The pink light is a flat blob over his legs; the reference has thin pink lightning along the cane. The arena is too bright. Two violet upright lines at the left at 2.37 | `smear` and `gather` in `welt_ultimate_cane` |
| 3 Thrust | 2.7-3.2 / 3.0 | The cane is tucked away; the reference has it big, from the lower left corner to his hand. The good pose is at clip time 0.55-0.6 s, and we slow down too early. Red is too pale | second `Ani_Skill03` cue in `build.py`: about 2.66 at pace 0.12 (now 2.60 at 0.2) |
| 3 Flare | 3.30 / 3.25 | A thin star; the reference is a big white and magenta smear with motion blur | `plate_hand` |
| 4 Hole | 3.45-4.7 / 4.2 | Works. The number shows about 0.15 s before the planned hit; the ring is thinner and less pink; the yellow enemy is smaller | `welt_hole_plate.gdshader` |
| 5 Fall | 4.87-5.03 / about 5.0 | The rainbow arc ends in a hard straight cut: the seam of `atan` in `ring_piece()` | `welt_dive_plate.gdshader`: use the direction, not the angle, for the noise |
| 6 Slash | 6.0-6.9 / 6.9 | The cut hardly changes between 6.2 and 6.7, so it still reads as a held picture. The reference shows the round black hole behind it; our circle is almost invisible | `welt_slash_plate.gdshader` |
| 7 White | 7.27 / 7.68 | He turns grey in the white; the reference keeps him nearly black with glowing glasses | `welt_silhouette_plate.gdshader` |
| 7 Red line | 7.4-8.9 / 8.06-9.45 | Broad and pale pink; the reference is thin and deep red. Our arena is lighter and he is less dark | `scar`, silhouette plate |
| 7 Snap | 8.25-9.1 / 9.45 | The cane does not glow; the reference has it upright, glowing red, close to us. This is the link "snap causes blast" and it is weak | `gather` at 8.25 is not visible |
| 7 Blow | 8.97-9.14 / about 9.7 | Number and white enemy at 8.97, blast picture at 9.14: the freeze is spent before the blast. The white wedge does not show | put `blast_plate`, `strike` and the silhouette's dark moment in an own schedule with scope LAST_HIT |
| 7 Gold diamond | 9.01-9.24 / none | The shared hit spark (`_element_spark` in `battle.gd`) | `element_spark = false` in Welt's ultimate style |
| 7 Blast | 9.21-9.5 / 9.78 | Flat pink spikes like a paper star cover him; the reference has torn light behind and a dark, blurred Welt in front | take `strike` out or make it much smaller; let `blast_plate` do it |
| 7 End | 9.6-10.9 / 10.1 | The camera goes too far away and he turns small; the reference stays at half body with magenta still in the air | keys 62-118 of `face` in `build.py` |
| Sound | all | Built from his real sounds on the new beats, but nobody has listened to the mix yet | `tools/watch_film.sh listen` |
