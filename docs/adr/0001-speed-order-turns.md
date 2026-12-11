# Turns follow a speed order, not "pick three actions per side"

Status: accepted. Date: 11 Dec 2026.

The first idea was an FGO-style turn: the player picks 3 actions, then the enemy plays 3. We keep the speed-based turn order that milestone M1 already built (each unit's speed decides how soon it acts). With a big roster, a flat 3-action turn would give clear top-tier characters; speed lets a slow heavy hitter and a fast light hitter trade off against each other, and speed is hard to add to a finished game. The "more actions per turn" idea is dropped, and a new unique turn mechanic is still to be designed.

## Considered options
- **Team-wide 3 actions per side (FGO):** simpler, but every turn looks the same and characters rank on raw damage.
- **Speed order (Honkai: Star Rail style):** already built in `game/combat/battle_sim.gd`; more to balance.

## Consequences
- M1's battle core stays. Hit counts and Basic, Light, Heavy are added on top.
- Characters need a `speed` number in `content/` (they already have one).
