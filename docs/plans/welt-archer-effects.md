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

## 2. Archer light: two flying swords

Decided by the coordinator on 26 December: his light copies Star Rail's follow-up attack, where he throws two swords. The move has two hits and its text says "two quick sword hits". His heavy is already the big bow shot, so a second bow shot would make the two moves look alike.

- **Reference:** `inbox/archer/references/archer_followup.mp4`; the moments and the list of differences are in `reports/welt_archer_compare/archer_light_followup.png` and `.md`.
- **Files:** `timelines/archer_light.tres` (contact frame is 12 today), new `fx_schedules/archer_light.tres`, `effects/archer_light_hit.tscn`, `archer_light_hit_look.tres`, `styles/archer_light.tres`, `camera/moves/` (light_shot). The swords are the twin blades from brief 1.
- **Build:** what the reference shows, one sword per hit. Straight back to idle afterwards. Camera a little further back so his whole body is in frame.
- **Check:** `film.sh archer:light:130:3`, then compose `archer_light_followup`.
- **Not used:** the bow shot (`archer_technique.mp4`).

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
- **Leave out** the tunnel-and-white-line finish: in HSR it is the jump into a battle, which a fight does not need.
- **Check:** `film.sh welt:heavy:150:3`.

## Sound

Not compared: our films are silent and the reference sounds were not listened to. The skins name no hit or weapon sound for either basic attack.

## How to make an HSR-like cut in this project

Learned on Archer's basic attack (`fx_schedules/archer_basic.tres`), after the owner turned down a first version. The first three are rules for every sword move (Archer, Welt's cane, Saber, Shirou).

1. **The light comes from the blade.** Never place a crescent picture on the screen: it looks drawn at random and does not follow the sword. Use the ready-made effect `blade_afterimage` (`content/presentation/fx_presets/`). It notes where the grip and the tip of the real sword are in every frame and fills the space between with light, the way Gintoki's `blade_trail` does. It stays about half a second and thins out from white to blue. One schedule entry per swing: `preset`, `palette = &"azure"` (or the hero's own), `at`, and `bone` = the hand that holds the sword.
2. **The hit starts on the enemy**, at the spot the blade crosses, turned the way the blade was moving. In layers: a soft wide glow, a white-hot star, a thin line through the enemy along the cut, splinters flying off, sparks, a short lamp. Archer's are `content/presentation/archer_basic_fx/`.
3. **A dash is a shot, not a walk.** Four or five frames of travel, quickest at the start (`"7 toward 8.7 out"` in the timeline's `path`). Over it: a blur of the body along its way (`game/battle/gravity_fx_smear.gdshader`, scene `archer_basic_fx/dash_blur.tscn`), `dash_lines` and dust at the feet (see the traps: not solved on sand). Keep about half of the sharp picture in the blur (`clear` in `dash_blur.tres`), so the hero stays recognisable. If the clip shows walking legs, the short travel and the blur hide them.
4. **Match the camera with numbers.** Measure the hero's height, crown to lowest foot, as a share of the screen in the footage and in ours, moment by moment. HSR keeps a hero at 80 to 90% while he stands and cuts and about 50% in a deep lunge. Then move the camera (`camera/moves/`), not the hero.
5. **Find the swing before placing anything.** Measure the speed of the blade's tip per frame of the clip; the light starts where it gets fast and ends where it stops. Guessing from pictures was wrong by several frames.
6. **White is for a few frames only.** The hottest layer lives 0.1 to 0.2 s, the blue body stays longer. Something white that stays looks like paint.

Traps:
- Timelines and camera moves count 30 frames a second, but `at = "contact-N"` in a schedule counts 60: timeline frame f is `contact-((contact frame - f) * 2)`.
- Hand bones have other names per hero. Archer's are `RightHand` and `LeftHand`. With a wrong name the light simply does not show, without an error.
- Slopes in a `Curve` inside a `.tres` must have a decimal point (`0.0`, not `0`).
- Glow that only adds light vanishes on bright sand. Keep a darker blue layer under it that really covers (`additive = false`).
- Two flashes need 0.34 s between them, and the flash limiter needs `flash_gated` and `flash_seconds` on the look.
- Dust in the colour of the floor cannot be seen. The ready-made `dust_puff` vanished on the sand. A lighter one (`archer_basic_fx/dash_dust.tscn`) did not show on film either, so dust on sand is still unsolved.
- The camera must not arrive before the hero does. If its key sits earlier than his travel, he is out of the picture for a frame or two.
- `follow = "body"` in a camera move does not count a jump that is inside the body clip. In the air he is higher in the picture than the numbers say, so leave room above him or lift the look point.

### Making the arena disappear for a move (the backdrop)

In HSR the arena is gone during a big move: a night sky, then crimson, then deep blue, and at the end the arena is back. Any move can do this with data only.

1. Make `content/presentation/backdrops/<move>.tres` (a `MoveBackdrop`; copy `archer_heavy.tres`). `start` and `end` are seconds of the move's effect schedule. `in_seconds` and `out_seconds` are how long it takes to come and go; 0 is a cut, which looks best on the frame where the camera cuts too.
2. Fill `keys`, one per colour step: sky (top, middle, horizon), stars, clouds, ground, a pool of light on the ground, and `light` (a `LightingPreset` that lights the fighters instead of the arena's light). Between two keys everything blends. Two keys on the same second are a cut.
3. Name it in the move's schedule: `backdrop = ExtResource(...)` in `content/presentation/fx_schedules/<move>.tres`. It must end before the last effect does.

`BackdropPlayer` does the rest: it hides the floor, props, particles and lamps of the arena, and gives everything back when the schedule ends, is skipped, is replaced by the next move, or the battle goes away. So never hide the arena or change the light by hand next to it, and take the `dim` cues out of that move. The content check reads every backdrop; the test is `tests/unit/battle/test_move_backdrop.gd`.
