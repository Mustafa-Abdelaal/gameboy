# Audio (game/audio)

Moved from `docs/architecture.md` on 2026-12-13 (split by folder). Index: `docs/architecture.md`.

## Audio
`AudioHub` (`game/audio/audio_hub.gd`) is a node the first scene creates under the tree root (no autoload). It plays sound effects from a pool of players, loops music with a crossfade (chosen by the current scene), wires click/hover sounds onto every button, and owns the `Music`, `SFX` and `UI` buses. Master has a hard limiter and the music fades down under big moments (entries with `duck_seconds`). A move can take the music away and bring it back (`silence_music` / `return_music`, the `music` cue), and play one sound muffled (`play_sfx(key, true)`, the `Muffled` bus: a low-pass filter into `SFX`). `tools/measure_mix.sh` measures the mix. What plays and how loud is data: `content/audio/audio.tres` (`AudioMap`). Battle sounds are triggered from `battle.gd` while it plays back events (the sim knows nothing about sound).
