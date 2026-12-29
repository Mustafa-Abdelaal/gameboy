# Madara's two meteors: how to use them

For the helper who builds the ultimate. Everything is in `assets/effects/madara/meteor/`. The old round meteors in `assets/props/madara/`
(`meteor_one.glb` and so on) are only still there because the present timeline uses them.

| Scene | What | Size as saved |
|---|---|---|
| `meteor_first.tscn` (`MeteorRock`) | the first rock | `radius` 60 (metres from its middle to its surface) |
| `meteor_second.tscn` (`MeteorRock`) | the second, larger one, another shape | `radius` 85 |
| `meteor_clouds.tscn` (`MeteorClouds`) | the cloud ceiling a rock comes through | `radius` 60: set it to the radius of the rock that comes through |

The node's own position is the middle of the rock. Change `radius`, never the node's scale. Every value below can be a track of an
AnimationPlayer.

## The rock

| Value | What it does |
|---|---|
| `crack` 0 to 1 | torn pale dust runs along the lines where it will break. It starts at the top of the rock; `crack_from` in the material moves the start (seen from the middle, in the rock's own space) |
| `broken` 0 to 1, or more | 0 = whole. The 13 blocks (12 and a core) fly apart. The change from whole to blocks can't be seen, so just start the track. The pale lines are gone at 0.12 |
| `spread`, `sink`, `turning` | how far the blocks fly out, how far they fall (both in radii) and how far they turn (radians) at `broken` = 1 |
| `stream` | where dust and crumbs go, in radii per second: up (`y` about 0.2) while the rock falls, slightly down (-0.08) while it hangs |
| `trail` 0 to 1 | how much dust and crumbs. Use 0 for a camera nearer than about half a radius |
| `day` 0 to 1 | 1 = daylight, 0 = in the full shade of the other rock. The two rocks close together: the first at about 0.7 |
| `haze` 0 to 1 | air between it and the camera. 0.5 for the shot through the clouds (13:53), 0 from near |

The rock brings its own light (`key_from` in the material is where the sun is, in the world), so the arena's lights and the grey time of
the ultimate don't change it. Use `day` for that. It throws no shadow: the shadow that runs over the ground must be made in the move.

## The clouds

`open` 0 = closed, 1 = a ring 1.6 radii wide with sky showing round the rock. For a rock whose middle is `h` radii above the cloud,
`open` = the square root of (1 - h * h) fits, and 1 from h = 0 on. `wall` 1 = comes down all round like a bowl (camera under the hole), 0 = a flat ceiling.
At `open` 0.12 the rock's lowest point shows in a small torn hole (the first picture of the shot, 13:53).
`gloom` 1 = the light is taken away. `fade` = how much of it is there.

The rock's own dust is drawn before the clouds, so a cloud always covers it, also where the dust is really in front.

## Not in here, to build in the move

The grey dust crown of the collision, the cloud of small chips between the flying blocks, the white crack on black, the shadow on the
ground, the bright patch where the blow lands (14:05).

## What it costs

Triangles: first rock 82,000 whole and 128,000 broken, second 128,000 and 185,000, clouds 15,000, dust and crumbs of a rock 3,300. Only one
of whole and broken is ever drawn. The surface pictures of a rock are six squares of 1024 px each. The sides
of the blocks look up 54 noise points per pixel; nothing was timed inside a battle, so look at the frame time in the shot where the blocks fill the picture.

## Stills and rebuilding

- Stills: `CAPTURE_RES=1280x720 tools/heavy.sh tools/capture_clip_script.sh pipeline/madara/film_meteor.gd --name=/abs/folder [--only=far,close]`.
  The views in that script are camera places that work: copy them.
- Beside the anime: `pipeline/madara/compare_meteors.py`. Rocks and blocks: `make_meteor_rock.py`. Clouds, dust, crumbs: `make_meteor_parts.py`.
