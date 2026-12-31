# MO7: long notes (moved word for word from docs/queue.md)

| MO7 Roll out to every other hero, one helper per hero, golden battle heroes first | LOCKED (polish is for the four main heroes only; Alice is done, through G4) | Sonnet | after MO3 (springs) and MO4 (breathing); Kenshiro: his hair has springs, give them `top_speed`. **Alice, what remains:** her long braids now stick out sideways like wings, even standing (`alice_cloth_after.mp4`, before: `alice_cloth_before.mp4`). Give the long hair more gravity (`HairF`, `HairG`, `HairJ`, `HairL`, maybe `RibbonA`) in `content/presentation/alice_cloth.tres`, film again, then join. Commits `99ef158e`, `3cf93c65`; the rest of it is good (tests and content check pass) |

**MO1 to MO7.** Spec `docs/plans/motion-layers.md` (its rules and its steps table win) and the audit
`docs/research/results/32-motion-layers-audit.md`: hair and cloth physics already exist for nine heroes, so this is tuning and completing,
not building. No AnimationTree. MO2 to MO4 touch shared battle code (`game/battle/combatant_view.gd`): one helper at a
time, with tests, and every existing move film must still look the same where no layer is switched on. Settings are data under `content/`
with checks in `tools/validate_content.gd`. Godot's own nodes (`SpringBoneSimulator3D`, `SpringBoneCollision3D`, additive blending) before any
home-made physics; read the Godot 4.8 pages for them first. MO7: a hero is done when a plain film shows the layers and their four moves
still pass their tests.
