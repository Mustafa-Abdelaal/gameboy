# HSR-style battle camera and staging

Status: decided 2026-12-12 (owner away; decisions made by the session, tune in the resource).

## Decision
The camera stands behind the acting hero and looks down the line at the enemies, as in
Honkai: Star Rail. Only the hero whose turn it is is shown on the player's side; heroes an
action touches (hit, healed, buffed) show for that action; back-row heroes are never shown
(their HUD cards stay). Enemies are always shown. Everything is data in
`content/presentation/battle_presentation.tres` ("HSR camera" group);
`only_actor_visible = false` brings back the old fixed camera and shows everyone.
The maths is the pure class `game/battle/battle_camera.gd` (tested headless); the node work is the
`_stage_*` functions at the end of `game/battle/battle.gd`. Views are hidden, never freed.

## Geometry (current content)
Party centre (-1.4, 0, 0.2), enemy centre (3.4, 0, -0.9): the line points mostly along +X,
about 5 m from the front hero to the enemy centre. With `d` = unit vector from actor to enemy
centre (flat), `r` = d x up (right):
- camera = actor - d * 4.2 + up * 2.5 + r * 1.0 (behind, above, a metre to the right).
- look point = actor + 0.7 * (enemies - actor) + up * 1.2, so about 3.5 m past the actor, ~9 m
  from the camera. Pitch is about 8 degrees down.
- fov 50 (vertical, Godot default): at 16:9 that is about 77 degrees across. Enemies stand about
  9 to 11 m from the camera and spread +-2.4 m (3 enemies; slot step (1.3, 2.0)), +-4.8 m for 5.
  Half-width visible at 10 m is about 10 * tan(38.5 deg) = 8 m, so even 5 enemies fit with room.
- The actor is 4.2 m behind and 1 m to the right of the camera line, so it sits in the lower
  left, about 13 degrees off the view axis (inside the 38 degree half-width), head near mid-height.
- Target picking: the look point slides 35% toward the aimed enemy and the camera pushes 0.6 m.
  Attack: 30% and 1.2 m. The next turn glides back (0.45 s, quad ease in/out).
- Enemy turn: camera stands behind the hero it hits (or behind the party before the target is
  known) and looks toward the attacking enemy; the hit hero pops in, then hides at the next turn.
- Ultimates: the existing cinematic pushes from the camera position it finds, so it is not
  pushed by this system; if another hero's ultimate fires, the camera cuts to behind that hero first.

## Why
Matches the owner's request ("behind my team looking toward the enemy team, back row not
visible, only the acting character on screen"). Hiding is by `visible`, so rings, swaps,
defeats and 3D-anchored numbers keep using the unit's real position.

## Not verified
No screenshots were taken (headless only); framing numbers are from the maths above.
Expect to tune `cam_back`, `cam_side`, `cam_height`, `cam_fov` after a first look.
