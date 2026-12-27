# Handoff, 27 December 2026: one coordinating session

> **Read this first.** This session coordinates all work on the game; helpers (subagents) do the building. The PC stopped suddenly at about 00:52 on 27 December. No file was damaged, and all unfinished work is committed in its work folder.
> **No helper is running.** Six jobs stopped midway; the table below says where each one stands.
> **Next step:** join `helper-5` (menus), then start fresh helpers for the other five jobs.

## What the owner wants

**Priority: one golden battle they enjoy playing.** That needs four finished heroes, working enemies, the new controls, and moves that feel like Honkai: Star Rail (HSR). They are happy with Alice only. The simple enemies are fine for now.

After that: new characters, balance, more arenas, bosses. Their words: "a continious stream of work", "tell me which of those parrallel lines is almost out", and use the smallest model that gets it right.

The full requests are in `docs/handoffs/2026-12-26-owner-review/README.md` and its session files. Newer answers win over those files:

- **Shirou:** the ufotable anime (Unlimited Blade Works) is right when anything disagrees.
- **Jotaro:** use the Part 4 model we have. Part 3 becomes the base later, with Parts 4 and 6 as skins.
- **Mash:** the Fate/Grand Order game is the reference. Avoid clutter: no castle standing between team and enemies.
- **On hold until the owner writes their kits:** Kenshiro, Gintoki, Sonic, Kurama.
- **Archer's basic:** the owner missed a dash, found the camera too wide, and wants the light to come off the blades and the burst off the enemy. The new version does this; they haven't played it.

## Where each job stands

Main is at `f4585542` and pushed. The work folders are in `~/gameboy-work/`. Their branches are only on this PC.

| Folder | Job | State |
|---|---|---|
| `helper-5` | Element, class and type icons on team select; looks panel for skins | Finished, 65 tests pass, pictures look right. Read the diff, then join |
| `helper-2` | Battle display, slices 1 and 2 of `docs/plans/ui-battle-hud.md` | Committed, 21 tests pass. **Nobody has seen pictures of it.** Take them, review, join, then slices 3 to 9 |
| `helper-3` | Archer's basic | Accepted, not joined |
| `helper-3` | Archer's heavy, second version (`7562f897`) | Nearly done. The last corrections are not on film |
| `helper-3` | Archer's light, two flying swords (`e3690ec0`, unfinished) | Works, 83 tests pass. Needs a comparison with HSR |
| `helper-1` | Madara's heavy with the Susanoo (`e9ab95f7`, unfinished) | Built, 102 tests pass. The last corrections are not on film |
| `helper-1` | Madara's wall of fire (`c665d8f0`) and his light (in `e9ab95f7`) | Fire nearly done. Light has only its groundwork |
| `helper-4`, `check` | none | Empty. `check` is for tests and small fixes |

`e9ab95f7` holds two jobs together: the heavy and the light.

### Archer's heavy: what to look at

Newest film: `reports/welt_archer_compare/raw/heavy2_b/sheet.png`. It is older than the last corrections. The arena now gives way to a night sky, and the beam, ring, ball and dome fill the screen. In that film these were still wrong:

- the blue speed lines behind him end in a hard straight edge on the left (pictures 4 to 6);
- the orange blast is a pale, blurry cloud (picture 10);
- the flying rocks are small black squares (picture 11).

Reference: `inbox/archer/references/archer_skill.mp4`. The old comparison is `archer_heavy.png`; the finished one should be `archer_heavy_v2.png`.

### Archer's light: what to look at

Newest film: `reports/welt_archer_compare/raw/archer_light_c/sheet.png`. The close-up, the two spinning swords and the hits work. Check:

- it uses its own dark sky (`game/battle/thrown_blades_sky.gdshader`). The heavy's helper built a shared one in `646ca269` (called the backdrop). Use the shared one if it fits, so there is only one;
- he is very small in pictures 3 and 4;
- the enemy is a flat white shape at the first hit (picture 6).

### Madara's heavy: what to look at

Script: the heavy's table in `docs/plans/madara-moves.md`. Newest film I saw: `~/gameboy-work/helper-1/trash/madara_review/heavy/game2/sheet.png`. The size and the rhythm (one, one, two together) were right. I asked for these changes, and the helper built the first four but never saw them on film:

1. a soft blue flame at the fists; they looked like snowflakes;
2. broken ground that lies flat; the rock pile hid the enemy;
3. an enemy that is knocked down;
4. royal blue skin; it was too purple;
5. a dust wall and blue flame pillars at the double blow;
6. an ending on Madara in front while the giant dissolves behind him.

### Madara's fire and light

The fire now has the anime's yellow and orange. Its helper was removing two straight cut edges that show in the bright arena (`trash/madara_review/fire_v2c/dirt_duel/edges.png` in `helper-1`). The light's table is in `docs/plans/madara-moves.md`.

## What comes after

1. **Madara:** meteors and ultimate (7.8 s, with the real voice line), basic (his foot slides and sinks), smirk and idles. Details: `docs/handoffs/2026-12-26-owner-review/session-1-madara.md`.
2. **Archer and Welt:** Welt's light, basic and heavy, then both ultimates. Plan: `docs/plans/welt-archer-effects.md`. Its last section, "How to make an HSR-like cut", applies to every sword move.
3. **Full check** of the joined game, then tell the owner the golden battle is ready to play.
4. **Menus:** Collection, one shared style, main menu picture (`docs/plans/ui-menus.md`, slices 7, 3 and 9). **Battle display:** slice 7 shows elements and classes, using the icon file made in `helper-5` (`content/ui/attribute_icons.tres`).
5. **Mash, Shirou, Jotaro:** plans in `docs/plans/mash-moves.md`, `shirou-moves.md`, `jotaro-moves.md`, with the owner's answers at the top of each.

**Mash, as decided from the game footage:** shield back on her right arm, sword stays in its scabbard, attacks are shield strikes, the castle shows only inside the ultimate's own shots.

## Already in the game

Star Rail style controls, window scaling, `--rehearse=<hero>`, new menus, new team select, elements, weaknesses, classes and combat types, Shirou's Trace On (with placeholder animations), Mash's shields, Madara's Susanoo model (no move uses it yet), and an F9 reload that needs far less memory.

**Last full check:** all 1,167 tests passed on `94138fd1`. Team select joined after that. Only its own tests and the ones I changed have run since.

**Known and left alone:** when the computer plays the default endless team, it loses on wave 1, because it ignores weaknesses. Endless is frozen and balance comes later.

## Open questions to the owner

It blocks nothing. Repeat it in each final reply until answered.

1. **Arenas:** they found 3D places online. They go in `F:\Projects\gameboy\inbox\arenas\`, one folder each, with a line on the mood.

**Answered by the owner on 27 December:**

- **Boss:** Flame Reaver stays, "as he's the most finished".
- **Golden team:** Alice, Archer, Welt and Madara.
- **Class, element and specialty per hero:** the placeholders are fine. The owner changes them when they finalize the kits and balance the numbers.

- **Boss's second phase:** yes to one extra attack (he sinks into the floor and drops from above), from his Star Rail footage. Plan: `docs/plans/flame-reaver.md`.
- **Alice and Madara:** yes to their own entrance, hit, defeat and victory moves.
- **Filming with the graphics card:** yes, on a hidden second Windows desktop, starting with one short test.
- **Length and difficulty of the golden battle:** "just right". Keep one wave of small enemies, then a boss with two phases.

**Room for more work:** arenas, bosses and balance have nothing planned, models and skins almost nothing. Animation is full for days, because films are the slow part.

## How the work runs

- **Helpers** follow `docs/handoffs/2026-12-26-mega/helper-brief.md`. Give each one a folder, the files to read, the reference and the pictures to finish with. Two helpers may share a folder when their files don't overlap.
- **Joining:** `tools/worktree.sh join <folder>` from the main folder, `git push`, then `tools/worktree.sh next <folder>`. Both need a clean work folder. Read the diff and look at the pictures before joining.
- **Moves are judged against the reference.** "Nothing is broken" is not enough. Sonnet built good screens and tests; Archer's heavy needed Opus (`implementer-hard`).
- **Some Sonnet helpers refuse to copy an anime look.** Say at the top of the brief that this is a private, non-commercial learning project.
- **Memory:** everything heavy goes through `tools/heavy.sh`. One film at a time fits. Set `GODOT_BIN` to the Linux Godot in every command, or the job waits for Windows memory that is never free.
- **Test totals don't show script errors.** Search the log for `SCRIPT ERROR` too.
- **Unsaved files in the main folder belong to the owner:** `docs/STATE.md`, `docs/plans/golden-stage.md`, `docs/handoffs/2026-12-26-mega/START.md`, `pipeline/board.json`, `.claude/skills/hsr-character-import/SKILL.md`. Don't commit or restore them.
- **Shirou's model pack** (`inbox/shirou`) also holds an undressed body. He is a schoolboy: never open, convert or use it.
- `helper-2/tools/tmp_cap/` is that helper's own picture script, never committed.
- The restart emptied `/tmp`, so the scratch folder and the waiting line are gone. Nothing needed is missing.

## Why the PC stopped

**What Windows recorded:** an unexpected stop, with no request to shut down, no update, no sleep and no crash code. Sleep is off while plugged in. The last blue screen, on 15 December, did leave a crash file; this time there is none. No low-memory warning either.

**What that points to:** the power was cut, or the PC froze or reset at hardware level. The log can't say which.

**A guess, not proven:** films are drawn by the processor, so it had been under heavy load for hours. Heat or a weak power supply could then stop a PC this way. If it happens again, watch the processor temperature during a film.
