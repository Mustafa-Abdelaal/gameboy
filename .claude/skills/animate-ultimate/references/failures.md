# What goes wrong, and the fix

Opened when a check fails or a picture looks broken. One fix per try. No row fits: stop and report.

## Camera and timing

| You see | Fix |
|---|---|
| face shot shows the chest or the air | FACE and EYES need `from_head: true`, height 0, look_height 0 |
| hero leaves the picture while rising | that shot has no `from_head`; if the card says he floats, report it |
| hero seen from behind when the card says front | `angle` = 180 - yaw was not done |
| hero right, enemies left | angle below 0 or above 180: correct it |
| camera under the floor | `height` below 0.1 without `from_head`; copy it from the shot list |
| a jump where the card says `runs on` | start values must equal the end values of the shot before |
| cut looks like a hiccup | the two shots are less than two sizes apart: report, the card must change |
| camera and body both rush | report it; the card's writer decides |
| old camera still plays | the skin's `timelines` line or the rig's `moves` line is missing |
| warning "unknown cue" | spelling of `kind` in the timeline |
| hit lands late or early | `contact_frame` must be the first card frame without its minus |
| pop at a clip change | the join list in `.claude/skills/animate-moves/references/joining.md` |

## Impact

| You see | Fix |
|---|---|
| no weight | `hitstop` cue missing, or the card's freeze is 0 on purpose |
| effects stand still in the freeze | report it: effects must run on their own clock |
| same shake as a normal hit | tier `kill` on the `shake` cue |
| shake keeps going into the calm shot | more than one `shake` cue: keep the one at 0 |
| drawing and white flash together | remove the flash; the card may have only one |
| enemy does not react within 4 frames | the `number` cue must be at 0, scope 1 |

## Effects

| You see | Fix |
|---|---|
| grows in slowly | shelf effects start full size; an own scene must start at 70% or more |
| only fades away | it must break into pieces: report the scene's name |
| white mush | one shelf `size` smaller; still white: report. Never change colours |
| hides the hero for over 6 frames | one `size` smaller, or `at` later |
| square edges | report the effect's name |
| everything starts together | the layers need 3 start times: 0, 2 to 4, 6 or later. Use the card's frames |
| everything ends together | 3 end times: lines first, then dust, then embers |
| more than two colours | wrong `palette`: use the card's |
| ring is a thick disc, smoke is soft and round | report the effect's name |
| effect hangs in the air | `attach` 2 or 6 for floor effects, height offset 0 |
| pieces vanish in one frame | `seconds` too short: use the card's |

## Surroundings and sound

| You see | Fix |
|---|---|
| arena still there behind the new world | `hide_arena = true` |
| arena never comes back | an own scene lasts longer than the card says |
| damage gone in the next shot | smoke and cracks must live until `game idle` starts |
| arena cracked after the move | only "ground" heroes keep damage, and only until the camera goes home |
| bars and buttons over the picture | `takeover` cue missing |
| sound early or late | subtract the file's quiet lead-in from the cue's frame |
| echo | two cues for one sound |
