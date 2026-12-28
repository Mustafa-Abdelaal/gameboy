# Archer's ultimate, shot by shot after Star Rail

Goal: the same scene as his ultimate in Honkai: Star Rail (HSR): camera angle, his place in the picture, cuts, colours, effects.
Damage, hit count and kit data stay as they are. Whole move at most 9 seconds.

**Sources** (all in `inbox/archer/`): `references/archer_ultimate_activation.mp4` (the splash picture),
`references/archer_ultimate.mp4` (everything after it, times below), and Star Rail's own files: body clip, camera clip,
timeline (`docs/research/results/hsr-ult-timing/archer_timeline_decoded.json`), places of every sword.
Second in the video = second in the body clip `Ani_Skill03_Full` + 2.65.

## The shots of Star Rail

| Video (s) | Shot | Camera | Archer | Background and light | Effects and sound |
|---|---|---|---|---|---|
| activation 0.5-1.3 | A. Splash picture | flat picture | painted | dim | fire, blue lightning; name of the move at the lower left |
| 2.00-2.65 | B. Stance | low, from the front, he fills the left quarter, enemy small at right | hand at the chin, eyes closed | the normal arena at night | blue flames rise from his feet |
| 2.67-3.45 | C. Face | very close, straight on; pulls back a little at the end | eyes shut, open at 3.1, gloved hand comes up at right | dark blue, blue flames behind; clouds from 3.2 | white lightning 3.1-3.4; deep whoosh |
| 3.47-4.62 | D. The world opens | low, straight on, races back from 9 to 18 m | small, bottom middle | brown storm clouds, orange gap in the middle, see-through gears, dark planted swords | blue dome bursts out of him 3.57-4.1; cyan splinters; boom |
| 4.67-7.40 | E. Swords in the sky | 20 m up, flies round in a circle and tips from the clouds to straight down | a dot, seen from above from 6.1 on | orange clouds, then brown haze and a ring of planted swords | huge swords are "printed" from tip to hilt: silver blade, blue wire-frame hilt, cyan glow; lightning at lower right 6.7-7.2 |
| 7.43-8.05 | F. Arm sweep | very low, close, tilted 16 degrees | left of the middle, arm before his face, sweeps down by 7.87 | bright orange-white clouds, gears at the right | swords fly past from left to right with cyan trails |
| 8.07-8.20 | Wipe | the camera whips round behind the blade | - | - | a huge blade fills the picture, cyan and white |
| 8.23-9.40 | G. Rain of swords | near the floor, looks at the enemies, creeps closer | behind the camera | brown clouds, big dark gears, planted swords | white-cyan beams from above, blue bursts, rocks; floor turns blue; grows to a blue-white fan |
| 9.43-9.70 | H1. Impact | same | - | black with a white burst, white with a black burst, black with a white burst | the big number, bang |
| 9.73-10.4 | H2. Fireball | races 13 m back | - | brown clouds | white-blue glare, then orange fireball, black rocks, dark smoke ring |

Not in the video: the way back to the arena. Ours is a plain cut, nothing invented.

## Ours before this work

| Shot | What ours did |
|---|---|
| A | splash up to 1.4 s, with a slanted green name band that Star Rail does not have |
| B | missing: the splash lay over it |
| C | right camera, but under the splash, the band and white bars; no flames, no hand |
| D | right camera for 1 s, but in our day arena; the sword world came 0.6 s late |
| E, F, wipe | missing. Instead: him from the side, him from the front on blue floor |
| G | a gold ring round the enemy and gold arrows in place of the sword rain |
| H | gold beam and red floor rings in place of the black and white drawing and the fireball |

Cause: the recorded Star Rail camera covers the whole move, but ours stopped it after 2 of 8.1 seconds, because the
later shots need scenery and effects that we did not have.

## Order of the work

1. Play the recorded camera and body clip to 7.5 s; splash, then stance, then the clip; blows on Star Rail's moments.
2. Background per shot: storm behind the dome, floor far below for the sky shot, light per shot.
3. Effects: flames, sky swords, flying swords, wipe, rain, fireball. 4. Sound: his own exported sounds.

## Run 2: what still differed, shot by shot (28 December)

Pair the two films with **ours = Star Rail's film second - 1.40** (run 1's sheet used 1.20, so its pairs were 0.2 s apart).

| Star Rail second | What Star Rail shows | What run 1 showed | What ours will show |
|---|---|---|---|
| 2.7-3.4 face | Head fills the height, tilted, dusk skin, dark violet-blue behind, thin line of light, gloved hand near the lens | Upright, farther back, flat bright blue arena | Recorded face camera, dark backdrop, line of light |
| 3.6-4.5 dome | Low dome with bright cyan tufts, sparks, mist; gears barely visible; blue flames on the ground | Even thin ring, hard gears, black ground | Tufted rim, mist, faint gears, ground flames |
| 4.7-7.4 sky | Silver two-tone blades, cyan edge and lightning, slivers rushing by; soft brown mist far below | Plaster-white blades, poster clouds, dark hill with a hard edge | Steel with its own paint, cyan edge, more slivers, mist to the horizon |
| 7.45-8.0 sweep | Him large and left with a warm rim, orange-pink clouds, 8 thin blades with crisp cyan outlines | Upside-down clouds, white blades | Clouds the right way up, steel with cyan outline, warm rim |
| 8.05-8.2 wipe | One blade covers the whole picture, cyan with white bands | A flat striped band with a pointed end | Full cover, then the blade shrinks away left |
| 8.2-9.4 rain | Ten or more thick white-cored beams from every side meet at the enemy; swords, rocks, blue mist; last a fan of wide shafts | 2 to 6 thin grey tubes, cartoon puffs | Thick tapered beams, crowded, mist, planted swords, fan of shafts |
| 9.4-9.7 burst | Black with a white crown, white with a black one, black with a white fan | Soft pink star on the normal scene | The same three drawings, full screen |
| 9.7-10.4 fireball | Fire fills the picture, blue plume, black rocks, streaks | A small cartoon cloud to the side | Full-width fire, blue column, rocks, streaks |
| after | Plain cut back to him | Empty arena | Cut home to him |

**Hand edits in the recorded camera** (`content/presentation/camera/tracks/archer_ultimate.tres`); importing the track again
loses them:
- frames 0-52 (the face) look a little to the side and have a 13% narrower view, so the face fills the picture;
- 24 frames of the still camera before the last pull back (388 to 411) are taken out, because the freeze on the last blow
  already spends that time. Without this the camera pulls back in the middle of the fireball instead of behind the flash;
- `end_frame` is 422, and the timeline then cuts to him with the camera shot `cut_home`.
