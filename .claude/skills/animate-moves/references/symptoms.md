# Symptoms: what you see, why, and the fix

Apply **one** fix, then check again. "Key" = one pose at one time. "Ease" = the speed word on a
key (see [timing](timing.md)). "Strip" = the picture of several moments side by side.

| What you see (or the message) | Cause | Fix in the recipe |
|---|---|---|
| Floaty, weak hit / "strike too slow" | strike keys too far apart | strike key 0.07 s after the wind-up key, ease `in` or `snap`; move later keys earlier by the same amount |
| Arm jumps, unreadable / "a pop", "strike too fast" | too much turn in too little time | add 0.04 s to that gap, or change `snap`/`hold` to `in` |
| Comes from nowhere / "no wind-up" | no pull-back | before the strike add a key that moves the striking arm the opposite way, ease `out` |
| Too quick to see the wind-up | strike starts before frame 8 | move every key 0.15 s later, add 0.15 to `length` |
| Never lands / "no held pose" | leaves the pose at once | repeat the strike numbers in a key 0.2 s later |
| Poses drift while they should hold | no ease word anywhere | add `"ease"` words; `"interp": "eased"` |
| Robot, same speed everywhere | `linear` or even spacing | remove `linear`; short gap on the strike, long gaps elsewhere |
| Doll, everything moves as one | all parts keyed at the same times | move `Hips` keys 0.03 s earlier and `Hand` keys 0.03 s later |
| Only the arm moves | body not keyed | copy the `Hips`, `Spine`, `Chest` keys from the template and keep their times |
| Both arms look the same | mirrored numbers | change one arm by 10-20 degrees |
| Looks stuck on a post | hips never move | `Hips_pos y -0.05`, `z` +0.1 into the strike |
| Arm or weapon inside the body / QA "inside body" | upper arm too close | move `z` 10-15 away from hanging (right: toward 0; left: toward 0), or bend the elbow less |
| Elbow bends the wrong way | `LowerArm x` positive | make it negative |
| Broken wrist or neck / limit message | number too big | lower it to the limit in [posing](posing.md) |
| Arm spins the long way round | 180 or more between keys | add a key halfway |
| Feet slide / meter "foot slide" | feet keyed without a step, or missing in one key | give both `FootPos` the same numbers in every key where the foot stays down; lift `y` 0.05 while it travels |
| Feet sink / "foot sink" | hips too low or `FootPos y` negative | `FootPos y` 0, raise `Hips_pos y` |
| Snaps at the end / "do not return" | last key is not the standing pose | delete the key at the last second, or give the way home 0.4 s |
| Loop blinks / "loop jumps" | first and last pose differ | copy the key at 0 to the last second |
| Idle looks dead | nothing moves at all | chest x changes 1-2 degrees, `Hips_pos y` 0.008, half way through |
| Idle looks busy | too much breathing | keep changes at 1-3 degrees |
| Hit feels late | first key too late | jolt key at 0.07, ease `snap` |
| Stands up after defeat | returns by itself | `"hold_end": true` |
| Head swings with the chest | no counter-turn | `Neck` and `Head` y opposite to hips + chest |
| Game damage lands at the wrong moment | hit times belong to the old clip | run `detect_hits.sh` and report the times; do not edit the timeline |

Not in this list, or it did not improve after 3 rounds: stop, and report what you see.
