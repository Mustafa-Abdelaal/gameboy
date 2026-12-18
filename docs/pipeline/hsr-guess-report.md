# What the one-command import guesses, against Archer's hand choices

Written 2026-12-18 at the end of build session two of `tools/pipeline.sh hsr` (steps 6 to 8: cloth, clips, moments).
Design: `docs/pipeline/hsr-one-command-design.md`. The numbers the guesses use are in `content/clip_marks/hsr_guess_limits.tres`.

**One line:** with no hand choices at all, the command rebuilt 15 of Archer's 16 clips exactly (the 16th is 3 frames short), the
whole skin matched on all 21 entries, and the cloth matched on all 62 bones. It differs in two places: it also keeps
one extra clip in place and trims the start of one clip that Archer left whole.

## How it was tested

The test hero is a scratch copy of Archer named `archer_p15` (same game files, built by the new command; never committed).

- **Replay.** Archer's hand choices (the five tables in his manifest: trim, in place, root motion, excluded cloth bones, borrowed
  moments, and his cloth file) were copied into the scratch manifest, marked "hand". The command kept them as they were.
  Result of `tools/pipeline/compare_library.py archer archer_p15`: **0 differences**, 16 clips (same names, lengths, 190 tracks each)
  and 21 skin entries (5 single-clip fields, 9 moments, 7 moves).
- **Fresh.** The same hero with every hand choice removed, so the command had to guess. The 31 clips of the export
  (everything except the camera clips) were asked for, which is more than Archer's 16; 30 came out (`Ani_PassiveSkill_Combo_Empty`
  is empty and the converter skips it).

## What matched

| What | Hand (Archer) | Guess |
|---|---|---|
| Cloth: skirt, belts, pendants, ribbons, hair chains | 6, 2, 2, 8, 4 | 6, 2, 2, 8, 4 (same bones, 62 left to the physics) |
| Root motion kept for the death clip, removed for the attacks | `Die` kept, 8 others removed | same for all 9 |
| Clips that stay in place (the battle moves the hero) | `Skill01`, `MazeAttack01` | both found |
| Start trim (a one-frame snap at the start, cut 0.05 s) | `Hit_H`, `Hit_L`, `MazeAttack01`, `Skill01` | all 4 found, same numbers |
| Ultimate cut down to its action | `Skill03` 3.4 to 6.6 s | 3.43 to 6.62 s (1 frame apart, from where `detect_hits` finds the blows at 4.83 and 5.22 s) |
| Skin moments, moves and the 5 single-clip fields | 21 entries | the same 21 |
| Borrowed moments | entrance and victory borrow `Skill01_Ready` and `TeamStandBy` | the same two |

## What differed

| What | Hand | Guess | Does it matter |
|---|---|---|---|
| In place | not `Hit_H` | also `Hit_H` (the hips leave a straight line by 0.53 m, over the 0.3 m limit) | No harm: a hit reaction that stays on the spot looks the same in battle |
| Start trim | `State_Stun` left whole, though its hips yaw jumps by 74 degrees at 0.03 s | trimmed 0.05 s (1.78 s instead of 1.83 s) | The guess is arguably right: Archer's own journey note lists that jump, it was just never trimmed |
| Root motion table | 9 entries | 30 entries: the same 9, plus an explicit "remove" for the 21 clips Archer left to the old default (and `Die_Loop` kept) | None seen: lengths and track counts of the 16 clips are identical (positions were not compared) |
| Number of clips | 16 | 30 | The extra 14 are clips no battle moment uses yet (`Die_Loop`, the `Skill02_*` chain clips, `PassiveSkill`...); they are listed after the moments step |

## What the guess cannot see

- A trim that is a taste choice, not a break in the clip. `Skill03` worked because the blows sit in the middle of a long clip;
  a clip whose action is at the start and has a long tail would be kept whole.
- A clip where `detect_hits` finds blows on both sides of a camera cut: the command asks one question (`hsr.cut_part.<clip>`).
  No clip of Archer or Phainon has such a cut, so that question is only tested by unit tests.

## Phainon probe (`phainon_probe`, steps 6 to 8, no questions asked)

- 22 clips imported, 6 loops. Cloth: skirt 10 chains, ribbons 10, hair 12 (111 bones). `Cloth*`, `Armor*`, `Guard*`, `Sheeve*`
  bones are not in a family and stay keyed.
- Guessed in place: `Hit_H`, `MazeAttack01`, `Skill01`, `Skill01toSkill02`, `Skill02` (a dash of 18 m), `Skill03`, `State_Stun`.
- `Skill03` (6.4 s) was cut to 0 to 2.37 s on a single blow at 0.97 s: a guess nobody has looked at yet.
- `Skill02_Camera` and `Skill03_Camera` are separate camera-movement clips, not a camera cut inside the character clip. They stay out
  of the import (as in session one). `Skill03_End` is imported but no move plays it: the skin plays one clip per hit, and a follow-up clip
  after the ultimate needs a battle-side hook that does not exist.
- The two form-change clips (`Skill01toSkill02`, `Skill02toSkill01`) are imported and unused for the same reason.
- No portrait picture exists yet (`assets/icons/hsr/heroes/phainon.png`).
