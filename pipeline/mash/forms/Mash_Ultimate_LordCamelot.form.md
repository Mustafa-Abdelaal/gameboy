# Mash, ultimate: Lord Camelot

Replaces `Mash_Ultimate_SnowflakeWall` (retired; the old file stays). 6.8 s: a 0.8 s still picture, then the move. Frame 0 = the wall stands and every hero's shield lands. No damage. Plan: `docs/plans/mash-moves.md`.

## Voice

- "Unleash the Noble Phantasm!" (`mash_vo_ult`, 2.0 s) starts on the still picture. "Lord Camelot!" (`mash_vo_ult_name`, 1.0 s) starts at -81 and is finished before the floor circle completes. Japanese audio, English subtitles.
- The two middle lines of the full declaration (atlas `B062`, `B063`) do not fit in this length and are not wired (a question for the owner in the plan).

## Good to know while building

- Today the voice and the camera cues are thrown away when Mash is alone on the field (rehearsal). Fix that first (slice 1 of the plan), or nothing below can be checked.
- `ult.sh wire` adds a damage number and hit sound and overwrites the hand-made `mash_ultimate.tres`. Wire by hand and compare.
- The wall stands BETWEEN the party and the enemies, about 13 to 14 m wide and 7.5 m high. It does not exist yet, and today's castle is a different one.
- The camera stays on the same side the whole time. No full-screen white, at most 3 flashes a second.
- With fewer than four heroes, the protections go to those who are there.

```form
MOVE: Mash_Ultimate_LordCamelot
HERO: mash (cross-shaped shield in the left hand, slender sword in the right hand)
KIND: ultimate
TARGET: all heroes; each gets a larger shield of light and takes less damage while it lasts, no enemy is hit
SENTENCE: She raises her shield, speaks the name, sets its foot down on a great round circle of light, and the white wall of Camelot rises between her friends and the enemy.
FEEL: solemn, resolute, then vast and safe
REFERENCE: the owner's design for Mash, ultimate Lord Camelot; the Noble Phantasm in Fate/Grand Order
MUST_READ_AS: she raises the shield and calls it; the shield's foot starts the circle; a white castle wall stands between party and enemies
MUST_NOT: a blow against an enemy; a violent slam; the shield hiding her face in the close shot; a white-out
WEAPON: cross shield: left hand the whole time, lower edge forward and down from -54; slender sword: right hand, held low
COLOUR: white and pale violet-blue, white stone, a little muted gold only on the wall
S | -204>-156 | cut     | HALF@172      | still            | 0 | left   | not seen | still picture with the title: she holds the shield upright facing us, a pale castle behind
S | -156>-96  | cut     | FAR_LOW@120   | push, slow_end   | 0 | left   | right    | wide from a little above: she stops and slowly raises the shield, three allies with her
S | -96>-54   | cut     | FACE@172      | still            | 0 | middle | not seen | close: face and top of the shield, her eyes narrow, her hair moves
S | -54>-18   | cut     | LOW_FULL@120  | still            | 0 | left   | not seen | from low: the shield large in front, its foot goes forward and down, a round circle grows
S | -18>48    | cut     | FAR_LOW@120   | rise, slow_end   | 0 | left   | right    | the wall rises between them: her on the left, fortress in the middle, enemies beyond
S | 48>132    | cut     | FULL@140      | still            | 0 | left   | right    | all heroes, each gets its protection one after another
S | 132>184   | cut     | FULL@110      | still            | 0 | middle | right    | she lowers the shield, the wall breaks into white motes that fly to the heroes
S | 184>203   | runs on | game idle     | -                | 0 | left   | right    | the normal view, the shields stay on the heroes
A | -204>-156 | ready  | none   | none    | upright | none   | planted | ease  | holds the shield upright in front on her left arm, right hand relaxed rests the sword | Mix_Idle 0.00-0.80
A | -156>-96  | cast   | L_hand | up      | upright | none   | planted | ease  | stops and slowly raises the shield with her left arm, right hand relaxed holds the sword low | recipe
A | -96>-54   | hold   | L_hand | none    | upright | none   | planted | drift | holds it, lips closing, resolved, right hand relaxed holds the sword low | recipe
A | -54>-36   | cast   | L_hand | down    | bent    | slight | step_L  | ease  | left shoulder leads, moves the shield's foot forward and down in one controlled motion, right hand relaxed holds the sword low | recipe
A | -36>-14 | hold   | L_hand | none    | bent    | slight | planted | drift | stands firm behind the shield, head up, right hand relaxed holds the sword low | recipe
A | -14>-6  | gather | L_hand | up      | bent    | slight | planted | build | takes a breath and lifts the shield a finger's width, right hand relaxed holds the sword low | recipe
A | -6>2    | strike | L_hand | down    | bent    | slight | planted | burst | presses the foot of the shield home, right hand relaxed holds the sword low | recipe
A | 2>48     | hold   | L_hand | none    | bent    | slight | planted | drift | stands firm behind the planted shield, head up, right hand relaxed holds the sword low | recipe
A | 48>132    | hold   | L_hand | none    | upright | none   | planted | drift | shield upright in front, calm, right hand relaxed holds the sword low | recipe
A | 132>172   | settle | body   | none    | upright | none   | planted | ease  | relaxes and lowers the shield, right hand relaxed holds the sword low | recipe
A | 172>203   | ready  | none   | none    | upright | none   | planted | ease  | her normal stand, right hand relaxed holds the sword low | Mix_Idle 0.00-0.50
E | -204>0   | stand    | the heroes, in their idle behind her
E | 0>30     | receive  | each hero gets a shield of light and looks up
E | 30>48    | stand    | in their idle
E | 48>112   | power_up | they stand taller inside their outlines, one after another
E | 112>203  | stand    | in their idle
C | 0 | L_hand | floor | give | 0.00 | L4 | 0 | the wall appears, one soft flash | deep architectural impact and low resonance
G | -204 | 0.0 | 2.0 | 0.0 | 0.0
G | 203  | 0.0 | 2.0 | 0.0 | 0.0
F | -204>-96 | determined | ahead  | level
F | -96>-54  | focused    | ahead  | level, eyes narrow
F | -54>48   | determined | ahead  | level
F | 48>132   | determined | ally   | level
F | 132>203  | half_smile | ally   | turned a little to her friends
H | -204>203 | grip | grip
V | -54>40  | magic_circle steel XL on floor | CORE | on the floor under the shield | grows from 0.8 to 2.5 m
V | -12>10  | charge_gather steel L on hand  | CORE | the shield                    | the pattern glows
V | 0>30    | shock_floor steel XL on hero   | CORE | along the foot of the wall    | a low wave on its front
V | 21>132  | glitter light XL on hero       | BODY | before the wall               | thin field over the party, a little gold
V | 48>132  | aura steel M                   | BODY | round every hero              | one after another, chest mark
V | 132>203 | glitter light XL on hero       | BODY | the wall's place              | white motes fly to the heroes
W | -156>132 | stage dark, night blue, brightness=3.0 rim=white | the light cools to white-violet
W | -18>132  | set mash_castle | the white wall and gate with the round table mark, between party and enemies
W | -156>-54 | music out | the noise of battle drops away
N | -204 | mash_vo_ult          | "Unleash the Noble Phantasm!"
N | -150 | saber_ult_gather     | the shield goes up
N | -81  | mash_vo_ult_name     | "Lord Camelot!"
N | -36  | layer_lattice_bell_b | the circle completes, then only a held tone
N | -27  | layer_lattice_hum    | held tone
N | 0    | mydei_ult_quake      | the wall lands
N | 2    | mydei_ult_plates     | stone on stone
N | 48   | layer_lattice_chime  | first protection
N | 60   | layer_lattice_chime  | second
N | 72   | layer_lattice_chime  | third
N | 84   | layer_lattice_chime  | fourth
N | 132  | buff_up              | the light reaches them
D | -156>-54 | hair and coat tails | lifted a little
D | 0>40     | hair and coat tails | blown back by the rising wall, then one swing
D | 48>172   | hair and coat tails | sway softly
B | splash picture with title | surroundings | assets/ui/mash_ult_splash.png
B | castle wall set | surroundings | content/presentation/stage_sets/mash_castle.tres
B | wall rising and field | effects | assets/effects/mash/mash_ult_castle.tscn
B | body clip | clip | pipeline/mash/recipes/Mash_Ultimate_LordCamelot.move.json
```
