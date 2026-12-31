# Start here (for the owner, on the Windows PC)

Summary: the first playable battle (milestone M1) is built and its checks pass on Linux. Clone
it, point the tools at your Godot.exe, run one check, then press F5 and fight.

## 1. Get Godot
Download **Godot 4.8-stable, standard build (not .NET)**, Windows 64-bit, from
https://godotengine.org/download/archive/4.8-stable/ and unzip it into `F:\DevTools\Godot\`.
Use exactly 4.8-stable so everyone's files match.

## 2. Clone the repo (inside WSL2 Ubuntu)
```bash
cd /mnt/f/Projects
git clone <repo url> gameboy
cd gameboy
```
The GitHub repo is named `gameboy`, so the folder is `/mnt/f/Projects/gameboy`. The game's
title inside Godot stays "Untitled Roguelike RPG".

## 3. Tell the tools where Godot is
Add this line to `~/.bashrc` (adjust the file name to what you unzipped), then open a new terminal:
```bash
export GODOT_BIN="/mnt/f/DevTools/Godot/Godot_v4.8-stable_win64_console.exe"
```
Point it at the **console** build, `Godot_v4.8-stable_win64_console.exe` (it ships in the same
zip, next to the plain `Godot_v4.8-stable_win64.exe`). The plain exe may not send its output
back to WSL, and `tools/verify.sh` reads that output to spot errors, so with the plain exe a
broken script could pass unnoticed. `tools/godot.sh` prints a warning if `GODOT_BIN` is a
`.exe` without "console" in its name.

`tools/godot.sh` sees it is a `.exe` running under WSL and converts the project path to a
Windows path for you.

If a check times out, the `timeout` command in WSL stops only the WSL side and may leave
Godot running on Windows. To check and stop it from WSL:
```bash
tasklist.exe | grep -i godot                              # lists any Godot still running
taskkill.exe /IM Godot_v4.8-stable_win64_console.exe /F   # use the name tasklist showed
```

## 4. Run every check
```bash
tools/verify.sh
```
It should end with `RESULT: PASSED`. The first run takes longer because Godot imports the project.

## 5. Open the editor
```bash
tools/godot.sh editor
```
Press F5 (or `tools/godot.sh run`) to play: the menu has Start (opens the battle) and Quit.
The GdUnit4 panel in the editor runs tests too.

## What's done (milestone M0, the foundation)
- Godot project with a main menu and an empty 3D battle stage.
- `tools/` scripts: the Godot wrapper, `verify.sh` (all checks), `test.sh`, `screenshot.sh`.
- GdUnit4 tests with one smoke test.
- Docs: vision, roadmap, architecture plan, testing, two decision records, asset list.
- Claude setup: `CLAUDE.md`, the `godot-cli` skill, the `visual-qa` agent.

## Combat core (first half of M1): done
- The battle rules run as plain classes in `game/combat/` and are tested headless.
- All numbers are in `content/` (two placeholder heroes, two enemies, one encounter, the
  balance file). Pick the test battle by editing `content/sandbox.tres`.
- How to add content with data only: `.claude/skills/content-authoring/SKILL.md`.
- How the pieces fit: `docs/architecture.md`.

## Playable now: the first battle (M1 done)
Two heroes (capsules on the left) fight two enemies (capsules on the right). The small black
box on each capsule is its face, so you can see they face each other.

How to play:
- When it is a hero's turn, the bottom bar shows Basic, Skill and Ultimate with their names and
  costs (SP = the party's shared skill points; the ultimate needs a full energy bar). Greyed
  out means you can't use it right now.
- Pick the move first: click its button or press Q (basic), E (light) or R (heavy). The basic is
  already picked. Rings show who it can hit: white is the current target, red the other choices
  (yellow is whoever's turn it is).
- Then pick the target: click a ringed unit, or move with A/D, W/S or the arrows. Use the move with
  Space, Enter, the same move key, Confirm, or a second click on the target. Healing skills aim at
  your heroes and pick the most hurt one by default.
- Ultimates: 1 to 4 (number row or numpad), or click a hero card. Pick the target the same way;
  Escape or right click takes it back before it is used.
- Enemies act by themselves after a short pause. The strip at the top shows the next 8 turns.
- Win or lose, the end screen offers Restart (same battle) and Main Menu.

Tweaking while it runs:
- Change numbers in `content/` (balance, skills, characters, `sandbox.tres`) or the look and
  timings in `content/presentation/battle_presentation.tres`, save, then press **F9** in the
  battle: everything reloads and the battle restarts ("Content reloaded" appears).
- `tools/godot.sh run -- --autoplay=6` starts the game; open the battle and it plays its first
  6 actions by itself. Screenshots of a battle in progress:
  `tools/screenshot.sh /tmp/mid.png res://game/battle/battle.tscn 2 --autoplay=6`.

## What's next (milestone M2, presentation)
Real character models and animations instead of capsules, using free Mixamo characters and
animations (idle, attack, hit, defeat). A skin's `model_scene` already replaces the capsule
when it is set (`game/battle/combatant_view.gd`), so the first step is importing one Mixamo
character, making a scene for it, pointing a skin at it, and playing its animations from the
same events the capsules use now. Log every asset in `docs/assets/` (rule in `docs/assets.md`). See `docs/roadmap.md`.

## Not yet checked on Windows
Everything was verified on Linux with the Linux Godot binary. Running the Windows `Godot.exe`
from WSL (path conversion, exit codes, screenshots opening a window on the Windows desktop) has
not been tried yet. If `tools/verify.sh` misbehaves on the PC, that is the first suspect.
