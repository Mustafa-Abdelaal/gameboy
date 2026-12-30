# game/dev

Tools that run inside Godot and are not part of the game.

- `fx_bench.tscn`: plays the ready-made effects (`content/presentation/fx_presets/`) on one dummy and saves
  pictures of them. Start it with `tools/fx_bench.sh <preset>`; it never opens a window.
- `fighter_fx_bench.tscn`: the same for the effects of a fighter (cuts, blade trails, blows, dashes): two real heroes,
  a real clip, and a sheet of consecutive frames. Start it with `tools/fighter_fx_bench.sh <out.png> --move=<clip> --fx=<entry>`.
- `mash_wall_bench.tscn`: Mash's ultimate wall of light and white castle beside three heroes, at ten moments, from her
  card's cameras. `tools/screenshot.sh <folder>/last.png res://game/dev/mash_wall_bench.tscn 100000 --out=<folder> --sheet=<png>`.
- `fire_bench.tscn`: the effects a hero breathes out (the fire stream and the fire wall) in a real battle, from the turn
  camera, the side and the hero's head. `tools/screenshot.sh <folder>/last.png res://game/dev/fire_bench.tscn 100000 --out=<folder>`.
- `trace_bench.tscn`: a hero draws the traced weapons of the skin and breaks them, moment by moment on one sheet.
  `tools/screenshot.sh <folder>/last.png res://game/dev/trace_bench.tscn 100000 --out=<folder> --hero=shirou --side=front`.
- `companion_bench.tscn`: heroes who fight through a second model, in a real battle: a creature that comes for one move
  (`--plan=creature`), a companion that stays (`--plan=companion`: two moves, hurt, defeat, revival) and
  the companion as the attacker (`--plan=attack`). The stand-in models are `companions/` and `props/` here, so no hero of the game has them.
  `tools/screenshot.sh <folder>/last.png res://game/dev/companion_bench.tscn 100000 --out=<folder> --plan=creature`.
- `set_bench.tscn`: a set of a `set` cue in the arena with its hero standing in it, from the set's own cameras; prints the draw calls.
  `tools/screenshot.sh <folder>/last.png res://game/dev/set_bench.tscn 100000 --out=<folder> --set=unlimited_blade_works --hero=archer --moments=open_0.4_horizon,idle_1.0_wide`.
  `--cost=200` also times 200 frames with the set closed and then open. An invisible capture draws in software, so the milliseconds only compare one with the other.
- `cloth_bench.tscn`: a hero's hair and cloth in a plain room, front and back side by side: standing, head turn, sudden stop,
  body turn, or any of its clips. `tools/cloth_film.sh <out.avi> --hero=madara` films it; with `--table=<csv> --rate=30|60|live|jitter`
  it writes how far every chain swings instead, and `tools/cloth_table.py` compares such tables. Works for any hero. `--breath=0` leaves the breathing layer out.
