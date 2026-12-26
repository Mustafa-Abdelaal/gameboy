# Audio (game/audio)

Moved from `docs/architecture.md` on 2026-12-13 (split by folder). Index: `docs/architecture.md`.

## Audio
`AudioHub` (`game/audio/audio_hub.gd`) is a node the first scene creates under the tree root (no autoload). It plays sound effects from a pool of players, loops music with a crossfade (chosen by the current scene), wires click/hover sounds onto every button, and owns the `Music`, `SFX` and `UI` buses. Master has a hard limiter and the music fades down under big moments (entries with `duck_seconds`). A move can take the music away and bring it back (`silence_music` / `return_music`, the `music` cue), and play one sound muffled (`play_sfx(key, true)`, the `Muffled` bus: a low-pass filter into `SFX`). `tools/measure_mix.sh` measures the mix. What plays and how loud is data: `content/audio/audio.tres` (`AudioMap`). Battle sounds are triggered from `battle.gd` while it plays back events (the sim knows nothing about sound).

## Hero theme (a track that belongs to one hero)
- `hub.start_hero_theme(&"key")`: an `AudioMap` entry; it loops over the battle and boss music, which carry on unheard. A second call does nothing; a missing track is silent.
- `hub.set_hero_theme_audible(false / true)` when that hero leaves or returns to the front row: it resumes where it was.
- `hub.stop_hero_theme()` ends the latest one and the earlier one returns. With two heroes, pass the key to pick one.
- An ultimate's `silence_music` / `return_music` covers it; volume is the entry's `volume_db`, fades are `hero_theme_fade_in` / `_out`. Battle end, restart and scene change clear it.
