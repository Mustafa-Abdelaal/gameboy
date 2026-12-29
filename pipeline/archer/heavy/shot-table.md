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
| 0-0.80 | Face, from the side his chest faces | hands already overhead with bow and string; at 0.40-0.60 he draws them down and apart to his eye | a little below him, drifts round with the pull; the bow arm leaves the picture on the right | bow appears, first red heat | body + camera | the arrow points to the right side | cool, red from the arrow |
| 0.80-1.20 | Tight side | drawn, still | slow push in | red star, red lines | camera + effect | arrow stays on the same line | red |
| 1.20-1.95 | Wide, low | still; the coat streams back (Star Rail holds this pose 1.15 s too) | lens narrows 38 to 27 degrees | red turns blue, lightning | camera + effect | arrow points to the right side | blue, growing |
| 1.95-2.37 | Release | only the bow hand swings aside, then he is already straightening up | jumps to a 66 degree lens, kicks | beam, white pop, dust at his feet | camera + effect | beam leads right | blue-white from the beam |
| 2.37-2.78 | Ride | (out of picture) | flies beside the arrow, horizon tilted | arrow, rings left behind | camera + effect | arrow flies right | not in picture |
| 2.78-3.08 | Pierce | enemy bends and stands still | almost stops | near silence, dark; white and black picture 3.00-3.08 | body + effect | enemy in the centre | the enemy: white rim |
| 3.08-4.05 | Blast, from behind Archer | stands relaxed, both arms low; the coat flies, he does not move | slow heavy sway and shake | dome, rocks, dust, embers, scar | camera + effect | blast stays centre right | orange on the coat's front edge |
| 4.05-4.55 | Home | goes on standing, into his idle | one move home, no cut | dust and scar fade, sky returns | camera + effect | no cut | back to the arena's |

**Weight chain, all outside his body:** the arrow charges 0.80-1.95, release 1.95 (beam, light, camera kick), travel 2.37-2.78, pierce and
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

- **Face shot:** `Ani_MazeSkill01`, 0.04-0.42. It has the hands overhead and the pull down past the eye. `Ani_Skill02` stands frozen with the
  hands at shoulder height there. The feet of the two clips differ, so they change on the camera cut at 0.80.
- **Everything else:** `Ani_Skill02`. 1.06-1.235 the aim, spread over 1.15 s; 1.25-1.30 the release, only the bow hand jerks aside; 1.35-1.60 he
  gathers his feet and rises 4 cm; 1.60-1.70 both arms drop; from 1.70 he stands relaxed. After the release it plays at its own speed, as in
  the film.
- On top lies nothing but a breath of about one degree in the trunk.

## Tried and turned down

The face shot from straight in front: in the technique's clip his face turns 37 degrees to the side, so the bow stood before it.

Films `archer_heavy_run1_film1` to `film3`: shaking arms, trunk and hips thrown back, a sliding back foot, a long brace against the wind. The
owner: "looks like he's exerting himself way too much!" It is in git (`b0a56861`), don't bring it back.
