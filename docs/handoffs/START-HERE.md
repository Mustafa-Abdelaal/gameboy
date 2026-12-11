# Start here (for the owner, on the Windows PC)

Summary: the project skeleton is built and its checks pass on Linux. Clone it, point the tools
at your Godot.exe, run one check, open the editor.

## 1. Get Godot
Download **Godot 4.8-stable, standard build (not .NET)**, Windows 64-bit, from
https://godotengine.org/download/archive/4.8-stable/ and unzip it into `F:\DevTools\Godot\`.
Use exactly 4.8-stable so everyone's files match.

## 2. Clone the repo (inside WSL2 Ubuntu)
```bash
cd /mnt/f/Projects
git clone <repo url> roguelike-rpg
cd roguelike-rpg
```
(There is no remote yet; until then copy the folder over.)

## 3. Tell the tools where Godot is
Add this line to `~/.bashrc` (adjust the file name to what you unzipped), then open a new terminal:
```bash
export GODOT_BIN="/mnt/f/DevTools/Godot/Godot_v4.8-stable_win64.exe"
```
`tools/godot.sh` sees it is a `.exe` running under WSL and converts the project path to a
Windows path for you.

## 4. Run every check
```bash
tools/verify.sh
```
It should end with `RESULT: PASSED`. The first run takes longer because Godot imports the project.

## 5. Open the editor
```bash
tools/godot.sh editor
```
Press F5 (or `tools/godot.sh run`) to play: the menu has Start (opens an empty battle stage)
and Quit. The GdUnit4 panel in the editor runs tests too.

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

## What's next (milestone M1, the first battle sandbox)
The 3D battle scene on top of the combat core: capsule placeholders at fixed battle positions,
action buttons, target picking, a turn-order strip, damage numbers, win and lose screens.
See `docs/roadmap.md`.

## Not yet checked on Windows
Everything was verified on Linux with the Linux Godot binary. Running the Windows `Godot.exe`
from WSL (path conversion, exit codes, screenshots opening a window on the Windows desktop) has
not been tried yet. If `tools/verify.sh` misbehaves on the PC, that is the first suspect.
