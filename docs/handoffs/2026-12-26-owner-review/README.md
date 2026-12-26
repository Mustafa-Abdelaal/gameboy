# Handoff after the owner's review of 26 December 2026

> **Read this first.** The owner looked at the night's work and rejected most of it. This page holds the rules that follow from that, the criticism per hero, and what is locked. Then read the one job sheet you were given: `session-1-madara.md`, `session-2-systems-and-menus.md`, `session-3-welt-and-archer-effects.md` or `session-4-faces-and-references.md`.

> **Update, 26 December, afternoon.** The owner is moving to one session that coordinates everything, because several sessions side by side still crash the PC sometimes. `session-1-madara.md` and `session-3-welt-and-archer-effects.md` now say what was done for Madara, Welt and Archer and what is left. The job sheets of sessions 2 and 4 are unchanged, so check their folders for progress.

## For the coordinating session

- **Memory is the limit.** The PC crashed around 14:58 on 26 December. Two sessions had three films loading, and about 1 GB of downloaded video sat in `/tmp`, which is held in memory. That is the likely cause, not a proven one. `tools/heavy.sh` makes heavy commands wait in line, but it doesn't see `/tmp` filling up. Keep big files out of `/tmp`.
- **The waiting line is slow when it is full.** Films, tests, imports and Blender from two sessions left some jobs waiting 15 minutes or more. Do reading, writing and data edits in between.
- **Unfinished work sits in the helper folders** `~/gameboy-work/helper-1` to `helper-4`. Look at `git status` and `git log main..HEAD` in each before giving it new work.
- **The film tool's clock is fixed.** Seconds printed on older film strips that skipped pictures can be up to twice too high. Details are in the session 3 file.

This replaces the queue in `docs/handoffs/2026-12-26-mega/START.md`. That folder is still useful for how the tools work and for the memory rules. Its lists of moves to build no longer count.

## Rules for every session

1. **Don't design a kit.** A kit is a hero's set of moves. The owner writes it. In their words: "DO NOT INVEST INTO ANY ANIMATION I HAVEN'T APPROVED OR WRITTEN MYSELF."
2. **No spec means placeholders only.** A placeholder is a borrowed, plain move that lets the hero stand in a battle. Don't polish it, film it for looks or make effects for it.
3. **If you can't read the owner's design, stop.** Say in your first message that this hero is locked and why. Build nothing for them.
4. **Match the reference.** A hero from an existing series has an existing look. "You CANNOT just make it up." This covers the body, face, weapons, effects, summoned creatures and voice.
5. **Where to look for a match, in this order:** the owner's files in `inbox/` and the pictures inside their spec, then online, then build it yourself to match the pictures.
6. **Collect the reference before you build,** and save it in `inbox/<hero>/`.
7. **Every review puts our picture next to the reference** and lists the differences. A picture with nothing broken in it still fails when it doesn't look like the character. The reviewer gets the reference pictures in its brief.
8. **Follow the spec line by line.** If something in it can't be done, or two parts disagree, tell the owner. Don't quietly build something else and list it under "missing".
9. **Silence is not approval** for a kit or an animation.

Rule 7 changes how the `visual-qa` helper is used. It only looks for broken things, which is how Kenshiro's faces passed.

## What is locked and what is open

| Hero | Owner's spec | What may be done now |
|---|---|---|
| Madara | Yes, `pipeline/madara/briefs/Madara_design.md` plus 37 pictures | Finish his Susanoo, fire and meteors, then rebuild his moves (session 1). The owner's newest decisions are in that file |
| Welt, Archer | They exist in Honkai: Star Rail, footage is on disk | Make their effects match (session 3) |
| Kenshiro | No kit | His face and body look only (session 4). Moves locked |
| Shirou | A kit exists but can't be read | Moves locked |
| Mash | No kit | Moves and ultimate locked |
| Jotaro | No kit | Moves locked |
| Sonic, the dragons | No kit | Locked |

**Shirou's link.** `https://chatgpt.com/s/t_6b2ee9c4019081919a201e6f3d675f4b` was read three times on 26 December with a method that does work on Madara's link. The page arrives without any text of the answer in it. The owner has to paste the text into a file in `pipeline/shirou/briefs/`. The file `Shirou_moves.md` in that folder is a plan Claude made up. Don't build from it.

The locked heroes keep what they have today as placeholders. Nothing needs to be removed.

## What the owner said, hero by hero

### Madara

| Part | The owner's words | What went wrong |
|---|---|---|
| Voice | "Acceptable", but the ultimate's "what about a second meteor" "lacks any dread or weight", "it sounds like AI voice" | That line really was made by the voice model. 11 of his 13 lines are real recordings; this one and his defeat line are not |
| Light | "Unacceptable." Hand signs first, then he throws his head back and blows a fire "so great it looks a tsunami". Ours is "an intern ninja's fire" | The spec asks for both hands and one wall of fire. Built: a one-hand sign and three small bursts |
| Heavy | "Looks NOTHING like his susanno." The blows "are supposed to be some of the hardest hitting in the verse" and "have no weight" | An earlier session chose to invent an ember-red armoured giant, the "Ashen Warden", in place of the blue Susanoo. The owner was asked about it in a file and never answered; it was built anyway |
| Ultimate | "NOTHING like my spec, meteors look low res and cartoonish, nothing has weight and there's not even a scene with the camera panning out to feel the dread" | Two small, blocky meteors with lava cracks. The camera never pulls far back |

The spec's reference pictures were lost when its text was copied on 25 December. They are now in `inbox/madara/spec_pictures/`.

### Mash

- Her basic, light and heavy look like the same attack with slightly different effects, and the same attack as Shirou's.
- Her ultimate "is BAD". She doesn't say "Lord Camelot", and you can't see the castle or what she is doing.
- The line file exists (`assets/audio/mash/voice/mash_lord_camelot.wav`) and the ultimate has a cue for it, on the frame of the shield slam. Why it isn't heard has not been looked into. Whoever builds her real ultimate checks this first.

### Shirou

- "Nothing like I asked." The four moves came from Claude's own plan because the link couldn't be read. The owner should have been told that his work was locked.

### Kenshiro

- His faces "look like SHIT": "he looks like a monkey with how his face is stretched forward and his mouth open in a stupid way".
- The review that called them good "is fucking broken".

### Jotaro

- No approved kit. His moves are borrowed ones where Star Platinum does the hitting.

### Welt, Archer and everyone else

- "Same goes for Welt's effects, Archer's constructs and more. Anything that has existing visuals you MUST match those expected visuals."

## What was built that night and still stands

- The heroes that were still English speak Japanese, mostly real recordings, with English subtitles. Shirou, Kenshiro and Jotaro have no voice yet.
- Short lines at battle start, turn start, ultimate ready, healed and victory. The owner hasn't said yet whether heroes talk too much.
- Music for the boss's second phase.
- A look switcher on team select and in the Collection screen, and recoloured looks that share the main look's moves.
- A second fighter can stand beside a hero and hit for them. Any future kit with a summon can use it.
- Kenshiro, Jotaro with Star Platinum, and Shirou stand in the game as models.
- The full list, with every fault known at the time, is in `docs/handoffs/2026-12-26-mega/night-log.md`.

**Tests:** every test has passed on the night's last version, but not in one run. The last full check ran out of time. The cause is known and is job 2 of session 2.

## How the four sessions stay out of each other's way

| Session | Its folder | It owns |
|---|---|---|
| 1 Madara | `~/gameboy-work/helper-1` | Everything named `madara` |
| 2 Systems and menus | `~/gameboy-work/helper-2` | `game/`, the shared tools in `tools/`, the tests, the shared list files |
| 3 Welt and Archer effects | `~/gameboy-work/helper-3` | Everything named `welt` or `archer` |
| 4 Faces and references | `~/gameboy-work/helper-4` | `kenshiro`, new reference folders in `inbox/` |

A session that hands work to helpers gives them turns in its own folder.

1. **Start** by running `tools/worktree.sh next helper-N` in the main folder. It brings your folder up to date. Then work only in your folder, with the Linux Godot: `export GODOT_BIN=~/.local/opt/godot/Godot_v4.8-stable_linux.x86_64`.
2. **Join after every finished item**, and at least every few hours: commit in your folder, then run `tools/worktree.sh join helper-N` in the main folder, then push. Small joins rarely clash. If another session is joining, wait a minute.
3. **Shared list files** are `content/audio/audio.tres`, `content/audio/subtitles.tres`, `content/presentation/face_expressions.tres`, `content/presentation/camera/camera_rig.tres` and `docs/assets.md`. Add or change only your own hero's rows. If a join clashes there, keep both sides.
4. **Need a change in a shared tool or in `game/`?** Sessions 1, 3 and 4 make it only when it blocks them, as a separate small commit, and join it straight away.
5. **Memory:** every film, test, import and Blender run goes through `tools/heavy.sh`, which makes sessions wait in line. One film needs about 4.2 GB, so only one can run at a time on this PC. Collect references, model, write and read while you wait.
6. **Never commit the owner's unsaved files** in the main folder: `docs/STATE.md`, `docs/plans/golden-stage.md`, `docs/handoffs/2026-12-26-mega/START.md`, `pipeline/board.json` and `.claude/skills/hsr-character-import/SKILL.md`. Never run `git merge`, `reset`, `stash`, `restore` or `checkout <file>` in the main folder yourself.
7. **`inbox/` is one shared folder and is not in git.** Add new files there, never change or delete what's in it.

## How to read a shared ChatGPT answer

The visible page says "This response couldn't load" even when the text is there. Open the link with a windowless Edge and a blank profile, save the page (`--headless=new --dump-dom`), and look for a hidden `<input>` that holds the whole answer. Pictures sit in the largest `<script>`, under `componentResults`, each with the search words that say what it shows. If neither is there, the link is unreadable: rule 3 applies.
