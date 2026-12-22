# Sword clips for Gintoki: what Honkai: Star Rail gives us

**Short answer.** Acheron's clips do **not** show a quick-draw from the hip. She carries her long
sword and sheath in her hands, and her one full draw is a slow two-handed draw over her head.
They do give a good "guard pushed open" hold, two re-sheaths and good after-cut poses. March 7th
(`mar_7th/avatar_10`) really is the two-sword form, and one of her clips is a ready-made
string of cuts with a finisher.

Times are seconds into the source clip. Beats are the frame ranges in
`pipeline/gintoki/moves.md` (60 frames = 1 second). Judged from still strips (front and side),
not from watching them move, and not yet put on Gintoki.

## Picks, by Gintoki beat

| Gintoki beat | Take | Seconds | What is missing |
|---|---|---|---|
| Idle (lazy) | nothing | | Both characters stand poised. Hand-make it |
| Basic: draw bokuto, overhead | nothing for the draw | | Hip draw must be hand-made |
| Basic: the strike and hold (24-48) | Acheron `MazeAttack01` (swings the sword still in its sheath) | 0.0-1.5 | Long one-hander; check the grip |
| Light: low stance (0-20) | nothing | | She never crouches with a sheathed sword |
| Light: thumb pushes guard, hold (20-58) | Acheron `Skill01toSkill02` | 0.25-0.75 | Upright, not low; take arms only |
| Light: draw and vanish (58-64) | nothing | | Hand-make; the vanish hides most of it |
| Light: still pose, back to enemy | Acheron `Skill03_End` | 1.75-2.75, or 3.0-4.67 | Blade is at the shoulder or low, not out at arm's length |
| Light: slide back, click | Acheron `Skill02` | 1.5-3.0 (held partly open, shuts 2.75-3.0) | Or `MazeSkill01` 1.25-2.0, a plain 0.75 s slide |
| Heavy: draw both, cross low (0-18) | nothing | | She starts with swords already out |
| Heavy: hits 1-3 | March `Skill11_Alt` | 0.1-1.3 (cuts, spin, coil) | Retime to three clear hits |
| Heavy: hold raised wide | March `Skill03` | 6.9-7.9 (swords in a wide V) | She stands on one leg; fix the legs |
| Heavy: hit 4, down, freeze | March `Skill11_Alt` | 1.4-2.25 (both raised, sweep down into a deep lunge) | Both swords go the same way, not into an X |
| Heavy: put both away | nothing | | Her swords just disappear |

## Acheron (`acheron/avatar_00`), 16 clips

Her sword is a very long curved blade, held with the sheath in the left hand, not worn at the
hip. Hand positions for Gintoki's shorter katana will need correcting after the transfer.

| Clip | Length | What it shows | Use |
|---|---|---|---|
| `StandBy` | 2.00 | Still, sheathed sword held low behind in the left hand | Not lazy enough |
| `StandBy_01` | 2.00 | Still, blade drawn and held at the shoulder, sheath on the floor | No |
| `TeamStandBy` | 2.00 | Relaxed standing, sheathed | Not lazy enough |
| `MazeAttack01` | 4.00 | One overhead swing with the sheathed sword, lowers it, returns | Basic strike |
| `MazeSkill01` | 4.33 | Deep lunge with drawn blade raised (0-1.0), then re-sheath (1.25-2.0) | Re-sheath |
| `Skill01` | 2.83 | Spin, dash, wide low stance, sword stays sheathed | Low stance reference only |
| `Skill01_Ready` | 1.67 | Turns into a held stance, sheathed sword across the body | No |
| `Skill01_Ready_Loop` | 2.00 | Loop of that stance (measured sheathed; strip is the same pose) | No |
| `Skill01toSkill02` | 2.00 | Guard pushed a few centimetres open and held | Thumb-on-guard hold |
| `Skill02` | 3.98 | Flying dash with blade half out, lands, shuts it at 2.75-3.0 | Slow slide and click |
| `Skill02_Ready_Loop` | 2.00 | Held stance, blade partly open | Hold reference |
| `Skill03_Start` | 3.83 | Aim pose, overhead two-handed draw (2.0-2.25), low two-hand stance | Not a quick-draw |
| `Skill03_01` | 0.95 | Fast dashing slash, blade only | Ultimate material |
| `Skill03_02` | 1.05 | Slashes, then she vanishes (about 0.75 on) | Vanish timing |
| `Skill03_03` | 0.17 | A flash frame, character off screen | No |
| `Skill03_End` | 4.67 | Wide lunging slashes, then stands with back turned | After-cut pose |

## March 7th (`mar_7th/avatar_10`), 9 clips

Two separate sword bones, both visibly used. One sword in each hand at rest.

| Clip | Length | What it shows | Use |
|---|---|---|---|
| `Skill11_Alt` | 4.37 | Alternating cuts and a spin, both raised, sweep down to a lunge, recover | **Best string and finisher** |
| `Skill11` | 3.67 | Raise, hop into one cut, deep lunge held 1.0-1.5 | Second best: one heavy hit |
| `Skill01` | 2.50 | Dash forward about 5 m, airborne spins, leaps back | Too acrobatic; 0.1-0.5 usable |
| `Skill03` | 7.92 | Long ultimate with poses, leap, landing lunge, wide V finish | 5.8-7.9 for the ending |
| `MazeAttack01` | 2.58 | Quick turn with both swords, then relaxed hold | Weak |
| `MazeSkill01` | 2.17 | One sword flourish, then both swords disappear | No real sheathing |
| `Skill02` | 3.75 | Kneels with swords on the floor | No |
| `Passive` | 2.63 | A gesture, no swords in hand | No |
| `StandBy` | 2.00 | Still, one sword low, one behind the back | Heavy's end pose at most |

## Where the files are

- Exports: `C:\Users\Mustafa\Downloads\hsr\acheron\avatar_00` and `...\mar_7th\avatar_10`
  (only the named clips, plus model and textures).
- Playable copies and picture strips (git-ignored): `pipeline/gintoki/work/sword_src/<name>/`.
  `full.glb` is body, weapon and clips; `strips/`, `fine/` and `rest/` hold the pictures.
  They were played in headless Blender, not imported into Godot.
