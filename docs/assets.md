# Third-party assets

Every third-party file in the repo (models, textures, sounds, fonts, add-ons) gets a row here.
Never commit assets ripped from other games.

| File or folder | What it is | Source URL | Author | License | Added |
|---|---|---|---|---|---|
| `addons/gdUnit4/` | GdUnit4 6.2.3 test framework (code, not game art) | https://github.com/godot-gdunit-labs/gdUnit4 | Mike Schulze and contributors | MIT | 2026-12-11 |
| `assets/animations/ual1/`, `ual2/` (plus copies of the two Standard files in `humanoid/`, imported with a humanoid BoneMap for retargeting) | Universal Animation Library 1 and 2, Standard (about 43 clips each, with and without root motion) | https://quaternius.com/packs/universalanimationlibrary.html | Quaternius | CC0 (see License.txt in each folder) | 2026-12-12 |
| `assets/characters/mannequin/` | Female mannequin on the same rig as the animation libraries | https://quaternius.com/packs/universalanimationlibrary2.html | Quaternius | CC0 | 2026-12-12 |
| `assets/_extras/` | Unity files, Blender file, readmes and setup images from the packs; Godot ignores this folder (`.gdignore`) | same | Quaternius | CC0 | 2026-12-12 |
| `assets/characters/kiana_honkai_impact.*` | Owner's test import (static, no skeleton), taken from another game. Git-ignored, never committed | n/a | not ours | not ours | 2026-12-11 |
| `assets/props/placeholder_sword.tscn`, `placeholder_pistol.tscn` | Placeholder sword and pistol, original primitive boxes and a cylinder | n/a (made here) | this project | own work | 2026-12-12 |
