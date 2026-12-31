# Sonic: moves from real clips (queue row H40)

Clips: Super Shadow's own animations from the Sonic World DX files (same body shape as Sonic), list in
`h40/b3d_sequences.md`. How they are chained: `h40/moves.json`. Built and imported by `h40/import.sh`
(`shadow_b3d.py --anims`, then `tools/anim/import_clip.sh` with `bonemap.json`; rotations are carried over
relative to each rest pose). No human clip, no hand-typed pose, no added effect, the kit did not change.

## Chain lines

- Basic, Homing Attack: springs up, curls into a ball, comes out with a kick, lands.
- Light, Light Speed Dash: three kicks in passing, the last one spinning in the air.
- Heavy, Spin Dash: crouches, revs as a ball (four turns), bursts out with a flip kick, lands.
- Ultimate, Super Sonic: somersaults up, flies through, curls, finishes with a battle kick, lands.

## Shot table (seconds are inside the new clip)

| Move | New clip | Sequences of super.b3d | Why | Length | Hits (kit) | Contacts |
|---|---|---|---|---|---|---|
| Idle | `Shared_shadow_Idle` | SuperShadowIdle at half speed, looping | the only calm standing loop | 1.07 | - | - |
| Hit | `Shared_shadow_Hit` | Damage | the file's own flinch | 0.38 | - | - |
| Defeat | `Shared_shadow_Defeat` | Damage, Dead held | the file's own fall pose | 1.25 | - | - |
| Basic | `Shared_shadow_Basic` | Spring, Spin x2, Kick1, Landing | jump, ball, strike, land | 1.93 | 1 | 1.24 |
| Light | `Shared_shadow_Light` | PunchR, PunchL, CombatKick | three quick different strikes | 1.30 | 3 | 0.12, 0.53, 0.97 |
| Heavy | `Shared_shadow_Heavy` | Landing, Spin x4, Kick, Landing | a ball revving, one big blow | 2.64 | 1 | 1.82 |
| Ultimate | `Shared_shadow_Ultimate` | RingTrick, SuperShadowRun, Spin x2, BattleKick, Landing | Super form's own flight, then the finisher | 3.63 | 2 (all enemies) | 1.36, 2.60 |

The sideways travel of the clips is removed; Sonic stays where the battle puts him.
