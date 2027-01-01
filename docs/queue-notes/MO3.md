# MO3: long notes (moved word for word from docs/queue.md)

| MO3 The shared part (settling between moves, a push from blasts, no flipping hair), then Welt's coat and hair as the second hero | FOR OWNER (joined, watch the cloth films) | Opus | after MO2; leftover for MO7: Welt's coat rises for 0.2 s in his fast spin |

**MO1 to MO7.** Spec `docs/plans/motion-layers.md` (its rules and its steps table win) and the audit
`docs/research/results/32-motion-layers-audit.md`: hair and cloth physics already exist for nine heroes, so this is tuning and completing,
not building. No AnimationTree. MO2 to MO4 touch shared battle code (`game/battle/combatant_view.gd`): one helper at a
time, with tests, and every existing move film must still look the same where no layer is switched on. Settings are data under `content/`
with checks in `tools/validate_content.gd`. Godot's own nodes (`SpringBoneSimulator3D`, `SpringBoneCollision3D`, additive blending) before any
home-made physics; read the Godot 4.8 pages for them first. MO7: a hero is done when a plain film shows the layers and their four moves
still pass their tests.
