# Heroes who fight through a second model

Status: decided 2026-12-26 (owner away; the session decided. The goal is the owner's: a hero who calls a creature for one
move, like Kaiba and his dragon, and a hero with a figure behind him that does the hitting, like Jotaro and Star Platinum.)

## Decision
- **It is look only.** `game/combat/` knows nothing of a second model. The damage, the hit frames and the numbers are the
  hero's own move. The figure cannot be hit or picked, and has no turn.
- **One description for both kinds:** `CompanionLook` (model, size, clips, how it comes and goes, glow).
  `CompanionBody` draws it with its own copies of the materials, so a hero with the same model keeps theirs.
- **A creature for one move** is a `prop` cue whose scene has `CreatureProp` on its root. It uses the prop's lines and
  places. A line may end in clip words: `clip <name> [hit <clip frame>] [on <frame>] [x<speed>]`.
- **A figure that stays** is `SkinData.companion`. `CompanionView` is a child of its hero's `CombatantView`, so it is in
  every slot, wave and restart by itself, and runs on its hero's clock (a hit-stop holds both). It leaves when the hero
  falls and comes back with him. Skins with a base take it over; naming `companion` in `keep_own` refuses it.
- **The figure as the attacker** is one `companion` cue per move, scope MOVE. Its lines say when it goes where
  (`CompanionPath`). The last line must bring it home. The battle waits for that before the move is over. A skip, a
  restart or the next move puts it home at once.
- **Out of the way:** it has no collision, so clicks go through it. It dissolves while it stands between the camera and its
  hero, or right before the camera. Its place is in the skin; to the hero's left is best, because the turn's camera
  stands behind the right shoulder.

## Why
- A prop already had appear, fly and leave, frame by frame with the hit. A second system for creatures would copy that.
- A figure under its hero's view needs no lists of its own to keep right when heroes fall, move or are built anew.
- One cue with a way home at the end cannot leave the figure standing at the enemy. Loose "go" and "return" cues can.

## Not done
- A hero who turns into something else, or a big creature as the fighter itself.
- A figure that is hit, blocks for its hero or acts on its own turn: that would be a combat rule.
