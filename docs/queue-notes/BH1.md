# BH1: long notes (moved word for word from docs/queue.md)

| BH1 Safety time limit on the battle screen's waits | READY | Opus | Before the per-hero camera and sound lists. In `_drain_hits` and the other unlimited waits of `battle.gd` and `cue_player.gd`. The limit lives in `battle_presentation.tres`, is longer than the longest ultimate and ignores paused time. Done when a test with a hit that never finishes gets its next turn and one warning. From `docs/research/2026-12-31/battle-screen-hang-hunt.md` |
