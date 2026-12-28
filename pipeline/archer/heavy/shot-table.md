# Archer's heavy attack: shot table

**The chain in one line:** he drags the bow open against a pull that shakes his arms, lets go, the shot throws him back,
we fly with it, it goes through the enemy, one beat of nothing, then the world behind the enemy goes up and the wind reaches him.

All times are game seconds since the move began. They live in one place, `build.py`. Change them there, run
`python3 pipeline/archer/heavy/build.py`, and if the body changed also
`tools/heavy.sh tools/godot.sh headless --script res://pipeline/archer/heavy/overlay_clip.gd`.

| Time | Shot | Body | Camera | Effect | Two of three that work | Carries over the cut | Light on him |
|---|---|---|---|---|---|---|---|
| 0-0.80 | Face, from the front | lifts bow and arrow overhead, pulls them apart and down | sinks and closes in | bow appears, first red heat | body + camera | bow hand goes down | cool, red from the arrow |
| 0.80-1.20 | Tight side | drawn, first small shaking | slow push in | red star, red lines | camera + effect | arrow stays on the same line | red |
| 1.20-1.95 | Wide, low | weight sinks on the back leg, shoulders open, the shaking grows | lens narrows 38 to 27 degrees | red turns blue, wind pulls toward him | body + camera | arrow points to the right side | blue, growing |
| 1.95-2.37 | Recoil | bow arm kicked up, trunk back, drawing hand flung open, back foot slides 0.3 m | jumps to a 66 degree lens, kicks | beam, white pop, dust at his feet | body + camera | beam leads right | blue-white from the beam |
| 2.37-2.78 | Ride | (out of picture) | flies beside the arrow, horizon tilted | arrow, rings left behind | camera + effect | arrow flies right | not in picture |
| 2.78-3.08 | Pierce | enemy bends and stands still | almost stops | near silence, dark; white and black picture 3.00-3.08 | body + effect | enemy in the centre | the enemy: white rim |
| 3.08-4.50 | Blast, from behind Archer | wind throws his trunk and arm back, foot slides again, he leans into it | slow heavy sway and shake | dome, rocks, dust, embers, scar | all three, one after the other | blast stays centre right | orange on the coat's front edge |
| 4.50-5.00 | Home | straightens up | one move home, no cut | dust and scar fade, sky returns | body + camera | no cut | back to the arena's |

**Weight chain:** load 0.80-1.95, release 1.95, recoil 1.97-2.13, travel 2.37-2.78, pierce and freeze 2.78, silence to 3.08,
blast 3.08, wind reaches him 3.27, held until 4.10, dust and scar gone by 5.0.

## What his clip really does (measured with `measure.gd`)

Star Rail's `Ani_Skill02` is 4.47 s, but most of it is still:
- 0-0.90 frozen. 0.90-1.00 the pull. 1.00-1.25 drawn, no movement at all.
- 1.25-1.30 the release: only the bow hand jerks aside. Trunk, hips and feet don't move, so there is no recoil in it.
- 1.60-1.70 both arms drop, and from 1.70 he stands relaxed. Played as it is, he is relaxed before the blast is over.

So `overlay_clip.gd` keeps the clip as the base, re-times it, and lays the load, shaking, recoil and brace on top.
