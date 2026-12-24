# Agreement: what the game now understands (steps 1, 2, 3, 7 of fighters-plan.md)

Words and formats are the ones from the design. The code is in the working tree and its tests pass.

## 1. `for <metres>` in a path cue
- The first line of `path` may be `for 11.5`: the metres (flat, place to place) between hero and enemy the path was planned for.
- Only on the attacker's own path (`who = 1`); the validator refuses it elsewhere. Only once, only first, above 0.
- Only a hero's path is fitted. An enemy's path with the line plays as written, and does not turn.
- No `for` line: everything as before, no turning.
- Frames, eases, spin, up/down and left/right are never changed. Only toward/away is fitted:
  - `more = real distance - planned distance`; `near` = the largest `toward` that is not above the planned distance.
  - points up to the enemy: `toward * (near + more) / near` (never below 0 in total), so `near` keeps its planned distance to the enemy exactly.
  - points behind the enemy (`toward` above the planned distance): `toward + more`, so they keep their distance too.
  - With several stops in front of the enemy only the nearest is exact; keep the hit stops equally near where you can.
- Turning: the hero turns from his own facing to the line "his place -> the enemy's place", during the first
  `path_turn_frames` (4, in content/presentation/body_cues.tres), and back during the last 4 frames of the path.
  Exactly straight at home. This direction stays the same for the whole path, also behind the enemy: there he looks AWAY
  from the enemy, so a clip that strikes from behind must hold the turn-around itself.
- The last line must still be `<frame> home`.

Example (`kind = &"path"`, `who = 1`), planned at 11.5 m, hit 1.5 m in front, then 2 m behind:
`path = PackedStringArray("for 11.5", "8 toward 10 in", "16 toward 13.5 cut", "40 home in_out")`

## 2. Skin fields (SkinData, both default empty)
- `soot_meshes: Array[StringName]`: names of the face meshes for `wear` "soot".
- `hat_bones: Array[StringName]`: hat bones for `wear` "crooked_hat"; every one that exists is tilted.
- Empty or not found: the `wear` cue is skipped with one warning.

## 3. `impact` cue
- Scope may be `FIRST_HIT` (3) or `LAST_HIT` (2). One per move. With LAST_HIT the effects of earlier hits are not held back; those of the last hit wait for the drawing.

## 4. Which hit is the last (scope 2) when a kill ends the move early
- Last hit that really lands on that target: hitstop, shake, vfx, sfx, flash, number, react, and path/hide/show/... with `who = 0`.
- Last hit of the move that lands at all: impact, finisher, speed, jolt, light, dim, fx_schedule.
- Planned last contact, even if that hit never comes: everything else (return, travel, cameras, trails, clip, face, prop, set, and path/hide/show/look/wear/gust with `who = 1`).
- Nobody dies early: all three are the same hit, as before.
- After a kill the remaining hits may go to another enemy; the hero stays at the first one.
- A kill in the middle of a move holds nothing up: the enemy falls beside the move, the next hits come at their own time.
  What the killer does after a kill (`kill_callbacks`) waits until the move is over. A hero's ultimate: as before.

## 5. `one_clip` in the timeline (MoveTimeline, default false)
- `one_clip = true`, right after `fallback_hit_gap_frames`: one clip holds the whole move, later hits do not start it again.
- `wire` always writes it. Finished heroes without the line play as before.
