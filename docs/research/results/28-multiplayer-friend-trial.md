# 28 · Friend trial by code: how to let a friend play

> **Read this first**
> **Answer:** build a **two-player co-op battle** where each player controls two of the four heroes and the computers send **only the players' choices** (about 2 KB for a whole battle) over Godot's built-in **ENet**; play the first sessions over **Tailscale** (free, no port forwarding), and add a short join code through a **noray** relay later only if you want friends without Tailscale.
> **Confidence:** high that the sync works (a two-process ENet prototype on Godot 4.8 finished a real battle with identical checksums, caught an injected desync at the exact step, refused a cheat and refused a different build); medium on the effort (3 to 5 days, a guess); low on real-internet behaviour, which I could not test from a cloud machine.
> **Next step (about 1 hour, no game code, no build sent to anyone):** run the scratch host and client from `28-scratch/` on two of your own computers over Tailscale, Windows `Godot.exe` on at least one, to prove the connection and Windows-to-other-machine determinism (section 7).

Research for brief [`28-multiplayer-friend-trial.md`](../28-multiplayer-friend-trial.md). Written 2026-12-14 against repo `main` at `c8937bf` (rebased onto `abbfff2` before pushing; the commits in between touch only other research files). Engine: Godot **4.8-stable** (tag commit `6b1d9928d`), the official Linux build downloaded from `github.com/godotengine/godot-builds`, SHA-512 checked against the release's `SHA512-SUMS.txt`, run headless.

**Nothing in the game, its tools or its content was changed.** All experiments ran in a scratch copy of the project outside the repo (`/home/claude/scratch/proj`, a cloud Linux machine). The six scratch scripts are kept next to this report in [`28-scratch/`](28-scratch/) so the runs can be repeated (section 5.6). No third-party assets are in this commit, nothing was installed from the project's own package lists, nothing was bought, and no build was shared with anyone.

Every claim carries a mark and a source number [S#] from the list at the end:
- **verified**: I read the primary source (official docs, source code, the project's own repo) or ran it myself.
- **reported**: a secondary source (an article, a vendor summary page) says so; I did not confirm it at the root.
- **guess**: my own judgement or estimate.

All sources were read on **2026-12-14** unless the list says otherwise. "4.8" means Godot 4.8-stable.

---

## Words used here

- **Host**: the player whose game runs the session. The other player is the **client**.
- **ENet**: the networking library built into Godot. It sends messages over **UDP** (a fast, connectionless internet protocol) and adds reliable, ordered delivery on top.
- **NAT** (network address translation): what a home router does so that many devices share one public internet address. It blocks unasked incoming connections, which is why "just connect to my IP" usually fails across the internet.
- **Port forwarding**: telling your router to send incoming traffic on one port to one computer. Works, but each host has to set it up in their router.
- **UPnP**: a way for a program to ask the router to open a port by itself. Many routers support it; some have it switched off.
- **NAT punchthrough** (hole punching): both players contact a small helper server at the same time, so each router thinks the other side's packets are replies and lets them in. Works for most home routers, not all.
- **Relay**: a server in the middle that forwards every packet when a direct connection fails. Always works, costs a server, adds a little delay.
- **Signalling server**: a small server that only introduces two players (passes their addresses to each other); the game traffic then goes direct. WebRTC needs one.
- **Join code**: a short code the host reads out; the client types it to find the host. Behind it there is always some server that maps the code to an address.
- **Tailnet**: your private Tailscale network. Every device on it gets a fixed private address (100.x.y.z) that works through NAT, and nobody outside the tailnet can reach it.
- **Lockstep / "send choices only"**: both computers run the same simulation; only the players' choices travel over the network. If both start equal and apply the same choices in the same order, they stay equal.
- **Sequencer**: the one side (here the host) that numbers every choice and tells both sides to apply it, so both apply choices in the same order.
- **Checksum**: a short fingerprint of the simulation's state. If two computers' checksums differ, they have drifted apart.
- **Desync**: the two simulations have drifted apart (different HP, different turn order). In lockstep this is the main failure.
- **RNG stream**: one random number generator used for one purpose. "Separate streams" means, for example, the shop and the enemy picks each have their own generator, so rolling one does not change the other.
- **Build ID**: a fixed fingerprint of one exported build of the game (engine, code, content). If two players' build IDs differ, they must not play together.
- **Async challenge**: both players play the same seed separately and compare results later; no live connection.

---

## 0. What the brief gets wrong, and what is already solved

1. **This brief is frozen on purpose.** `docs/research/README.md` says "Briefs 18, 19, 20, 26 and 28 stay unstarted on purpose: the systems they cover are frozen until phase E" (verified, [R1]). The user asked for the research now, so it is done, but nothing here should be built before phase E. The vision also puts the friend trial last of the three modes (verified, [R2]).
2. **Determinism inside one battle is already solved and tested.** Report 18 ran 100 seeds twice on 4.8 with identical results (verified, [R3]), and the repo has `test_same_seed_gives_the_same_battle` in `tests/unit/combat/test_battle_flow.gd` (verified, [R4]). I did not redo that. I added the one check that matters for networking and was missing: **the same battle in two separate processes**, which also came out identical (section 5.1).
3. **"Same seed gives the same game" is not true for a whole run.** It holds for one battle. Across a run, one random generator feeds several purposes, so two players who share a seed but make different choices outside battle meet **different enemies**. I measured this in both run modes (section 5.4). An async seed challenge needs separate RNG streams first. `RunState` already does this for the boss and weapon picks (`hash([seed, "boss"])`, `hash([seed, "weapons"])`, verified, [R5]) and report 18 suggested the same pattern (verified, [R3]); the shop and fight picks still share `_rng`, and `EndlessRun` uses one `rng` for everything (verified, [R5], [R6]).
4. **WebRTC is not usable out of the box on desktop.** The brief lists it next to ENet as if built in. In stock 4.8 the `WebRTCPeerConnection` class exists, but on desktop it needs the separate `webrtc-native` GDExtension (verified in the docs [S3] and by running it: section 5.5).
5. **A content hash read from `.tres` files will not work in an exported build.** Godot converts text resources to binary on export by default (`editor/export/convert_text_resources_to_binary`, default `true`, verified, [S8]), so the files a friend's build contains are not the `.tres` text you have. Use a build ID baked in at export time instead (section 3).
6. **"No networking exists yet" is right**, and nothing in 4.8 changes networking: neither the official release page nor its coverage lists a networking change (verified [S1], reported [S1b]), which matches report 29 (verified, [R7]).
7. **The battle screen, not the simulation, decides when enemies act.** `battle.gd` runs enemy turns after their animation finishes and fires a queued ultimate between events (verified, [R8]: lines 1020 and 1045–1050). In co-op, one side must own that clock or the two games will apply things in different orders. This is the main design point the brief does not mention (section 3.3).

---

## 1. The ways two copies of the game can find each other (question 1)

All prices and states as read on 2026-12-14.

| Option | What it gives us | Join code? | Gets through NAT? | Cost | Risk |
|---|---|---|---|---|---|
| **A. ENet, direct IP + UPnP or port forward** | Built into 4.8 (`ENetMultiplayerPeer`, `UPNP` classes, verified [S2], [S5]). Zero extra code beyond the game. | No: the friend types an IP address and port. | Only if the host's router opens the port (UPnP or manual forwarding). The Godot docs say the server must forward the port (verified, [S2]). | Free. | Many routers block UPnP; manual forwarding is a chore; opens a port on the host's home network to the whole internet. |
| **B. ENet over Tailscale** | Same code as A. Each device gets a private 100.x address that works through NAT; Tailscale falls back to its own relays ("DERP") when direct fails (verified, [S14]). | The "code" is the host's Tailscale IP, or its machine name. You invite the friend once with a share link (verified, [S12]). | Yes, always (direct or relayed). | Free Personal plan, up to 6 users (verified, [S13]). | The friend installs Tailscale and makes an account (verified, [S12]). A shared machine is "quarantined": it can be reached but cannot reach out to the friend's devices (verified, [S12]). Not something you could ask strangers to do (fine: the vision says no public online play, [R2]). |
| **C. ENet + noray (join code, punchthrough, relay fallback)** | Open-source helper made for Godot (MIT, runs on Bun). The host registers and gets a public **OpenID** (the code to read out) plus a secret **PrivateID**; noray tries punchthrough and falls back to a relay (verified, [S10]). An addon for netfox wraps it (verified, [S11]). | Yes. Default OpenID is a 21-character random string; an option makes 3-word codes like `FalconTimberYolk` (verified, [S10] `.env.example`). | Yes (punchthrough, then relay). | Free software. A public test instance exists at `foxssake.studio:8890`, "not recommended for shipping", with limits and no uptime guarantee (verified, [S11]). Self-hosting needs a small server: about $5 a month at common hosts (guess, not priced). | Needs TCP 8890, UDP 8809 and a UDP relay range open on the server (verified, [S10]). Another moving part to keep running. Not tested here: its install uses its own package list, which needs your yes, and the public instance was unreachable from this machine. |
| **D. Own WebSocket relay** | `WebSocketMultiplayerPeer` is built in (verified, [S2]). Write a tiny server that pairs players by code and forwards messages. | Yes, any format you like. | Yes: both players connect out to the server. | Server about $5 a month (guess). | You write and run the server yourself; every byte goes through it (fine for 2 KB a battle). |
| **E. WebRTC + signalling server** | Direct peer-to-peer with built-in NAT traversal. | Yes, via the signalling server. | Mostly; needs a TURN relay for strict NATs. | Free software; you host signalling (and TURN). | **Needs the `webrtc-native` GDExtension on desktop** (verified, [S3], [S9], and run: section 5.5). Most moving parts of any option. |
| **F. Steam (GodotSteam / Steam networking)** | Steam lobbies and Steam Datagram Relay (Valve's relay network). | Yes: Steam invites. | Yes. | Steam Direct fee **$100 per app**, recoupable after $1,000 revenue (verified, [S20]). | The game must be set up on Steamworks; Steam's own page says relay access for non-Steam players needs the game to be shipping on Steam (verified, [S21]). Valve terms for a game made from another game's assets: a non-starter for this private build (guess). The ready-made `steam-multiplayer-peer` addon is paused and points to GodotSteam (verified, [S22]); GodotSteam's 4.8 build was not confirmed (reported, [S23]). |
| **G. Epic Online Services (EOS)** | Free P2P relay, lobbies, accounts; the community plugin EOSG supports Godot 4.2+ (verified, [S24]). | Yes (lobbies). | Yes (EOS P2P relays). | Free: no royalty or hosting fee (reported, [S25]). | Needs an Epic developer account, a product set up in the Developer Portal, and acceptance of Epic's terms (your step). Heavy for two friends. |
| **H. Nakama (Heroic Labs)** | Full game backend (accounts, matchmaking, relayed multiplayer). Open source, self-hostable (verified, [S26]). | Yes. | Yes (relayed). | Self-host: a server. Their hosted Heroic Cloud lists no free tier (reported, [S27]). | Far more than we need; you run a database and a server. |
| **I. Colyseus** | Room-based multiplayer server (Node.js) with an official Godot SDK (GDExtension, beta) for Colyseus 0.18 (reported, [S28]). | Yes (room IDs). | Yes (server in the middle). | Self-host or paid cloud. | Game rules would have to be written again on the server in TypeScript, or the server is just a relay. Beta SDK. |
| **J. Photon Fusion for Godot** | Commercial networking with relays. The Godot SDK is "3.0.0 Preview", Godot 4.6+, a GDExtension, "not intended for production" (reported, [S29]). | Yes (rooms). | Yes. | Free tier mentioned for small player counts (reported, [S29]). | Preview software, closed source, account and terms needed. |
| **K. PlayFab / W4 Cloud** | PlayFab is Microsoft's backend; W4 Cloud is a Godot-focused backend from W4 Games, in beta with no public price (reported, [S30]). | Yes. | Yes. | PlayFab pricing not checked; W4 no price. | Thin evidence: I did not find a Godot 4.8 path for PlayFab worth testing (guess). |
| **L. No networking: screen streaming** | Your game runs only on your PC; the friend sees and controls it over the internet. **Parsec** (free for personal use, reported [S31]) or Steam Remote Play Together (guests without Steam can join by link, reported [S32], [S33]). | A link or an invite. | Yes. | Free. | No code at all, and **no build ever leaves your PC**. Shared controller or mouse, not "each player on their own screen". Adds video delay (fine for turn-based, guess). |

**What this means (guess, from the table):** for a turn-based game that sends 2 KB a battle, every option works technically. The difference is who has to set what up. Tailscale (B) moves all the networking pain into an installer the friend runs once, and uses code that is plain Godot ENet. If that later grows into "any friend, just a code", noray (C) adds a code on top of the **same** ENet code, so B is not wasted work.

---

## 2. What has to be identical for "send choices only" to work (question 2)

### 2.1 The list

| What | Why it must match | How we make sure | Mark |
|---|---|---|---|
| **Engine build** | The same code compiled differently can give different float results; Gaffer On Games calls cross-compiler float determinism hard, and fine on the same binary (reported, [S34]). The mas-bandwidth guide calls lockstep hard across platforms (reported, [S36]). | Both players use the same exported game (same Godot version and export template). Compare `Engine.get_version_info()["hash"]` in the handshake (done in the scratch test, verified). | verified (test), reported (theory) |
| **Game code and protocol** | Different rules give different results. | A `PROTOCOL` number in the handshake, raised whenever battle rules or message formats change (scratch test, verified). | verified |
| **Content (all `.tres` numbers)** | One different number (a speed, a multiplier) and the battles drift. | A **build ID baked at export time** (for example a hash of `content/` written into a generated file by the export script), checked in the handshake. Hashing `.tres` text at runtime fails in exports (section 0, point 5). The scratch test hashed the text, which works only in the editor copy (verified). | verified (docs), guess (the design) |
| **Starting seed** | `BattleSim` seeds its `RandomNumberGenerator` from it (verified, [R9]). | The host picks it and sends it in the start message (scratch test). | verified |
| **Random generator** | Godot's docs say the RNG "algorithm is an implementation detail and should not be depended upon" across versions (verified, [S4]). | Same engine build (row 1) is enough; never mix 4.8 and a later version. | verified |
| **Order of choices** | Two choices applied in a different order give a different battle. | The host is the sequencer: it numbers every step and both sides apply in number order (section 3). | verified (test) |
| **Which RNG streams exist** | Matters for run-level sharing (shop vs fights). Inside one battle there is only one generator, so it already matches. | Separate streams per purpose before any shared-run or seed-challenge mode (section 0, point 3). | verified (measured) |

One more risk I checked in the code: battle timing uses float **action values** (verified, [R9]: `_advance_time` with `TIE_EPSILON`), and the run code uses `pow()` for growth and prices (verified, [R5], [R6]). Transcendental functions like `pow()` are where different compilers and CPUs can disagree (reported, [S35]). Same build on two x86-64 Windows PCs: very likely identical (guess). Windows against Linux or macOS: not known until tested; section 7 is that test.

### 2.2 How to notice a desync

After every applied step, each side computes a checksum of the simulation state and they compare. In the scratch prototype the checksum is the first 16 hex characters of SHA-256 over `var_to_bytes()` of: protocol number, turn number, shared skill points, outcome, the RNG's internal `state`, and for every unit its key, HP, energy, exact float action value, status count and back-row flag (verified, `28-scratch/lockstep_core.gd`). Using `var_to_bytes` hashes the exact float bits, not a rounded print.

This is the classic method: Age of Empires' lockstep computed checksums of the world and stopped the game on an out-of-sync (reported, [S37]); Gaffer On Games describes the same lockstep idea (reported, [S34]).

On a mismatch the game should stop the battle, tell both players "out of sync", and **save both input logs**. A whole battle's input log was 1,532 bytes in my test (verified), so saving it costs nothing, and replaying it on one machine shows exactly where the two sides split. The same log is a free **replay** feature for bug reports (guess, but it falls out of the design).

In my test the host checked the client's checksum. A fair version checks **both ways** (each sends its checksum to the other), so a buggy or modified host is caught too (guess, simple extension).

---

## 3. How the sync would fit this code

### 3.1 What crosses the network

Only choices, as plain dictionaries with ids, never objects: `{"k": kind, "a": actor key, "m": move id, "t": target key}`, where kind is `move`, `ult`, `skip` or `replace` (verified, `lockstep_core.gd`). Units are found by `Combatant.key` (for example `party_0_ashbrand`) and moves by `MoveData.id`, both of which already exist in the sim (verified, [R9]). The receiving side calls the same `BattleSim` methods the battle screen calls today: `queue_ultimate`, `perform`, `skip_turn`, `queue_replacement`, then `resolve_all` (verified, [R9]).

### 3.2 Who does what

- The **host** is the sequencer. A player's choice goes to the host as a *proposal* with the step number it was made on. The host checks it (right step, sender owns that hero) and broadcasts a *commit* with the next step number. Both sides, the host included, apply commits in order (verified: the scratch `propose`/`commit` pair).
- **Who controls which hero:** in the prototype, party slot 0 and 2 belong to the host and 1 and 3 to the friend (`slot % 2`). The shared skill-point pool stays shared, which makes "who spends the last point" a real co-op conversation (guess on the fun).
- If the friend disconnects, both sides already have the full battle, so the host can simply take over the friend's heroes and finish (guess, falls out of lockstep). Reconnecting means sending the input log and replaying it (guess).

### 3.3 The clock problem (the one real design change)

Today the battle **screen** decides when time moves: enemy turns run after their presentation (verified, [R8]: lines 1045–1050), and an ultimate queued during an animation is fired by `_fire_queued` between events (verified, [R8]: line 1020). There are about 15 places in `battle.gd` that push input into the sim (verified, [R8]: lines 416, 464–465, 471, 745, 998–999, 1020, 1045–1050, 1740, 1777–1778, 1810–1813, 1874, 1934–1935).

In co-op, if each screen advances the sim at its own animation speed, the friend's ultimate could land before an enemy turn on one machine and after it on the other. The fix: **the host sequences every step that advances the sim, including enemy and auto turns**, as numbered commits, and each screen plays the resulting events from a buffer at its own speed (guess, standard lockstep practice). The prototype took a simpler shortcut: it ran enemy and auto turns immediately after each commit. That kept both sides in sync in every test, but it changes when an ultimate can be slotted in, so the real version should follow the host-as-clock rule.

The code change is one **input seam**: every one of those ~15 call sites goes through one small object that either applies the choice locally (single player, exactly today's behaviour) or sends it to the host (co-op). The sim itself does not change (guess, from reading the code).

### 3.4 Handshake

Host sends `hello(build_id)`; client compares and answers with its own; host refuses a different build, otherwise sends `begin(seed)` (verified in the prototype, section 5.2).

---

## 4. Smallest viable feature (question 3)

| Feature | What the friend does | Effort | Fun | Needs | Mark |
|---|---|---|---|---|---|
| **Streaming trial (Parsec)** | Watches your screen and takes the controls. | 0 code; 15 minutes of setup. | Low to medium: it is your game on your PC, taking turns at one controller. | Nothing in the game. No build leaves your PC. | guess |
| **Async challenge by code** | Types a code like `0000-2291-MAX5`; plays the same seed and squad; you compare results. | About half a day for the code box, score screen and code format (the code itself is tested, section 5.3) **plus** the RNG-stream split (about half a day, in frozen run code). | Medium: a score chase, no talking during play. | A build on the friend's PC; separate RNG streams, or the challenge is not fair (measured, section 5.4). | verified (code + unfairness), guess (effort) |
| **Live co-op battle** | Joins your session; each of you controls two heroes in the same battle, sharing skill points. | 3 to 5 days: input seam over ~15 call sites, net session with handshake, host clock and two-way checksums, a host/join screen, disconnect handling. | High: "play together" is what a friend trial is for; turn-based means no lag problems. | A build on the friend's PC; Tailscale (or noray later). | verified (sync), guess (effort and fun) |
| **Co-op whole run** | As above, through map and shop. | Co-op battle + about 2 to 3 more days: shared choices on the map and in the shop, RNG streams. | High. | The run must be unfrozen. | guess |
| **Versus (player against player)** | Each controls a team against the other. | Weeks: the enemy side is `EnemyData` with AI, not heroes; new rules for turn order, ultimates and balance on both sides. | Possibly high, but needs balancing from scratch. | Sim rule changes. | guess, from reading [R9] |

**Pick:** live co-op battle. It is the only option that is truly "my friend and I play together", the sim already does the hard part, and the network traffic is tiny. The async challenge is the cheaper fallback, and it reuses the same build-ID check and the same code format, so building one does not waste the other.

---

## 5. The lab: what I tested and what came out

### 5.1 Same battle, separate processes (verified)

`solo_replay.gd` plays the real sandbox battle with a fixed simple "player" and prints a checksum after every step.
- Seed 12345: two separate runs gave **byte-identical** output: 10 steps, victory, final checksum `06a8c64091d9c191`, input log 1,532 bytes.
- 25 seeds × 2 play styles = 50 pairs, each pair in separate processes: **0 differences**. About 3.2 seconds per run.
- `tools/balance_sim.gd --mode=run --runs=20 --seed=1 --difficulty=short` run twice: identical output (10 of 20 wins both times).
- `hash([12345, "run"])` = 3820966113 and `hash("a")` = 177670, the latter matching the docs' example (verified, [S6b]).

### 5.2 Two-player ENet lockstep on one machine (verified)

`lockstep_net.gd` + `net_node.gd` start a host and a client in two separate Godot processes talking over ENet on localhost, port 47820. Host plays party slots 0 and 2 with the "first usable move" style, client plays 1 and 3 with "last usable move".

| Run | Result |
|---|---|
| Clean | Connected in about 1 second; builds matched; 9 steps; host and client final checksum both `989d59ee7b210761`; **0 desyncs**. Data sent for the whole battle: host 1,888 bytes, client 1,468 bytes (counted as `var_to_bytes` of each message, not exact wire bytes). |
| `--desync` (client takes 1 HP off one hero at step 3) | Host reported `DESYNC at step 3` and at every step after it. Detection is exact to the step. |
| `--cheat` (client also sends a move for a host hero) | Host rejected it: "does not control party_0_ashbrand". Battle finished in sync. |
| `--other-content` (client pretends its content hash differs) | Host refused: "different build". Client quit cleanly. |

Two fixes I needed on the way, useful for the real version: `multiplayer` is null until the node is in the scene tree, so setup is deferred; and the cloud machine has no IPv6, so the host binds to an address with `set_bind_ip()` (verified, [S6]), now the optional `--bind=IP` flag.

What the prototype does **not** do yet (honest list): it does not check the *shape* of an incoming dictionary before reading it (a malformed message would error, not crash the PC, but the real version must check); it does not dry-run a proposal in the sim before committing; it checks checksums one way only; it has a 60-second safety timeout instead of real disconnect handling.

### 5.3 Challenge code format (verified)

`code_and_webrtc.gd`: 12 characters in Crockford base-32 (no I, L, O, U, so they are hard to misread), shown as `XXXX-XXXX-XXXX`. It packs the 32-bit seed (the game's seeds come from `randi()`, 32 bits, verified [R10]), a 16-bit build tag, and a check value. 10,000 of 10,000 random codes decoded back correctly; 9,595 of 10,000 codes with one typo were rejected (96 %). Example: `0000-2291-MAX5`.

### 5.4 Is a shared seed fair across a run? (verified: no)

`seed_fairness.gd`, seed 777:
- **Endless:** wave 1 is the same for both players. Player B loses two heroes; at the reward screen B is offered a revive, which draws a random number A never draws. **Wave 2 differs**: A meets `time_eater, mire_gnawer, marsh_brute`, B meets `time_eater, marsh_brute, hollow_sentinel`. (With only one fallen hero the revive pick is `randi_range(0, 0)`, which draws nothing, so I needed two to show it.)
- **Node-map run:** player B pays for one shop refresh before the first fight. **Fight 1 differs**: A `hollow_sentinel, mire_gnawer, mire_gnawer`, B `mire_gnawer, hollow_sentinel, mire_gnawer`.

The cause is in the code: one `rng` in `EndlessRun` picks waves, battle seeds, rewards and revives (verified, [R6]); in `RunState` the shop refresh and fight picks share `_rng` (verified, [R5]). Fix (after phase E): one stream per purpose, `hash([seed, "fights"])`, `hash([seed, "shop"])`, `hash([seed, "rewards"])`, exactly like the existing boss and weapon streams.

### 5.5 WebRTC and UPnP in stock 4.8 (verified)

`WebRTCPeerConnection.new().initialize()` printed "No default WebRTC extension configured" and "_initialize must be overridden", **yet returned OK**. So a check of the return value alone would wrongly say it works; it needs `webrtc-native` (verified, [S9]). The `UPNP` class is present and usable (verified, [S5]).

### 5.6 How to repeat the lab

See [`28-scratch/README.md`](28-scratch/README.md). Short version: copy the project (not into the repo), put the scripts in `scratch_net/`, import once headless, then for example:

```
godot --headless --path . -s res://scratch_net/lockstep_net.gd -- --host
godot --headless --path . -s res://scratch_net/lockstep_net.gd -- --client --addr=127.0.0.1
```

### 5.7 What I could not test

- Real internet, real routers, Tailscale, noray, and packet loss or delay (cloud machine, no second network; noray's install needs your yes).
- **Windows against Windows, and Windows against Linux.** All runs were Linux x86-64 against itself.
- An exported build (the content hash and build ID question).
- Steam, EOS, Nakama, Colyseus, Photon, PlayFab, W4: read only, nothing run.

---

## 6. Security and cheating, only as much as a friend trial needs (question 4)

The friend is trusted, so the real risks are **strangers reaching your PC** and **a bad message crashing or confusing the game**, not a cheating friend.

1. **No public open port.** Over Tailscale, bind the host to its Tailscale address with `set_bind_ip()` so only your tailnet can reach it (verified that the method exists, [S6]; guess on the setup). Do not port-forward.
2. **Keep `allow_object_decoding` off.** It is off by default in `SceneMultiplayer` (verified, [S7]); turning it on lets the other side send objects, which the docs warn can run code. Our messages are plain dictionaries, so we never need it.
3. **Check every message:** right step number, sender owns that hero, the dictionary has exactly the expected keys and types, the move id is one that hero has (verified in the prototype for the first two; the shape check is the gap noted in 5.2). The Godot docs' multiplayer page has a section on exactly this, telling you to validate what clients send (verified, [S2]).
4. **Build check before anything else** (verified in the prototype).
5. **Close the door once the friend is in:** `SceneMultiplayer.refuse_new_connections = true` (verified, [S7]); the prototype server also allows only one client (`create_server(port, 1)`).
6. **Optional:** a short password checked in `SceneMultiplayer.auth_callback` (verified that it exists, [S7]); and ENet can encrypt with DTLS (verified, [S6]). Tailscale already encrypts everything (verified, [S14]), so DTLS is only worth it for option A or C.
7. **What lockstep does not protect:** both sides see the whole battle state. The game has no hidden information that matters between two co-op players, so this is fine (guess).

---

## 7. Recommendation and minimal plan (question 5)

**Recommendation: a live two-player co-op battle, synced by sending choices only (host as sequencer and clock, two-way checksums), over Godot's built-in ENet, played over Tailscale first; add a noray join code later only if needed.**

Why: it is the only option that is really "play together"; the deterministic sim already makes the sync small (2 KB a battle, measured); ENet is built in and the whole flow already worked in a prototype on 4.8; Tailscale removes NAT and open ports for free and keeps the game off the public internet, which matches the vision's "no public online play" [R2]; and noray reuses the same ENet code, so nothing is thrown away. Skip versus, Steam, EOS, Nakama, Colyseus, Photon, PlayFab and WebRTC for now: each adds accounts, terms, servers or extensions for no gain at two players.

### Before anything else: two questions only you can answer

1. **Sending a build to a friend.** A co-op or challenge build contains the borrowed HSR-derived models. The vision allows them in this private build but says anything shown publicly gets replaced [R2]. Whether a private copy to one friend is fine is your call. If not, Parsec streaming (option L) lets a friend try it today with no build leaving your PC.
2. **The repo is public** (GitHub reports `private: false`, about 223 MB, verified via the API). Anyone could already download the assets from it; that is a separate decision, raised elsewhere.

### The plan

| Step | When | What | Effort | Mark |
|---|---|---|---|---|
| **0. Prove the link** | Now (no game code) | Install Tailscale on two of your own computers (your step, it changes settings on your devices). Copy the project to a scratch folder on each, add `28-scratch/` as `scratch_net/`, and run `--host --bind=<host's 100.x address>` on one and `--client --addr=<that address>` on the other, Windows `Godot.exe` on at least one side. Ideally put one computer on a phone hotspot so it is a real other network. Success = same final checksum on both, 0 desyncs. This tests the connection, Tailscale and **cross-machine determinism** in one go. | ~1 hour | guess (effort) |
| 1. Input seam | After phase E | Route the ~15 input call sites in `battle.gd` through one `BattleInput` object; local mode behaves exactly as now (existing tests must stay green). | ~1 day | guess |
| 2. Net session | After 1 | An autoload: host / join by address, handshake with a baked build ID, host as sequencer and clock (enemy and auto turns are commits too), message shape checks, two-way checksums, stop and save both input logs on desync, host takes over on disconnect. | 1–2 days | guess |
| 3. Host / join screen | After 2 | "Host" shows your Tailscale address; "Join" has one box. Owner of each hero shown on its card. | ~0.5–1 day | guess |
| 4. (Optional) join code | Later | noray: self-host it on a small server with 3-word codes, swap "address" for "code" in the join box. | ~1 day + a server (~$5/month, guess) | guess |
| 5. (Optional) async challenge | Any time after phase E | Split run RNG into streams, add the challenge code box and a result screen. | ~1 day | guess |

**Total for a playable co-op battle: about 3 to 5 days of work after phase E (guess).**

---

## 8. Self-review: limits and what could be wrong

- The effort numbers are guesses from reading the code, not from building it.
- All determinism evidence is from one OS and CPU type. If Windows and Linux disagree, the fix is "both players on the same OS build" (fine for friends, all on Windows), or replacing `pow()`-style math in the sim with tables; step 0 settles it.
- My co-op prototype ran enemy turns eagerly, not paced by the host; the real version needs the host-as-clock design in 3.3, which I did not build.
- I did not run noray, Tailscale or any vendor SDK. Their claims (codes, relay fallback, free tiers) come from their own docs and pages.
- Vendor pages (Photon, Colyseus, Heroic Cloud, W4, Parsec, EOS) change often; their marks are "reported" and they are dated.
- The fun comparison is my judgement, not a test with players.
- I did not look for hidden-information cheats because the game has none between co-op partners; versus would change that.

---

## Sources

All read 2026-12-14 unless noted. Godot docs were read from the `godot-docs` repository source (branch `4.8`, commit `a272665`, 2026-12-10) and Godot class docs from the `godot` repository at tag `4.8-stable`, because the web pages were cut short when fetched; the links below point at the matching web pages and source files.

**This repo** (read at `main` `c8937bf`)
- [R1] verified. `docs/research/README.md`, line 71 (briefs frozen until phase E). https://github.com/Mustafa-Abdelaal/gameboy/blob/main/docs/research/README.md
- [R2] verified. `docs/product/vision.md`, lines 22 and 31 (friend trial last; no public online play; public art replaced). https://github.com/Mustafa-Abdelaal/gameboy/blob/main/docs/product/vision.md
- [R3] verified. Report 18, determinism and RNG-stream sections. https://github.com/Mustafa-Abdelaal/gameboy/blob/main/docs/research/results/18-combat-depth-break-weakness-turns.md
- [R4] verified. `tests/unit/combat/test_battle_flow.gd`, line 58.
- [R5] verified. `game/run/run_state.gd`, lines 92–97 (seeded streams), 588–591 (shop and fight share `_rng`).
- [R6] verified. `game/run/endless_run.gd`, lines 36, 99, 105, 168, 179, 215 (one `rng` for everything).
- [R7] verified. Report 29 (no networking changes in 4.8). https://github.com/Mustafa-Abdelaal/gameboy/blob/main/docs/research/results/29-godot-4-8-whats-new-for-us.md
- [R8] verified. `game/battle/battle.gd`, the input call sites listed in section 3.3; lines 635 and 660 (run seeds).
- [R9] verified. `game/combat/battle_sim.gd` (seeded RNG, queue and resolve methods, float action values with `TIE_EPSILON`).
- [R10] verified. `game/main/team_select.gd:259`, `game/run_ui/run_session.gd:61` (seeds from `randi()`).

**Godot 4.8**
- [S1] verified. Godot 4.8 release page. https://godotengine.org/releases/4.8/
- [S1b] reported. GamingOnLinux, Godot 4.8 release coverage, 2026-12-11. https://www.gamingonlinux.com/
- [S2] verified. High-level multiplayer (port forwarding, peers, secure design). https://docs.godotengine.org/en/4.8/tutorials/networking/high_level_multiplayer.html (source `tutorials/networking/high_level_multiplayer.rst`)
- [S3] verified. WebRTC tutorial (native needs a GDExtension). https://docs.godotengine.org/en/4.8/tutorials/networking/webrtc.html
- [S4] verified. `RandomNumberGenerator` class reference (algorithm is an implementation detail; `state`). https://github.com/godotengine/godot/blob/4.8-stable/doc/classes/RandomNumberGenerator.xml
- [S5] verified. `UPNP` class reference. https://github.com/godotengine/godot/blob/4.8-stable/modules/upnp/doc_classes/UPNP.xml
- [S6] verified. `ENetMultiplayerPeer` (`set_bind_ip`, `create_server` max clients) and `ENetConnection` (DTLS). https://github.com/godotengine/godot/tree/4.8-stable/modules/enet/doc_classes
- [S6b] verified. `@GlobalScope.hash()` example. https://github.com/godotengine/godot/blob/4.8-stable/doc/classes/@GlobalScope.xml
- [S7] verified. `SceneMultiplayer` (`allow_object_decoding` default false, `auth_callback`, `refuse_new_connections`). https://github.com/godotengine/godot/blob/4.8-stable/modules/multiplayer/doc_classes/SceneMultiplayer.xml
- [S8] verified. `ProjectSettings` `editor/export/convert_text_resources_to_binary` (default true). https://github.com/godotengine/godot/blob/4.8-stable/doc/classes/ProjectSettings.xml
- [S9] verified. webrtc-native README (Godot 4.1+). https://github.com/godotengine/webrtc-native

**Join codes, relays, VPN**
- [S10] verified. noray README and `.env.example` (commit `7ae8054`, v1.5.6). https://github.com/foxssake/noray
- [S11] verified. netfox README and `docs/hosting.md` (commit `339830e`; public noray instance and its limits). https://github.com/foxssake/netfox
- [S12] verified. Tailscale, Sharing your nodes with other users. https://tailscale.com/kb/1084/sharing
- [S13] verified. Tailscale pricing (Personal plan). https://tailscale.com/pricing
- [S14] verified. Tailscale connection types (direct and DERP relay). https://tailscale.com/kb/1257/connection-types

**Platforms and services**
- [S20] verified. Steam Direct fee. https://partner.steamgames.com/steamdirect
- [S21] verified. Steam Datagram Relay. https://partner.steamgames.com/doc/features/multiplayer/steamdatagramrelay
- [S22] verified. steam-multiplayer-peer (v0.2.3, paused). https://github.com/expressobits/steam-multiplayer-peer
- [S23] reported. GodotSteam. https://godotsteam.com/
- [S24] verified. EOSG, Epic Online Services for Godot. https://github.com/3ddelano/epic-online-services-godot
- [S25] reported. Epic Online Services overview (free, no royalty). https://onlineservices.epicgames.com/
- [S26] verified. Nakama (open source). https://github.com/heroiclabs/nakama
- [S27] reported. Heroic Labs pricing. https://heroiclabs.com/pricing/
- [S28] reported. Colyseus Godot SDK docs. https://docs.colyseus.io/
- [S29] reported. Photon Fusion for Godot (3.0.0 Preview, Build 684, 2026-10-26). https://doc.photonengine.com/
- [S30] reported. W4 Cloud (beta). https://w4games.com/
- [S31] reported. Parsec pricing (free personal use). https://parsec.app/pricing
- [S32] reported. Steam Remote Play. https://store.steampowered.com/remoteplay
- [S33] reported. PC Gamer, Remote Play Together guest links, 2021-02-27. https://www.pcgamer.com/

**Lockstep and determinism**
- [S34] reported. Glenn Fiedler, Deterministic Lockstep, Gaffer On Games, 2014-11-29. https://gafferongames.com/post/deterministic_lockstep/
- [S35] reported. Glenn Fiedler, Floating Point Determinism, Gaffer On Games, 2010-02-24. https://gafferongames.com/post/floating_point_determinism/
- [S36] reported. Choosing the right network model for your multiplayer game, mas-bandwidth, 2024-05-27. https://mas-bandwidth.com/choosing-the-right-network-model-for-your-multiplayer-game/
- [S37] reported. Paul Bettner and Mark Terrano, 1500 Archers on a 28.8: Network Programming in Age of Empires and Beyond, 2001-03-22. https://www.gamedeveloper.com/programming/1500-archers-on-a-28-8-network-programming-in-age-of-empires-and-beyond

**Lab** (verified, run 2026-12-14 on Godot 4.8-stable Linux x86-64, headless): the scripts in [`28-scratch/`](28-scratch/).
