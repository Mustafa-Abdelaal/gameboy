# Handoff: how to give a new character their moves (2026-12-24)

> **Read this first.** A strong AI model writes each move as a plan, and Haiku (a small, cheap AI model) builds it.
> Start with `tools/anim/ready_check.sh <id> --moves`, then follow "The route" below.
> `<id>` is the character's folder name, for example `alice`.

## Words used here

- **Move:** what a character does on their turn: basic, light, heavy, or ultimate (the big one with its own camera work).
- **Skill:** a written instruction file that an AI session follows. They live in `.claude/skills/`.
- **Form:** the written plan of one move, a text file in `pipeline/<id>/forms/`. For an ultimate it is called a **shot card**.
- **Film strip:** one picture made of many frames of the move, filmed in the real battle without opening a window.
- **Commit:** saving a set of changed files in git, the tool that keeps the project's history.

## The route

1. **Bring the model in** (the 3D character). Use the skill `character-pipeline`, or `hsr-character-import` for a
   Honkai: Star Rail hero.
2. **Ask what is missing:** `tools/anim/ready_check.sh <id> --moves`. Each missing line says how to fix it. Two common ones:
   - no idle (the pose they stand in between moves): `tools/pipeline.sh idle <id>`
   - no settings file (choices such as which hand acts): `tools/pipeline.sh hero <id>`. It writes `pipeline/<id>/hero.json`
     with guesses; check them.
3. **A strong model (Opus) writes the plan** from the owner's words, with the skill `describe-move`.
4. **If the plan needs something the game lacks** (a prop, an effect or a camera angle), a strong model builds that first.
   See "Build what is missing" in `describe-move`.
5. **Haiku builds the move:** a fresh `implementer` agent (a helper session that writes things) on model `haiku`, with the
   skill `animate-moves`. It is one command: `tools/anim/move.sh <id> build <form>`. Use the brief below.
6. **Somebody looks at the film strip** and compares it with what the owner asked for.
7. **Commit** the changed files by name.

**Ultimates** differ in steps 3 and 5: the strong model writes a shot card (`describe-move` points to how), and Haiku uses
the skill `animate-ultimate`. It runs `tools/ult/ult.sh <id> <step>` four times, with the step `card` (checks the shot
card), `body` (makes the body's animation), `wire` (puts it into the game) and `watch` (films it).

## The brief for the Haiku agent (copy it)

> Repo: /mnt/f/Projects/gameboy. Build the move from `<form path>` (character id: `<id>`) from start to finish. Read
> `.claude/skills/animate-moves/SKILL.md` and follow it step by step, reading the reference files only when a step says so.
> Never read docs/archive/. Don't commit. Before each command that starts Godot (the game engine) run `free -m`: start it
> only when at least 5000 MB is available. One command at a time. Report the table row the skill asks for, the picture
> paths, every STOP line word for word, how many fix rounds, and every place where the skill was unclear.

For an ultimate, give the shot card as the form path and name `.claude/skills/animate-ultimate/SKILL.md` instead.

## Who builds what, and what is proven

**Haiku builds. Opus writes the plans and repairs the tools.** Haiku alone has built:

| Move | How it went |
|---|---|
| Phainon's heavy, "Skyfall" | third try; the first two stopped at faults in the tools and the plan |
| Gintoki's light, "Vanish Cut" | first build, after a crash in the ready check was repaired |
| Gintoki's ultimate, "White Demon" | second try |
| Alice's buff (a move that helps an ally) | first try; the game has no place for a buff yet |
| Alice's ultimate, light, heavy and basic, again, in a copy of the project | first try each; the files came out the same or nearly the same |

**A hero nobody had prepared:** a trial in a copy with Mydei found 18 gaps. All were closed in the commit whose message
starts "A trial with an unprepared hero" (`b06efb0c`).

**The trial's result: passed.** A fresh Haiku then built Mydei's punch ("walks up calmly, cracks his knuckles, one punch") in a
clean copy, from only the written plan and `hero.json`: first build, no correction, and the film check in the real battle says
PASS. One attempt before it stopped at the ready check, because the skill did not yet allow Haiku to measure a new hero's body
(`tools/anim/move.sh <id> reindex`); now it does. Mydei in the real game still has the old punch. The plan is saved as
`pipeline/mydei/forms/Mydei_Basic_ColdPunch.form.md`, a good example for a calm fist fighter. To put the punch into the game,
let Haiku build that plan in the real project.

## Testing safely in a copy

- Make or refresh a copy of the project: `tools/anim/copy_project.sh [folder]`. Without a folder it uses
  `/mnt/f/Projects/gameboy-build-copy`. Refreshing throws away everything changed in the copy.
- Inside the copy, remove a finished move so it can be built again: `python3 tools/anim/_test/take_out.py <id> <Name>`
  (`<Name>` is the move's name in its form). It refuses to run in the real project.
- Two copies are still on disk: `/mnt/f/Projects/gameboy-build-copy` and `/mnt/f/Projects/gameboy-alice-copy`. Both can be
  deleted at any time.

## Known open points

- Nobody has yet gone from a raw new model file all the way to its first move in one run.
- No person has heard the new sounds: Alice's boop, chime and seal stamp, and Mydei's knuckle crack.
- Phainon's right foot slides about 0.45 m while they lift the sword.
- Gintoki's ultimate: stones hide them at the moment of the blow, and the dust of their dash is flat grey. That dust is a
  shared effect, `content/presentation/fx_presets/dust_puff.tres`, so a change shows elsewhere too.
- Gintoki's light: hair and shade partly cover their eyes.
- Alice's heavy against several enemies: some health bars float at the picture's edge.
- The overview of which hero has which animation, `pipeline/board.json`, is out of date for most heroes.
  `tools/pipeline.sh board` refreshes it.
- La Signora, Sonic, Kenshiro, Raiden Shogun and Raiden Mei still have no usable idle. Run `tools/pipeline.sh idle <id>`
  with `lasignora`, `sonic`, `kenshiro`, `raiden_shogun`, `raiden_mei`.

## Questions still waiting for the owner (none blocks work)

1. Alice's light shows the full-screen white drawing with black speed lines on its last hit, every time. Keep it, or save
   it for heavies?
2. Alice's heavy lasts almost 7 seconds every time. Play the joke in full the first time in a battle and a shorter cut
   after that?
3. The old skill `animate-character` (makes one single animation, not a whole move): retire it, or keep it?
