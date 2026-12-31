# Sonic: first moves from real clips (queue row H40)

**NOT IN THE GAME.** The kick and roll clips come out broken on Sonic's skeleton: the joint check
(`tools/anim/ready_check.sh sonic`, 2026-12-31) found knees bent the wrong way (limb twisted up to 180
degrees), elbows backwards and the spine past 90 degrees. His skin still plays the old `custom/` moves.
Fix how free-library clips are fitted to his short body first, then use the plan below. Draft join list
and hit marks: `h40/joins_draft.json`, `h40/sonic_marks_draft.tres.txt`.

Plan: cut and joined by `h40/joins_draft.json`; built by `h40/import.sh`, then `tools/anim/join_clips.gd` on the draft list. Sonic has no animation clips
of his own (his downloads are models only), so these come from the free libraries. No pose typed by
hand, no effect added, the kit did not change.

## Chain lines

- Basic, Homing Attack: jumps, curls into a ball, comes out with a kick, lands.
- Light, Light Speed Dash: flying kick, flip kick, spinning kick, the hardest last.
- Heavy, Spin Dash: rolls on the spot three times to rev up, lands.
- Ultimate, Super Sonic: twirls in the air, curls, flies through with a kick.

## Shot table (seconds are inside the new clip)

| Move | New clip | Taken from | Why | Length | Hits (kit) | Contacts |
|---|---|---|---|---|---|---|
| Basic | `Shared_sonic_basic` | UAL1 `Jump_Start`, `Roll`; stock `Flying_Kick`; UAL1 `Jump_Land` | the only jump and curl in the libraries | about 2.2 | 1 | 1.4 |
| Light | `Shared_sonic_light` | stock `Flying_Kick`, `Flip_Kick`, `Chapa_Giratoria` | three different moving kicks | about 1.9 | 3 | 0.25, 0.8, 1.55 |
| Heavy | `Shared_sonic_heavy` | UAL1 `Roll` three times, `Jump_Land` | a spinning ball revving | about 2.6 | 1 | 1.8 |
| Ultimate | `Shared_sonic_ultimate` | stock `Butterfly_Twirl`, UAL1 `Roll`, stock `Flying_Kick` | an airborne spin, then the strike | about 3.1 | 2 (all enemies) | 0.75, 2.55 |

Still missing: the clips do not travel toward the enemy by themselves.
