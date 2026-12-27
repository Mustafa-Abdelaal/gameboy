# Battle display: audit and redesign

> **Read this first**
> 1. The turn list, the target box and the bottom-right text stack cover the arena, including the hero whose turn it is.
> 2. The fix is Honkai: Star Rail's layout: faces only in the turn list, round move buttons, an orb for each ultimate, one target ring, icons instead of words.
> 3. Nine build slices are at the end. Slice 1 alone removes the two worst problems.

Words used here: the **display** (or HUD) is everything drawn over the fight. A **reticle** is the ring
drawn on the thing you are aiming at. An **orb** is a round gauge that fills up. **Toughness** is today's
shield layers, the white bar over an enemy. Game words are the ones in `CONTEXT.md`.

Written 26 December 2026. No game code was changed. Reference pictures from Star Rail are in
`inbox/ui_references/hud/` (with `SOURCES.md`); our pictures are in `reports/ui_audit/hud/`, both in the
main project folder.

## What was seen on screen and what was not

| Picture (in `reports/ui_audit/hud/`) | What it shows |
|---|---|
| `old_hero_turn_1920.png` | The golden battle, a hero's turn, 1920 x 1080 (made 26 December, before the new keys) |
| `old_subtitle_1920.png` | A hero's turn while a voice line plays |
| `old_enemy_turn_ult_ready_1920.png` | An enemy's turn, one ultimate ready |
| `enemy_1920.png` | An enemy's turn after five actions, with damage numbers (new capture) |
| `boss_1920.png` | The boss with its warning up (new capture) |
| `turn_1280.png` | The first seconds of the golden battle at 1280 x 720, before the first turn (new capture) |
| `old_1024x768.png`, `new_keys_960x540.png` | Small windows, with a back row and a supporter |

**Not seen on screen** (judged from the code): statuses, a half or broken toughness bar, a wave change, an ally being targeted.
A first try with a throwaway capture script never produced a picture.

## Findings, worst first

### 1. The turn list covers the heroes (seen)
`old_hero_turn_1920.png`: eight chips, 300 wide, run down the left from y 140 to 655. Welt, whose turn it
is, stands behind them and can't be seen. The camera puts heroes on the left, exactly where the list is.
On the enemy's turn it shrinks to faces only and still lies across Welt (`enemy_1920.png`), so
narrower chips alone are not enough.
**Why it hurts:** the character you are playing is the one thing you must see.
**Fix:** faces only, 88 to 112 wide, starting at the very top, and move the camera so no hero stands in the
left 200 px (design part 1).

### 2. The boss warning covers the boss bar (seen)
`boss_1920.png`: the red box "FALLING PYRE on Welt next turn!" is drawn over the boss's toughness bar and
the right part of its HP bar. Under it are an empty grey meter and two lines that say the same thing ("Break
it: 0 / 480" and "Hit the boss for 480 damage first to break it").
**Why it hurts:** this is the one moment you need both the warning and the boss's bars.
**Fix:** one line and one meter under the bar, never over it (part 8).

### 3. An enemy behind a hero puts its bars on the hero (seen)
`enemy_1920.png`: the "Voidranger: Distorter" stands directly behind Archer. All you see of it is its name and
two bars, sitting on Archer's head.
**Why it hurts:** they read as Archer's health, and you can't see what you are aiming at.
**Fix:** frame the camera so enemies stand in the gaps between heroes; a plate is drawn above whatever is
higher there, the enemy or the hero in front (parts 1 and 6).

### 4. Words and boxes are piled over the bottom right (seen)
The same picture: "Welt's turn", a three-line sentence about the target, a large "Confirm (Enter)" box, a
"SKILL POINTS" caption with ten diamonds, and three boxes with "Basic | 1 hit". It reaches from x 1360 to
the right edge and from y 720 to the bottom. On the enemy's turn the label, the greyed Confirm box and the
diamonds stay (`enemy_1920.png`).
**Why it hurts:** it reads as a settings form, and it covers a fifth of the arena.
**Fix:** round buttons, a one-line key strip, no Confirm box, no sentence (parts 3 and 4).

### 5. You can't tell how close an ultimate is (seen)
Energy is a thin broken ring around a 70 px face; it looks like a loading spinner. A ready ultimate is a
tiny "W ULT" tag on one card (`old_enemy_turn_ult_ready_1920.png`).
**Why it hurts:** choosing when to fire ultimates is the main decision in this kind of fight.
**Fix:** an orb that fills from the bottom, with the key number on it (part 2).

### 6. Target marks are stacked three deep (seen)
The picked enemy gets white corners, a turning ring and a white triangle; every other enemy gets red
corners, a red triangle and a ground ring. The white triangle lies on the picked enemy's own HP bar. Names
over heads are 18 px and unreadable at a small window.
**Why it hurts:** the eye can't find the one mark that matters.
**Fix:** one reticle on the picked target, nothing but ground rings on the rest, no names (parts 5 and 6).

### 7. Nothing says what a move will do (seen, and coming rules make it worse)
A button shows the move's name and hit count. Nothing shows who it hits, what it will cost until you
read small diamonds, or how much toughness it removes. With the planned elements, only a matching element
removes toughness, so without icons the player is guessing.
**Fix:** target shape and cost preview on the picked move; weakness icons and highlight (parts 3, 4, 10).

### 8. The target box sits on top of the turn list (seen)
Top left holds the box (name, HP, "no statuses") and pushes the list down to y 140. It repeats what the
enemy's own plate already shows.
**Fix:** move it top right, drop the empty "no statuses" text (part 7).

### 9. A damage number floats away from who was hit (seen)
`enemy_1920.png`: Archer has just taken 60. One "60" hangs at the top of the screen, far to the left of him,
and a second, yellow "60" sits top right with no caption (that one is the total of the move, after one hit).
**Why it hurts:** you can't tell who was hit, or why there are two numbers. Why the first one strays was not
checked; a number is placed once and does not follow its unit when the camera moves.
**Fix:** numbers follow their unit and stay inside the arena; the total gets a caption and starts at the
second hit (part 9).

### 10. Subtitles cross the middle of the fight (seen)
`old_subtitle_1920.png`: "Welt. Leave the rest to me." lies across the arena just under the enemies.
**Fix:** bottom edge 232 from the screen bottom (part 9).

### 11. Small windows are unreadable (seen)
Already at 1280 x 720 the enemy names are about 11 px high (`turn_1280.png`).
`old_1024x768.png` and `new_keys_960x540.png`: the same display, shrunk. 18 px text becomes 9 px at
960 x 540; the supporter box and back-row chip float over the arena.
**Fix:** a compact mode and a minimum window size (part 13).

### 12. Five heroes and a signature move would not fit (from the code)
Cards are 276 wide and buttons 172. Five cards plus five buttons (basic, light, heavy, signature, swap)
need about 2,320 px of a 1,920 px screen.
**Fix:** smaller cards and buttons (parts 2 and 4).

### 13. Statuses are text chips (from the code)
`status_chips.gd` writes each status as words with a turn count, with no limit on how many. Three statuses
make an enemy's plate far wider than the enemy.
**Fix:** 24 to 28 px icons, at most five then "+2" (parts 2 and 6).

### 14. The top right will get crowded (from the code)
The total damage number sits top right at the height of the boss bar and is hidden during ultimates, where
Star Rail keeps it.
**Fix:** fixed places for each (parts 8 and 9).

## The new battle display

Sizes are in "design pixels": the game is laid out for a 1920 x 1080 screen and scaled to the window.
The safe margin (empty border) is 32. Numbers below are starting values; all of them go in
`content/presentation/battle_hud.tres` so they can be changed without touching code.

### Sketch: a hero's turn, move picked

```
 0                                                                                            1920
 +--------------------------------------------------------------------------------------------+
 |[A*|12]                     +------- BOSS NAME · phase -------+          [Wave 2/2] [II]    |
 |[b |25]   TURN             (only on boss waves, else empty)               +---------------+ |
 |[c |31]   ORDER             [icons] ======== HP ==========                | TARGET NAME   | |
 |[d |44]                             ---- toughness ----                   | class type HP | |
 |[e |50]                        GRAVITY SUPPRESSION                        | statuses      | |
 |[f |61]                        (move name banner)                         +---------------+ |
 |[g |70]                                                                     TOTAL DAMAGE    |
 |                                             (v) <> <>                          12,480      |
 |                                        [▲] ▁▁▁▁▁▁▁▁   weakness icons                       |
 |                                            ▇▇▇▇▇▇▇▇   toughness (white)                    |
 |                                            ▇▇▇▇▇░░░   HP (red)                             |
 |                 hero's back                  ( ◎ )    reticle on the target                |
 |                                                                                            |
 |                         Speaker: subtitle line, centred                    (F)             |
 |  [◈1]        [◈2]        [◈3]        [◈4]                 (Tab)     (Q)      (E)      (R)  |
 |  face  orb   face  orb   face  orb   face  orb   7 ◆◆◆◆◆◆◆◇◇◇    swap    BASIC    LIGHT    HEAVY |
 |  ▇▇▇▇▇ 900   ▇▇▇▇▇ 812   ▇▇▇░░ 402   ▇▇▇▇▇ 940                          name     name    |
 |  [s][s][s]   [s]                                    [A D] target  [Space] cast  [1-4] ult  |
 +--------------------------------------------------------------------------------------------+
```

### 1. Turn order (top left)
- Position x 32, y 32. A column of portrait chips, no names (Star Rail shows faces only).
- The unit acting now: 112 x 68 (face 60, action value 24 px). The next ones: 88 x 48, gap 6. Show 8 in
  all (bottom edge about y 480). "Action value" means how long until that unit acts; 0 is now.
- The camera keeps every hero right of x 200 and, where it can, each enemy in a gap between heroes. The camera
  position is data in `battle_presentation.tres`; check it on a hero's turn and an enemy's turn.
- A 6 px strip on the left edge: blue for heroes, red for enemies. Gold frame around the current one.
- A unit whose name is needed (two identical enemies) gets a small letter A, B on its face, the same
  letter on its plate over the model.
- Break pushes an enemy later: its chip slides down to the new place and flashes a small clock mark once.

### 2. Hero cards (bottom left)
- One card per front row hero, 216 x 156, gap 8, from x 32, bottom y 1048. Five fit (5 is the normal
  front-row limit): 5 x 216 + 4 x 8 = 1112, so the cards end at x 1144.
- Inside: the hero's face, 92 x 116, on the left; the ultimate orb, 84 across, on the right, half over
  the face. The orb fills from the bottom with energy. Its key number (1 to 4, 5 if there is a fifth) sits
  on a 30 px round badge at its top right.
- Under them: HP bar 200 x 10, HP number 24 px right-aligned just above it. Low HP turns the bar and the
  number red (today's rule).
- Under the bar: a row of status icons, 28 px, at most 5 then "+2".
- Top left of the face: element icons, 26 px, one above the other (one or two). Class icon 26 px below them.
- No name on the card. The name shows in the actor line when it is that hero's turn and on hover.
- Ultimate ready: the orb is full colour with the portrait-glow and light sweep we have now, the badge
  turns gold, a small chime plays once. Not ready: orb dim, filled part only.
- Acting hero: card lifted 12 px and gold bar under HP. Fallen: grey, 40% (today).
- Back row: small chips (face 40, HP bar 80 x 6) in a row above the cards, from x 32.
- Support zone: round 48 px icons with a charge ring, at the right end of the back row chips.

### 3. Skill points (bottom, between the cards and the move buttons)
- Number 44 px then diamonds 16 px, gap 4, right-aligned at x 1390, y 1000. Ten fit (today's cap) in
  about 240 px, clear of five hero cards.
- Picking a move shows what it will do before you cast: a move that spends blinks the diamonds it takes
  (slow, about once a second); a move that earns shows an outlined green diamond where the new one goes.
- Not enough: the number turns red and the diamonds shake once.

### 4. Move buttons (bottom right)
Round buttons as in Star Rail, each with its own rim so they read without text: basic a thin single ring,
light a double ring with two slashes, heavy a thick notched ring.

| Button | Size | Centre (x, y) | Key badge |
|---|---|---|---|
| Basic | 128 (picked: 156) | 1484, 908 | Q |
| Light | 128 (picked: 156) | 1640, 908 | E |
| Heavy | 128 (picked: 156) | 1796, 908 | R |
| Signature move (weapon) | 96 | 1796, 752 | F |
| Swap (only with a back row) | 80 | 1328, 908 | Tab |

- Under each: the move's short name 22 px, and under the picked one only: what it hits ("One enemy",
  "All enemies", "One ally"), its element icon and hit count, 18 px.
- The picked button is bigger, gold rim, a soft glow. Pressing its key again, Space, or clicking it casts.
- A button the squad cannot pay: dim with a red cost.
- The long sentence "Target: ..." and the "Confirm" button go away. A mouse player casts by clicking the
  target or the picked button.
- Key hint strip, right side, y 1052, 20 px: `A D  Target`, `Space  Cast`, `1-4  Ultimate`, `Esc  Back`.
  The new controls make W the same as A and S the same as D.

**Aiming an ultimate** (new with the new controls: a called ultimate waits for you to pick its target and
confirm). The three move buttons are replaced by one big button, 176 across, in the heavy button's
corner, with the ultimate's name, its key number and "Space" under it. The reticle and card outlines work
as for any move. The key strip reads `A D  Target`, `Space  Release`, `Esc  Cancel`.

### 5. Target marks
- The picked target: a reticle (a ring 96 across with two small arrows pointing in, red for enemies, green
  for allies) on the chest, snapping in over 0.12 s. The ground ring stays.
- Other units that could be picked: nothing but their ground ring. The brackets and big triangles go.
- "Hits everyone": a reticle on each.
- Picking an ally also outlines that hero's card in green, because the ally may be off screen.

### 6. Enemy plates (over each enemy)
From top to bottom, 136 wide, anchored above the head:
1. weakness icons 24 px, gap 4, centred (up to 4);
2. toughness bar 136 x 8, white, cut into blocks up to 10 layers, one smooth bar above that;
3. HP bar 136 x 10, red with the lagging trail we have;
4. status icons 24 px, at most 5 then "+2".
- No name over the model (the name is in the target plate, top right). Letters A, B for twins.
- A hero standing in front of the enemy pushes the plate up above the hero's head, never across it.
- Class icon 26 px to the left of the HP bar.
- BROKEN: the toughness bar turns orange and empty, the word "BROKEN" in place of the weakness icons.
- Plates never overlap each other, the turn order or the cards (today's gap rule, extended to those areas).

### 7. Target plate (top right)
- x 1488 to 1888, y 96, 400 x about 130. Name 28 px, class icon and type, HP numbers, toughness, status
  icons with turns left. Shows the picked or hovered unit. Fades 0.15 s.
- Above it (y 32): the wave pill "Wave 2 of 2" (200 x 44) and a pause button (44 x 44).

### 8. Boss bar (top centre, boss waves only)
- 880 wide (x 520 to 1400), y 28. Name and phase 30 px; HP 22 tall with the phase ticks; toughness 10
  under it; class icon at the left end, weakness icons left of the toughness bar.
- Telegraph (the boss announcing its big attack): one line under the bar at y 120, 34 px, "Flame Reaver
  is charging <move> at <hero>", the break meter 520 x 14 under it with "1,240 / 3,000". The marked hero's
  card gets the red tag, as now.
- When the boss bar is up, the move name banner moves to y 210.

### 9. Damage numbers, total damage, subtitles, banners
- Damage numbers: coloured by the element that hit (white while there are no elements). Normal 44 px,
  crit 68 px (today's). Numbers stay inside x 220 to 1700 and y 140 to 820, never over cards or buttons.
  At most 6 on one unit at once: the oldest fades early.
  A number follows its unit while the camera moves.
- A hit that breaks: "Weakness Break" in the breaker's element colour (today's), then the plate turns.
- Total damage: top right under the target plate (right edge 1888, y 300): "TOTAL DAMAGE" 22 px over the
  number 72 px with a gold streak. Appears from the second hit, holds 1.5 s, slides out to the right.
  It stays on screen during ultimates, as Star Rail's does.
- Subtitles: bottom centre, at most 900 wide, bottom edge 232 from the screen bottom with the display up,
  120 when it is hidden. 30 px text, speaker 24 px.
- Move name banner: top centre y 96, the move name only, underlined in the actor's side colour.
- Wave banner and boss warning stay as they are.

### 10. Elements, classes and combat types
Comes from `docs/plans/attributes.md`. Everything below is empty and takes no space until the data exists.
- Icons: one shape and one colour per element, so colour is never the only difference. Ten files under
  `assets/icons/elements/`, fifteen under `assets/icons/classes/`, two small marks for Physical and Magical.
  A missing picture draws a diamond with the first two letters. Colours: Fire red, Water blue, Earth brown,
  Wind green, Lightning violet, Ice pale cyan, Light gold, Dark deep purple, Cosmic pink, Arcane teal.
- While a move is picked, on every enemy it can target:
  - a weakness icon the move matches grows to 32 px with a white glow; the others drop to 40%;
  - the toughness blocks this move would remove blink (the move takes one layer per hit);
  - an arrow badge beside the class icon: green up arrow "x2" when the hero has the advantage, red down
    arrow "x0.5" when the hero is at a disadvantage, nothing at x1. It multiplies class and combat type;
    the target plate shows the two parts.
- A hero's card shows a small red arrow during the enemy's turn only if the attacker has the advantage.
- The display never works these out itself: the rules (`BattleSim`) get one question,
  "what would this move do to this target?", answering matching elements, layers removed and the
  multiplier. The attributes rules slice adds it.

### 11. What hides during an ultimate
Everything except: subtitles, the ultimate's own name card, its damage numbers and the total damage
counter. It comes back 0.25 s after the last blow, sliding in as at the start of a battle but faster.

### 12. Motion and sounds

| Moment | Motion | Sound |
|---|---|---|
| Hero's turn starts | buttons pop in one after another (today), card lifts | turn_start (today) |
| Move picked | button grows in 0.1 s, others shrink | new soft click `ui_select` |
| Target changed (A D) | reticle snaps in 0.12 s | new short tick `ui_tick` |
| Cast (Space) | button presses in, all three fade | `ui_confirm` (today) |
| Cannot pay | diamonds shake 0.2 s | new dull knock `ui_denied` |
| Ultimate ready | orb ring pulses, one light sweep | new chime `ult_ready`, once |
| Weakness break | toughness blocks fly apart 0.35 s, plate shakes | break sound (today) |
| Enemy's turn | buttons and key strip fade out; cards stay | none |

**Built (slice 8, 2026-12-27): every row.** The sounds are existing free files mapped in `content/audio/audio.tres`
(`ui_select`, `ui_tick`, `ui_denied`, `ult_ready`); times and sizes are in `content/presentation/battle_hud.tres`.
The orb pulse was slowed to once in 1.4 s (nothing faster than once a second) and the light sweep now runs once.
The toughness preview left over from slice 7 is built too: the blocks a move would remove blink, counted by
`BattleSim.matchup` ("layers") for a target that survives every hit.

- Nothing blinks faster than once a second. Large flashes keep going through `FlashLimiter` (at most
  3 a second, for players sensitive to flashing light); no new full-screen flash is added.

### 13. Small and odd window shapes
The project already scales the 1920 x 1080 layout to the window and gives extra width or height to the
screen instead of stretching it. Each piece is anchored to its own corner, so:
- wider than 16:9: corners move apart, nothing changes size;
- taller (4:3, 16:10): the arena gets more room above and below;
- small window (under 720 pixels high): the display switches to "compact": the key hint strip, move
  target line, action values and subtitle speaker name hide, and the smallest text gets bigger. The display
  as a whole is not scaled up, because five heroes would no longer fit. Threshold and text sizes in `battle_hud.tres`;
- smallest window: 960 x 540 (set as the window's minimum size).

**Built (slice 9, 2026-12-28).** Compact mode is `game/battle/compact_hud.gd`; a piece that should hide joins its
group before it enters the tree. The 960 x 540 minimum was already set by the menu (`game/main/window_fit.gd`).
The action buttons moved up 16 px so the key strip no longer covers the move target line. Text that is cut to
fit its box (`clip_text`) does not grow in compact mode.

## Slices, in build order

Each slice is one helper's job (about 40 to 60 steps). Cheapest big wins come first. **Start after the new
controls (Q E R, WASD, Space, 1 to 4) are joined into main**: they change the same files. The slices show
the keys from the data and never change what a key does.

Every slice ends the same way: `tools/check_magic_numbers.sh`, the named tests through `tools/heavy.sh`,
and short captures looked at one by one. A capture is
`tools/screenshot.sh <out.png> res://game/battle/battle.tscn 240`, with `--golden` for the golden battle,
`--autoplay=6` to get some turns in, `--encounter=five_enemies` for a crowded field,
`--enemylayers=1` for a nearly broken enemy, `--golden --bossmove=flame_reaver_heavy` for the boss, and
`CAPTURE_RES=1280x720` in front for a small window. Nothing in `game/battle/` works out a rule.

| # | Slice | Fixes | Files | How to check |
|---|---|---|---|---|
| 1 | **Clear the arena.** Faces-only turn list; target box to the top right; no names over heads; Confirm box and long sentence replaced by the key strip; nothing bottom-right on enemy turns; subtitles lower; boss warning moved off the boss bar; camera moved so no hero stands under the turn list | 1, 2, 4, 8, 10 | `turn_rail.gd`, `turn_entry.gd`, `target_plate.gd`, `unit_status.gd`, `battle_hud.gd` and `.tscn`, `battle.gd` (the hint text), `hud_config.gd`, `battle_hud.tres`, `boss_hud.gd`, `vfx.tres` (warning position), `battle_presentation.tres` (camera position) | tests `test_battle_hud.gd`, `test_battle_hud_text.gd`; captures: golden hero turn, enemy turn, boss warning |
| 2 | **One reticle and new enemy plates** (bars, spacing, status row, room for icons) | 3, 6 | `target_marks.gd`, `unit_status.gd`, `toughness_bar.gd`, `battle.gd` (`_update_target_marks`), config | `test_battle_hud_text.gd`; captures: five enemies, one layer left, a hit-all move |
| 3 | **Hero cards with the ultimate orb**, key badge, HP number, back-row and supporter chips | 5, 12 | `hero_card.gd`, `support_card.gd`, `trail_bar.gd`, config | `test_battle_hud.gd`; captures with 4 and 5 heroes, one ultimate ready |
| 4 | **Round move buttons and skill points**, cost preview, the aiming-an-ultimate button | 4, 7, 12 | `action_button.gd`, `skill_pips.gd`, `battle_hud.gd`, config | `test_hud_sounds.gd`, `test_battle_scene.gd` (heavy, run alone); captures: each move picked, an ally move (Liora's heavy), aiming |
| 5 | **Status icons** shared by cards, plates and target box, with a drawn icon per status kind | 13 | `status_chips.gd`, new `content/ui/status_icons.tres` and its class, `tools/validate_content.gd` | unit test for the "+2" overflow; capture mid-fight |
| 6 | **Top of the screen**: boss bar, telegraph line, move banner, wave pill, total damage with its caption and staying up in ultimates, number clamping | 9, 14 | `boss_hud.gd`, `battle.tscn`, `battle.gd` (`hide_hud`, numbers), `vfx.tres`, config | captures: boss, telegraph, mid-ultimate |
| 7 | **Elements and classes on screen** (only after the attributes rules slice): icons, weakness row, match highlight, toughness preview, advantage arrows | 7 | `unit_status.gd`, `boss_hud.gd`, `target_plate.gd`, `hero_card.gd`, `turn_entry.gd`, new `content/ui/attribute_icons.tres`; the question to `BattleSim` comes from the rules slice | unit test that a missing icon draws the letter diamond; captures with a matching and a non-matching move |
| 8 | **Motion and sounds** (the table in part 12) | polish | `battle_hud.gd`, the pieces above, `content/audio/audio.tres` | `test_hud_sounds.gd`; `tools/capture_clip.sh` of one turn |
| 9 | **Small windows**: compact mode and the 960 x 540 minimum | 11 | `battle_hud.gd`, `hud_config.gd`, the main window setup | captures at 960x540, 1280x720, 1024x768, 2560x1080 |

## Decided (choices made here; change any of them)

- Faces only in the turn list and on the cards; names live in the target box and the turn banner.
- Round move buttons as in Star Rail, replacing the three different outlines.
- The signature (weapon) move is key F, as the controls helper already set it.
- The battle camera may move a little so heroes are not under the turn list.
- The skill point cap stays 10; the diamonds are sized for it.
- The total damage counter stays up during ultimates, as in Star Rail.
- A small window hides secondary text and raises the smallest font; it does not scale the display up,
  because five heroes would no longer fit.
- The window can't be made smaller than 960 x 540.

## Questions only the owner can answer

1. Should your heroes' names also show on their bottom cards? Star Rail shows faces only, and that is what
   is planned. Cost of names: cards grow about 24 px taller.
2. Element icons: may we use Star Rail's own icons for the elements it shares with us (Fire, Ice,
   Lightning, Wind) and free icons for the other six? If you don't answer, the helper does exactly that.
