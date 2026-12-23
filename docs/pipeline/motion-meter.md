# The motion meter

One command plays a hero's battle move through the real battle and prints measured motion faults,
so a snap, a sliding foot or a hero who did not walk home is found by numbers, not by eye.
It judges what can be measured. Whether a move looks heavy or alive is still for the owner's eyes.

## Run it

```
tools/anim/motion_meter.sh <hero id> [basic|light|heavy|ultimate]
tools/pipeline.sh motion <hero id> [basic|light|heavy|ultimate]     # the same thing
```

Example: `tools/anim/motion_meter.sh mydei heavy`. It takes about 5 seconds and never opens a window
(headless Godot, 30 fixed frames per second). Exit code 0 = no fault, 1 = at least one fault,
2 = it could not run (no model, the hero id is wrong, a script error).

How it plays the move: it starts the rehearsal battle (one hero against the training dummy, the same
room as the rehearsal mode in the battle scene), lets the hero idle for `lead_frames`, then fires the
move exactly as pressing 1 to 4 in rehearsal does. It records the hero's skeleton every frame until
the clip is back on idle, the hero stands still, and `settle_seconds` have passed. Seconds in the
report count from the moment the move was fired (negative = the idle lead-in).

## The five measures

| Measure | What it measures | FAULT when |
|---|---|---|
| bone jump | Each humanoid body bone's local turn from one frame to the next (degrees). Lists the worst bones and the second. Hair, belts and cloth (spring bones) are not judged, the worst one is only printed. | one bone leaves its own smooth path for a frame (a pop) or skips to a new place (a snap) while the rest of the body does not move that fast: the `jump_...` limits. A fast turn alone is fine: the old limit of 60 degrees failed 18 of 24 real Star Rail attacks, this rule fails 2 |
| foot slide | Each ankle's speed along the floor while it is near its idle height, in the hero's own frame (the battle's dash and turn of the whole body do not count). | faster than `max_foot_slide_mps` for at least `slide_min_seconds` |
| hands in body | Arm points (upper arm, elbow, forearm, wrist, hand) against the body's outer layer. It reuses `tools/anim/body_clearance.gd`, the same layer and test the import tools use. | a point is deeper than `max_inside_depth_m` (the report gives the seconds of each span) |
| home | Distance of the hero from its home spot at the end of the move. | more than `max_home_distance_m` (the "hero did not walk home" bug) |
| dead bones | Main body bones (hips, spine, chest, neck, head, arms, legs, hands, feet) that never turn over the whole run. | one turns less than `movement_epsilon_degrees` in total (a frozen bone) |

## Change the limits

All limits are in one file: `content/clip_marks/motion_limits.tres` (class `MotionLimits`,
`game/content_types/motion_limits.gd`, checked by `tools/validate_content.gd`). Edit the number, run
the meter again; no code change. The same file holds `fps` (must match `--fixed-fps`, the wrapper
reads it from the file), `lead_frames`, `settle_seconds` and `max_seconds`.

The `jump_...` numbers are calibrated on 104 real clips (at 30 frames a second). The others are a first guess, set by looking at Welt and Mydei, not a verdict on what is
acceptable. A dash that glides on flat feet reads as a slide here; if the owner likes a glide, raise
`max_foot_slide_mps` or `slide_min_seconds` instead of fixing the clip.

## Prove that it can fail

`tools/anim/motion_meter.sh welt basic --inject-snap=RightUpperArm:90:0.5` turns one bone 90 degrees
on one frame, 0.5 s into the move, in the measured data only (never in the game). The bone jump
measure must then print FAULT. Nothing is written to the repo.

## Limits of the tool

- Only heroes with a model, a skeleton the humanoid bone map covers, and an animation player.
- The foot test uses the ankle bone, not the toes or the sole of the shoe.
- One hero at a time; the enemy is the training dummy, so the move is played at its normal first target.
- Frame N is measured after the battle has processed it once; the seconds are right to about one frame.
- Back-row and support moves are not played (rehearsal only plays the four basic kinds).
