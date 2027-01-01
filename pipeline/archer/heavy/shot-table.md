# Archer's heavy attack: shot table

**The chain in one line:** he draws the bow as he has a thousand times, stands still while the arrow goes from red to blue, lets go
with one hand, we fly with it, it goes through the enemy, one beat of nothing, then the world behind the enemy goes up, and he
watches it with the bow lowered, only his coat in the wind.

**The rule for his body (owner, 29 December):** a routine for a guardian such as him. His body is Star Rail's own, only its pace changes. The
weight comes from the arrow, the enemy, the camera, the light, the ground and the sound.

All times are game seconds since the move began. They live in one place, `build.py`. Change them there, run
`python3 pipeline/archer/heavy/build.py`, and if the body changed also
`tools/heavy.sh tools/godot.sh headless --script res://pipeline/archer/heavy/overlay_clip.gd`.

| Time | Shot | Body | Camera | Effect | Two of three that work | Carries over the cut | Light on him |
|---|---|---|---|---|---|---|---|
| 0-0.70 | Face, from 47 degrees to his right (where his face points in this clip) and a little below, as in Star Rail | Star Rail's own close-up clip (`Ani_Skill02_C01`) at its own speed: both hands overhead with bow and string, head bowed so he looks at us from under his brow, the hands sink a few centimetres; at 0.60 the pull begins | still, a slow drift in; the bow stands on the right of the picture | bow, then the arrow and its first red heat as the pull begins | body + camera | the cut falls inside the pull: the hand is moving on both sides of it | cool, red from the arrow |
| 0.70-1.00 | Tight side | the rest of the pull: the drawing hand comes down past his eye and stops (the clip ends at 0.88) | slow push in | red star, red lines | body + effect | arrow stays on the same line | red |
| 1.00-1.95 | Wide, low: Star Rail's own camera for this shot | the last few centimetres of the pull right after the cut, then still; the coat streams back | on the ground 1.9 m at his side, wide lens (62 degrees), looking up at him; it does not move | red, then from 1.20 blue, lightning | camera + effect | arrow points to the right side | blue, growing |
| 1.95-2.37 | Release | only the bow hand swings aside, then he is already straightening up | no cut (Star Rail stays in this view too): the lens kicks out to 68 degrees and comes back | beam, white pop, dust at his feet | camera + effect | beam leads right | blue-white from the beam |
| 2.37-2.78 | Ride | (out of picture) | flies beside the arrow, horizon tilted | arrow, rings left behind | camera + effect | arrow flies right | not in picture |
| 2.78-3.08 | Pierce | enemy bends and stands still | almost stops | near silence, dark; white and black picture 3.00-3.08 | body + effect | enemy in the centre | the enemy: white rim |
| 3.08-4.05 | Blast, from behind Archer | stands relaxed, both arms low; the coat flies, he does not move | slow heavy sway and shake | dome, rocks, dust, embers, scar | camera + effect | blast stays centre right | orange on the coat's front edge |
| 4.05-4.55 | Home | goes on standing, into his idle | one move home, no cut | dust and scar fade, sky returns | camera + effect | no cut | back to the arena's |

**Weight chain, all outside his body:** the arrow charges 0.70-1.95, release 1.95 (beam, light, camera kick), travel 2.37-2.78, pierce and
freeze 2.78 (the enemy bends), silence to 3.08, blast 3.08 (the enemy is thrown), wind in his coat 3.17, dust and scar gone by 4.75.
The freeze and the slow time add about 0.5 s, so on the clock the move takes about 5 s.

## What he does in the reference (`archer_skill.mp4`, normal speed, read picture by picture)

| Film seconds | His body |
|---|---|
| 0.46-0.92 | hands overhead, bow in front, looks at us from under his brow; hands sink a few centimetres. Mouth closed, no effort in the face |
| 0.93-1.08 | one smooth pull: the drawing hand comes down past his eye, the bow arm stretches out |
| 1.08-2.22 | the aim. Body completely still for 1.15 s; the camera, the red and blue light and the coat streaming back do the work |
| 2.25 | release, hidden behind the beam |
| 2.45-2.52 | trunk upright, legs as before, bow still held out, drawing hand open beside his head |
| 3.45-4.10 | stands with both arms low, bow in the left hand, and watches the dome. Only the coat moves |
| 4.14 | cut to his normal waiting pose |

## Which clips that is (measured with `measure.gd`)

- **Face shot and the pull:** `Ani_Skill02_C01` (0.88 s), Star Rail's own clip for exactly this shot, imported 31 December. Hands over the
  head until 0.60, the pull 0.60-0.80, head bowed 20 degrees and turned to us. Until then the game played the technique's clip
  (`Ani_MazeSkill01`) here, which has other legs and a bent arm over the head.
- **Everything else:** `Ani_Skill02`. It starts at 0.97, where its drawing hand is where the close-up clip leaves it; 1.06-1.235 the aim;
  1.25-1.30 the release, only the bow hand jerks aside; 1.35-1.60 he gathers his feet and rises 4 cm; 1.60-1.70 both arms drop; from 1.70 he
  stands relaxed. After the release it plays at its own speed, as in the film. The two clips stand 8 cm apart in hip height, so they
  change on the camera cut at 1.00 (exactly 0.9917, between two pictures, so body and camera always change together).
- **Cameras:** Star Rail's files `archer_skill02_c02` and `archer_skill02_c01andc02` are one and the same still camera: the low wide aim
  shot. Its place is typed into `build.py` as the keys from 1.00. The face shot's camera is not in the exported files: it is placed
  by numbers (`joints.gd` writes where head and hands are) to match the film: face left of the middle, bow hand upper right. `Ani_Skill02_C01toC02` is the short way into the aim for the repeated shot without a close-up: not used.
- On top lies nothing but a breath of about one degree in the trunk.

## Tried and turned down

The face camera straight in front of him (first try, 31 December): the bow stands between him and the lens and hides his face from 0.2 s on.

The technique's clip (`Ani_MazeSkill01`) for the face shot, with a camera from the side his chest faces (until 31 December): one arm bent
over his head, the left foot 20% of his height from Star Rail's place.

Films `archer_heavy_run1_film1` to `film3`: shaking arms, trunk and hips thrown back, a sliding back foot, a long brace against the wind. The
owner: "looks like he's exerting himself way too much!" It is in git (`b0a56861`), don't bring it back.
