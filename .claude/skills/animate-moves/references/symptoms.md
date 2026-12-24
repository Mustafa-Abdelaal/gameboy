# Symptoms: what you see, why, and the fix

Apply **one** fix, then run `build` again. First ask: is that beat a **clip** or a
**recipe**? A clip is changed in the join file only. A recipe is changed in the **form** only: never
edit the recipe file. `build` sees what changed and does those steps again.

## The beat is a clip

| What you see, or the message | Fix in the join file |
|---|---|
| weak, floaty hit; "strike too slow" | strike part `speed` +0.2 (at most 1.3), a recorded free clip +0.5 (at most 4) |
| "strike too fast", unreadable | strike part `speed` -0.2 |
| comes from nowhere; "no wind-up" | start the gather part 0.1 s earlier; or a slow part before the strike ([joining](joining.md)) |
| pops where two parts meet | end the part before it 0.1 s earlier; then `blend` +0.1 |
| frozen, dead pose | replace `hold` by a slow part |
| stands about, sluggish | cut the still seconds out of the wind-up or the way home |
| elbow, knee or wrist breaks **in a blend** | cut the part before it 0.1 s earlier, so the poses are closer |
| elbow, knee, wrist or body cut **inside** a clip | use the next clip `find` gave |
| sword jumps to the other hand | `"swap": true` on the part before; its blend 0.12 or more |
| arm or weapon across the face, back to the camera, feet slide | the next clip `find` gave |
| looks like two different people | take both beats from one clip |
| hit lands at the wrong moment | do what `STOP hit` says; no such line: report it |

## The beat is a recipe

In the form, find the `A` row of that beat. To make a row longer, move its boundary and the next or
previous row's by the same frames, so the rows still touch.

| What you see, or the message | Change in the form |
|---|---|
| weak hit; "strike too slow" | strike row 2 frames shorter; `wait` row before it 2 frames longer |
| arm jumps; "a pop"; "strike too fast" | that row 2 frames longer, taken from the row before it |
| "no wind-up" (a `NOTE` needs nothing) | `gather` row 6 frames longer; no `gather` row: stop, report |
| frozen in the hold; "no held pose" | speed of the `hold` row `drift` |
| both arms the same | in the pose sentence: "left hand hangs loose" or "hand on her hip" (the arm that does not act) |
| arm in the body, arm or hand over the face | in the pose sentence a height ("at her waist", "chest high", "at head height") or "flicks beside her shoulder" |
| robot, doll, only the arm moves, elbow, wrist, neck, knee or foot faults, idle or reaction faults | stop and report the line |

A `FAIL` from `form` after your change: undo it, stop and report.

Not in this list, or no rounds left: do not stop. If a version said `PASS`, keep the best one
and report what you see. Stop only when no version said `PASS`.
