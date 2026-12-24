# game/dev

Tools that run inside Godot and are not part of the game.

- `fx_bench.tscn`: plays the ready-made effects (`content/presentation/fx_presets/`) on one dummy and saves
  pictures of them. Start it with `tools/fx_bench.sh <preset>`; it never opens a window.
- `fighter_fx_bench.tscn`: the same for the effects of a fighter (cuts, blade trails, blows, dashes): two real heroes,
  a real clip, and a sheet of consecutive frames. Start it with `tools/fighter_fx_bench.sh <out.png> --move=<clip> --fx=<entry>`.
