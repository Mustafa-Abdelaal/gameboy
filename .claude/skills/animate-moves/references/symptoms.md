# Symptoms: what you see, why, and the fix

Opened by steps 5 and 6. Apply **one** fix, then try again. First ask: is that beat a **clip** or a
**recipe**? A clip is changed in the join file only. Key, ease: see [posing](posing.md).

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
| hit lands at the wrong moment | step 7 |

## The beat is a recipe

| What you see, or the message | Fix in the recipe |
|---|---|
| weak hit; "strike too slow" | strike key 0.07 to 0.08 s after the wait key, ease `in`; move later keys earlier by the same amount |
| arm jumps; "a pop"; "strike too fast" | 0.03 s more in that gap |
| "no wind-up" (a `NOTE` needs nothing) | no gather part here, the recipe is the whole gesture: before the strike, a key that moves the arm 15 degrees the other way, ease `out` |
| frozen in the hold; "no held pose" | a key 0.2 s later with the numbers 1 to 2 degrees different, ease `inout` |
| robot, one speed | no `linear`; short gap at the strike, long ones elsewhere; `"interp": "eased"` |
| doll, all parts move at once | `Hips` keys of the strike 0.03 s earlier, `Chest` 0.02 s earlier |
| "only the arm moves", in a gesture | run `plan` again with `--force`: it writes the body. Still there: stop, report it |
| "only the arm moves", in other recipes | copy `Hips`, `Spine`, `Chest` lines from `templates/punch.json`, with your times |
| both arms the same | one arm 10 to 20 degrees different |
| "R hand inside body" or "R arm" | `R_UpperArm` z 10 lower in every key, or its `HandPos` 0.05 more outward (x minus) |
| "L hand inside body" or "L arm" | `L_UpperArm` z 10 higher in every key, or `HandPos` x 0.05 more plus |
| elbow bends the wrong way | `LowerArm` x must be minus |
| wrist or neck past its limit | lower to the limit in [posing](posing.md) |
| arm goes the long way round | a key halfway |
| hand covers the face | that `UpperArm` x 20 nearer to 0 |
| knee straight or bent backward | hips 0.03 m lower |
| foot slides; "foot slide" | same `FootPos` numbers in every key while it is down ([hands-and-feet](hands-and-feet.md)) |
| "foot sink", feet under the floor | `FootPos` y 0; toe or heel turned: the table in [hands-and-feet](hands-and-feet.md) |
| "do not return" (not with `hold_end`) | last key 0.4 s after the hold, standing pose |
| "loop jumps" (idle) | copy the first key to the last second |
| idle looks dead / too busy | chest 1 to 2 degrees more / less than 3 in all |
| reaction feels late | jolt key at 0.07 s |

Standing arm angles for comparison: right `UpperArm` z is 54, left is -54.

Not in this list, or no better after 3 rounds: do not stop. If a version said `PASS`, keep the best one
and report what you see. Stop only when no version said `PASS`.
