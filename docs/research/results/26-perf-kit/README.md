# Research 26 kit: performance bench and export helpers

Scratch tools written for research result 26 (`../26-performance-and-export.md`).
Nothing here is wired into the game. The `.gdignore` file keeps Godot from importing this folder.

| File | What it does | How to use it |
|---|---|---|
| `tools_perf/perf_bench.gd`, `.tscn` | Loads the battle, autoplays it at normal speed, writes one CSV row per frame (frame time, CPU and GPU render time, draw calls, triangles, memory, pipeline compilations) and prints a summary | Copy `tools_perf/` to `tools/perf/`, then `tools/godot.sh run res://tools/perf/perf_bench.tscn -- --bench-out=user://bench.csv`. Arguments are listed at the top of the script |
| `tools_perf/perf_boot.gd` | Autoload that opens the bench when the game is started with `-- --bench-out=...`. Needed only in exported release builds, which refuse a scene path on the command line | Add as an autoload named `PerfBoot` only in a bench build |
| `tools_perf/boot_probe.gd`, `.tscn` | Empty scene that prints how long the engine and autoloads took to start, and memory in use | `godot --path . res://tools/perf/boot_probe.tscn` |
| `pck_list.py` | Lists an exported `.pck` and sums its size by source folder and file kind, so you see what makes a build big | `python3 -I pck_list.py build/windows/UntitledRPG.pck . 20` |
| `export_presets.example.cfg` | Proposed Windows export presets (friend build without docs/tools/tests, and a bench build) | Copy to the project root as `export_presets.cfg` |

Tested on 2026-12-14 with Godot 4.8-stable on Linux (software Vulkan): the bench and boot probe ran in the editor and in exported release builds.
