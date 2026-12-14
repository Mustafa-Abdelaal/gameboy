# 22 · UI and HUD: a sleek tactical style built in Godot 4.8

> **Read this first**
> **Answer:** no addon and no shader needed. Godot's own `StyleBoxFlat` already draws cut corners (`corner_detail = 1`) and slanted shapes (`skew`), so the look is a Theme built by a small script from one "tokens" file per mood, plus one free number font (Saira, tabular digits) and an 18 px floor; it ran in 4.8 here, and two moods came from two token files.
> **Confidence:** high on what Godot 4.8 can draw (run here), medium on the tokens route at full HUD scale (tested on a mock, not on the real HUD).
> **Next step (one session, 5 to 6 h):** build item U1 in section 5: a tokens file, a theme builder, and a `HudPanel` stylebox that the 9 callers of `HudKit.panel_style` pick up, with Saira for numbers; check with before and after captures.

Research for brief [`22-ui-and-hud-implementation.md`](../22-ui-and-hud-implementation.md). Written 2026-12-14 against repo `main` at `5713478`. Engine: Godot **4.8-stable** (`6b1d9928d`).

Nothing in the game, its tools or its content was changed. All tests ran in scratch Godot 4.8 projects outside the repo (`/root/scratch/p22`, and a copy of the game in `/tmp/s22`) on a cloud Linux machine with the software Vulkan driver (lavapipe), so frame times mean nothing and none are given. No fonts, screenshots, addon files or game files were added to the repo. The scripts I wrote for the tests are in Appendix B.

Everything named here is free. All fonts named are under the SIL Open Font License 1.1 (OFL), which allows use, bundling and changes in a game as long as the licence file ships with the font and the font itself is not sold alone [S21] (**verified**).

Every claim carries a mark and a source number from the list at the end ([R#] for this repo, [S#] for outside sources, [T#] for my tests in Appendix A):

- **verified**: I read it in a primary source (Godot 4.8 class reference or source, official guidelines, the font files themselves, this repo) or ran it myself in Godot 4.8, on the date in the source list.
- **reported**: a secondary source or another tool's summary says so, and I did not check it at the root.
- **guess**: my own judgement, with the reason given.

Every engine claim applies to Godot 4.8-stable unless it says otherwise.

## Words used here

- **HUD (heads-up display):** the battle screen's overlay: hero cards, turn order, action buttons, enemy bars, damage numbers.
- **Theme:** a Godot resource that holds the look of every Control (colours, fonts, sizes, box styles). A Control uses the nearest Theme above it in the scene tree.
- **Type variation:** a named sub-style in a Theme ("HudPanel", "HudAction") that a Control picks with its `theme_type_variation` field. It is how one Theme holds many looks for the same kind of node.
- **Theme override:** a colour, size or style set on one node by code (`add_theme_color_override`), which bypasses the Theme.
- **StyleBox:** the thing that draws a panel or button background. `StyleBoxFlat` draws it from numbers (colour, border, corners, skew, shadow). `StyleBoxTexture` stretches a picture.
- **Nine-patch:** a picture cut into 9 parts so the corners stay sharp while the middle and edges stretch.
- **Chamfer (cut corner):** a corner cut off at 45 degrees instead of rounded.
- **Skew:** a slant that turns a rectangle into a parallelogram.
- **Shader:** a small program the graphics card runs for each pixel. A `canvas_item` shader draws 2D UI.
- **SDF (signed distance field):** a way to draw a shape from "how far is this pixel from the edge", which stays sharp at any size.
- **MSDF font:** a font drawn from a multi-channel SDF, so one import stays sharp at every size.
- **Tokens (design tokens):** named values such as "panel colour" or "body text size" kept in one place, so the whole UI changes when one value changes.
- **Mood:** a full set of tokens for one situation, for example the normal battle and a boss fight.
- **Tabular figures (`tnum`):** an OpenType font feature that makes every digit the same width, so a number that counts up does not jitter sideways.
- **Outline / shadow:** a dark edge drawn around text, or a copy drawn offset behind it. Both keep text readable on any background.
- **Contrast ratio:** the WCAG measure of how different two colours are in brightness, from 1:1 (same) to 21:1 (black on white).
- **WCAG:** the W3C's Web Content Accessibility Guidelines. **XAG:** the Xbox Accessibility Guidelines. **GAG:** the Game Accessibility Guidelines.
- **CVD (colour vision deficiency):** colour blindness. Protan and deutan types confuse reds and greens; tritan confuses blues and yellows.
- **Stretch mode `canvas_items`, aspect `expand`:** Godot scales the whole UI from a base size (ours is 1920x1080) to the window, and lets the visible area grow on the wider or taller side instead of adding black bars.
- **Safe area:** the part of the screen where UI is sure to be visible (not cut by a TV edge or a phone notch).
- **Focus:** which Control receives keyboard and gamepad input. **Focus strategy:** the rule Godot uses to pick the next control when you press a direction.

## 1. What the brief gets wrong or already has

1. **There is already a shared UI theme, just not on the battle HUD.** `content/ui/ui_theme.tres` is a full menu Theme: rounded `StyleBoxFlat` boxes (corner radius 8 to 12), gold accent `(0.96, 0.80, 0.45)`, `default_font_size` 22, and type variations `MenuEntry`, `TitleLabel` (56), `HeadingLabel` (34), `CaptionLabel` (17), `DangerLabel`, `SuccessLabel`, `SoftPanel` and `CardPanel` [R4] (**verified**). `content/ui/ui_style.tres` holds the menu colours and motion times (hover scale 1.04 over 0.12 s, panel in 0.28 s, stagger 0.045 s, fade 0.18 s) [R5] (**verified**). `UiTheme.apply()` puts the theme on a screen root and adds hover and focus tweens; on purpose it is not set project-wide [R6] (**verified**). The battle HUD calls `UiTheme.apply(self, false)` too [R7] (**verified**). So "no shared UI theme" is wrong; what is missing is a *battle* look in the theme, and tokens.
2. **The HUD is already data-driven, but the look is applied by code.** Every HUD size, colour and timing is in `content/presentation/battle_hud.tres` (`HudConfig`, 81 numbers and 31 colours per result 30 [R18]) [R10] (**verified**). But the look reaches nodes through code: 202 `add_theme_*_override` calls in `game/`, the most in `battle.gd` (24), `hero_card.gd` (15), `weapon_modal.gd` (14), `battle_hud.gd` (12) and `action_button.gd` (12), and 13 `StyleBoxFlat.new()` calls in 9 files [R7–R9][T6] (**verified**, counted by grep). So the panels cannot be seen or edited in the Godot editor's theme editor, which is what the roadmap's "HUD built as scenes, not in code" wants [R16] (**verified**).
3. **The HUD is already a scene, and hiding it is already one call.** Spec 07 job 6 is done: `battle_hud.tscn` with `hide_all()` and `show_all()`, and `battle.gd`'s `hide_hud()` / `show_hud()` call them and also cover the wave label, boss bar, status layer and clock [R7][R13][R16] (**verified**). Result 12's "`hide_hud()` has no callers" was true when written; it is still true that nothing in `game/` calls `hide_hud()` outside its own definition (**verified** by grep), so the ultimate takeover (BUILD-ORDER `D03`) still needs to call it.
4. **Resolution handling is already set up.** `project.godot` uses a 1920x1080 base, `canvas_items` stretch and `expand` aspect, with a 1280x720 window override [R12] (**verified**). Windowed mode is forced to the largest 16:9 that fits the screen; only fullscreen takes the screen's own shape [R14] (**verified**). So the ultrawide and 4:3 cases happen only in fullscreen.
5. **Two parts of the brief are already answered by result 29.** Result 29 found that our hand-written `project.godot` misses the 4.8 "new project" settings, including the new focus strategy (`gui/common/auto_focus_strategy = 1`, "Balloon") and ignoring the gamepad when the window is not focused, and that 4.8's `Label.resize_font_to_fit` can replace our clipped names [R18] (**verified** by me too: the engine default is still `0`, Legacy, in `project_settings.cpp` line 1871, and the Label properties exist in the 4.8 binary [S1][T4]). I build on that and do not repeat it.
6. **A gap the brief does not mention: ultimates cannot be fired with a gamepad.** `_register_inputs()` gives the four actions pad buttons X, Y, RB and LB, and Swap gets Back, but the four ultimates (`battle_ult_0..3`, keys Q, W, E, R) get `-1`, no pad button [R13 lines 576–583] (**verified** by reading; not tried with a real pad). The HUD also shows only keyboard key labels [R9] (**verified**).

## 2. Findings

### 2.1 Angled panels, bars, numbers and transitions (question 1)

**What Godot 4.8 can draw for cut and slanted shapes:**

- `StyleBoxFlat` with `corner_detail = 1` turns each rounded corner into a straight 45-degree cut, and each corner's size is set on its own, so "only the top-left and bottom-right cut" is four numbers [S1 StyleBoxFlat.xml line 126] (**verified**) and draws cleanly [T1] (**verified**).
- `StyleBoxFlat.skew` slants the box; the class reference itself names this use: "for futuristic-style UIs" [S1 StyleBoxFlat.xml line 171–172] (**verified**). Skew plus chamfer gave parallelogram buttons and slanted bar ends; a `ProgressBar` with skewed `background` and `fill` boxes gave slanted HP bars [T1] (**verified**).
- The class reference says that with 45-degree corners `anti_aliasing` should be `false` "to ensure crisp visuals and avoid possible visual glitches" [S1 StyleBoxFlat.xml line 99] (**verified**). 4.8 also fixed StyleBoxFlat antialiasing (GH-121536) [S2] (**verified** that the fix is listed). In my renders both settings looked clean at 1080p and 4K [T1][T3] (**verified**). My rule: antialiasing off for straight boxes, on for skewed ones, where the slanted edge would otherwise step (**guess**, from how antialiasing works; check at 1080p in U1).
- At 3840x2160 the `StyleBoxFlat` borders stayed sharp because they are drawn as shapes and scaled by `canvas_items` [T3] (**verified**).
- A **nine-patch** from an SVG works (`Image.load_svg_from_string` into `StyleBoxTexture`), but a 96 px picture rasterised once at 1x went soft when the UI scaled 2x for 4K [T3] (**verified**). If we ever use pictures for trims, rasterise them at 2x or more.
- A **canvas_item shader** drew a panel with cut corners from an SDF, an inner trim line, a gradient and a moving sheen [T1] (**verified**). It is the only option of the five for animated effects inside a panel (a sweep of light, a pulse), but every panel then needs a `ShaderMaterial` and its numbers live in shader uniforms, not in the Theme (**guess**, from how materials and themes are separate in Godot).
- `Polygon2D` and SVG shapes can draw any outline but are not Containers, so they do not resize with text; I did not test them further because `StyleBoxFlat` already covers every shape in the art target (**guess**).
- The whole test scene (5 panel kinds, buttons, bars, numbers) took 55 draw calls; the token-themed HUD mock took 28 [T1][T5] (**verified**; lavapipe, so counts only).

| Option | What it gives us | Cost | Risk |
|---|---|---|---|
| **A. `StyleBoxFlat` chamfer + skew in a Theme** | Every shape in the art target: cut corners, slanted buttons and bars, borders, shadow. Editable in the theme editor, scales sharp to 4K | None beyond the Theme work | No inner trim line or animated sheen; a second border needs a second box (a `PanelContainer` inside a `PanelContainer`) |
| B. Nine-patch pictures (`StyleBoxTexture`) | Any drawn detail (notches, double trims, textures) | An artist per shape; pictures per scale | Goes soft if rasterised too small [T3]; colour changes need new pictures |
| C. `canvas_item` shader panel | Inner trim, gradients, sweeps, pulses | One shader plus a material per use | Look numbers leave the Theme; harder for the editor |
| D. Addon `StyleBoxFancy` (MIT) | Bevel and notch corners, several borders in one box [S14] | One addon | Its own README warns of an engine error when used in the project's main theme (issue 111656) [S14] (**verified** README line 48) |
| E. `Polygon2D` / SVG nodes | Any outline | Manual layout code | Not a Container; breaks auto-sizing |

**Bars, number roll and transitions.** The HP bar already has a lagging "trail" with tweens and a low-HP colour (`trail_bar.gd` lines 50–84: fill follows in `hp_fill_time` 0.15 s, the trail waits `hp_trail_delay` then catches up with a cubic ease) [R9] (**verified**). That is the HSR-style "damage taken" bar; it only needs the slanted shape. A number roll (a count-up) is one call: `create_tween().tween_method(func(v): label.text = str(int(v)), from, to, time)` [T4] (**verified** that the API runs in 4.8). It only looks steady if the digits are the same width: see 2.3. Open-source examples:

- GDQuest's `godot-open-rpg` (MIT, needs 4.7.2 or later, last commit 2026-10-13): a combat UI whose life bar tweens a `TextureProgressBar` and a label that follows `value_changed` [S17] (**reported** by the research helper; repo and licence **verified**).
- MrEliptik's `godot_ui_components` (MIT, 2024-04-27): count-up labels with `tween_method` [S18] (**reported**; repo and licence **verified**).
- godotshaders.com: "Flexible Progress Bar" (slant and a drain flash) and "Health Bar" (delayed trail and a low-HP pulse), both with code under CC0; there is no cut-corner panel shader there [S19] (**reported**).
- The 100 to 150 ms transitions in the art target [R2] match `UiStyle`'s 0.12 s hover and the HUD's 0.15 s bar fill [R5][R10] (**verified**). No new system is needed: keep `Tween` with `TRANS_CUBIC`/`EASE_OUT` and put the times in tokens.

### 2.2 Theme design: one Theme per mood, from data (question 2)

What I tested [T5] (**verified**): a `UiTokens` resource (13 colours and sizes, two font references) goes into a 70-line `ThemeBuilder` that creates a `Theme` with type variations `HudPanel`, `HudPanelActive`, `HudAction` (skewed, five states), `HudBar`, `HudNumber`, `HudCaption` and `HudHeading`, and saves it as a `.tres` (5.7 KB, 20 `StyleBoxFlat` inside). A mock HUD whose nodes set only `theme_type_variation` and no overrides then rendered correctly, gamepad focus showed the gold "selected" state, and swapping one token file for a second ("boss": red trim, darker panels) restyled every element with no code change. Two things showed up:

- **A mood must not repaint meaning.** My boss mood turned the party's HP bars red, which reads as "everyone is dying" (**verified** by looking at the render). Moods should change trims and backgrounds only; HP, danger, heal and "available" colours stay the same in every mood (**guess**, but it follows from 2.4's rule that colour carries meaning).
- **Text on a bright bar needs an outline.** The bar's percentage text on cyan was hard to read [T5] (**verified**); the real HP bar already draws an outline [R9] (**verified**).

The number rule from BUILD-ORDER ("every look or feel number goes in a `.tres` under `content/`, never in code") [R17] (**verified**) decides between the ways to get tokens:

| Option | What it gives us | Cost | Risk |
|---|---|---|---|
| A. Keep code overrides from `HudConfig` (today) | Nothing new; F9 restyle already works [R7] | 0 | 202 overrides; nothing visible in the theme editor; every new widget repeats the styling code |
| B. Hand-made `battle_hud_theme.tres` in the editor | Visible and editable in the editor | 1 session | No tokens: the gold accent is repeated in every box, so a palette change means editing many boxes by hand |
| **C. `UiTokens` `.tres` per mood + our own `@tool` builder that writes a Theme `.tres`** | Tokens in one file, theme visible in the editor, a mood is one more token file; numbers stay in `.tres` | About 150 lines of tool code, one session | The builder overwrites hand edits to the generated theme; edit tokens, not the theme |
| D. Addon `ThemeGen` (MIT, last commit 2026-05-02) | The same as C, with live preview; its README pitches "semantic colours" and dark/light variations [S13] (**verified** README) | One addon | Tokens live in a GDScript file, which breaks our number rule; one more dependency |
| E. `godot-css-theme` (MIT, 2026-07-21) | Write the theme as CSS [S15] | One addon | A second styling language for agents to learn; numbers in `.css` |

### 2.3 Fonts and number display (question 3)

**Facts about Godot's text tools (all verified in 4.8):**

- The default font is Open Sans SemiBold (`thirdparty/fonts/OpenSans_SemiBold.woff2`, wired in `scene/theme/SCsub`) and the default size is 16 [S1] (**verified**). The game sets no custom font [R4][R12] (**verified**), so the whole HUD is in Open Sans today [T2] (**verified** in the capture).
- `LabelSettings` draws an outline, a shadow, and several stacked outlines and shadows on one label; it rendered as expected [T1] (**verified**). Damage numbers today use `Label` overrides in `effects_player.gd`'s `animate_number()` [R15] (**verified**); a `LabelSettings` `.tres` per number kind (damage, crit, heal, shield) moves those numbers into data.
- **Gotcha: in a script, variable-font axes need integer tags.** `FontVariation.variation_opentype = {"wght": 800}` (axis name as a string) silently does nothing in 4.8: the weight stays at the default. `{TextServerManager.get_primary_interface().name_to_tag("wght"): 800}` works and renders visibly bolder [T1] (**verified** by rendering Saira 100 against 900 and Oxanium 200 against 800). The editor stores integer tags, so a `FontVariation` made in the inspector is fine. `opentype_features = {"tnum": 1}` with a string key does work [T2] (**verified**).
- Width of "dddd" at 40 px for each digit d, which shows whether a counting number jitters [T2] (**verified**): Open Sans (default) 92 for every digit (tabular already); Saira 700 with `tnum` 99 for every digit; Oxanium 700 93 for every digit; Saira 700 without `tnum` 63 to 109; Chakra Petch Bold 61 to 104.
- The Godot "Using Fonts" page says an MSDF font's pixel range must be at least twice the outline size [S3] (**verified** in the doc source). 4.8 fixed two MSDF bugs (GH-123115, GH-123159) [S2] (**verified** in the changelog). For a HUD at a fixed base size scaled by `canvas_items`, a normal (non-MSDF) font with an outline was sharp at 4K in my test [T3] (**verified**), so MSDF is not needed; keep it for 3D text if any (**guess**).
- `Label.resize_font_to_fit` with `minimum_font_size` and `maximum_font_size` is new in 4.8 [S1 Label.xml line 97][S2 GH-116791][T4] (**verified**). It can replace `HudKit.fit()`, our hand-written shrink loop [R8 line 19] (**verified**), and result 29 already proposed it for clipped names [R18].

**Free fonts that fit the art target**, read from the font files themselves (Google Fonts repository, `METADATA.pb` and `OFL.txt`, analysed with fontTools) [S21][T7] (**verified**, all OFL 1.1):

| Font | Style | Variable axes | `tnum` | Digits same width by default | Use for |
|---|---|---|---|---|---|
| **Saira** | squared, technical | weight 100–900, width 50–125 | yes | no | **numbers (with `tnum`) and labels** |
| Oxanium | squared, sci-fi | weight 200–800 | no | yes | numbers only if we want a harder look |
| Exo 2 | geometric sci-fi | weight 100–900 | yes | no | an alternative to Saira |
| Barlow / Barlow Condensed | narrow grotesk | none | yes | no | dense labels |
| Share Tech Mono | monospaced | none | no | yes | timers, debug |
| Chakra Petch, Orbitron, Rajdhani, Teko, Michroma, Russo One | display | some | no | no | titles and banners only, never changing numbers |
| Noto Sans Arabic | Arabic + Latin | weight 100–900, width | yes | yes | Arabic fallback |
| Cairo | Arabic + Latin | weight 200–1000 | no | yes | Arabic fallback, rounder |

Master Duel's reference uses a squared display face with cut corners [R3] (**verified** by looking at the image); Saira is the closest free match that also has tabular digits (**guess**, by eye).

**Readability rules** (sizes are at our 1920x1080 base):

- XAG 101: minimum 18 px at 1080p on PC, 26 px on console; text should scale to 200%; an outline pixel counts toward text height only if its contrast against the background is above 2:1 [S7] (**verified**).
- GAG: 28 px minimum at 1080p, from Amazon's 10-foot TV guidelines [S9b] (**verified**). That is for TV distance; ours is a PC game first (**guess**, from `project.godot` and the keyboard hotkeys).
- Today 10 of the 14 HUD font sizes are under 18: turn rail speed 15, card HP 15, hotkey 14, small action text 15, pip caption 15, enemy tag 15, target plate 17, ULT 17, Confirm 16, and the shrink floor 13 [R10] (**verified**). In the default 1280x720 window every size is drawn at two thirds, so "15" is 10 screen pixels [R12][T2] (**verified**).

**Localisation.** Saira has no Arabic letters; Noto Sans Arabic and Cairo do [T7] (**verified**). Godot's Theme font can have fallbacks, and Godot shapes right-to-left text with its advanced text server (the official `bidi_and_font_features` demo) [S4] (**verified** the demo exists in `godot-demo-projects/gui`). Arabic-Indic digits (٠١٢…) are in both Arabic fonts [T7] (**verified**). Whether to ship Arabic is a product choice, not a UI one. If the game ever does, add Noto Sans Arabic as the fallback in the tokens, and give every Label room to grow by 30% (**guess**; a common rule of thumb for text expansion, not checked against a source).

### 2.4 Battle HUD UX and accessibility (question 4)

**How the reference games lay out a turn-based HUD.** No studio has published its HUD layout, so this part is first-hand observation of the repo's reference images and the art target [R2][R3] (**verified** that the images show it), plus general knowledge (**guess** for Persona and Octopath, which are not in our references):

- **HSR** (ref-01): a vertical turn order on the left (HoYoverse calls it the "Action Order UI" in its 4.5 patch notes [S12], **verified**), hero portraits along the bottom with thin HP bars and small numbers, and the skill controls in the bottom right. Our layout already follows it: turn rail left, cards bottom left, actions bottom right [T2] (**verified**).
- **Master Duel** (ref-04): single 45-degree cut corners, a bevelled tab corner, thin light borders, a squared display font and a bright accent for "you can act" [R3] (**verified**).
- **Persona 5 and Octopath Traveler:** strong shape language (angled shards, frames) and one action menu at a time (**guess**, general knowledge; no source read).
- The shared idea: **the only bright colour on screen is what you can act on now**, which is what the art target already says ("gold or cyan only for available states") [R2] (**verified**).

**Contrast of today's HUD colours** (WCAG formula; panel `(0.06, 0.08, 0.13, 0.86)` laid over the arena pixels sampled from the 1080p capture) [T6] (**verified**):

| Pair | Ratio | Needs | Result |
|---|---|---|---|
| White text on panel | 17.6:1 | 4.5:1 [S5] | pass |
| Dim text `(0.72, 0.76, 0.86)` on panel | 9.9:1 | 4.5:1 | pass |
| Panel border on arena | 3.2 to 3.4:1 | 3:1 for UI shapes [S6] | pass, barely |
| Panel fill on arena | 1.4:1 | (the border carries it) | the panel shape depends on its border |
| Empty skill-point pip on the dark panel | 1.8:1 | 3:1 | **fail**: an empty pip is hard to tell from no pip |
| Enemy HP red on bar background | 4.8:1 | 3:1 | pass |
| White on party HP green (no outline) | 2.0:1 | 4.5:1 | fails alone; the HP text has a 5 px black outline, which passes (black on that green is 10.3:1) |
| Proposed crimson `(0.86, 0.18, 0.24)` on panel | 3.8:1 | 3:1 shape, 4.5:1 text | fine for bars and trims, **not** for small text |

The "Wave 1 / Enemies waiting" text in the top right has no panel behind it [T2] (**verified** in the capture), so its contrast depends on the arena; give it a panel or an outline.

**Colour blindness.** About 8% of men and 0.4% of women of European descent have inherited red-green colour deficiency [S10] (**verified**); GAG says 8 to 10% of men and asks that "no essential information is conveyed by a fixed colour alone" [S9] (**verified**). XAG 102 warns against red and green for targeting and key elements [S8] (**verified**). I simulated full protan, deutan and tritan vision with Machado and others' 2009 model [S11] and measured how different each pair stays (CIE76 ΔE; above about 20 to 30 reads as clearly different, under about 10 is hard) [T6] (**verified** numbers; the thresholds are a **guess** from common practice):

| Pair (today, from `HudConfig` and `battle_presentation`) | Normal | Protan | Deutan | Tritan |
|---|---|---|---|---|
| Party HP green / enemy HP red | 112 | 37 | **16** | 124 |
| Party HP green / low-HP red | 105 | 26 | **17** | 115 |
| Status good green / status bad red | 102 | 27 | **13** | 109 |
| Rail party blue / rail enemy red | 93 | 56 | 76 | 116 |
| Energy blue / ULT-ready gold | 129 | 129 | 131 | 68 |
| Heal green / damage white | 84 | 55 | 38 | 59 |
| Proposed ice trim / proposed cyan "available" | 20 | **6** | **4** | 22 |
| Proposed gold "selected" / proposed cyan "available" | 89 | 80 | 87 | 76 |

So: green against red is the weak pair for deutan players, in HP and in status chips. The art target's ice trim and cyan "available" are nearly the same for everyone with CVD, so "available" must also differ by brightness or shape, not only by cyan. Gold against cyan works for every type.

**Rules that follow:**

1. Every state has a second channel besides colour: buff and debuff chips get an up or down arrow; target brackets get a different shape for "can target" and "picked"; "available" buttons get a brighter fill and full border, "unavailable" a dim fill and thin border (**guess** as design, built on [S8][S9]).
2. Text at least 4.5:1, UI shapes and their borders at least 3:1 [S5][S6].
3. A text-size setting (100%, 150%, 200%) through `gui/theme/default_theme_scale` or a size token multiplier (**guess** on the mechanism; the 200% target is from XAG 101 [S7]).
4. Flashes: BUILD-ORDER `B25` already has a switch to turn flashes and impact frames off [R17] (**verified**); the HUD's low-HP pulse should follow the same switch and stay under three flashes per second (WCAG 2.3.1, **reported** by the research helper, not re-read).

### 2.5 Screen sizes, safe areas and controller navigation (question 5)

I ran the real battle scene at seven sizes [T2] (**verified**, captures at `/root/scratch/res/`):

| Size (shape) | What happened |
|---|---|
| 1920x1080 (16:9) | The base. Everything fits. |
| 1280x720 (16:9, our window default) | All UI at 0.667 scale; the 15 px texts are 10 px on screen. |
| 2560x1080 and 3440x1440 (21:9) | HUD sticks to the far corners; nothing overlaps; the camera shows more of the arena (Godot keeps height). The eye travels far between the turn rail and the action buttons. |
| 1920x1200 and 1280x800 (16:10) | The four hero cards end about 16 px before the action buttons start. Tight but no overlap. |
| 1024x768 (4:3) | UI at 0.533 scale: 15 px text becomes about 8 px. Cards end at about x 620, actions start at about x 628: almost touching. |

The official `multiple_resolutions` demo (in `godot-demo-projects`, commit of 2026-12-11) recommends a 16:10 or narrower base so ultrawide screens only add space, uses an `AspectRatioContainer` to keep the HUD from spreading on ultrawide, and adds a GUI margin for TV overscan [S4] (**verified** in its README lines 25–92 and `main.gd`).

| Option | What it gives us | Cost | Risk |
|---|---|---|---|
| A. Change nothing | Works today at 16:9 and 21:9 | 0 | 4:3 and 16:10 crowd; 4:3 text unreadable |
| **B. Cap the HUD width at 21:9 and stack cards over actions when narrower than 16:10** | Eyes stay close on ultrawide; no touching at 4:3 | 1 session: a root container that limits width, plus a layout switch | Two layouts to keep working; the framing test (`B20`) must use the same boxes |
| C. Change the base to 1920x1200 (16:10) | Wide screens only add space, as the demo advises | Every HUD position and camera framing moves | Re-tunes result 11's framings; too much for the gain |
| D. A minimum UI scale (never below 0.75) | Text stays readable on small windows | Small | UI can then run off a small 4:3 screen |

**Safe area.** On PC the window edge is the safe edge; `DisplayServer.get_display_safe_area()` matters only on TVs and phones [S4] (**reported** from the demo; I did not test a TV). A token "screen margin" (today the HUD sits 24 px from the edges [R18 result 11]) is enough (**guess**).

**Controller navigation.**

- Ultimates need pad buttons (finding 6 in section 1). With X, Y, RB, LB and Back taken, the free ones are LT, RT, the d-pad and the stick buttons. The simplest: hold LT and press the action button of the hero's slot (**guess**; any choice needs the owner to try it).
- Button labels must switch between key names and pad glyphs when the last input changes. Kenney's "Input Prompts" are CC0, and Maaack's Game Template (MIT, last commit 2026-12-09, targets 4.8) has an input-icon mapper built on them [S16][S20] (**reported**; the template repo and licence **verified**). Glyphs are third-party assets: add them only in a build item, with their licence file, if the repo stays public.
- Turn on Balloon focus and ignore the pad when the window is not focused, as result 29 says [R18]. 4.8 also fixed mouse motion overriding controller input in menus (GH-124735) [S2] (**verified** in the changelog).

### 2.6 Style guide outline and components to rebuild (question 6)

**Proposed `docs/art/ui-style-guide.md`** (outline only; the file is for a build item to write):

1. Principles: "only what you can act on is bright"; colour plus a second channel; 18 px floor; 100 to 150 ms eased transitions; nothing appears or vanishes in one frame unless it is a flash [R2][R19].
2. Tokens: every token with its value, which mood file it lives in, and what it means. Meaning colours (HP, danger, heal, available, selected) are the same in every mood.
3. Type: Saira (weights 600 body, 800 numbers with `tnum`), sizes caption 18, body 22, heading 30, number 40, banner 56; outline sizes; the integer-tag gotcha.
4. Shapes: cut size 14 large and 8 small, which corners are cut, skew 0.25 for buttons and bars, border 2 px (3 px when active).
5. Components: one section per component below, with its states and a capture.
6. Motion: the tween times and curves from `UiStyle` and `HudConfig`.
7. Accessibility checks: the contrast and colour-blind table, run by script (Appendix B) before any palette change.
8. Screen sizes: the 7 test sizes and what must hold at each.

**First components to rebuild**, in order of what the player sees most:

| # | Component | Today | Change |
|---|---|---|---|
| 1 | Panel (`HudPanel`, active, danger) | `HudKit.panel_style()`, rounded radius 10, built in code, used in 9 places [R8] | Theme stylebox with chamfer; `panel_style()` returns it so all 9 callers change at once |
| 2 | Action button | `action_button.gd`, 12 overrides [R9] | `HudAction` variation, skewed; states by fill and border width, not only colour |
| 3 | HP and energy bars | `trail_bar.gd` draws rectangles [R9] | Keep the trail logic; slant the ends with skewed boxes |
| 4 | Numbers (HP, damage, crit, heal) | Open Sans, overrides [R15] | Saira `tnum` `FontVariation` + one `LabelSettings` `.tres` per kind |
| 5 | Skill-point pips | empty pip 1.8:1 contrast [T6] | Empty pip as an outlined shape, filled pip solid |
| 6 | Turn rail entry | rounded box with a letter [R7] | Chamfer tab; party and enemy differ by side or shape, not only blue and red |
| 7 | Target plate and brackets | red brackets [R10] | Bracket shape per state (can target / picked) |
| 8 | Wave and status text (top right) | no panel [T2] | Small panel or outline |
| 9 | Input hints | keyboard only [R13] | Glyph that follows the last device |

## 3. Where this agrees or disagrees with earlier results

- **Result 11 (camera):** agree that the HUD boxes should be data (BUILD-ORDER `B20`). I add one thing: make the HUD layout read the *same* boxes, so the framing test and the real HUD cannot drift, and run the test at 16:9 and 16:10, because the boxes move at other shapes [T2] (**guess** that drift is likely; the shape effect is **verified**).
- **Result 12 (ultimates):** its note that `hide_hud()` had no callers still holds (section 1, point 3); `D03` must call it.
- **Result 10 (feel):** agree that the impact frame sits on a CanvasLayer below the HUD. I disagree slightly on one detail: the HUD should be hidden or dimmed during an impact frame, because bright HUD panels over a black-and-white frame break the effect (**guess**, by eye from the reference `ref-05`).
- **Result 15 (enemies) and `D12` role badge:** a role badge must be a shape or letter, not only a colour, for the reasons in 2.4.
- **Result 29 (4.8):** agree on Balloon focus, the gamepad setting and `resize_font_to_fit`. I found one more 4.8 item it did not list for UI: the MSDF fixes, which do not matter for us (2.3).
- **Result 30 (tuning tools):** `HudConfig`'s 81 numbers are not on the F10 panel. With tokens, a mood file is one more resource F10 could edit later; not needed for U1.

## 4. Recommendation

**Use Godot's own `StyleBoxFlat` (chamfer and skew) in a battle Theme that a small `@tool` script builds from one tokens `.tres` per mood (option C in 2.2), with Saira for text and tabular numbers, an 18 px floor, colour-plus-shape rules, and pad buttons for ultimates.**

Why: it draws every shape the art target asks for, it was the only option that keeps every number in a `.tres` as BUILD-ORDER requires, it makes the HUD editable in the theme editor as the roadmap wants, and it needs no addon, no shader and no art. Shaders (option C in 2.1) stay for one or two special effects later, such as a sheen on the ULT-ready button.

What it does not fix: the HUD still needs the layout work for 4:3 and ultrawide (2.5, option B), and pad glyphs need a licensed icon set.

## 5. What to try first and how long it takes

**U1 (one session, 5 to 6 h, Sonnet):** tokens and the first themed panel.

1. Add `game/content_types/ui_tokens.gd` (the class in Appendix B) and `content/ui/tokens_battle.tres` with today's `HudConfig` colours, so nothing changes colour yet.
2. Add the builder as a `@tool` script with an editor menu or a `tools/` command that writes `content/ui/battle_hud_theme.tres`.
3. Make `HudKit.panel_style()` return the theme's `HudPanel` box (chamfer 14, top-left and bottom-right), so its 9 callers switch at once.
4. Add Saira (with its `OFL.txt`) and two `FontVariation` `.tres` files (600, and 800 with `tnum`), made in the inspector or with integer tags.
5. Done-check: captures at 1920x1080 before and after with `tools/screenshot.sh`; `tools/verify.sh` green; the contrast script (Appendix B) passes.

**Then, one session each:**

| Code | Item | Size (h) |
|---|---|---|
| U2 | Raise the 10 HUD font sizes to 18 or more; `resize_font_to_fit` instead of `HudKit.fit` | 3 |
| U3 | Action buttons and bars on `HudAction` / `HudBar`; state by fill and border, not only colour | 5 |
| U4 | `LabelSettings` per number kind; count-up on the HP numbers | 3 |
| U5 | Pad buttons for ultimates; key or pad glyphs that follow the last input (needs a licensed icon set) | 4 |
| U6 | Colour-plus-shape fixes: status arrows, bracket shapes, empty pips, wave panel | 4 |
| U7 | Width cap on ultrawide and stacked layout under 16:10 | 5 |
| U8 | `docs/art/ui-style-guide.md` from section 2.6, with captures | 2 |
| U9 | Boss mood token file and switch on boss waves | 2 |

U1 to U4 fit phase D's "golden battle"; U5 to U9 can follow in any order.

## 6. What was tested and what was not

Tested in Godot 4.8-stable (Appendix A): chamfer, skew, nine-patch, shader panels and skewed bars [T1]; digit widths and the variable-font tag gotcha [T1][T2]; 4K sharpness [T3]; new 4.8 Label and focus properties [T4]; the tokens-to-Theme route with two moods and gamepad focus [T5]; contrast and colour-blind maths on the real palette [T6]; font licences and features [T7]; the real battle at 7 screen sizes [T2].

Not tested: the tokens route on the real HUD scene; a real gamepad (only the code was read); a TV or phone safe area; Arabic text rendering in the HUD; screen readers (Godot has an `accessibility` demo, not checked); how Persona and Octopath HUDs actually work (no source read).

## Appendix A: tests

All on 2026-12-14, Godot 4.8-stable `6b1d9928d`, Linux, xvfb + lavapipe.

- **T1** `/root/scratch/p22/main.gd`: a showcase of A) `StyleBoxFlat` chamfers, B) skew + chamfer buttons, C) an SDF `canvas_item` shader panel, D) a nine-patch from a 96 px SVG string, E) `LabelSettings` numbers with stacked outline and shadow, F) skewed `ProgressBar`s. Rendered at 1920x1080: all six drew correctly, 55 draw calls. The weight bug: `FontFile.find_variation({"wght": 800})` returned the same cache as `{}`; with `name_to_tag("wght")` it returned a new one and the render was visibly bolder.
- **T2** digit widths at 40 px (numbers in 2.3); and the real game (`/tmp/s22`, a copy with `.git` removed) run with `xvfb-run -a -s "-screen 0 3840x2160x24" Godot --path /tmp/s22 --resolution WxH res://game/battle/battle.tscn -- --screenshot=... --frames=30` at 1920x1080, 1280x720, 2560x1080, 3440x1440, 1920x1200, 1280x800 and 1024x768.
- **T3** the T1 scene at 3840x2160: `StyleBoxFlat` borders sharp; the 1x nine-patch soft.
- **T4** headless script: `Label` has `resize_font_to_fit`, `minimum_font_size`, `maximum_font_size`; `gui/common/auto_focus_strategy` defaults to 0 (Legacy); `tween_method` runs.
- **T5** `/root/scratch/p22/tok/`: `UiTokens` → `ThemeBuilder` → `theme_tactical.tres` and `theme_boss.tres` (5.7 KB each, 20 `StyleBoxFlat`). A HUD mock styled only by `theme_type_variation` rendered both moods; 28 draw calls; gamepad focus showed the gold state.
- **T6** `/root/scratch/scripts/contrast.py` on the 1080p capture: WCAG contrast and Machado 2009 simulation (severity 1.0), numbers in 2.4. Grep counts: 202 `add_theme_*_override`, 13 `StyleBoxFlat.new`, 9 callers of `HudKit.panel_style`.
- **T7** fontTools over 28 families from the Google Fonts repository: licence, axes, `tnum`, whether digits share a width, Arabic coverage (table in 2.3).

## Appendix B: scripts (my own, free to copy)

`UiTokens` (one mood):

```gdscript
@tool
class_name UiTokens
extends Resource
@export var panel := Color(0.055, 0.07, 0.10, 0.92)
@export var panel_hi := Color(0.10, 0.13, 0.18, 0.95)
@export var trim := Color(0.62, 0.80, 0.95, 0.9)
@export var available := Color(0.40, 0.88, 1.0)
@export var selected := Color(0.96, 0.78, 0.36)
@export var danger := Color(0.86, 0.18, 0.24)
@export var text := Color(0.94, 0.96, 1.0)
@export var text_dim := Color(0.70, 0.76, 0.86)
@export var cut := 14
@export var cut_small := 8
@export var trim_width := 2
@export var skew := 0.25
@export var font_body: FontVariation
@export var font_number: FontVariation
@export var size_small := 18
@export var size_body := 22
@export var size_heading := 30
@export var size_number := 40
```

`ThemeBuilder` (core; the full test version adds `HudBar`, `HudCaption`, `HudHeading` the same way):

```gdscript
@tool
class_name ThemeBuilder
extends RefCounted

static func build(t: UiTokens) -> Theme:
	var th := Theme.new()
	th.default_font = t.font_body
	th.default_font_size = t.size_body
	_variation(th, "HudPanel", "PanelContainer")
	th.set_stylebox("panel", "HudPanel", _box(t.panel, t.trim, t.trim_width, t.cut, 0.0))
	_variation(th, "HudPanelActive", "PanelContainer")
	th.set_stylebox("panel", "HudPanelActive", _box(t.panel_hi, t.selected, t.trim_width + 1, t.cut, 0.0))
	_variation(th, "HudAction", "Button")
	th.set_stylebox("normal", "HudAction", _box(t.panel, t.available, t.trim_width, t.cut_small, t.skew))
	th.set_stylebox("focus", "HudAction", _box(Color(0, 0, 0, 0), t.selected, t.trim_width + 2, t.cut_small, t.skew))
	th.set_stylebox("pressed", "HudAction", _box(t.panel_hi, t.selected, t.trim_width + 1, t.cut_small, t.skew))
	th.set_stylebox("disabled", "HudAction", _box(t.panel, t.text_dim.darkened(0.5), 1, t.cut_small, t.skew))
	_variation(th, "HudNumber", "Label")
	th.set_font("font", "HudNumber", t.font_number)
	th.set_font_size("font_size", "HudNumber", t.size_number)
	th.set_constant("outline_size", "HudNumber", 8)
	return th

static func _variation(th: Theme, name: StringName, base: StringName) -> void:
	th.add_type(name)
	th.set_type_variation(name, base)

static func _box(bg: Color, border: Color, width: int, cut: int, skew: float) -> StyleBoxFlat:
	var s := StyleBoxFlat.new()
	s.bg_color = bg
	s.border_color = border
	s.set_border_width_all(width)
	s.corner_detail = 1  # 45-degree cuts instead of rounded corners
	s.corner_radius_top_left = cut
	s.corner_radius_bottom_right = cut
	s.skew = Vector2(skew, 0)
	s.content_margin_left = 14 + cut
	s.content_margin_right = 14 + cut
	s.content_margin_top = 8
	s.content_margin_bottom = 8
	s.anti_aliasing = skew != 0.0  # the rule from 2.1; the test in T5 used true everywhere
	return s
```

In the build item the numbers in `_box` (14, 8) become tokens too, to keep the number rule.

Number font with weight and tabular digits, from a script:

```gdscript
var ts := TextServerManager.get_primary_interface()
var num := FontVariation.new()
num.base_font = load("res://.../Saira[wdth,wght].ttf")
num.variation_opentype = {ts.name_to_tag("wght"): 800}  # a "wght" string key does nothing in 4.8
num.opentype_features = {"tnum": 1}                      # string key works here
```

Contrast and colour-blind check (Python 3 with Pillow; core of `contrast.py`):

```python
def lin(c): return c/12.92 if c <= 0.04045 else ((c+0.055)/1.055)**2.4
def lum(rgb): r, g, b = [lin(x) for x in rgb]; return 0.2126*r + 0.7152*g + 0.0722*b
def ratio(a, b):
    hi, lo = sorted([lum(a), lum(b)], reverse=True); return (hi+0.05)/(lo+0.05)
# Machado 2009, severity 1.0, applied to linear RGB
DEUTAN = [[0.367322, 0.860646, -0.227968], [0.280085, 0.672501, 0.047413], [-0.011820, 0.042940, 0.968881]]
```

## Sources

Read on 2026-12-14 unless another date is given.

**This repo** (`main` at `5713478`):

- [R1] `docs/research/22-ui-and-hud-implementation.md` (the brief).
- [R2] `docs/art/target.md`, UI style section.
- [R3] `docs/art/reference/ref-04-md-hud-style.png`, `ref-04-md-hud-style-2.png`, `ref-01-hsr-idle-cam.png`.
- [R4] `content/ui/ui_theme.tres`.
- [R5] `content/ui/ui_style.tres`, `game/ui/ui_style.gd`.
- [R6] `game/ui/ui_theme.gd`.
- [R7] `game/battle/battle_hud.gd` (lines 9, 112–116), `game/battle/battle_hud.tscn`, `game/battle/README.md` line 132.
- [R8] `game/battle/hud_kit.gd` (`panel_style` lines 7–12, `fit` line 19).
- [R9] `game/battle/hero_card.gd`, `action_button.gd`, `trail_bar.gd` (lines 50–84).
- [R10] `content/presentation/battle_hud.tres`, `game/content_types/hud_config.gd`.
- [R11] `content/presentation/battle_presentation.tres`.
- [R12] `project.godot`.
- [R13] `game/battle/battle.gd` (lines 494–515, 540–546, 559–583).
- [R14] `game/main/window_fit.gd`, `game/main/main_menu.gd`.
- [R15] `game/battle/effects_player.gd` (`animate_number`, line 922).
- [R16] `docs/specs/07-golden-stage.md` (job 6), `docs/roadmap.md` line 27.
- [R17] `docs/research/BUILD-ORDER.md`.
- [R18] Results 10, 11, 12, 15, 29 and 30 in `docs/research/results/`; digests `feel.md` and `tooling-design.md`.
- [R19] `docs/polish-checklist.md` lines 42–45.

**Outside sources:**

- [S1] Godot source at tag `4.8-stable`: `doc/classes/StyleBoxFlat.xml` (lines 98–99, 126, 171–172), `doc/classes/Label.xml` (line 97), `doc/classes/ProjectSettings.xml` (lines 1240–1244, 1701), `core/config/project_settings.cpp` (line 1871), `scene/theme/SCsub`, `thirdparty/fonts/`. https://github.com/godotengine/godot/tree/4.8-stable
- [S2] Godot `CHANGELOG.md` at `4.8-stable`, entries GH-116791, GH-120631, GH-120399, GH-121536, GH-123115, GH-123159, GH-124735. https://github.com/godotengine/godot/blob/4.8-stable/CHANGELOG.md
- [S3] Godot docs, "Using Fonts" (MSDF pixel range, OpenType features). https://docs.godotengine.org/en/stable/tutorials/ui/gui_using_fonts.html
- [S4] `godot-demo-projects`, `gui/multiple_resolutions` (README, `main.gd`), `gui/bidi_and_font_features`, `gui/msdf_font`, `gui/theming_override`, `gui/accessibility`; commit of 2026-12-11. https://github.com/godotengine/godot-demo-projects
- [S5] W3C, Understanding WCAG 2.2 SC 1.4.3 Contrast (Minimum). https://w3.org/WAI/WCAG22/Understanding/contrast-minimum.html
- [S6] W3C, Understanding WCAG 2.2 SC 1.4.11 Non-text Contrast. https://w3.org/WAI/WCAG22/Understanding/non-text-contrast
- [S7] Microsoft, Xbox Accessibility Guideline 101: Text display (page copy dated 2026-12-05). https://learn.microsoft.com/da-dk/gaming/accessibility/xbox-accessibility-guidelines/101
- [S8] Microsoft, Xbox Accessibility Guideline 102: Contrast (page copy dated 2026-12-05). https://learn.microsoft.com/en-us/gaming/accessibility/xbox-accessibility-guidelines/102
- [S9] Game Accessibility Guidelines, "Ensure no essential information is conveyed by a fixed colour alone". https://gameaccessibilityguidelines.com/ensure-no-essential-information-is-conveyed-by-a-fixed-colour-alone/
- [S9b] Game Accessibility Guidelines, "Use an easily readable default font size". https://gameaccessibilityguidelines.com/?p=3285
- [S10] Birch J., "Worldwide prevalence of red-green color deficiency", J Opt Soc Am A, 2012, 29(3):313–20. https://pubmed.ncbi.nlm.nih.gov/22472762/
- [S11] Machado, Oliveira and Fernandes, "A physiologically-based model for simulation of color vision deficiency", IEEE TVCG 2009 (matrices). https://www.inf.ufrgs.br/~oliveira/pubs_files/CVD_Simulation/CVD_Simulation.html
- [S12] HoYoLAB, Honkai: Star Rail Version 4.5 update notes ("Action Order UI"). https://www.hoyolab.com/article/46449452
- [S13] Inspiaaa, ThemeGen (MIT, last commit 2026-05-02). https://github.com/Inspiaaa/ThemeGen
- [S14] MellowDye, StyleBoxFancy (MIT, last commit 2026-12-13; README line 48). https://github.com/MellowDye/StyleBoxFancy
- [S15] kuma-gee, godot-css-theme (MIT, last commit 2026-07-21). https://github.com/kuma-gee/godot-css-theme
- [S16] Maaack, Godot-Game-Template and Godot-Menus-Template (MIT, last commit 2026-12-09). https://github.com/Maaack/Godot-Game-Template
- [S17] GDQuest, godot-open-rpg (MIT, last commit 2026-10-13). https://github.com/gdquest-demos/godot-open-rpg
- [S18] MrEliptik, godot_ui_components (MIT, last commit 2024-04-27). https://github.com/MrEliptik/godot_ui_components
- [S19] godotshaders.com, "Flexible Progress Bar" and "Health Bar" shaders (CC0 code; **reported**). https://godotshaders.com/
- [S20] Kenney, UI Pack Sci-Fi and Input Prompts (CC0; **reported**). https://kenney.nl/assets
- [S21] Google Fonts repository, `ofl/<family>/OFL.txt` and `METADATA.pb` for the 28 families in 2.3. https://github.com/google/fonts
