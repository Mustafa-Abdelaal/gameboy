# Move form: Mash_Light_CombatTechnique

Replaces `Mash_Light_ShieldFlurry` (retired; the old file stays). Frames are 60 a second, frame 0 is the FIRST strike, the second lands on 24.

For the builder (corrected 29 December 2026, after the owner's words of 27 December):
- Exactly two strikes with the SHIELD, which is on her RIGHT arm. She has no sword.
- Built by `pipeline/mash/basic_light/build.py`; the exact frames are in `pipeline/mash/basic_light/shot-table.md`.
- The defence boost on herself appears after the second strike: a thin pattern round her, no bubble.
- Two short voices, one per strike, both sounds in the move's own timeline. No taunt, no second voice on top.

```form
MOVE: Mash_Light_CombatTechnique
HERO: mash (cross-shaped shield on the right arm)
KIND: light
TARGET: one enemy
SENTENCE: She advances behind her shield, rams its long end into the enemy, wheels it over and sweeps the whole shield through them, harder, and raises her guard as a thin light settles round her.
FEEL: disciplined, clean, quick
REFERENCE: the owner's design for Mash, light attack Combat Technique
MUST_READ_AS: a straight ram; a bigger sweep with the whole shield; a guard that gets stronger
MUST_NOT: a cut; more than two strikes; a taunt; a close-up; a big bubble
WEAPON: cross shield: right arm, strikes twice
COLOUR: cold white-blue edges, a touch of violet
A | -90>-84 | ready  | none   | none          | upright | none   | planted   | ease  | stands with the shield in front on her right arm | Mix_Idle 0.00-0.10
A | -84>-52 | run    | body   | forward       | bent    | lean   | run       | even  | dashes in behind the shield | Shared_hsr_maid_FastRun
A | -52>-34 | pounce | body   | forward       | air     | lean   | off_floor | even  | the run ends in one flat leap | Shared_hsr_maid_FastRun
A | -34>-20 | gather | R_hand | back          | bent    | slight | step_R    | build | lands low and draws the shield back, long end level at the enemy | recipe
A | -20>-4  | wait   | R_hand | none          | bent    | slight | planted   | drift | still and coiled, long end level at the enemy | recipe
A | -4>2    | strike | R_hand | left_forward  | bent    | lean   | planted   | burst | right shoulder leads and rams the long end straight into the chest | recipe
A | 2>22     | gather | R_hand | left          | bent    | slight | planted   | build | comes up with the rebound and wheels the shield over the top to behind her | recipe
A | 22>26    | strike | R_hand | right_forward | deep    | lean   | planted   | burst | a wide deep lunge, the whole shield sweeps through, the whole back behind it | recipe
A | 26>36    | follow | R_hand | right         | bent    | slight | planted   | brake | the shield comes to rest past the enemy, weight steadies | recipe
A | 36>50    | hold   | R_hand | up            | upright | none   | planted   | drift | brings the shield up in front of her and stands behind it | recipe
A | 50>54    | vanish | body   | back          | upright | none   | hidden    | even  | not seen |
A | 54>60    | ready  | none   | none          | upright | none   | planted   | ease  | stands in her place | Mix_Idle 0.10-0.20
E | -90>-40 | stand   | in its idle
E | -40>-20 | notice  | head turns to her, weight goes to the back foot
E | -20>0   | brace   | guard comes up
E | 0>24    | jolt    | a short flinch from the first strike
E | 24>46   | skid    | the second strike knocks it back half a metre
E | 46>60   | stand   | catches itself
C | 0  | R_hand | chest | hit | 0.00 | L1 | 3 | small white-violet ring, a few sparks | light metal
C | 24 | R_hand | chest | hit | 0.00 | L2 | 7 | wide edge light, bigger ring     | metal and a low thud
G | -90 | 0.0  | 11.5 | 0.0 | 0.0
G | -84 | 0.0  | 11.5 | 0.0 | 0.0
G | -52 | 5.0  | 11.5 | 0.0 | 0.0
G | -34 | 10.2 | 11.5 | 0.0 | 0.0
G | -4  | 10.2 | 11.5 | 0.0 | 0.0
G | 0   | 10.2 | 11.5 | 0.0 | 0.0
G | 24  | 10.2 | 11.6 | 0.0 | 0.0
G | 46  | 10.2 | 12.05 | 0.0 | 0.0
G | 50  | 10.2 | 12.05 | 0.0 | 0.0
G | 54  | 0.0  | 11.9 | 0.0 | 0.0
G | 60  | 0.0  | 11.5 | 0.0 | 0.0
F | -90>60 | focused | target | level
H | -90>60 | grip | grip
V | 0>8   | shield_ring            | CORE | along the first strike         | 1.0 m wide, 1.4 m long
V | 20>38 | sweep_arc              | CORE | along the second strike        | 1.5 m wide, 1.8 m long
V | 33>50 | guard_pattern | BODY | round her body | 0.9 m, thin lines, faint
M | -90>24 | wide    | follow | from her side, follows the first strike | Mash left, enemy right
M | 24>50  | wide    | shake  | stronger, no close-up                | both fighters
M | 50>60  | neutral | return | smooth                               | battle view
N | -3 | swing          | first strike
N | 0  | mash_shield_first | first contact
N | 21 | swing_heavy    | second strike
N | 24 | mash_shield_heavy | second contact
N | 34 | mash_guard_up | the guard settles
D | -84>-34 | hair and coat tails | trails behind the run
D | 0>36    | hair and coat tails | swing with each strike, then settle
D | -90>-84 | shield | carry
D | 36>50   | shield | lift
D | 50>54   | shield | free cut
```
