# Flame Reaver: the sink and drop (`flame_reaver_drop`)

**Chain line.** He stands still and lets the floor open, which takes him down without a step; the closed floor
leaves the heroes alone in the dark with a mark under one of them; far above a star of light opens and he hangs
in it, then falls onto the mark, so the floor bursts, the light flares and the heroes are knocked back at once;
he floats home while the pillar, the arcs and the cracks fade.

**Who he is.** A calm, heavy, silent boss. His body never strains or shakes. The power shows in the floor, the
light, the camera and the heroes.

## Which file belongs to which film (checked by comparing poses)

| File | What it is | Film |
|---|---|---|
| clip `Ani_Skill05_Pre` (1.17 s) | the sink: stands, turns, dives, is under the floor at 0.57 s | none. Closest: film 03 at 13 to 16 s, he dissolves into black smoke |
| clip `Ani_Skill05_Attack` (3.37 s) | the drop: hangs high up to 0.63 s, lands at 0.9 s, kneels to 1.9 s, is home at 2.6 s | `05_attack_leap_and_slam` (slowed) is this drop, from the star in the sky to the field after it |
| clip `Ani_Skill05` (3.7 s) | another attack: a turn, a small leap and a low slash | not this one. Not used |
| effects `pre_hiding`, `pre_appear`, `attack_trail`, `ground`, `hit01` | the pool that takes him, the star, the fall, the cracked floor, the blow | the pool: none. The rest: film 05 |
| films 02, 07, 13, named "skill05" | his stance with copies, and the joint attack with discs | other moves |

## The shots, as built (seconds of the move; the blow is at 3.63; a film starts about 0.5 s earlier)

All times and settings stand in `build.py` beside this file. Change them there and run it again.

| Time | Camera | He | Floor, light, heroes | Reference |
|---|---|---|---|---|
| 0.00 to 0.40 | from his side, low | stands still | a black pool with a violet edge opens under him, the arena goes darker | `pre_hiding` opens in 0.3 s |
| 0.40 to 0.83 | same, creeps closer | turns and leans into it | the swirl turns inward | clip Pre 0.40 to 0.54 s, slowed |
| 0.83 to 1.60 | follows him down | goes down at one pace | the floor takes him from the boots to the horns | clip Pre 0.538 to 0.561 s, slowed: in the clip the dive is two frames |
| 1.60 to 1.90 | on the empty place | gone. Hidden, he turns to the marked hero | the pool closes, one last small light | `pre_hiding` closes last |
| 1.90 to 2.40 | cut: above and behind the marked hero, pushes in | gone | a dark spot and a violet ring under the hero, a second ring closes in on it | own idea, the player must see where |
| 2.40 to 3.37 | cut: on the floor behind the hero, up into the sky, pushes in | the star opens at 2.40, he hangs in it from 2.63 | violet star with long light lines, his blade burns | film 05, 0 to 4 s |
| 3.37 to 3.63 | falls with him to the floor | falls | violet flame above him, a white light line | film 05, 4.6 s |
| 3.63 | jolts and tips, then settles | lands kneeling in front of the hero | short freeze, white-violet burst, all heroes knocked back at once, the arena shakes | film 05, 5.6 s |
| 3.70 to 4.60 | drifts back and up | kneels | violet pillar with the leaning white line, two broad arcs, cracks in the floor | film 05, 6.75 to 12 s |
| 4.43 to 5.38 | home | floats back to his place | everything fades, the arena light comes back | film 05, 12.75 to 16.5 s |

**Carries over the cuts.** Sink to mark: the dark and the violet ring. Mark to sky: the ring keeps closing, the
hero stays at the bottom of the picture. Sky to blow: no cut, the camera falls with him.

**Light plan.** One violet, no other colour. Arena 1.0, down to about half while he sinks, lowest just before the star,
the blow is the brightest moment, back to 1.0 about 1.5 s after it.
