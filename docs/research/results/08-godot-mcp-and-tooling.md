# 08. Godot MCP servers and editor tooling: better than our setup?

> **Read this first**
> **Answer:** only partly. No Godot MCP server makes our routine checks much cheaper, because a fresh Godot start costs about 2 s; the real costs are a 47 s screenshot and a 140 KB log dumped when `verify.sh` fails. One small server, **godot-mcp-runtime**, does add something we can't do now (a live game the agent can screenshot in about 1 s, read the scene tree of and press keys in), so **trial it; skip the others for now**.
> **Confidence:** medium-high for what I measured in a scratch copy (Linux Godot 4.8, `xvfb`, software Vulkan, the same route as `tools/screenshot.sh`); low for the owner's exact WSL2 plus Windows `Godot.exe` setup, which I could not run.
> **Next step:** first make `tools/verify.sh` print only the failing lines (about 1 hour, saves about 35,000 tokens per failing run), then the 1-day godot-mcp-runtime trial in section "Recommendation".

Research for brief [`08-godot-mcp-and-tooling.md`](../08-godot-mcp-and-tooling.md). Written 2026-12-14 against repo `main` at `b11a3e6` (tests re-checked at `d9dcac0`), Godot 4.8-stable (`6b1d9928d`). Every claim carries a mark and a source number from the list at the end:

- **verified**: I read it in the primary source (the project's own code, docs or registry entry, Godot's own binary, Anthropic's or Microsoft's docs), or ran it myself.
- **reported**: a secondary source or a store page says so, or a primary source says it but I could not run it.
- **guess**: my judgement, with the reason given.

All dates read are 2026-12-14 unless a source line says otherwise. Every test ran in a scratch folder outside the repo (a copy of the repo without `.git`), on a 4-core, 15 GB Linux cloud machine with Godot 4.8-stable for Linux, under `xvfb` with Mesa lavapipe (software Vulkan). Nothing was installed into the repo, its config or the owner's machine. Servers were installed from npm with `--ignore-scripts` after reading their code.

## Words used here

- **MCP (Model Context Protocol):** a standard way for Claude Code to call tools that a separate program (an "MCP server") offers. The server runs beside Claude Code, usually as a child process talking over its standard input and output ("stdio").
- **Tool definition:** the name, description and argument list of one MCP tool. Claude Code has to show these to the model, which costs tokens.
- **Tool search:** a Claude Code feature, on by default, that keeps MCP tool definitions out of the prompt and loads only the few the model searches for [S4].
- **Token:** the unit the model reads and is billed by. About 4 characters of English or code per token (**guess**, the usual rule of thumb; the exact count depends on the text).
- **Editor bridge:** a Godot editor plugin (addon) that opens a local network port so an MCP server can drive the running editor.
- **Runtime bridge:** a small script loaded into the *running game* (as an autoload) that opens a local port so an MCP server can screenshot, inspect and send input to the live game.
- **Headless:** Godot with no window and no rendering (`--headless`). It cannot take screenshots.
- **`xvfb`:** a fake X display on Linux. Godot draws into it as if it had a screen, but nothing appears on any real screen. **lavapipe** is Mesa's software Vulkan driver, so this works with no GPU.
- **LSP (Language Server Protocol):** the protocol code editors use for errors, go-to-definition and so on. Godot's editor has a GDScript language server built in.
- **DAP (Debug Adapter Protocol):** the protocol code editors use for breakpoints and stepping. Godot's editor has one built in.
- **gdtoolkit:** a separate Python package with `gdlint` (style checker) and `gdformat` (code formatter) for GDScript.
- **WSL2 NAT mode:** the default WSL2 network setup, where Linux and Windows have different addresses, so `127.0.0.1` inside Linux is not Windows' `127.0.0.1` [S6].

## What is already solved, and what the brief gets slightly wrong

1. **"Every check starts a fresh Godot process (slow import and cold start)" is true but is not the cost that matters.** In the scratch copy a no-op headless script took 2.05 s, a warm import 4.8 s (26.5 s cold, only after a fresh clone), the script check 5.1 s for 260 files, the content check 3.6 s, one test file 3.2 s (all **verified**, my runs). The expensive steps are the full test suite (97.8 s), one still from `tools/screenshot.sh` (47.5 s for a mid-fight battle still) and `tools/capture_clip.sh` (about 80 s) [R3][R4][R5]. A persistent process only helps the screenshot case.
2. **The invisible capture route already exists and already runs inside WSL.** `tools/screenshot.sh` uses the *Linux* Godot under `xvfb` with lavapipe, not the Windows `Godot.exe` [R3] (**verified**). So "WSL2 plus Windows `Godot.exe`" is the route for `verify.sh` and tests, while capture is already Linux-only. Any MCP server can follow the same split.
3. **The biggest cheap win is not MCP at all.** When `verify.sh` fails it prints the whole log of the failing step [R5]. On current `main` it fails (see 4), and the failing run printed 140,593 bytes, of which 140,296 were the GdUnit4 log, full of colour codes. Without colour codes that log is 64,410 bytes, and the lines that are not `PASSED` are about 31,900 bytes (**verified**, my run). At about 4 characters per token that is about 35,000 tokens poured into the agent's context for one failing test (**guess** on the exact token count). Printing only failures and errors would cut that to a few hundred tokens.
4. **`verify.sh` is red on `main` right now.** `res://tests/unit/combat/test_damage.gd`, `test_tweak_hero_attack_in_data_raises_damage`, line 85: expected 192 but got 625 [R12]. Still failing at `d9dcac0` (**verified**, my run). I did not touch it (the brief forbids editing game code); it most likely follows a content change in commit `1f3f14e` or `fd6923c` (**guess**, those are the last commits touching `content/`). All other `verify.sh` steps passed.
5. **A fresh clone's import logs `ERROR: Unable to find node 257 …` lines** from the glTF importer, yet the import step still passes (**verified**). Worth knowing, because an MCP server that scans output for `ERROR:` will report these.
6. **`.mcp/` is already in `.gitignore`** [R10] (**verified**). godot-mcp-runtime writes its screenshots there, so a trial leaves nothing to commit.
7. Brief 24 (visual testing and capture) and brief 25 (agent workflow) overlap with this one [R13]. I kept to the MCP and tooling question and flag the overlaps where they come up.

## Findings

### 1. Every Godot MCP project I found

I searched GitHub for "godot mcp" (300 repositories) and npm, and cloned the 24 most relevant to read their code [S21][S22]. Counts are from the GitHub search API on 2026-12-14 (**verified**). "Last change" is the repository's last push. Versions are from npm or PyPI where the project publishes there.

| Project (maintainer) | Kind | Version, last change | Godot | Tools | Install | Licence, price | Stars, open issues |
|---|---|---|---|---|---|---|---|
| **godot-mcp** (Coding-Solo) [S7] | Server that starts Godot per call | npm `@coding-solo/godot-mcp` 0.1.1 (2026-02-03); repo 2026-04-16 | 4.x | 14 measured | `npx` | MIT, free | 7,054 / 75 |
| **godot-ai** (hi-godot) [S8] | Editor plugin + Python server | PyPI 4.6.1 (2026-12-14) | 4.7+ | very many (editor, game screenshot, input, eval, logs, tests) | `uvx` from PyPI + addon | MIT, free | 4,097 / 25 |
| **Godot-MCP-Native** (yurineko73) | MCP server written in GDScript inside the editor | repo 2026-08-03 | 4.x | editor tools | addon | MIT, free | 896 / 19 |
| **godot-mcp-pro** (youichi-uda) [S9] | Editor plugin + paid server | repo 2026-12-11 | 4.x, some tools 4.6+/4.7+ | 162 or 187 (the page says both) | buy, then addon | proprietary, **$15 one-time** (reported) | 656 / 3 |
| **Godot-MCP** (ee0pdt) | Editor plugin + server | repo 2025-03-19 (stale) | 4.x | editor tools | addon + node | MIT, free | 627 / 25 |
| **godot-mcp** (DaxianLee) | Editor plugin | repo 2026-01-14 | 4.x | editor tools | addon | no licence detected | 559 / 9 |
| **godot-mcp** (tugcantopaloglu) [S11] | Fork of Coding-Solo, much bigger | npm 3.4.0 (2026-12-04), repo 3.5.0 | 4.x | 162 measured, or 2 in "compact" mode | `npx` | MIT, free | 557 / 4 |
| **godot-mcp** (tomyud1) | Editor plugin + server | repo 2026-10-17 | 4.x | editor tools | addon + node | MIT, free | 462 / 16 |
| **Godot-MCP** (IvanMurzak) | Editor plugin + server | repo 2026-12-12 | 4.x | editor tools | addon | Apache-2.0, free | 427 / 4 |
| **GoPeak** (HaD0Yun) [S15] | Fork of Coding-Solo + editor and runtime addons | npm `gopeak` 2.3.8, repo 2.4.1 (2026-11-13) | 4.x | 33 measured | `npx` + addons | MIT, free | 278 / 0 |
| **godot-mcp** (satelliteoflove) [S12] | Editor plugin + server, frame stepping | npm 4.3.0 (2026-11-16), repo 2026-12-04 | 4.5+ | 21 tools with 86 actions | `npx` + addon | MIT, free | 200 / 2 |
| **godot-mcp-toolkit** (NPGameDev) | Editor plugin + npm bridge | repo 2026-11-22 | 4.2+ | editor tools | addon + node | no licence detected | 175 / 15 |
| **gdharness** (Aureliolo) [S14] | Fork of GoPeak: server + editor and runtime addons + parallel test runner | npm 1.4.34 (2026-12-14) | 4.7+ | 32 measured | `npx` + `gdharness setup` | MIT, free | 113 / 2 |
| **godot-mcp-runtime** (Erodenn) [S13] | Server + runtime bridge injected only while running, no addon | npm 4.0.1 (2026-11-11), repo 2026-11-13 | 4.x | 43 measured | `npx` | MIT, free | 112 / 0 |
| **gdai-mcp-plugin-godot** (3ddelano) [S10] | Editor plugin + server | repo 2026-09-11 | 4.2+ (site) or 4.1+ (README) | not listed | buy, then addon | all rights reserved, **$19 one-time** (reported) | 104 / 2 |
| **godot-mcp** (bradypp) | Server per call | repo 2025-05-31 (stale) | 4.x | small | `npx` | MIT, free | 90 / 6 |
| **godotiq** (salvo10f) | Server, "spatial" tools | repo 2026-08-03 | 4.x | 35 | `npx` | MIT, free | 57 / 1 |
| **minimal-godot-mcp** (ryanmazzolini) [S16] | Bridge to Godot's LSP and DAP | npm 0.1.9, repo 2026-12-07 | 4.x | 4 measured | `npx` | MIT, free | 46 / 6 |
| **godotlens-mcp** (pzalutski-pixel) [S17] | Bridge to Godot's LSP and DAP | npm 1.2.0, repo 2026-10-17 | 4.x | 49 measured | `npx` | Apache-2.0, free | 10 / 0 |
| **Ziva** (ziva.sh) [S18] | Its own AI agent inside the editor, not an MCP server for Claude Code | 2026 | 4.x | own agent | download + account | **free to $200 a month** (reported) | closed source |

About 40 smaller projects (under 50 stars, most one person, most a few months old) repeat the same two designs. I read the list but did not clone them (**verified** that they exist; their quality is a **guess**). The two designs are:

- **Per-call servers** (Coding-Solo and its forks): each tool call starts a fresh `godot --headless --script …`. That is exactly what our scripts already do.
- **Bridges** into a running editor or a running game, over a local network port. This is the part that is new to us.

I found no official Godot MCP server: none of the 300 search results belongs to the `godotengine` organisation (**verified**).

### 2. The ones that matter, against our setup

"Windows `Godot.exe` from WSL2" has two separate problems: the server must turn `/mnt/f/...` paths into `F:\...` for the Windows program, and the server in WSL must reach a port that the Windows Godot opens on Windows' `127.0.0.1`. In WSL2's default NAT mode it can't reach that port. Mirrored mode (Windows 11 22H2 or later, `networkingMode=mirrored` in `.wslconfig`) makes `127.0.0.1` work both ways [S6] (**verified** in Microsoft's docs; I could not test either mode).

| Project | Windows `Godot.exe` from WSL2 | Headless | Screenshot without a visible window | Live scene tree and output of the running game |
|---|---|---|---|---|
| Coding-Solo | No. No path conversion in the code, and `run_project` starts the game *with a window* (`godot -d --path`, no `--headless`) (**verified**, code) | Its scene tools yes; running the game no | No | Output only (the whole log, every call) (**verified**) |
| tugcantopaloglu | No path conversion found (**verified**, code) | Yes for its many file tools | `capture_movie` uses Movie Maker; needs a display or `xvfb` (**reported**, code read, not run) | Optional editor bridge; paged output (**reported**) |
| godot-ai | Only with an SSH server on Windows and a bridge; its docs say this path is "derived from code, not exercised" (**reported**) | Headless editor only with `GODOT_AI_ALLOW_HEADLESS=1` (**verified**, code) | Yes, the running game's framebuffer, but the editor must be open (**reported**) | Yes: scene tree, input sequences, pause and step, eval, logs (**reported**) |
| godot-mcp-pro | Not mentioned (**reported**) | Three headless tools; the rest need the editor open (**reported**) | `get_game_screenshot`, `capture_frames` with the editor open (**reported**) | Yes, 20 runtime tools and 5 input tools (**reported**) |
| satelliteoflove | **Yes, the only one with real WSL support**: a "WSL" bind mode on the `vEthernet` adapter and automatic Windows host address (**verified**, code) | Needs the editor open | Editor and game screenshots with the editor open (**verified**, code; not run) | Yes, plus pause, step one frame and step until a condition (**verified**, code; not run) |
| godot-mcp-runtime | No path conversion; it would hand `/mnt/f/...` to `Godot.exe` (**guess** from the code). Its bridge listens on `127.0.0.1`, so a Windows game is unreachable from WSL in NAT mode (**guess**, from [S6]) | Yes for its file tools; `run_project` runs a real window | **Yes**, under `xvfb` with the Linux Godot (**verified**, my run) | **Yes**: screenshot, scene children, any GDScript, UI elements, key and mouse input (**verified**, my run) |
| gdharness | Not mentioned. On *native Windows* it runs games on a hidden Windows desktop, so the game never shows on the owner's screen (**verified**, code; not run) | Yes; test runs are headless | Hidden-desktop on Windows; `xvfb` on Linux (**reported**) | Yes: runtime inspect, invoke, capture, input, wait (**verified**, tool list) |
| minimal-godot-mcp | Yes, it converts Windows paths in LSP replies to WSL paths (**verified**, code). Needs to reach the editor's LSP port, so the same NAT problem applies (**guess**) | Works with a **headless editor** (`--headless --editor --lsp-port`) (**verified**, my run) | Not its job | Reads the game's console output through DAP (**reported**, not run) |

### 3. What I measured

All in the scratch copy, Linux Godot 4.8, `xvfb` and lavapipe, on 2026-12-14 (**verified**, my runs). Software rendering is slow: the battle ran at about 2 frames per second in real time. On the owner's PC with a GPU, real-time play would be far faster, but the capture route uses lavapipe there too [R3].

| Job | Our scripts today | With an MCP server or other tool |
|---|---|---|
| One still of a mid-fight battle | `screenshot.sh --autoplay=5`, 47.5 s | godot-mcp-runtime: `run_project` 4.3 s once, then `take_screenshot` 3.1 s, 0.9 s, 0.8 s, 0.6 s |
| Image size handed to the model | 1920×1080 PNG (the agent reads the file) | runtime: 960×540 preview inline, full file 1280×720 on disk |
| Scene tree of the live game | not possible | runtime `run_script`: 0.28 s (returned the battle's children, fps 2, time scale 1) |
| Press keys in the live game | not possible (autoplay only) | runtime `simulate_input`: key `1` then Enter, the HUD changed, 4,657 characters back |
| List of UI elements | not possible | runtime `get_ui_elements`: 0.39 s, but 38,901 characters back (about 10,000 tokens, more than a picture) |
| Full test suite | `test.sh`: 97.8 s, 140 KB of output when it fails | `gdharness test --engines 4`: 81.6 s (only 2 of 4 engine slots on 4 cores), 2,545 bytes of output naming the one failure, plus leak warnings |
| Errors in one script file | `check_scripts.gd` checks all 260 files, 5.1 s | headless editor + `minimal-godot-mcp`: LSP up in 4.0 s, then 0.5 s per file; the whole workspace in 3.1 s but 43,523 characters back (230 files, 45 with warnings) |
| Style lint | none | `gdlint` 4.8.0: 7.3 s for 240 files, parses all of them, 1,279 findings (1,170 are lines over 100 characters) |
| Formatting | none | `gdformat --check` 4.8.0: 6.3 s, would rewrite 161 of 240 files |

godot-mcp-runtime's own behaviour in the test (**verified**):

- It adds a temporary `McpBridge` autoload to `project.godot` and a `.mcp/` folder, and removes the autoload when the game stops. After `stop_project`, `project.godot` was back to its original text; `.mcp/godot-runtime/screenshots` stayed (2.3 MB), and `.mcp/` is git-ignored here [R10].
- The bridge listens on `127.0.0.1` and checks a token made for each session [S13].
- It asks for confirmation (MCP "elicitation") before the first launch and before `run_script`, unless `GODOT_MCP_DISABLE_ELICITATION=true` [S13].
- It cannot pass our own command-line arguments, so `--autoplay` and `--scene` from `screenshot_tool.gd` [R4] are not available. Starting a fight needs `simulate_input` or `run_script` instead (**verified**, its `run_project` arguments).
- It forced a 1280×720 window, not our 1920×1080 (**verified**).

### 4. What it would replace, and what it would add

**Replace (little):**

- Per-call servers (Coding-Solo, tugcantopaloglu, GoPeak) replace nothing: they start the same fresh Godot our scripts start, through a bigger tool list (**verified**, code). Their scene-editing tools write `.tscn` files, which we already edit as text, and the repo's rule is that gameplay numbers live in `content/*.tres` anyway [R1].
- A runtime bridge could replace `screenshot.sh` for *repeated* looks at one scene (1 s per look after a 4 s start, against 47 s per look) (**verified**). It would not replace `capture_clip.sh`, whose fixed 30 fps contact sheet [R4] is deterministic; real-time screenshots on lavapipe are not.
- `gdharness test` could replace `test.sh` with shorter output and parallel engines (**verified**, 82 s against 98 s here; more cores would help more, **guess**).

**Add (the useful part):**

- **Live inspection:** read the running battle's nodes, positions, animation states and any property in a fraction of a second (`run_script`), instead of adding `print` lines and restarting.
- **Input:** press the battle's keys and see what changes, which our autoplay can't do.
- **Many quick looks:** an agent can look, change a `.tres` value, reload, look again, without a 47 s capture each time. This is where the earlier workflow review's complaint (the reviewer judges battle feel from 16-frame still grids) gets help. It still does not judge *feel*; the owner does that [R1].
- **Frame stepping** (satelliteoflove, godot-ai, gdharness `runtime_wait`): pause and step one frame at a time. satelliteoflove pauses with `SceneTree.paused`, and its docs warn that games pausing through `Engine.time_scale` behave differently; our `BattleClock` is the only writer of `Engine.time_scale` [R11] (**verified**). So stepping our hit-stop and slow-mo would need checking.
- **Editor driving** (godot-ai, godot-mcp-pro, GDAI, tomyud1, IvanMurzak and others): create nodes in the open editor. We don't need this: two Claude sessions share the repo [R1], and an editor that saves scenes behind a session's back is a source of conflicts (**guess**).

An earlier workflow review (outside this repo) found that every battle task re-reads about 48,000 tokens of code. That points at another possible saving: an LSP bridge (godotlens) can answer "where is this defined, who calls it" without reading whole files. `game/battle/*.gd` is 301,034 bytes today, `battle.gd` alone 83,928 [R11] (**verified**). I did not measure how much reading LSP lookups would save (**not tested**).

### 5. Security and cost

**Token cost of tool definitions.** I asked each server for its tool list and measured the JSON (**verified**, my runs; tokens are characters ÷ 4, **guess**):

| Server | Tools | Tool definitions | Extra instructions | About tokens if all loaded |
|---|---|---|---|---|
| Coding-Solo 0.1.0 | 14 | 4,967 chars | 0 | 1,200 |
| tugcantopaloglu 3.4.0, full | 162 | 82,688 | 0 | 20,700 |
| tugcantopaloglu, `GODOT_MCP_TOOL_MODE=compact` | 2 | 600 | 0 | 150 |
| satelliteoflove 4.3.0 | 21 | 73,339 | 1,809 | 18,800 |
| satelliteoflove, `--read-only` | 12 | 30,459 | 1,576 | 8,000 |
| gdharness 1.4.34 | 32 | 80,031 | 0 | 20,000 |
| GoPeak 2.3.8 | 33 | 26,482 | 0 | 6,600 |
| minimal-godot-mcp 0.1.0 | 4 | 1,955 | 0 | 500 |
| godotlens-mcp 1.2.0 | 49 | 33,215 | 1,134 | 8,600 |
| godot-mcp-runtime 4.0.1 | 43 | 114,841 | 5,945 | 30,200 |

This matters less than it looks. Claude Code's **tool search is on by default**: tool definitions are held back, the model sees a summary and loads up to five tools at a time when it needs them [S4] (**verified**, docs). It is off only if `ENABLE_TOOL_SEARCH=false`, on some older models, or in some hosted setups [S4]. With it on, a 30,000-token server costs a few hundred tokens a turn until a tool is used (**guess**, from [S4]'s description; not measured inside Claude Code). Worth checking in the trial with `/context` (**guess** that it shows this).

**Token cost of results.** Claude Code warns when one MCP result passes 10,000 tokens and cuts results at 25,000 tokens by default (`MAX_MCP_OUTPUT_TOKENS`); a too-big text result is saved to a file instead [S3] (**verified**, docs). A picture costs ⌈width ÷ 28⌉ × ⌈height ÷ 28⌉ tokens, up to 2,576 px on the long edge for current models [S5] (**verified**, docs):

| Picture | Tokens |
|---|---|
| 1920×1080 still or our 4×4 contact sheet (4 × 480 px wide) | 2,691 |
| 960×540 (runtime preview, or what `visual-qa` shrinks to [R9]) | 700 |
| `get_ui_elements` text for one battle screen | about 10,000 (**guess**, 38,901 chars ÷ 4) |

So pictures are cheap; big text dumps (failing logs, UI trees, whole-workspace diagnostics) are what eat context.

**What they ask for (security):**

- Every server runs as a program on the owner's machine with the owner's rights. A local MCP server is code we run, like a script (**guess**, the normal risk of any npm package).
- **Running arbitrary GDScript** in the game or editor: godot-mcp-runtime `run_script`, godot-ai `game_eval`, satelliteoflove `exec`, gdharness `runtime_invoke`. godot-mcp-runtime asks for confirmation first [S13]; satelliteoflove has `--read-only` [S12] (**verified**).
- Coding-Solo fixed a remote-code-execution bug ("arbitrary script instantiation", PR #99) in its last commit (**verified**, git log). The unscoped npm name `godot-mcp` belongs to a different maintainer, so a copy-pasted `npx godot-mcp` installs someone else's package (**verified**, npm). `npm audit` flags its old dependencies (**verified**).
- **Network:** all the bridges listen on `127.0.0.1` only (**verified**, code for runtime, satelliteoflove, gdharness). godot-ai sends usage telemetry unless `GODOT_AI_DISABLE_TELEMETRY=true` (**verified**, code). gdharness and GoPeak check npm for updates (gdharness: `GDHARNESS_NO_UPDATE_CHECK`); GoPeak can download assets from Poly Haven, Kenney and ambientCG (**verified**, code). I found no telemetry in godot-mcp-runtime, satelliteoflove, minimal-godot-mcp or tugcantopaloglu (**verified**, grep of the published packages; godot-mcp-runtime pulls in `@opentelemetry/api` only through the MCP SDK, with no exporter and no use in its own code).
- **Repo footprint:** godot-mcp-runtime adds and removes its autoload itself and needs no addon. Every editor-bridge project needs an addon in `addons/` and, for gdharness, `gdharness setup` writes addons, an autoload, a skill and MCP config into the project [S14] (**verified**, its help text).
- **Accounts or keys:** none for the free ones. Godot MCP Pro and GDAI need a purchase; Ziva needs an account [S9][S10][S18] (**reported**). Per the brief's rule I did not buy or sign up for anything.
- **Project-scope config:** a server in a committed `.mcp.json` asks each user for approval in interactive sessions, but in `claude -p` and cloud sessions it loads *without asking* [S2] (**verified**, docs). So a trial should use local scope (`claude mcp add` default, stored in `~/.claude.json`), not a committed `.mcp.json` (**guess**, safest choice).
- **Protocol version:** gdharness speaks only MCP revision 2026-07-28 and refused my older-style handshake (**verified**, my run). Claude Code asks stdio servers for that revision by default [S2] (**verified**, docs), so it should connect, but older MCP clients won't (**guess**).

**Money:** every option I would use is free. Paid ones: Godot MCP Pro $15 once [S9], GDAI $19 once [S10] (a secondary blog calls GDAI free [S23], which conflicts with its own site), Ziva free tier with an account, then $20, $50 or $200 a month [S18] (all **reported**, store pages).

### 6. Other tooling

- **Godot's LSP and DAP.** Godot 4.8's editor takes `--lsp-port <port>` and `--dap-port <port>` on the command line (**verified**, `--help` of the 4.8 binary [S1]). The LSP works in a **headless editor**: I started `--headless --editor --lsp-port 6005` on the scratch project, it answered in 4 s, and `minimal-godot-mcp` returned the right type error for a planted bad file in 0.5 s (**verified**). This is faster than `check_scripts.gd` for one file, but our 5 s full check is already cheap. Value: medium for an agent that edits one script many times; low otherwise. The editor must stay running (**verified**).
- **gdtoolkit 4.8.0** (PyPI, released 2026-12-13) [S19] parses all 240 of our non-addon `.gd` files with no parse failures (**verified**). Default rules flag 1,279 things, mostly line length; two real hints: an unused expression in `tests/unit/combat/test_statuses.gd:166` and a naming rule in `tools/anim/import_clip.gd:25` (**verified**). `gdformat` would rewrite 161 files. With two sessions sharing the repo, a mass reformat would cause merge conflicts (**guess**). Value: low now; possible later as a narrow lint config.
- **GDScript test runners.** We have GdUnit4 [R6]. gdharness's runner wraps GdUnit4 6.0+ and runs suites in parallel engines with short output (**verified**, my run). GUT is the other common runner (**reported**, not checked); no reason to switch.
- **CI.** The repo has no `.github/` folder (**verified**) and is public on GitHub (**verified**, API). The official `gdUnit4-action` runs GdUnit4 in GitHub Actions [S20] (**reported**, not read in detail). Imports of the borrowed models would be slow and the extracted assets may not all be in git (**guess**). Brief 25 is the better home for a CI decision.
- **Godot's own `--write-movie`** (Movie Maker) forces a fixed frame rate and writes every frame (**verified**, `--help` [S1]); our `capture_clip.sh` already uses `--fixed-fps 30` for the same reason [R4]. godot-mcp-runtime's `render_movie` and tugcantopaloglu's `capture_movie` wrap the same feature (**reported**, not run).

## Options

| Option | What it gives us | Cost | Risk |
|---|---|---|---|
| **A. Keep the scripts, fix their output** | `verify.sh` and `test.sh` print only failures and errors | About 1 hour | None. Saves about 35,000 tokens on each failing verify (**guess** on tokens, bytes **verified**) |
| **B. Trial godot-mcp-runtime** (recommended, after A) | Live game: stills in about 1 s, scene tree, any GDScript, key input. No addon. Runs in WSL with the Linux Godot under `xvfb`, the route we already use | 1 day trial; free | Young (112 stars, one maintainer, 0 open issues). Can't pass our `--autoplay` args. 1280×720 window. Real-time on lavapipe is about 2 fps, so motion is not judged this way. Arbitrary GDScript, behind a confirmation prompt |
| **C. gdharness** | B's runtime tools, plus the parallel test runner with short output, plus hidden-desktop runs on native Windows | 1 day trial; free | Very young (113 stars) and changing daily (1.4.34 released today). `setup` writes addons and config into the repo. MCP 2026-07-28 only. WSL not mentioned |
| **D. satelliteoflove** | Editor plus game control, the only real WSL2 support, frame stepping, read-only mode | 1 day trial; free | Needs the editor open (on Windows, invisible only if hidden somehow) and an addon in the repo. Its stepping uses `SceneTree.paused`, our battle uses `Engine.time_scale` |
| **E. LSP bridge** (minimal-godot-mcp) | 0.5 s per-file errors, 2,000-character tool list | 1 hour | Needs a running (headless) editor. Saves little over our 5 s check |
| **F. godot-ai, Godot MCP Pro, GDAI, other editor bridges** | Drive the open editor, game screenshots | Free, $15 or $19 | Need the Windows editor open (a window on the owner's desktop, against [R1]); WSL networking not solved; godot-ai has telemetry on by default |
| **G. Coding-Solo and per-call forks** | Nothing we lack | Free | Window on the desktop for `run_project`; npm name confusion; past RCE bug |
| **H. Ziva** | Its own agent inside the editor | $0 to $200 a month, account | A second agent, not a tool for Claude Code |

## Recommendation

**Trial godot-mcp-runtime for one day (B), after the one-hour output fix to our own scripts (A). Skip the rest for now.**

**Why:** it is the only option that adds what we lack (a live, inspectable, invisible game) without an addon in the repo, and the only one I could run end to end on our capture route. It stays inside WSL with the Linux Godot under `xvfb`, so it avoids both WSL-to-Windows problems (paths and networking). The scripts fix comes first because it is cheaper and saves more tokens on every failing run than any MCP server would. If the trial shows we also want the faster test runner or hidden-window runs on Windows, gdharness (C) is the next candidate, because it bundles both.

**What to try first, in order:**

1. **(1 hour) Fix the output of `verify.sh` and `test.sh`.** On failure, print only lines that are not `PASSED`, strip colour codes, and keep the full log on disk with its path. Measure the bytes printed on the current red `main`.
2. **(15 minutes) Install for the trial only.** On the owner's machine, in WSL: `claude mcp add` at the default local scope, command `npx -y godot-mcp-runtime@4.0.1` (pin the version), with `GODOT_PATH` pointing at the Linux Godot that `screenshot.sh` uses and `DISPLAY` set to a running `Xvfb` with the lavapipe `VK_ICD_FILENAMES` from `tools/lib_capture.sh`. No `.mcp.json` in the repo.
3. **(2 hours) Check it on the real battle.** Start `run_project` on the battle scene, start a fight with `simulate_input`, take 10 stills, read the hero's animation state with `run_script`. Write down: seconds per still, tokens per still, whether the owner's screen ever shows a window, and what `/context` says the tool list costs.
4. **(2 hours) Try one real job.** Pick a small presentation bug from `docs/STATE.md`, fix it with stills from the live game, and compare total time and tokens against the same kind of job done with `screenshot.sh`.
5. **(1 hour) Decide.** Adopt (add a short section to the `godot-cli` skill and the `visual-qa` agent) if it saves time on step 4 with no window shown; otherwise remove it with `claude mcp remove`.

Stop the trial early if the server ever opens a visible window on the owner's desktop, or writes anything outside `.mcp/` that it doesn't clean up.

## What I could not check, and a critical look at this report

- **The owner's real setup.** I never ran the Windows `Godot.exe`, WSL2, a GPU, or mirrored networking. Everything about Windows is from code and docs. The recommendation avoids Windows on purpose for that reason.
- **Real-time speed on a GPU.** Stills took about 1 s on lavapipe on 4 cores; the owner's CPU may differ (**guess**).
- **Claude Code's real per-turn cost with tool search.** I measured tool-list sizes directly, not inside a Claude Code session.
- **Paid tools.** Godot MCP Pro and GDAI were not bought or run; their prices are from their own pages, which I read through a stored copy dated 2026-11-24 and 2026-12-13.
- **Editor-based servers (godot-ai, satelliteoflove, Godot MCP Pro, GDAI) were read, not run.** Their WSL, stepping and screenshot claims are **reported** or code-read.
- **gdharness's runtime tools and Windows hidden desktop** were not run; only its test runner was.
- **DAP** was not tested.
- **How much reading an LSP bridge saves** on the 48,000-token battle-code re-read was not measured.
- **The 300-project list moves daily.** Several of these projects released versions on the day I read them.
- I could have missed a good project with a name that doesn't contain "godot" and "mcp" (**guess**, low risk: the search also covered descriptions).

## Sources

**Repo** (read on 2026-12-14, `main` at `b11a3e6`, re-checked at `d9dcac0`):

- R1. `CLAUDE.md` (data in `content/*.tres`; no Godot window on the owner's desktop; two sessions share the repo; stack) (verified).
- R2. `tools/godot.sh` (`GODOT_BIN`, `wslpath -w` for Windows `.exe`) (verified).
- R3. `tools/screenshot.sh`, `tools/lib_capture.sh` (Linux Godot under `xvfb-run`, lavapipe `VK_ICD_FILENAMES`, 1920×1080) (verified).
- R4. `tools/capture_clip.sh`, `game/boot/screenshot_tool.gd` (`--autoplay`, `--scene`, clip mode, `--fixed-fps 30`, 16 cells, `cellw` 480) (verified).
- R5. `tools/verify.sh` (steps; prints the whole log of a failing step) (verified).
- R6. `tools/test.sh` (GdUnit4 command-line runner) (verified).
- R7. `.claude/settings.json` (allowed scripts; no MCP servers) (verified).
- R8. `.claude/skills/godot-cli/SKILL.md`, `docs/testing.md` (verified).
- R9. `.claude/agents/visual-qa.md` (stills only, shrink to 960 px) (verified).
- R10. `.gitignore` (contains `.mcp/`) (verified).
- R11. `game/battle/*.gd` sizes; `game/battle/battle_clock.gd` (only writer of `Engine.time_scale`) (verified).
- R12. `tests/unit/combat/test_damage.gd` line 85 (verified, failing run).
- R13. `docs/research/README.md` (briefs 24 and 25) (verified).

**My own tests** (scratch, not committed), 2026-12-14, Godot 4.8-stable Linux (`6b1d9928d`, SHA-512 checked), Forward+, `xvfb` + Mesa lavapipe: T1 baseline timings of our scripts; T2 godot-mcp-runtime 4.0.1 on the battle scene; T3 tool-list sizes of 9 servers with a small MCP client of my own; T4 `gdharness test`; T5 headless editor LSP with minimal-godot-mcp 0.1.9; T6 gdtoolkit 4.8.0.

**External** (read on 2026-12-14 unless noted):

- S1. Godot 4.8-stable, `--help` and `--version` of the official Linux binary (`4.8.stable.official.6b1d9928d`). https://github.com/godotengine/godot/releases/tag/4.8-stable (verified).
- S2. Claude Code docs, "Connect Claude Code to tools via MCP" (scopes, `.mcp.json` approval and when it is skipped, transports, MCP revision 2026-07-28 asked of stdio servers by default). https://code.claude.com/docs/en/mcp (verified).
- S3. Same page, "MCP output limits and warnings" (10,000-token warning, 25,000-token default, `MAX_MCP_OUTPUT_TOKENS`). https://code.claude.com/docs/en/mcp#mcp-output-limits-and-warnings (verified).
- S4. Claude Code docs, "Scale to many tools with tool search" (on by default, up to five tools loaded per search, `ENABLE_TOOL_SEARCH`). https://code.claude.com/docs/en/agent-sdk/tool-search (verified).
- S5. Claude docs, "Vision" (⌈w/28⌉ × ⌈h/28⌉ tokens, 2,576 px limit, 1920×1080 = 2,691). https://platform.claude.com/docs/en/build-with-claude/vision (verified).
- S6. Microsoft, "Accessing network applications with WSL" (NAT host address, mirrored mode, Windows 11 22H2). https://learn.microsoft.com/en-us/windows/wsl/networking (verified; stored copy dated 2026-12-12).
- S7. Coding-Solo/godot-mcp, code and git log; npm `@coding-solo/godot-mcp` 0.1.1. https://github.com/Coding-Solo/godot-mcp , https://www.npmjs.com/package/@coding-solo/godot-mcp (verified).
- S8. hi-godot/godot-ai, code and README (Godot 4.7+, telemetry, WSL notes, headless flag); PyPI `godot-ai` 4.6.1. https://github.com/hi-godot/godot-ai , https://pypi.org/project/godot-ai/ (verified for code and version; WSL and screenshot behaviour reported).
- S9. youichi-uda/godot-mcp-pro README and About ($15 one-time, Buy Me a Coffee and itch.io, proprietary, 162 or 187 tools). https://github.com/youichi-uda/godot-mcp-pro (reported; stored copy dated 2026-11-24).
- S10. 3ddelano/gdai-mcp-plugin-godot README and https://gdaimcp.com ($19 one-time, Godot 4.2+). https://github.com/3ddelano/gdai-mcp-plugin-godot (reported; stored copies dated 2026-12-13).
- S11. tugcantopaloglu/godot-mcp, code; npm `@tugcantopaloglu/godot-mcp` 3.4.0. https://github.com/tugcantopaloglu/godot-mcp (verified).
- S12. satelliteoflove/godot-mcp, code and docs (WSL bind mode, `--read-only`, game-time stepping and its `time_scale` note); npm `@satelliteoflove/godot-mcp` 4.3.0. https://github.com/satelliteoflove/godot-mcp (verified, not run).
- S13. Erodenn/godot-mcp-runtime, code, README and SECURITY.md (no addon, injected autoload, token, elicitation, `GODOT_MCP_DISABLE_ELICITATION`); npm `godot-mcp-runtime` 4.0.1. https://github.com/Erodenn/godot-mcp-runtime , https://www.npmjs.com/package/godot-mcp-runtime (verified, run).
- S14. Aureliolo/gdharness, code, `--help`, docs/test-runs.md (parallel GdUnit4 runner, hidden Windows desktop, setup writes into the project, MCP 2026-07-28); npm `gdharness` 1.4.34. https://github.com/Aureliolo/gdharness (verified; test runner run).
- S15. HaD0Yun/Doyunha-Gopeak, code; npm `gopeak` 2.3.8. https://github.com/HaD0Yun/Doyunha-Gopeak (verified).
- S16. ryanmazzolini/minimal-godot-mcp, code and CHANGELOG (WSL path conversion, LSP port 6005); npm `@ryanmazzolini/minimal-godot-mcp`. https://github.com/ryanmazzolini/minimal-godot-mcp (verified, run).
- S17. pzalutski-pixel/godotlens-mcp; npm `godotlens-mcp` 1.2.0. https://github.com/pzalutski-pixel/godotlens-mcp (verified tool list).
- S18. Ziva plans and pricing. https://ziva.sh/pricing (reported).
- S19. gdtoolkit 4.8.0 on PyPI (uploaded 2026-12-13). https://pypi.org/project/gdtoolkit/ (verified, run).
- S20. godot-gdunit-labs/gdUnit4-action. https://github.com/godot-gdunit-labs/gdUnit4-action (reported, not read in detail).
- S21. GitHub repository search for "godot mcp" (stars, open issues, last push, licence for 300 repositories). https://api.github.com/search/repositories?q=godot+mcp (verified).
- S22. npm registry entries for the packages above, including the unscoped `godot-mcp` owned by another maintainer. https://www.npmjs.com/package/godot-mcp (verified).
- S23. Summer Engine blog, "GDAI MCP Alternatives in 2026", dated 2026-06-06 (secondary, used only to note a conflicting price). https://www.summerengine.com/blog/gdai-mcp-alternative.md (reported).
- Smaller projects in the table, read from their repositories and the search API only: https://github.com/yurineko73/Godot-MCP-Native , https://github.com/ee0pdt/Godot-MCP , https://github.com/DaxianLee/godot-mcp , https://github.com/tomyud1/godot-mcp , https://github.com/IvanMurzak/Godot-MCP , https://github.com/NPGameDev/godot-mcp-toolkit , https://github.com/bradypp/godot-mcp , https://github.com/salvo10f/godotiq (verified that they exist and their metadata; behaviour not checked).
