# 28 scratch: lockstep and friend-trial lab scripts

Scratch scripts for research report [28](../28-multiplayer-friend-trial.md). **Not game code.** They were written and run on Godot 4.8-stable (Linux, headless) in a copy of the project outside the repo. Nothing here is loaded by the game.

Godot imports `.gd` files anywhere under the project, so to keep the real project clean, run them in a **copy**:

1. Copy the project to a scratch folder (not inside the repo).
2. Copy these `.gd` files into `scratch_net/` in that copy.
3. Import once: `godot --headless --path . --import`.

| Script | What it does | Run |
|---|---|---|
| `lockstep_core.gd` | `LockstepCore`: turns a choice into a plain dictionary (keys and ids only), applies a batch to a `BattleSim`, makes a SHA-256 checksum of the sim state, plus a simple bot. Used by the others. | (library) |
| `solo_replay.gd` | Plays the sandbox battle and prints one checksum per step. Run twice and diff. | `godot --headless --path . -s res://scratch_net/solo_replay.gd -- 12345 first` |
| `lockstep_net.gd` + `net_node.gd` | Two-process ENet test, port 47820. Host = sequencer; party slots 0 and 2 are the host's, 1 and 3 the client's. | Host: `... -s res://scratch_net/lockstep_net.gd -- --host [--bind=IP]`<br>Client: `... -s res://scratch_net/lockstep_net.gd -- --client [--addr=HOST_IP] [--desync] [--cheat] [--other-content]` |
| `seed_fairness.gd` | Shows that a shared run seed gives different enemies after different non-battle choices (endless revive, node-map shop refresh). | `... -s res://scratch_net/seed_fairness.gd` |
| `code_and_webrtc.gd` | 12-character challenge code (seed + build tag + check) round-trip and typo test; checks WebRTC and UPnP in stock 4.8. | `... -s res://scratch_net/code_and_webrtc.gd` |

Over Tailscale (report step 0): on the host use `--bind=<host's 100.x address>`, on the client `--addr=<that address>`. Both sides must be the same project copy. Success looks like `[host] all N steps checked, desyncs=0` and the same `final=` checksum on both sides.

Known gaps (see report section 5.2): no shape check of incoming dictionaries, one-way checksum, enemy turns run eagerly instead of host-paced, 60-second timeout instead of disconnect handling. The content hash reads `.tres` text, which only works in an editor copy, not an exported build.
