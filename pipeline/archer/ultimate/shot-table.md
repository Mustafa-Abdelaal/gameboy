# Archer's ultimate (Unlimited Blade Works): shot table

**The chain in one line:** he opens his eyes, the world of swords opens round him, the swords hang in the sky and tremble, his arm comes
down once, they strike the enemy in three waves, each bigger than the last, then nothing for a quarter of a second, then one huge blade,
the picture turns black and white, and the enemy goes up in one ball of fire with the blade standing in it.

**His body:** Star Rail's own clip, untouched. One calm arm movement. All weight is in the swords, camera, light, enemy, fire and sound.

Times are game seconds; they live in `build.py` (Star Rail's film second = ours + 1.40). Run `python3 pipeline/archer/ultimate/build.py`.

| Time | Shot | Body | Camera | Effect | Two of three that work | Carries over the cut | Light on him |
|---|---|---|---|---|---|---|---|
| 0-0.80 | Card | - | - | splash picture | effect | blue light | - |
| 0.80-1.25 | Stance | ready pose | Star Rail's | blue flames | body + effect | blue flames | blue |
| 1.25-2.13 | Face | eyes start shut and open at 1.50 | Star Rail's, lens widens | flames, lightning | body + camera | he stays in the middle | blue one side, orange the other |
| 2.13-2.66 | Dome | arms out, small | races back, low | the dome of light bursts open | camera + effect | he stays in the middle | blue |
| 2.66-3.28 | Behind him, low (ours, from the owner's list) | stands, coat | 0.2 m over the ground, creeps up and in | gears turn and tower over him | camera + effect | the gears | orange from the sky, blue edge |
| 3.28-6.05 | Swords in the sky | - | Star Rail's flight | printed one after another; from 4.9 a whole sky of them, trembling harder and harder, at 5.86 all drop | camera + effect | swords fall out of the picture | - |
| 6.05-6.68 | Arm | sweeps down, once | Star Rail's, tilted 16 degrees | swords shoot past the lens | body + effect | a blade wipes the picture | orange behind, blue in front |
| 6.76-7.06 | Wave 1, five fast single blades | enemy bends (hit 1 at 7.06) | small kick | speed lines with an open middle | camera + effect | the lead blade flies into the shot | enemy: blue |
| 7.24-7.40 | Wave 2, dense | enemy bends again, slides back | bigger kick, closer | beams, dust | all three | same shot | blue |
| 7.56-7.76 | Wave 3, from every side, all into the enemy | enemy lifted 1.3 m, then drops back | biggest kick | beams meet at him | all three | same shot | blue, bright |
| 7.78-8.02 | Silence | enemy sways | races back | dark, dust sinks, the huge tip shows at the top | camera + effect | - | dim |
| 8.02-8.12 | The huge blade | struck (hit 2 at 8.12) | hard kick down, 4 pictures frozen | 13 m of steel in six pictures | all three | - | white |
| 8.12-8.40 | Black, white, black, then blue-white glare | thrown | cut hidden under the drawings | Star Rail's drawings | effect | the white heart becomes the fire | - |
| 8.40-9.40 | Fire | in the air, lands | far, low (0.5 m higher than Star Rail's: our ground is flat), jumps up and down twice (`QUAKE`), sinks | ONE ball of fire, rocks, dark ring, smoke; the blade stands in it | camera + effect | fire dims into a dark blink of 0.34 s | orange |
| 9.40- | Home | enemy lies, gets up | normal shot under the blink | dark smoke thins out over the enemy | body + effect | smoke | arena's |

**Sound:** Star Rail's own ultimate sound (`Skill03_02`) starts with the body clip, as in the game. It has its own hole of 0.1 s right before
the final blow; it is cut in two there, so the hole is as long as our silence and the second half starts exactly on hit 2.

**Direction:** effects in the enemies' middle (`place` 2, `attach` 6) lie along the stage's axes, not towards the camera. The camera stands on the
line from the enemies to the heroes, 59 degrees round from the stage's +Z. `turned()` in `tools/fx/make_archer_ult.py` turns the scenes to it.

**Still different from Star Rail (after run 1):** the gloved hand that reaches into the lens in the face shot (our export of the clip leaves that
arm at his side); he is a bit too bright in the arm shot; Star Rail's beams are fewer, stronger cyan and cross at more angles; it shows him tiny
far below in the sky shot; its fire is more torn and yellow, with more rocks and a smoky sky; its dome is a softer blue.
