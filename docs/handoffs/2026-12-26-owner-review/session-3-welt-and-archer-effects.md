# Session 3: Welt's effects and Archer's constructs

> **Read this first.** Session 3 stopped on the afternoon of 26 December because the owner is moving to one coordinating session. One stretch of Welt's ultimate is rebuilt, Archer has his own sword world, and the rest is open. Read "Where it stands" and "What is left, in order", then carry on in `~/gameboy-work/helper-3`.

## Where it stands

| Job | State |
|---|---|
| 1. Comparison pictures | 3 of 8 moves done: Archer's ultimate, Welt's ultimate, Welt's basic. For the other 5 the real-game moments are picked, and our side still has to be filmed |
| 2. Archer's constructs | Archer's own sword world is in his ultimate: a blue dome opens onto orange storm clouds, gears and dark planted swords. Shirou's version is unchanged. The bow, spiral arrow, swords and gears are found and identified, but none is a game model yet |
| 3. Welt's ultimate | The fall into the black hole and the white flash are rebuilt. The dragged enemy and the other differences are open |
| 4. The other moves | Not started |

No move is finished by the rule at the bottom of this page.

**Tests so far:** 7 tests for Welt's change and 52 for Archer's passed, and the check of all game data found 0 problems in 1,012 files. The full test set (`tools/verify.sh`) has not been run on this work.

## Where everything is

- **Comparison pictures:** `F:\Projects\gameboy\reports\welt_archer_compare\` (on this PC only, not in git). Each picture has a list of differences next to it, biggest first. `welt_ultimate_dive.png` shows the rebuilt fall and `archer_ultimate_world.png` the new sword world. `welt_ultimate.png` and `archer_ultimate.png` show the state before any change.
- **Scripts in that folder:** `film.sh` films whole moves, `stretch.sh` films part of a move, `strip.py` lays a film out as one sheet, `compose.py` builds a comparison picture from `raw/<hero>_<move>/moments.json`. In the five unfinished files, `our` and `our_start` are still empty.
- **Real footage of every move:** `inbox/archer/references/` and `inbox/welt/references/`. `SOURCES.md` in each says which seconds hold which move and which clips run at normal speed.
- **Archer's real effect files:** `inbox/archer/hsr_effects/`, about 930 files. Star Rail updated on 23 December and most of his files moved inside the game, so the export tool can't find them any more. These copies came back from this repo's own history (the commit before `281b0777`).
- **Weapon scripts and an outline picture of every weapon:** `inbox/archer/hsr_effects/weapon_work/`.

## What was learned

- **The film tool's clock was wrong, and is fixed.** When it kept only every second or third picture, its seconds ran up to twice as fast as the game. The "OURS" seconds printed on the three older comparison pictures are too high: halve them for `welt_basic.png`, take two thirds for the two ultimates. Any older claim that one of our moves is slow, if it came from such a film, needs a fresh look.
- **Why Welt's fall was black:** the effects stood 14 to 30 metres from the camera, behind a black wall at 14 metres. Anything new in that part of his ultimate has to be nearer than the wall.
- **Why his flash was grey:** once an ultimate starts hitting, the flash limiter (`game/battle/flash_limiter.gd`) keeps the one big flash for the last hit and shows any other at half strength. The white-out now asks for that kept flash with `flash_finisher = true`. The safety gap between flashes and the limiter itself are unchanged.
- **Which weapon is which** in `Avatar_Archer_00_Model_Others.fbx`: `Weapon1` is the twin blades, `Weapon2` is the bow with its string, `Weapon3` is the spiral sword he fires as an arrow. `Sword_01` to `Sword_06` and two gears are separate files. The spiral sword hasn't been compared with the footage in colour yet.
- **Some helpers refuse this work.** Two Sonnet helpers declined to copy Star Rail's look or files, and one export helper did the same. The refusal came from the model, not from a blocked permission. Two others did the work when the brief said at the top that this is a private project where the owner wants Star Rail matched.

## What is left, in order

1. **Film the short moves and finish the five pictures:** Archer's basic, light and heavy, Welt's light and heavy. Film Welt's basic again too. `film.sh welt:light:130:3 archer:heavy:216:3 welt:heavy:150:3 archer:basic:130:3 archer:light:130:3 welt:basic:120:3` does all six, one at a time. Archer's light needs two pictures, because it is compared with both his bow shot and his follow-up attack.
2. **Turn Archer's weapons into game models:** bow, spiral arrow, six swords, gears. Start from `weapon_work/`. Blender never got a turn on 26 December; `fbx_shapes.py` reads the files without Blender and could be taken further.
3. **Archer's ultimate:** the enemy stands in front of Archer in the low far shot, the arena's pillars show for a moment while the world opens, the dome is whiter than Star Rail's deep blue, the smoke behind his face is too bright, and the gears are too sharp. The planted swords still use our older models; the list to swap is `sword_meshes` in `content/presentation/stage_sets/archer_unlimited_blade_works.tscn`. The old red ground cracks and gold light still play at the hits. Replace the old gold swords (`archer_ult_volley`, `archer_ult_great`, `archer_ult_frame` in `content/presentation/fx_schedules/archer_ultimate.tres`) with the real sequence: big see-through blue-white swords flying in formation, the arm sweep with swords passing him, blue sword rain, black-and-white flash, orange fireball with flying rock.
4. **Archer's heavy:** black bow drawn overhead, red spiral sword as the arrow, red flare, then blue with lightning, a thick white-blue beam, blue rings, a white ball, an orange dome explosion. Ours fires three clusters of red shards.
5. **The rest of Welt's ultimate:** the enemy dragged across the lower right during the black hole, a flame-shaped fire instead of a round ball, a ragged edge on the slash, a dark arena instead of a purple one, and the hand-on-face shot as a dark silhouette. The full lists are in `welt_ultimate.md` and `welt_ultimate_dive.md`.
6. **Welt's basic, light and heavy, then Archer's basic and light.**
   - Welt's basic: a much bigger, tilted magenta ring and a screen blur at the hit. No visible ball in flight.
   - Welt's light: each hit is a white-violet ring burst with long thin blades of light crossing in an X, which turn dark and shatter.
   - Welt's heavy: a large flat dark-crimson round field on the ground, black in the middle, with a honeycomb net and a ring of bright pink dashes. The only footage is the version he uses while walking around, so take the look from it and not the exact timing.
   - Archer's basic: two wide crescent cuts, white with cyan edges, a final cyan X, then he leaps back.
7. **Checks:** a reviewer who sees the reference looks at every finished move, and the full test set runs before the work is called done.

## Open questions for the owner

1. **Shirou's design text.** The owner asked for Archer to be checked against it, because it compares how the two heroes' moves and sword worlds should differ. The link still opens without the text. It has to be pasted into a file in `pipeline/shirou/briefs/`. Until then Archer is matched to Star Rail alone.
2. **Madara.** The owner's first message to session 3 mentioned Madara's kit. Session 1 was already building it, so session 3 left him alone. The owner hasn't confirmed that.

---

# The original job sheet

Both heroes come from Honkai: Star Rail, so there is a right answer for how their moves look. Compare each move with the real footage and close the gaps. Read `README.md` in this folder first. Their kits, damage and body movement stay as they are.

**Prompt that started it:** `Read docs/handoffs/2026-12-26-owner-review/README.md and session-3-welt-and-archer-effects.md in full and do session 3. Work in ~/gameboy-work/helper-3. Start with the comparison pictures and show me those first.`

A construct is a weapon Archer makes out of light: his bow, his arrows, the twin blades and the field of swords in his ultimate.

## References that are already here

- Welt's ultimate: `inbox/downloaded welt assets/Gameboy Welt Ultimate demo.mp4`, with a second-by-second list in `docs/plans/welt-ultimate-demo-match.md`.
- Stills from the real game: `reports/hsr_ref/welt/` and `reports/hsr_ref/archer/` in the main folder (not in git; read `reports/hsr_ref/NOTES.md`).
- Welt's own effect pictures and shapes: `assets/effects/welt/`. Archer's exported files: `inbox/archer/hsr_export/`.
- The `hsr-export` skill can fetch more from the game files on this PC. The owner's rule is to use Star Rail's assets wherever possible.
- What was tried before: `docs/plans/hsr-ultimate-effects.md` and `docs/plans/welt-polish.md`.

## Jobs, in order

1. **Comparison first.** For each of the eight moves (basic, light, heavy and ultimate of both heroes), one picture with the real game above and ours below, at the same moments. Under it, a list of differences sorted by how much they show. Where no footage of a move is on disk, find some. **Done when** the owner has the folder's full `F:\` path.
2. **Archer's constructs.** The shape, colour and glow of the bow, the arrows, the twin blades and the swords in the field, how they appear and how they vanish. Shirou uses the same twin blades and sword field; improve the shared files and don't touch Shirou's moves.
3. **Welt's ultimate.** Three gaps are already known: the dive into the black hole is almost black, the flash after it is flat grey, and no enemy is dragged across the screen. The grey is probably the limit on bright flashes, which protects people with photosensitive epilepsy. That limit stays; find a look that works inside it.
4. **Welt's basic, light and heavy,** then Archer's other moves, in the order of the lists from job 1.

**A move is done when** its new comparison picture has been checked by a reviewer who saw the reference, and what still differs is written under it.

## Don't touch

Madara's effects, shared effect files used by all heroes (ask session 2), and the damage numbers.
