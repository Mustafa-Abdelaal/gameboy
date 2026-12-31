# Move form: Archer_Heavy_OneBigHit (Caladbolg II, one calm shot, one big hit)

> **Read this first**
> What this is: the builder's sheet for Archer's heavy attack as ONE hit. His body stays Star Rail's own calm bow shot, already in the game.
> Verdict: the body and cameras are right today. What changes is the number of hits (3 to 1) and the effects around the one hit.
> Next step: a builder runs the steps under "How to build it", after the open question on which moment counts as the hit is accepted.

Frames are 60 a second and **frame 0 is the hit: the arrow goes into the enemy** (second 2.78 of the present move). A second in the
present build is `(frame + 167) / 60`. Written 31 December 2026 from reading files only: no checker, no Godot, no film was run.
Reasons and what is unchecked: `docs/research/2026-12-31/sprint/archer-heavy-form.md`.

**The chain in one line:** he draws the bow as he has a thousand times, stands still while red light gathers on the arrow and turns
blue, opens one hand, the arrow crosses the arena, goes into the enemy (the one hit, the picture freezes), one beat of nothing, then the
ground behind the enemy goes up, and he watches with the bow lowered, only his coat moving.

**This move is longer than a normal heavy (4.55 s, not 2 to 4) and has more camera shots than a form allows (7, not 4).** That is the
owner-approved present build, made by `pipeline/archer/heavy/build.py` and not by the form tools. So the `A`, `M` and `G` rows below
describe what `build.py` already does and must keep; the `C`, `E`, `V`, `N` and `T` rows are the changes. `form` (the checker) will
warn about the length and the extra `M` rows: keep those warnings, change nothing to silence them.

```form
MOVE: Archer_Heavy_OneBigHit
HERO: archer
KIND: heavy
TARGET: one enemy
SENTENCE: He draws the bow without hurry, holds dead still while the arrow charges from red to blue, lets go with one hand, and the arrow drills into the enemy once before the ground behind it erupts.
FEEL: routine work for a guardian; calm, practised, no effort in body or face; all the weight is in the arrow, the enemy and the ground
REFERENCE: Honkai: Star Rail, Archer's skill (film archer_skill.mp4, read picture by picture in pipeline/archer/heavy/shot-table.md); body = Star Rail's own clips Ani_Skill02_C01 and Ani_Skill02
MUST_READ_AS: he does not strain; energy visibly loads on the arrow then fires; ONE hit, and it is heavy
MUST_NOT: trembling arms; a recoil or a brace against the wind; three damage numbers; hit effects in open air; a second or third freeze
WEAPON: bow in the left hand with the Caladbolg arrow on the string (-167) > arrow gone (-50) > bow lowered in the left hand (18) > as in idle (106)
COLOUR: red on the arrow while it loads, turning cold blue-white from -95; orange only in the blast
A | -167>-131 | gather | both_hands | up | upright | none | planted | drift | both hands overhead with bow and string, head bowed so he looks from under his brow, hands sink a few centimetres | Ani_Skill02_C01
A | -131>-107 | gather | R_hand | down | upright | none | planted | ease | one smooth pull: the right (drawing) hand comes down past his eye, the left (bow) arm stretches out | Ani_Skill02_C01
A | -107>-50 | wait | none | none | upright | none | planted | drift | the aim: completely still, right hand at his cheek, left arm straight; only a breath of about one degree in the trunk | Ani_Skill02
A | -50>-47 | strike | R_hand | none | upright | none | planted | snap | the right hand opens, nothing else; the left (bow) hand swings a little aside | Ani_Skill02
A | -47>-25 | follow | L_hand | none | upright | none | planted | ease | already straightening, bow still held out, right hand open beside his head | Ani_Skill02
A | -25>18 | hold | none | none | upright | none | planted | drift | gathers his feet, both arms come down, bow in the left hand; he watches the arrow | Ani_Skill02
A | 18>76 | hold | none | none | upright | none | planted | drift | stands relaxed with both arms low and watches the blast; he does not move, the coat does | Ani_Skill02
A | 76>106 | settle | none | none | upright | none | planted | ease | goes on standing, into his idle |
E | -167>0 | stand | waits, turned to him
E | 0>18 | stagger | the arrow goes in at the chest: it bends over the hit and stands frozen, lit white at the rim
E | 18>76 | launch | H_LAUNCH_HIGH the blast behind it throws it up and back
E | 76>106 | stand | back on its feet at its place
C | -50 | R_hand | caladbolg_arrow | release | 0.00 | none | - | glint_snap steel S | -
C | 0 | caladbolg_arrow | chest | hit | 0.00 | L3 | 8 | hit_burst steel L | archer_heavy_pierce
G | -167 | 0.0 | 11.5 | 0.0 | 0.0
G | 106 | 0.0 | 11.5 | 0.0 | 0.0
F | -167>-107 | focused | camera | chin down, eyes up from under the brow, mouth closed
F | -107>-50 | focused | target | level, no effort in the face
F | -50>106 | neutral | target | level
P | -167>-50 | caladbolg_arrow | held | between_hands | 1.3 m | on the string, drill-shaped blade; red glow, blue from -95
P | -50>0 | caladbolg_arrow | fly | straight | 1.3 m | bow to the enemy's chest, ends inside the enemy
V | -125>-95 | charge_gather crimson S | CORE | the arrowhead | red light and lines pulled in to the point, 0.5 m
V | -125>-50 | mote_gather crimson S | BODY | his bow hand | small dots drift in to the bow, slow
V | -95>-50 | charge_gather steel M | CORE | the arrowhead | turns blue-white and grows, 0.8 m
V | -95>-50 | bolt_small steel S | CORE | along the arrow | small lightning crawling on the shaft
V | -50>-44 | glint_snap steel M | CORE | the arrowhead, at the bow | the white pop of the release
V | -50>-30 | dust_puff steel S | SMOKE | the floor at his feet | pushed away from him, low
V | -50>0 | air_streaks steel M across_lr | BODY | behind the flying arrow | rings and lines it leaves in the air
V | 0>10 | hit_burst steel L | CORE | the enemy's chest, where the arrow went in | sparks fly out of the enemy toward the far side
V | 0>18 | spark_shower_snap steel M | CORE | the enemy's chest | short sharp spray off the wound
V | 18>60 | blast fire XL | CORE | the floor behind the enemy | the dome, one frame after the freeze ends
V | 18>50 | shock_floor fire L | BODY | the floor under the enemy | ring racing outward
V | 18>106 | ground_crack fire L | DEEP | the floor under and behind the enemy | the scar, fades by the end
V | 18>70 | debris_rocks fire M | ROCK | the floor behind the enemy | rocks thrown up and back
V | 30>106 | aftermath_smoke fire L | SMOKE | where the blast was | drifts and thins
V | 30>106 | ember_drift fire M | CORE | around the enemy | slow dots left hanging: the "settle"
M | -167>-107 | face | still | slow | his face from 47 degrees to his right and a little below, both hands and the bow in frame; cut to a tight side view at -125
M | -107>-25 | low_wide | still | none | Star Rail's own low wide aim camera at his side; the lens kicks out at -50 and comes back, no cut
M | -25>18 | target | follow | fast | cuts behind the arrow, goes with it, nearly stops at the enemy
M | 18>106 | behind | cut | slow | from behind Archer: him small and still, the blast filling the right; one move home from 76
T | 0>18 | 0.25 | near silence and a dark picture after the hit; white and black picture 13>18
W | 18>30 | jolt strong | the camera sways and shakes with the blast
N | -167 | archer_heavy_draw | the draw, as today (cue at second 0 in build.py)
N | 18 | archer_heavy_hit | the blast: metal and boom layers, as today's sound on the blast
D | -107>-50 | coat | streams back while he aims
D | 23>76 | coat and hair | the blast's wind reaches him at 23; they fly, he stands
```

## How to build it (in a helper's work folder, never the main one)

1. **Before anything changes**, film the present move: `HEAVY_WAIT=3000 tools/heavy.sh tools/move_strip.sh <scratch>/archer_heavy_strip_before.png archer heavy 120`, and stills named in "Done-check pictures".
2. **One hit in the rules data** (`content/moves/archer_heavy.tres`): `hits = 3` becomes `hits = 1`; `multiplier = 1.56` stays (it is the total); `description` becomes "One heavy hit on the picked enemy." Update the tests that name three hits (Grep `tests/` for `archer_heavy`).
3. **One hit in the look** (`pipeline/archer/heavy/build.py`, the single place for this move's times): line 237 `HITS = 3` becomes `HITS = 1`. Today the three hits land one frame apart from `C` (2.78 s; `fallback_hit_gap_frames = 1`) and already show one number, so little changes on screen. The trap: each cue has a `scope`, 3 = the first hit, 2 = the last. With one hit both mean the same hit, so check in the written `content/presentation/timelines` file that the blast cues (`B`, scope 2: sound, shake, `launch`) still fall 18 frames AFTER the hit and the freeze (`hitstop`, 8 frames, at `C`) happens once. Fix the comments that say "three hits". Add the `V` rows above that are not there yet to `ENTRIES` (the effect list, line 165) only if the film shows that moment empty: the move has its own charge, beam, burst, dome and dust scenes already. Then run the one command: `python3 pipeline/archer/heavy/build.py`. Body times (`PARTS`, `BREATH`) do not change, so `overlay_clip.gd` need not run.
4. **Film after**, same commands with `_after`, then the changed tests and the content check in one call each (see `docs/helper-brief.md`).

## Done-check pictures (same camera, same size, one folder: `reports/morning/2027-01-01/archer_heavy/`)

| Pair | Frame | What must be seen in the "after" |
|---|---|---|
| `archer_heavy_load_before.png` / `_after.png` | -70 | blue-white light gathered ON the arrowhead, dots drifting in; his arms relaxed, face calm |
| `archer_heavy_release_before.png` / `_after.png` | -48 | a white pop at the bow, dust at his feet, body upright (no recoil) |
| `archer_heavy_hit_before.png` / `_after.png` | 2 | sparks coming OFF the enemy's chest, not from open air; ONE damage number |
| `archer_heavy_blast_before.png` / `_after.png` | 26 | dome, floor ring, rocks behind the enemy; Archer still, coat flying |
| `archer_heavy_settle_before.png` / `_after.png` | 90 | scar and drifting dots still there; no second or third number ever appeared |
| `archer_heavy_strip_before.png` / `_after.png` | whole move | body row (head, elbows, feet) identical in both: the body did not change |

## Marked for the builder

- `hit_pierce` and `thrust_line` (the shelf's names for "a point goes through" and "a straight shot") have no file in `content/presentation/fx_presets/`. This form uses `hit_burst` and `air_streaks`, which exist. Don't build the missing two in this job.
- `blade_afterimage` and `blade_trail` are NOT used: no blade swings in this move. The owner's "trail made by the blade" rule is met by `air_streaks` starting on the arrow itself.
- The move's own beam, arrow rings and bow pictures in `assets/effects/archer/heavy/` and `content/presentation/archer_heavy_fx/bow_rig.tres` stay as they are. The beam's square back edge and the face size are a separate job (queue row GW6).
- Sounds: `archer_heavy_draw`, `archer_heavy_pierce` and `archer_heavy_hit` exist in `content/audio/sounds/archer.tres`. There is no separate sound for the release or the blue charge; add none unless it is a real Star Rail sound.
