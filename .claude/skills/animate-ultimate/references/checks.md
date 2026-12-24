# What is checked, and the limits

`card` and `watch` do these by themselves. Limits live in `tools/ult/shots.json`. An `X` row on the card excuses the
ones with a rule name in the last column.

## `ult.sh <id> card`

| Check | Limit | Rule name for an X row |
|---|---|---|
| the normal rows | the checks of `tools/anim/check_form.py` | - |
| S rows without a hole | each starts where the one before ends; first and last = the A rows'; last is `game idle` | - |
| total length | 300 to 480 frames; up to 660 with the owner's words | total length |
| number of shots | 4 to 8 before `game idle` | number of shots |
| shot length | 36 to 200 frames; a short insert of 5 to 21 only within 21 frames of the hit | shot length |
| time to see | every new thing has the time of the table in [speed](speed.md) | time to see |
| name card | no `wide_smile` or `grin` before the hero's name has left the picture | name card |
| a charge needs silence | after a set state `charge` comes `held`, and no N row starts in it | silence |
| a charge needs force in steps | 3 or more states of the set from frame 0 on | force in steps |
| hero big enough | `size=` not below "hero at least" in [shots](shots.md) | hero size |
| yaw | 0 to 180 | yaw |
| tilt | 17 degrees; 40 with the owner's words | tilt |
| cut size | two steps on the ladder in [shots](shots.md), or 30 degrees round, or the same framing | cut size |
| camera still | 40% of the time or more | camera still |
| moving shots in a row | 2 at most | moving shots |
| unbroken picture | 48 frames or more around frame 0 | unbroken picture |
| after the hit | 90 frames or more | after the hit |
| main hit | exactly one L4, at frame 0 | main hit |
| crushed enemy | a set state `fall` lands on them: their E row on that frame is `crushed` (or `fly`, `launch`, `tumble`, `lie`), and after `crushed` comes a row that throws them | crushed enemy |
| slow motion | one stretch before the hit | slow motion |
| flash or drawing | one of them, once | flash or drawing |
| prop in the hands | 0.6 m at most | prop size |
| props, sets and their states, effects, sounds | the name exists | - |
| B rows and the body clip | a `WARN`, never a fail | - |

## `ult.sh <id> watch`

`--shots=2,9` films and asks only those shots; the questions about the whole move need the whole film.
It plays the real battle at 60 pictures a second, unseen, and measures every picture.

| Question | Yes means |
|---|---|
| hero, enemies at ... | in that part of the picture 80% of the shot (a moving camera: of its second half) |
| not seen | in the picture 20% of the shot at most |
| eyes / hands / body not cut | those bones inside the picture 80% of the shot |
| her face is turned to us | the real direction of the head bone, not where the camera stands (EYES, FACE, UPPER, HALF from the front) |
| her eyes free | half or more of the nearer eye is not behind a hand, hair or sleeve |
| nothing between the camera and her face | no prop in the way 80% of the shot |
| she is big enough | feet to head fill the share in "hero at least" of [shots](shots.md) (the middle picture of the shot) |
| her face is not burnt out | 12% of her face at most is nearly white (all three colours above 0.93) |
| her skin keeps its colour | blue is 60% of red or more; less = orange light on the skin |
| the seal (grow, hover, fly) can be seen | a P thing is inside the picture 80% of its row, at least 6% of its height |
| her hands (cast, gather, toss) can be seen | the hand of the A row is inside the picture in its second half, at least 2% of its height |
| no jump inside | the camera never leaps inside a shot (the shake after the hit does not count) |
| the hit is on frame 0 | within 4 frames |
| the blow reaches the enemies | 12 frames after the freeze every head has moved 25 cm or more, or is buried |
| the picture answers the blow | a third of the picture changes in the first 24 frames after the freeze: floor, cracks, dust, shake |
| the throw can be seen | after `crushed`: 20 frames in the picture, and at its nearest a quarter of the picture's height |
| clear enough to read | in a wide shot a quarter of the picture is lighter than 0.08 (0 black, 1 white); 0.045 while the set charges, holds and falls, and in `stage dark, cold blue`. Excused by `X | dark picture | ...` with the owner's words |
| bars hidden, bars back, length | hidden from the first frame to the last, then back; within 45 frames of the card |
| flashes | 3 or fewer big changes of brightness in the worst second; the usual safety limit for epilepsy |
| strong red | never on a quarter of the screen |
| the arena is the same as before | same things, light, bodies and speed as before the move |
| no errors in the game | none printed |

It cannot see: a stiff or ugly pose, a plain back of a wall, a wrong colour, a prop upside down. That is what the `PICTURE` files are for.

## Around it

| Check | Command |
|---|---|
| all game data | `tools/godot.sh headless --script res://tools/validate_content.gd` |
| the body clip | `tools/ult/ult.sh <id> body` |
| the commands themselves | `python3 -I tools/ult/_test/test_ult.py` and `test_body.py` (only after changing them) |
| whole project | `tools/verify.sh`: 11 to 14 minutes. The coordinator runs it, not you |

The line `COST` under the answers is not a question: it names the frame with the most draw calls (things the graphics card draws one after another). Alice's finale has 163 at its heaviest, when the real arena is back while the pieces still fall.
