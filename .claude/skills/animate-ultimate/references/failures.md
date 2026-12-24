# What goes wrong, and the fix

Opened by step 5. A fix line that says what to change comes first: do it as written. No fix line and no row here: stop and report.
Change the **card**, then `card`, `body` (only if an A row changed), `wire`, `watch`.
"Report" = the card's writer or a stronger model must decide.

## The commands

| You see | Fix |
|---|---|
| `there is no card` | the file is not in `pipeline/<id>/forms/`, or has no `KIND: ultimate` line |
| `card` prints FAIL | the line itself says the fix |
| `NOTE GREY VERSION` | the clip is not saved: `body`, then `wire` again |
| `watch` was too slow and gave up | another heavy program was running; wait for it, try once more, then report |
| Godot crashes at the start | run the same command once more |

## Camera

| You see | Fix |
|---|---|
| hero or enemies not where the card says | is the place in the S row right? Then `size=` smaller (camera further away), or another yaw: report which |
| "she is big enough" says no | `size=` as the fix line says. PAST_ENEMIES: also her place in the `G` rows (7 m forward, 3.4 m high) |
| hands or feet cut off | `size=` 15% smaller |
| hero leaves the picture while rising | add `follow` after the camera move |
| hero and enemies on the wrong sides | yaw must be 0 to 180 |
| a jump inside a shot | that shot says `runs on` with `still`: needs `travel`, or it must be a `cut` |
| cut looks like a hiccup | the two shots are too alike: report |
| camera and body both rush | report |
| old camera still plays | `wire` was not run, or it printed FAIL |

## Body and face

| You see | Fix |
|---|---|
| a standing pose hanging in the air | [floating](floating.md) |
| hand or sleeve before the face | report the A row and the picture |
| pop when the clip changes | report the two A rows |
| she just appears on the floor | let the shot before end later, so the last 20 frames of the fall are seen |
| clip and card drift apart | run `body` again (its line `PASS  length` names both), then `wire` |

## Light on her

| You see | Fix |
|---|---|
| face burnt out, smile and eyes can't be read | `front_light_energy` lower in `content/presentation/<id>_ultimate_takeover.tres` |
| face too dark | the same number higher |
| skin or hair turns orange or red | in `content/lighting/<id>_ultimate.tres`: `rim_on_surfaces = 0` and `key_color` nearly white; `back_light_energy = 0` in the takeover file |
| "clear enough to read" says no | the set needs its own light in that state: report. Never brighten the whole move for one shot |
| no bright edge on hair and outline | `rim_energy` higher in `content/lighting/<id>_ultimate.tres` |

## Impact

| You see | Fix |
|---|---|
| no flash | the C row's effect field needs the word `flash`. It is there: the eye safety refused it. Report |
| drawing and flash together | the C row names both: one of them |
| enemies do not react | the E row at frame 0 needs `fly`, `fall`, `stagger` or `brace`; under a big falling thing `crushed` |
| enemies stand unharmed on the thing that hit them | E row `crushed` from the hit to the burst, then `fly ... tumbling 2 turns` |
| "the throw can be seen" says no | they fly as a speck beside the blast. G rows: 7 m up in 16 frames, then straight at the camera, still 6 m up when they pass the lens; a second E row `tumble` for the way down |
| "the picture answers the blow" says no | from frame 0: a set state that breaks the floor, `jolt | strong`, a V row `shock_floor`. Nothing may wait for the burst |
| enemies lie there at the end | the last E row must be `recover` |
| too many flashes | fewer or smaller V rows within one second |

## Props, sets, effects

| You see | Fix |
|---|---|
| prop hides her | smaller while in her hands; let it grow after it flew off (`fly`, then `hover above_enemies`) |
| prop jumps between two rows | the size at the end of one row must be the size at the start of the next |
| prop or set stays behind | its last row needs an end: `fade`, `burst`, or the last state with `a>b` |
| real arena seen behind the set, or missing at the end | the `stage dark` row must end on the frame the arena is back |
| plain back of a wall, wrong side of a thing | report the picture |
| smoke hides the hit or the shatter | `aftermath_smoke` starts at 40 or later, size `S`, palette `light` |
| thrown enemies not seen | the wide shot after the hit must start while they fly: frame 14 or so |
| it was there, but too fast to notice | more frames for it: "Time to see" in [speed](speed.md) |
| strong red | a red thing fills the screen: a wider shot for it (FAR_SIDE), or a smaller P row. In a set: warm the red up (more green in `seal_light` and `wax`), which also makes the dark state lighter |
| "can be seen" says no | too small: a closer shot at that time. Outside: another place in the P row, or `size=` smaller |
| effect hides the hero for over 6 frames | one size smaller (`XL L M S`), or a later start |
| white mush | one size smaller; still white: report. Never change colours |
| everything starts together | three start times: 0, 2 to 4, 6 or later |
| more than two colours | another palette word in the V row; `card` accepts `light`, `fire`, `crimson` and more |

## Sound

| You see | Fix |
|---|---|
| early or late | move the N row; a file with a quiet start must start earlier ([sound](sound.md)) |
| echo | two N rows for one moment, or an N row at 0 next to a sound in the C row |
