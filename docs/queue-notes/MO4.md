# MO4: long notes (moved word for word from docs/queue.md)

| MO4 Breathing and posture layer with an off switch per move | FOR OWNER (joined 30 Dec; on for Welt's and Gintoki's light, Kenshiro's idle and victory; the other idles already breathe) | Opus | after MO3 |

**MO1 to MO7.** Spec `docs/plans/motion-layers.md` (its rules and its steps table win) and the audit
`docs/research/results/32-motion-layers-audit.md`: hair and cloth physics already exist for nine heroes, so this is tuning and completing,
not building. No AnimationTree. MO2 to MO4 touch shared battle code (`game/battle/combatant_view.gd`): one helper at a
time, with tests, and every existing move film must still look the same where no layer is switched on. Settings are data under `content/`
with checks in `tools/validate_content.gd`. Godot's own nodes (`SpringBoneSimulator3D`, `SpringBoneCollision3D`, additive blending) before any
home-made physics; read the Godot 4.8 pages for them first. MO7: a hero is done when a plain film shows the layers and their four moves
still pass their tests.
