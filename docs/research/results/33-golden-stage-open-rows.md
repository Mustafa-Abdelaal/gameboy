> **34 unticked rows:** 13 built, 11 partly built, 2 truly open, 7 no longer wanted, 1 only the owner can settle.
> Checked on 2026-12-30 by reading code, data files and git history. Nothing was run or played, so "built" means "there and hooked up", not "looks good".

# Which unticked rows of the golden battle plan are really still open

The plan is `docs/plans/golden-stage.md`. The **golden battle** is the one showcase fight: Alice, Archer, Welt and Madara against a wave of small enemies and then the boss, Flame Reaver (`content/encounters/golden.tres`, commit `d6e6b739`, 27 December).

Words used below:
- **Ultimate:** a hero's big special move.
- **Clip:** one recorded body movement.
- **Skin:** the file that says which clips, sounds and effects a character uses.
- **Timeline:** a move's script, listing what happens at which moment.
- **Effect:** the flashes, sparks and shapes drawn on screen during a move.
- **Toon look:** drawing a 3D model so it looks like a cartoon.

## Every unticked row

| Line | Row in plain words | Verdict | Proof |
|---|---|---|---|
| 313 | G47: ultimates have rich, film-like effects | Built (for the golden four) | All its other sub-rows are ticked. Welt and Archer: `content/presentation/fx_schedules/{welt,archer}_ultimate.tres` (`de0409e7`, `68ca4ee1`); Alice has her own (row G87); Madara has his own. Only Phainon and Gilgamesh lag, and they are not in this battle |
| 361 | G47-5: a tool that converts Star Rail's effects | No longer wanted | The plan's "Change, 2026-12-19" note: "effects are our own, not converted from Star Rail" (`255b9999`). The same note says not to hand the job to anyone else |
| 367 | G47-6: finish that conversion | No longer wanted | Same note: "A Need on G47-5 or G47-6 counts as met" |
| 417 | G47e: Phainon's ultimate effects | Partly built | `fx_schedules/phainon_ultimate.tres` shows only a full-screen character picture (`a59b7897`), used by his skin; no effects of his own. `docs/queue.md` line 170: "Phainon's ultimate is a placeholder on purpose: leave it" |
| 422 | G47f: Gilgamesh's ultimate effects | Partly built | Same: `fx_schedules/gilgamesh_ultimate.tres` holds only the picture |
| 498 | G50: heroes run in at the start, strike a victory pose, have moving faces | Partly built | Faces are done (`content/presentation/faces/`, `868f6578`). Alice and Madara have their own entrance and victory (`459f9808`). Welt's and Archer's skins still reuse other clips: the ultimate's get-ready pose as the entrance, a team-screen stance as the victory |
| 505 | G51: heroes speak at every moment | Partly built | `game/battle/voice_director.gd` with `content/presentation/voice_rules.tres`, used by `battle.gd` (`566a9a0e`). Missing: a line when an ally goes down and one while waiting on a turn; Madara has no heal, revive or break line. Not checked: that each moment really plays in a test fight |
| 521 | G53: short spoken exchanges between characters | Partly built | One hero speaks at the start (`battle.gd` about line 1210) and one at victory; the boss speaks on arriving, changing phase and being broken (`content/skins/flame_reaver_default.tres`). Missing: a second hero in the opening, a hero answering the boss, skipping an exchange |
| 534 | G55: Saber's moves and camera | No longer wanted for this battle (my reading) | Saber is no longer in the golden team (`docs/handoffs/2026-12-27-mega/START.md`: "Golden team: Alice, Archer, Welt and Madara"). No line says outright to drop the row |
| 539 | G56: Archer's basic and light attacks with camera moves | Built, another way | `content/presentation/timelines/archer_basic.tres` and `archer_light.tres` with own effects, used by his skin (`033ca75c`, `dde92407`). The cameras are our own, not Star Rail's recorded ones |
| 544 | G57: Mydei's light and heavy | Built | `fx_schedules/mydei_light.tres` and `mydei_heavy.tres`, used by his skin (`7e3035e9`). He has since left the golden team |
| 580 | G62: whole-screen effects (colour, blur, focus) | Partly built | `game/battle/screen_fx.gd` does only a colour split and a white flash, used by Welt's ultimate (`54483b47`). No colour tinting, background blur or focus effect, and no other ultimate uses it |
| 587 | G63: compare every camera against Star Rail | Partly built | Cameras are being fixed move by move (for example `290787a4`), but no side-by-side pass or its pictures exist |
| 615 | G67: music and sound mix | Partly built | Second-phase music (`4cf8c7e8`), a victory jingle (`content/audio/audio.tres`, played by `battle.gd`) and music lowering under voices are all there. Missing: loop points for the two main battle tracks (they just restart), and no recorded loudness check of a whole fight |
| 628 | G69: small leftover faults from earlier notes | Truly open | No record that the list was gone through. Some items need eyes (pose pop, rings off screen, how far heads turn); the Mydei ones matter less now he has left the team |
| 633 | G70: the game still runs fast with all the effects | Truly open | The last speed measurement is from 19 December (`docs/state-log.md`), before the newer effects |
| 638 | G71: a written "does this look like a top-budget game" check | Only the owner can settle | `docs/art/aaa-check.md` does not exist. `CLAUDE.md` now says "The owner judges FEEL by playing" |
| 649 | G72: put Saber's moves on Gintoki | No longer wanted | Gintoki got four moves of his own instead (`docs/plans/gintoki-moves.md`, on the owner's order), and the golden team does not include him or Saber |
| 656 | G73: make her clips fit him | No longer wanted | Same |
| 661 | G74: Gintoki's sword | Built | `pipeline/gintoki/weapons.json` and `clip_weapons.json`: a wooden sword that sits at the hip or in a hand (`9bea9836`). Grip in every frame not checked |
| 666 | G75: cartoon look, moving hair and clothes | Partly built | Cartoon look is on (`toon_preset` in `content/skins/gintoki_default.tres`, `8d9556c5`). His hair and clothes do not move on their own (`docs/research/results/32-motion-layers-audit.md`) |
| 671 | G76: Gintoki's face | Built | `content/presentation/faces/gintoki.tres` (`d30bbe7d`, `1059e3e3`). Mouth movement is a separate queue row (L24) |
| 676 | G77: Gintoki joins the golden battle in Saber's place | No longer wanted | The golden team is Alice, Archer, Welt and Madara |
| 681 | G78: compare him with Saber | No longer wanted | Same |
| 690 | G80: Alice's set of moves | Built | `content/moves/alice_*.tres` and `content/characters/alice.tres` (`033b7ca5`, `fff7dc64`, `10d0d43e`). The planned design note was not written and the balance robot's comparison was not checked |
| 696 | G81: Alice's model looks right | Built | Cartoon materials and face fixes (`4b26d006`, `4d48c817`). Owner, 27 December: "They are happy with Alice only" (`docs/handoffs/2026-12-27-mega/START.md`) |
| 702 | G82: Alice's own body movements | Partly built | Own entrance, hit, defeat and victory (`459f9808`) and an idle pose. Her stun still plays Welt's male clips (`alice_default.tres` lines 76-78) and she has no get-back-up moment |
| 707 | G83: Alice's casting movements | Built | `tools/anim/recipes/AliceCast*.json` and her move timelines (`033b7ca5`, `11da5da2`) |
| 713 | G84: Alice's ultimate body movement | Built | `custom/Alice_Ultimate_StorybookRewrite`, used by her skin (`f97733f6`) |
| 718 | G85: Alice's hair, dress and face move | Built | `content/presentation/alice_cloth.tres` (used by her skin) and `faces/alice.tres` |
| 723 | G86: Alice's attack effects | Built | `fx_schedules/alice_basic/light/heavy/heavy_repeat.tres` and `content/presentation/effects/alice_*.tscn` |
| 728 | G87: Alice's ultimate scene | Built | `alice_ultimate.tres` timeline and effect list. The owner's three later notes are queue row L20 |
| 733 | G88: Alice's sounds and voice | Built | Hit sounds and Japanese voice in her skin (`87d62cf2`, `bd2cc749`). Loudness not measured |
| 738 | G89: put Alice in the golden battle and check | Partly built | She is in `golden.tres` (`d6e6b739`). But `alice.tres` still says `pending_roster = true` (a "not finished yet" flag) and the planned comparison pictures are not there |

Side note: row G49 (line 485 area) is marked blocked, not unticked, so it is not counted.

## What is worth building next

Ordered by how much a player would notice. Only rows that are partly or truly open.

1. **Opening and boss exchanges (G53).** A second hero in the opening and a hero answering the boss. Not in `docs/queue.md`.
2. **Entrance and victory for Welt and Archer (G50).** Seen at the start and end of every fight. Not in the queue.
3. **Alice's stun and get-back-up (G82).** She moves like Welt when stunned. Not in the queue.
4. **Music loops and loudness (G67).** Queue L25 covers confirming the second-phase music and L22 covers unheard sounds; loop points and the whole-fight loudness check are not covered.
5. **Speed check (G70).** Noticed only if the game stutters. Covered by queue L23.
6. **Screen effects (G62).** Not in the queue.
7. **Camera comparison (G63).** Queue rows fix single moves; no row covers the full pass.
8. **Leftover small faults (G69).** Not in the queue (L28 is a different list of small faults).
9. **Missing voice lines (G51).** Not in the queue.
10. **Alice's last checks (G89).** Mostly unseen by a player. Not in the queue.
11. **Outside this battle:** Gintoki's hair and clothes (G75, covered by the queue row MO7, moving hair and clothes for every hero). Phainon's and Gilgamesh's ultimates (G47e, G47f) are not covered; Phainon's is to be left as it is.
