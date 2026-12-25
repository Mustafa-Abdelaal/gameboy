# Mash, ultimate: Snowflake Wall

About 7.5 seconds in the battle (60 frames a second; frame 0 = the shield hits the ground and the shields land on the heroes). It does no damage. Nobody is hit.

## The idea in plain words

Mash steps between her friends and the enemy. For a moment she is afraid: her eyes are closed behind the shield. Then she opens them and has decided. She lifts the shield, which is bigger than she is, holds it high while light gathers in it, and drives it into the ground. A ring of light runs out, a glowing barrier stands up, and every hero has a shield of light. Then the white castle wall of Camelot rises behind her, and she stands small in front of it and doesn't move.

Why it is her: she isn't strong because she hits, but because she stays standing. The body language is from her Fate/Grand Order sheets `spell` and `treasureArms1`: braced low behind the shield with closed eyes, the shield lifted and turned, the slam, the shield standing still.

## Voice

- "Unleash the Noble Phantasm!" (`mash_vo_ult`) over the face shot, "Lord Camelot!" (`mash_vo_ult_name`) right after the slam. Both exist, and the card names them in `N` rows because the build writes the timeline anew.
- "True Name, Pseudo Register. I can do this!" would fit on the closed eyes, frame -292. It isn't in the game's sound list yet. If the owner wants it, move `mash_vo_ult` to the lift at about -150.

## Good to know while building

- **No damage.** The `C` row is a `give`, not a hit, and the `E` rows describe the heroes who receive the shield, not the enemies. The tool `ult.sh wire` is made for blows: it always adds a damage number, a hit sound and a shake at frame 0. Take the number off afterwards.
- **Look before you wire.** `wire` rewrites `content/presentation/timelines/mash_ultimate.tres`, which another session filled by hand (contact, name card, voice). Keep a copy and compare.
- **The castle wall doesn't exist yet**, nor does the standing barrier (`B` rows). Until then pillars of light, the ring on the floor and the glow carry the moment; the card works without the wall, but the big picture is weaker.
- The shield must be in her right hand first. It must not cover her face in the first two shots: hold it to her right. Her fringe hides her right eye and the camera may only stand on her right, so the two face shots stand almost straight in front of her (yaw 172).
- The effects "on the heroes" need one copy on each hero.

```form
MOVE: Mash_Ultimate_SnowflakeWall
HERO: mash (huge cross-shaped shield in the right hand, held by its middle grip)
KIND: ultimate
TARGET: all heroes; each gets a shield of light, no enemy is hit
SENTENCE: Behind her shield she closes her eyes, opens them with her mind made up, lifts the shield high while light gathers in it, and drives it into the ground: a barrier of light stands up round the heroes and a white castle wall rises behind her.
FEEL: quiet, brave, then vast and safe
REFERENCE: Mash in Fate/Grand Order, Lord Chaldeas and Lord Camelot; Gepard's ultimate in Honkai: Star Rail
MUST_READ_AS: she is afraid and decides to stand; the shield goes high and slams into the ground; a wall of light protects the heroes
MUST_NOT: a blow against an enemy; an angry face; the shield thrown; the shield in front of her face
WEAPON: cross shield: in the right hand the whole time, lower edge in the ground from 0 to 112
COLOUR: cold white-blue, white stone; a little warm gold only in the wall
S | -312>-240 | cut | HALF@172 | still | 0 | middle | not seen | she brings the shield in front of her, both hands on it, and closes her eyes
S | -240>-180 | cut | FACE@172 | still | 0 | middle | not seen | very close: her eyes open and she has decided
S | -180>-108 | cut | LOW_FULL@120 | still | 0 | middle | not seen | from low down: she lifts the huge shield over her head, light runs into it
S | -108>-40 | cut | LOW_BEHIND@30 | push, slow_end | 0 | left | right | from behind her: the shining shield high against the dark, the enemies far ahead
S | -40>48 | cut | FULL@110 | still | 0 | middle | not seen | the shield slams into the ground, a ring of light runs out, the barrier stands up
S | 48>124 | cut | FAR_LOW@160 | rise, slow_end | 0 | middle | not seen | from the front, far and low: she is small, and the white castle wall rises behind her
S | 124>146 | runs on | game idle | - | 0 | left | right | the normal view, a shield of light on every hero
A | -312>-300 | ready   | none       | none | upright | none   | planted | ease  | stands with the shield at her right side, left hand hangs loose | Mix_Idle 0.00-0.20
A | -300>-264 | gesture | both_hands | up   | bent    | slight | planted | ease  | brings the shield up in front of her and a little to her right, left hand goes to its rim | stock/Stock_Standing_Block_Start 0.00-0.52
A | -264>-180 | hold    | none       | none | bent    | slight | planted | drift | braced behind the shield, chin over its rim, both hands on it | stock/Stock_Sword_And_Shield_Block_Idle 0.00-1.40
A | -180>-156 | gather  | body       | down | deep    | slight | planted | build | bends her knees and gets under the weight, left hand rests on the rim | stock/Stock_Sword_And_Shield_Casting 0.00-0.15
A | -156>-122 | cast    | R_hand     | up   | upright | back   | planted | ease  | lifts the shield high over her head, left hand rests on its rim | stock/Stock_Sword_And_Shield_Casting 0.15-0.38
A | -122>-46  | hold    | none       | none | upright | back   | planted | drift | holds it up there, still, arm straight, left hand rests on its rim | stock/Stock_Sword_And_Shield_Casting 0.38-1.18
A | -46>-28   | gather  | R_hand     | up   | upright | back   | planted | build | goes up on her toes, the shield tips back a little, left hand rests on its rim | stock/Stock_Sword_And_Shield_Casting 1.18-1.45
A | -28>-6    | wait    | none       | none | upright | back   | planted | drift | one still moment at the highest point, left hand rests on the rim | stock/Stock_Sword_And_Shield_Casting 1.45-1.62
A | -6>2      | strike  | R_hand     | down | deep    | deep   | planted | burst | drops to her knees with her whole weight, the shield's lower edge goes into the ground in front of her, left hand rests on its rim | stock/Stock_Sword_And_Shield_Casting 1.65-1.78
A | 2>46      | hold    | none       | none | deep    | lean   | planted | drift | stays down behind the standing shield while the light blows past her, left hand rests on its rim | stock/Stock_Sword_And_Shield_Casting 1.78-2.25
A | 46>112    | hold    | none       | none | bent    | slight | planted | drift | braced on both feet behind the shield, head up, does not move, both hands on it | stock/Stock_Sword_And_Shield_Block_Idle 0.00-1.10
A | 112>134   | settle  | body       | none | upright | none   | planted | ease  | straightens, pulls the shield out and takes it to her right side, left hand sinks and hangs loose | stock/Stock_Sword_And_Shield_Casting 2.40-2.90
A | 134>146   | ready   | none       | none | upright | none   | planted | ease  | her normal stand, shield at her right side, left hand hangs loose | Mix_Idle 0.00-0.20
E | -312>0  | stand    | the heroes, in their idle behind her
E | 0>30    | receive  | each hero gets a shield of light, looks up, shoulders drop in relief
E | 30>70   | power_up | they stand taller inside the light
E | 70>146  | stand    | in their idle, the shield glows on
C | 0 | R_hand | floor | give | 0.00 | L4 | 0 | white flash, a ring of light runs out over the floor; a shield of light on every hero | deep metal on stone, then a bell
G | -312 | 0.0 | 11.5 | 0.0 | 0.0
G | 146  | 0.0 | 11.5 | 0.0 | 0.0
F | -312>-300 | neutral    | ahead  | level
F | -300>-228 | neutral    | closed | bowed a little behind the shield
F | -228>-46  | determined | ahead  | comes up, level
F | -46>48    | effort     | ahead  | chin down, behind the shield
F | 48>124    | determined | ahead  | level
F | 124>146   | half_smile | ally   | turned a little to her friends
H | -312>-300 | grip | relaxed
H | -300>124  | grip | open
H | 124>146   | grip | relaxed
V | -122>-50 | charge_gather steel L on hand | CORE  | the shield over her head        | light runs into the shield
V | -108>-50 | aura steel L on hero          | BODY  | round her                       | cold light climbs up her
V | -4>12    | air_streaks steel L on hero   | BODY  | round the falling shield        | the air tears past it
V | 0>40     | shock_floor steel XL on hero  | CORE  | floor under the shield          | the ring runs out under all heroes
V | 0>30     | ground_slam steel L on hero   | CORE  | floor under the shield          | dust and light where it lands
V | 4>110    | magic_circle steel XL on floor | CORE | floor round her and the heroes  | the barrier's edge, turns slowly
V | 8>80     | pillar steel XL on hero       | CORE  | in front of her                 | a curtain of light, the barrier until its own scene exists
V | 0>60     | aura steel M                | BODY  | round every hero                | the shield of light lands
V | 50>123   | glitter light XL on hero      | BODY  | the air before the wall         | snow of light, a little gold
W | -240>40 | stage dark, night blue, brightness=3.0 rim=white | the light goes down so that her face and the shield shine
W | 0>40    | jolt | strong: the floor jumps under the shield
W | 52>124  | bright white light from behind her | the wall (missing): the white castle wall of Camelot rises out of the ground behind her
N | -300 | mash_vo_ult             | "Unleash the Noble Phantasm!"
N | -240 | layer_lattice_suck      | the noise of the battle goes away
N | -156 | saber_ult_gather        | the shield goes up
N | -120 | layer_lattice_hum       | light gathers in it
N | -8   | swing_heavy             | it comes down
N | 0    | mydei_ult_quake         | it hits the ground
N | 4    | mash_vo_ult_name        | "Lord Camelot!"
N | 6    | hit_shield              | the ring of the shield
N | 12   | buff_up                 | the shields land on the heroes
N | 52   | mydei_ult_plates        | the wall rises, stone on stone
N | 100  | layer_lattice_bell_b    | it stands
D | -156>-46 | hair and coat tails | lifted a little by the light
D | 0>46     | hair and coat tails | blown back hard by the ring, then one swing
D | 48>124   | hair and coat tails | sway softly
B | castle wall set | surroundings | content/presentation/stage_sets/mash_castle.tscn
B | standing barrier of light | effects | content/presentation/vfx/mash_barrier.tscn
B | body clip | clip | pipeline/mash/recipes/Mash_Ultimate_SnowflakeWall.move.json
```
