# Arms and weapons inside the body: the golden four today (31 December 2026)

A new check now looks, frame by frame, for a hand, a forearm (elbow to wrist) or a held weapon that has
gone inside the body or the clothes. It runs with the joint check and names the clip (one animation), the
time, the part, what it is inside and how deep. It only warns; it blocks nothing and fixes nothing.

The pictures are in `F:\Projects\gameboy\reports\morning\2026-12-31-demo\inside_body\`. In each one the
whole hero is on the left, a close-up is on the right, and the red dot marks the deepest point. The dot is
drawn on top of everything, so it can sit "on" a surface while the point itself is behind it.

## How to run it

- All of a hero's clips: `tools/heavy.sh tools/godot.sh headless --script res://tools/anim/clip_check.gd -- --id=welt,madara,archer,alice`
- Before a hero ships: it is part of `tools/anim/ready_check.py`, as warnings.
- Limits: `tools/anim/move_limits.json`, part `inside`. More than 4 cm for 0.15 s warns, more than 8 cm is
  marked as a failure (the ready check still shows it as a warning).

## What it finds

Only clips the game actually plays are listed. "Real" means I looked at the picture and agree.

### Alice (7 of 15 played clips)

One main fault: **the right hand on her hip sinks into the hip ornament and waist cloth**. It is her
standing pose, so it shows in many clips. It is real but small (the fingers are hidden, the arm looks fine).

| Clip | Time | Depth | Picture | Real? |
|---|---|---|---|---|
| Alice_Light_PrototypeB | 2.17 s | 8 cm | alice_light.png | yes, small |
| Alice_Hit_Heavy | 0.67 s | 8 cm | alice_hit_heavy.png | yes, small |
| Alice_Heavy_TooMuchPowder | 3.75 s | 7 cm | alice_heavy.png | yes, small |
| Alice_Entrance | 1.82 s | 7 cm | alice_entrance.png | yes, small |
| Alice_Defeat | 0.17 s | 7 cm | alice_defeat.png | yes, small |
| Alice_Hit_Light | 0.68 s | 6 cm | alice_hit_light.png | yes, small |
| Alice_Victory | 0.00 s | 6 cm | alice_victory.png | yes, small |
| Alice_Entrance, left hand | 0.23 s | 5 cm | alice_entrance_left.png | yes: the left hand is in her thigh, for a short moment |

### Welt (9 of 18 played clips, all the left hand)

| Clip | Time | Depth | Picture | Real? |
|---|---|---|---|---|
| Ani_Skill01_Ready_Loop | 1.63 s | 15 cm | welt_ready_loop.png | yes: the hand disappears into the coat (this is the game's own motion) |
| Ani_Revive | 1.45 s | 14 cm | welt_revive.png | yes: the hand disappears into the coat (game's own) |
| Ani_State_Stun_Recover | 1.67 s | 14 cm | welt_stun_recover.png | yes, but from the front it reads as a hand on the hip under the coat (game's own) |
| Ani_Hit_H | 1.75 s | 14 cm | welt_hit_heavy.png | same as the line above (game's own) |
| Ani_Die | 0.48 s | 7 cm | welt_die.png | barely: the fingertips only touch the coat |
| Ani_Skill02 | 3.05 s | 6 cm | welt_skill02.png | no: the hand is in view, it looks fine |
| Ani_Hit_L | 0.45 s | 6 cm | welt_hit_light.png | no: a fingertip touches the coat, it looks fine |
| Ani_StandBy | 1.22 s | 5 cm | welt_standby.png | barely: the hand is at the coat's opening and mostly visible |
| Run_In | 1.80 s | 5 cm | welt_run_in.png | no, or barely |

### Madara (6 of 16 played clips)

| Clip | Time | Depth | Picture | Real? |
|---|---|---|---|---|
| Madara_Idle_GunbaiShift (war fan) | 0.80 s | 24 cm | madara_shift_fan.png | yes: the fan's handle runs into his hip armour. The depth number is larger than what you see |
| Madara_Light_GreatFireAnnihilation (fan) | 2.63 s | 18 cm | madara_annihilation_fan.png | unsure: the fan's rim meets the wide robe; 18 cm is not believable |
| Madara_Defeat (fan) | 2.20 s | 8 cm | madara_defeat_fan.png | yes, small: the fan's rim goes behind the side armour plates |
| Madara_Light_GreatFire, left hand | 4.37 s | 8 cm | madara_greatfire_lefthand.png | yes, small: fingertips in the raised thigh |
| Madara_Light_GreatFire, right hand | 4.03 s | 7 cm | madara_greatfire_hand.png | yes, small: fingertips in the trouser leg |
| Shared_mydei_stagger_loop (fan) | 1.03 s | 6 cm | madara_stagger_fan.png | unsure: a graze at most |
| Madara_Heavy_SusanooSweep (fan) | 2.82 s | 5 cm | madara_sweep_fan.png | unsure: a graze at most |

### Archer (0 of 19 played clips)

Nothing found on his hands and forearms. His two traced swords are made during the move and are **not
checked**, so this does not say his swords never cross his body.

## How far to trust it

- **Good for:** a hand or forearm clearly sunk into the body, thigh or a coat. All the clear cases in the
  pictures were found at about the right time.
- **Weak for:** anything under about 7 cm (Welt's 5 to 6 cm lines are false alarms), and wide cloth (coat, skirt, robe). The check knows the clothes
  only in their resting shape; in the game they swing and bend out of the way.
- **Depth is a rough number.** It is how far the point is under the widest surface in that direction, not
  the length of the overlap you see.
- The limits started at 3 and 6 cm. The pictures of Welt looked fine at that level, so they are now 4 and 8.

## Not checked

- The upper arm (it always touches the body at the shoulder).
- Weapons while a move flies them by itself (Welt's basic, light and heavy; Madara's basic, light and
  ultimate), and Archer's traced swords.
- Alice's book and other props, skins other than the default one, and heroes outside the golden four.
- One thing against another: hand against hand, weapon against the other arm.
