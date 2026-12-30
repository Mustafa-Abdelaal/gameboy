# Battle sound check, 30 December 2026 (run 1 of 2)

Measured from the sound files, not heard. "Loud at" is how far into the file the loud part starts.
"Level" is the loudest 0.4 seconds of the file plus the game's volume setting, in dB (higher is louder;
about 10 dB sounds twice as loud). Nobody has listened yet. Gemini (the listening model) was asked once
and had no free quota left.

## Late or piling-up sounds

| Sound | Measured | Before | After | Judge by ear |
|---|---|---|---|---|
| Archer basic attack, on contact | gunshot loud at 0.31 s, so 0.3 s late, and he uses swords | pistol shot | his sword hit (loud at once) | does the hit land with the blade |
| Archer basic, second swing | swoosh loud about 0.2 s in; started 0.07 s before contact | frame -2 | frame -8 | the two swooshes |
| Archer light swings, Mydei's knuckle crack | on time or early | - | unchanged | - |
| Mydei light "swing" (not a golden-battle hero) | 0.1 s late | - | unchanged | move it if it bothers you |
| Heavy swing, one of three takes (danheng_01) | loud at 0.37 s; the other two are on time | - | unchanged | - |
| Saber light hit, Mydei light hits | 1 and 2 hits a move, at most 2 copies at once | - | unchanged, no pile-up | - |
| Enemy bite | loud at once, 1.2 s long; the gnawer is not in the golden battle | - | unchanged | - |
| Enemy spit (bog spitter, not golden) | loud at 0.21 s; no other real take on disk | - | unchanged | - |
| Sounds at the same moment (Madara's heavy, Alice's ultimate) | 10 or more at once; the game could play 12 | 12 players | 24 players | nothing gets cut off |

## Made-up sounds that still played in the golden battle

Replaced with real sounds already in the project (the choices in `docs/plans/real-sounds.md`).
Level was kept about the same unless a row says otherwise. The new ones are longer (1 to 4 s).

| Sound | Before | After | Judge by ear |
|---|---|---|---|
| Archer light hit | stock pluck, level -26 | Star Rail Archer hit, level about -20 like other hits | volume |
| Archer: mark tick, bow draw | stock beeps | Star Rail | fit |
| Welt: lattice gathers, rises, collapses, breaks | made tones and stock beeps | Welt's Star Rail sounds; "rises" swells 0.6 s in. Rise is also used by Alice's and Shirou's ultimates | rise, in all three |
| Madara: Susanoo rises, rising stone, blade flare, three blades, their booms and low layers, falling rocks, heavy punch | made tones and stock sounds | Naruto Storm sounds | the whole heavy attack and basic attack |
| Pistol reload, at every golden hero's turn start | made-up file | silent | - |

## Pistol reload

No real reload sound is among the project's sounds or the collected exports, as `docs/plans/real-sounds.md`
already said. Nothing was downloaded. Its volume is set to -80 dB, which is silence.

Code fault left for a code helper: `game/battle/battle.gd` around line 1807 plays it for any hero whose
look falls back to the default gun style, so all four golden heroes, none of whom reloads a gun.

## Music

| Check | Result |
|---|---|
| Phase 2 starts at the boss's second half | yes: `battle.gd` around line 2203 plays `boss_loop_phase2` (set in `battle_presentation.tres`) |
| Phase 2 is a different piece, clean | a different recording (no 4 s stretch matches phase 1), no clipped samples |
| Loop of the battle theme | no click. It ends about 10 dB quieter than it starts: judge whether the restart jumps |
| Loop of the boss theme | click: the wave jumped from 0.15 to silence. Now loops back to 0.008 s (step 0.01) |
| Loop of phase 2 | no click, no step |

## Loudness over a fight (plan row G67)

Music in the game sits at about -32 (waves), -28 (boss) and -30 (phase 2). Hero and boss voices are about
-18, typical effects -14 to -19. Music against hits against voices is fine; music volumes not changed.

| Outlier | Before | After | Judge by ear |
|---|---|---|---|
| Welt's death sound | level -36, under the music | -26 | can you hear it |
| Madara's heavy bass | went 1.6 dB over full scale | 3 dB quieter | still heavy enough |

Alice's last line and the voice rules were not touched.

## Madara's ultimate

The first impact's sound is now muffled (`madara_ultimate.tres`, and the note in his form). The timeline
is really rebuilt by `pipeline/madara/ultimate/build.py`, which this run was not allowed to edit: line 121
there needs `muffled = true` on the `madara_ult_land` sound, or a rebuild will drop it.
