# Move form: Mash_Light_CombatTechnique

Replaces `Mash_Light_ShieldFlurry` (retired; the old file stays). Frames are 60 a second, frame 0 is the FIRST cut, the second lands on 24. The design puts them 18 frames apart; the move tool wants at least 20 frames of wind-up between cuts, so here they are 24 apart. Plan: `docs/plans/mash-moves.md`.

For the builder:
- Exactly two SWORD cuts with the right hand. The shield stays in front on the left arm and never strikes.
- There is no sword in the game yet (slice 3 of the plan).
- The design ends 77 frames after the second cut; our game ends a light 36 frames after it.
- The defence boost on herself appears after the second cut (33 to 50): a thin pattern round her, no bubble.
- The data must say 2 hits (today 4). Voice: the skin plays `mash_vo_light`, whose second layer (`mash_vo_taunt`) is really the line "Shield effect, activating!": drop that layer, it belongs to the heavy.

```form
MOVE: Mash_Light_CombatTechnique
HERO: mash (cross-shaped shield in the left hand, slender sword in the right hand)
KIND: light
TARGET: one enemy
SENTENCE: She advances behind her shield, makes two clean sword cuts, the second back the other way and stronger, and raises her guard as a thin light settles round her.
FEEL: disciplined, clean, quick
REFERENCE: the owner's design for Mash, light attack Combat Technique
MUST_READ_AS: a sword cut; a second cut back the other way; a guard that gets stronger
MUST_NOT: a blow with the shield; more than two cuts; a big bubble
WEAPON: slender sword: right hand, cuts twice; cross shield: left hand, stays in front
COLOUR: cold white-blue cuts, a touch of violet
A | -90>-84 | ready  | none   | none          | upright | none   | planted   | ease  | stands with the shield in front on her left arm, right hand relaxed holds the sword low | Mix_Idle 0.00-0.10
A | -84>-52 | run    | body   | forward       | bent    | lean   | run       | even  | dashes in behind the shield, right hand loose trails the sword low | Shared_hsr_maid_FastRun
A | -52>-34 | pounce | body   | forward       | air     | lean   | off_floor | even  | the run ends in one flat leap, right hand loose holds the sword low | Shared_hsr_maid_FastRun
A | -34>-20 | gather | blade  | back          | bent    | slight | step_R    | build | lands and steadies, right elbow close to the body, the sword drawn back level, shield in front | recipe
A | -20>-4  | wait   | blade  | none          | bent    | slight | planted   | drift | still, sword set for a flat cut beside her right side, shield in front | recipe
A | -4>2    | strike | blade  | left_forward  | bent    | lean   | planted   | burst | right shoulder leads and the right hand cuts flat across the enemy, shield stays up | recipe
A | 2>22     | gather | blade  | left          | bent    | slight | planted   | build | follows through to her left, shoulder winds back, right hand holds the sword beside her left hip | recipe
A | 22>26    | strike | blade  | right_forward | deep    | lean   | planted   | burst | the right hand cuts back the other way, harder, the whole back behind it | recipe
A | 26>36    | follow | blade  | right         | bent    | slight | planted   | brake | right arm comes to rest out to her right, weight steadies | recipe
A | 36>50    | hold   | L_hand | up            | upright | none   | planted   | drift | lifts the shield a little on her left arm and stands behind it, right hand relaxed lowers the sword | recipe
A | 50>54    | vanish | body   | back          | upright | none   | hidden    | even  | not seen |
A | 54>60    | ready  | none   | none          | upright | none   | planted   | ease  | stands in her place, shield in front, right hand relaxed holds the sword low | Mix_Idle 0.10-0.20
E | -90>-40 | stand   | in its idle
E | -40>-20 | notice  | head turns to her, weight goes to the back foot
E | -20>0   | brace   | guard comes up
E | 0>24    | jolt    | a short flinch from the first cut
E | 24>46   | skid    | the second cut knocks it back half a metre
E | 46>60   | stand   | catches itself
C | 0  | blade | chest | hit | 0.00 | L1 | 3 | narrow white-violet slash, a few sparks | swing and light metal
C | 24 | blade | chest | hit | 0.00 | L2 | 7 | wider, brighter slash the other way     | slash, sharper and stronger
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
V | 0>6   | slash_fan steel M      | CORE | along the first cut         | 1.0 m wide, 1.4 m long
V | 24>32 | slash_fan steel L      | CORE | along the second cut        | 1.5 m wide, 1.8 m long
V | 33>50 | magic_circle steel S on hero | BODY | round her upper body and shield arm | 0.9 m, thin lines, faint
M | -90>24 | wide    | follow | from her side, follows the first cut | Mash left, enemy right
M | 24>50  | wide    | shake  | stronger, no close-up                | both fighters
M | 50>60  | neutral | return | smooth                               | battle view
N | -3 | swing          | first cut
N | 0  | saber_light_hit | first contact
N | 21 | swing_heavy    | second cut
N | 24 | slash          | second contact
N | 34 | layer_lattice_chime | the guard settles
D | -84>-34 | hair and coat tails | trails behind the run
D | 0>36    | hair and coat tails | swing with each cut, then settle
D | -90>-84 | shield | carry
D | 36>50   | shield | lift
D | 50>54   | shield | free cut
```
