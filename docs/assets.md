# Third-party assets

Every third-party file in the repo (models, textures, sounds, fonts, add-ons) gets a row here.
Never commit assets ripped from other games.

| File or folder | What it is | Source URL | Author | License | Added |
|---|---|---|---|---|---|
| `addons/gdUnit4/` | GdUnit4 6.2.3 test framework (code, not game art) | https://github.com/godot-gdunit-labs/gdUnit4 | Mike Schulze and contributors | MIT | 2026-12-11 |
| `assets/animations/ual1/`, `ual2/` (plus copies of the two Standard files in `humanoid/`, imported with a humanoid BoneMap for retargeting) | Universal Animation Library 1 and 2, Standard (about 43 clips each, with and without root motion) | https://quaternius.com/packs/universalanimationlibrary.html | Quaternius | CC0 (see License.txt in each folder) | 2026-12-12 |
| `assets/characters/mannequin/` | Female mannequin on the same rig as the animation libraries | https://quaternius.com/packs/universalanimationlibrary2.html | Quaternius | CC0 | 2026-12-12 |
| (was `assets/_extras/`, now in `trash/2026-12-12/assets/_extras/`) | Unity files, Blender file, readmes and setup images from the packs; moved out of the game folders on 2026-12-12 | same | Quaternius | CC0 | 2026-12-12 |
| `assets/characters/kiana_honkai_impact.*` | Owner's test import (static, no skeleton), taken from another game. Git-ignored, never committed | n/a | not ours | not ours | 2026-12-11 |
| `inbox/sente_mais/SENTE MAIS BY CARD KING/` (source pack, moved out of assets/ on 2026-12-12), `assets/animations/shared/sente_mais_1.json`, `sente_mais_2.json` (the two dancers converted by `tools/anim/vmd_to_shared.py`), `assets/audio/music/sente_mais.wav` (copy of the pack's song, 12.2 s) | MikuMikuDance dance "SENTE MAIS" (Motion1 and Motion2 = two dancers, Camera = camera only, not used) plus the song clip "Eternxlkz - SENTE MAIS". Credits from the pack: motion by Card King; models by HoYoverse; stage "HYLT UMBRELLA STAGE" by Pajamaje135; umbrella by HoYoverse. Private local test, used with the HoYoverse test models | Card King's YouTube channel "Card King" (the pack asks for a link to its YouTube video); DeviantArt "Medalistka" | Card King (motion); Eternxlkz (song) | Pack rules in its READMEPLS.txt (credit with a link, no redistribution) | 2026-12-12 |
| `assets/props/placeholder_sword.tscn`, `placeholder_pistol.tscn` | Placeholder sword and pistol, original primitive boxes and a cylinder | n/a (made here) | this project | own work | 2026-12-12 |
