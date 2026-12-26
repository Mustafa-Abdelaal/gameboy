# Welt and Archer: build briefs for the six short moves

The goal: these moves should look like the same moves in Honkai: Star Rail (HSR). This page only says what to build. Nothing here is built yet.
The briefs are in the order a player will notice them. Each one can be given to a fresh helper on its own, together with the "Rules for every brief" section.

## Rules for every brief

- **Pictures to look at first:** `reports/welt_archer_compare/<name>.png` in the main folder (`/mnt/f/Projects/gameboy`; HSR on top, ours below) and the `<name>.md` beside it, which lists the differences.
- **Seconds** below are times inside the reference video file.
- **Words:** a *timeline* is the file that says what happens at which frame of a move (`content/presentation/timelines/`; 30 frames = 1 second). A *cue* is one entry in it. An *FX schedule* is the list of effect scenes and their start times (`content/presentation/fx_schedules/`). A *look* file holds one effect's colours, sizes and durations (`content/presentation/*_look.tres`).
- Every size, colour and time goes into those files, never into a script. Damage numbers and the number of hits do not change.
- Keep `game/battle/flash_limiter.gd` on every flash (it protects players with epilepsy).
- **Film to check:** run `tools/heavy.sh tools/godot.sh import` once in your folder, then `reports/welt_archer_compare/film.sh <hero>:<move>:<frames>:3`. `film.sh` has `~/gameboy-work/helper-3` written inside it: change that line to your folder (in your own copy). Run it in the background and never set `HEAVY_MB`.
- Then pick the new frames in `raw/<name>/moments.json`, run `compose.py <name>` (needs Python with `imageio-ffmpeg` and `pillow`), and look at the picture. Run `tools/verify.sh` before saying it is done.

## 1. Archer basic: give him his swords and two big cuts

- **Reference:** `inbox/archer/references/archer_basic.mp4`: dash 0.4 to 0.6, swords out 0.7, first cut 0.8 to 1.0, second cut 1.2 to 1.5, blue X 1.6 to 2.0, leap back 2.1 to 2.3.
- **Files:** new `content/presentation/timelines/archer_basic.tres`; `content/skins/archer_default.tres` (`timelines` list); copy the `blade` cues (trace, leave) from `timelines/shirou_light.tres`; new FX schedule `archer_basic.tres` and new effect scenes and looks under `assets/effects/archer/`. An effect scene is a small node with `game/battle/scene_fx.gd` and a look file (see `assets/effects/welt/welt_basic_hit.tscn`).
- **Build:** swords appear in both hands before the dash and vanish after the leap back. Two white crescents with cyan edges, each about half the screen, about 0.4 s apart. Then a thin cyan X across the screen for about 0.4 s. One damage number as now. Keep Archer inside the picture the whole time (today he leaves it at 0.6 s and 1.6 s of our film).
- **Check:** `film.sh archer:basic:130:3`. Swords visible in the hands, two arcs, an X, never cut off by the screen edge.

## 2. Archer light: the bow shot

- **Ask the owner first** if unsure: this brief copies the HSR bow shot; the other candidate is his follow-up with two flying swords (`archer_followup.mp4`). The pick here is the bow shot: it is shorter and reuses effects we have.
- **Reference:** `inbox/archer/references/archer_technique.mp4`: red sparks 0.66, bow 0.78 to 1.02, release and blue burst 1.14, rings 1.26 to 1.6, bow breaks up 2.34 to 2.6.
- **Files:** `timelines/archer_light.tres` (contact frame is 12 today), new `fx_schedules/archer_light.tres`, `assets/effects/archer/original/archer_bow_draw.tscn` and `archer_bow_arrow.tscn` (copy them before changing: the heavy uses them), `effects/archer_light_hit.tscn`, `archer_light_hit_look.tres`, `styles/archer_light.tres`, `camera/moves/` (light_shot).
- **Build:** long black bow from red sparks, blue-white arrow, release at about 0.6 s after the start, blue-white rings about a third of the screen at the bow, a bright blue hit at the target, bow breaks into red sparks. Camera a little further back so his whole body is in frame.
- **Check:** `film.sh archer:light:130:3`, then compose `archer_light_technique`.

## 3. Welt light: long blades of light that make a great X

- **Reference:** `inbox/welt/references/welt_skill.mp4`: lightning 4.12, orb above the hand 4.36 to 4.72, hits 4.96, 5.20, 5.44, X turns dark 5.68 to 6.3, shards until 6.8.
- **Files:** `fx_schedules/welt_light.tres`; looks `welt_light_charge`, `welt_light_recharge`, `welt_light_hit`, `welt_light_slash`, `welt_light_beam_1..3` (each `content/presentation/<name>_look.tres`); `effects/welt_light_hit.tscn`; `timelines/welt_light.tres`.
- **Build:** a solid magenta orb above the hand, bigger than his head. At each of the three hits a ragged white-violet burst about a sixth of the screen (about 3 m) and one long thin blade of light across the whole screen, at a new angle, staying, so the last two make a big X. The X turns dark purple with pink edges, then shatters. Remove the arrow heads. Hits at about 1.0, 1.3, 1.5 s after the start (ours: 0.34, 0.99, 1.22). Stronger magenta: today it vanishes against the sand.
- **Leave alone** the black-and-white comic frame on the critical hit unless the owner says otherwise (it is the game's own critical-hit style).
- **Check:** `film.sh welt:light:130:3`; the X must still be readable at 1.8 s.

## 4. Archer heavy: one huge shot and a red dome

- **Reference:** `inbox/archer/references/archer_skill.mp4`: close-up 0.44 to 0.8, red twisted arrow 0.92 to 1.28, red star 1.4 to 1.6, blue with lightning 1.76 to 2.12, beam 2.24 to 2.6, blue rings 2.72, blue-white ball 2.96, orange blast 3.32, red dome 3.44 to 4.0.
- **Files:** `fx_schedules/archer_heavy.tres` (today: three arrows at 0.84, 1.31, 1.91 s), `timelines/archer_heavy.tres`, `assets/effects/archer/original/archer_bow_draw.tscn`, `archer_bow_arrow.tscn`, `archer_bow_impact.tscn`, a new dome scene and look, `camera/moves/` (heavy_shot).
- **Build in this order, stopping where time runs out:** (1) the red dome with rocks and rings, half the screen, about 1 s; (2) one thick white-blue beam as the main shot, the three damage numbers landing with it and the dome; (3) red charge then blue charge at the bow; (4) blue rings and ball at the target; (5) close-up of face and bow.
- **Check:** `film.sh archer:heavy:216:3`; one shot is seen, not three.

## 5. Welt basic: a wide tilted ring and a screen blur

- **Reference:** `inbox/welt/references/welt_basic.mp4`: glow 1.3, release 1.65, blur and flare 1.8, ring 1.9, breaking up 2.1 to 2.3.
- **Files:** `fx_schedules/welt_basic.tres`; `welt_basic_charge_look.tres`, `welt_basic_orb_look.tres`, `welt_basic_hit_look.tres`. For a screen effect, first read how `welt_ult_smear_look.tres` and `welt_ult_lens_look.tres` are drawn and reuse one if it streaks the picture.
- **Build:** ring tilted about 30 degrees, about two fifths of the screen wide, hot magenta with flat sideways streaks and a black middle. A 0.2 s blur toward the target at contact. A wide white-pink flare instead of the diamond. No flying ball (or make it invisible; the timing stays). Glow only once the cane is raised. Break up into small streaks, no lingering round rings.
- **Check:** `film.sh welt:basic:120:3`.

## 6. Welt heavy: a wide dark-crimson field

- **Reference (look only, not timing; it is the out-of-battle version):** `inbox/welt/references/welt_technique_ingame.mp4` and `welt_technique.mp4`; the compare picture shows the moments.
- **Files:** `fx_schedules/welt_heavy.tres`; `welt_heavy_well_look.tres`, `welt_heavy_crush_look.tres`, `welt_heavy_charge_look.tres`, `welt_heavy_hit_look.tres`; `effects/welt_heavy_hit.tscn`; `camera/moves/` (welt_heavy_shot).
- **Build:** a round field on the ground about 7 m wide, black middle, dark crimson, faint honeycomb net, ring of bright pink dashes; lasts about 1.6 s (today 1.1). A thick hot-pink ring opens round the enemy at contact. The raised cane glows along its whole length. Camera lower and closer.
- **Ask the owner** before adding the tunnel-and-white-line finish: in HSR it is the jump into a battle, which a fight does not need.
- **Check:** `film.sh welt:heavy:150:3`.

## Sound

Not compared: our films are silent and the reference sounds were not listened to. The skins name no hit or weapon sound for either basic attack.
