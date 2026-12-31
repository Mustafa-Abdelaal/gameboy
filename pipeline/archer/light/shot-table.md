# Archer's light attack: shot table

**The chain in one line:** he looks at us, his arms open, the camera shoots away from him, two spinning swords chase it until they fill the
picture, cut: the first goes through the enemy, the second crosses it and the cross bursts.

Star Rail's own follow-up attack ("Mind's Eye (True)"), film `inbox/archer/references/archer_followup.mp4`. His body is `Ani_PassiveSkill`,
the camera up to the cut is the one that belongs to it (`tracks/hsr/archer_passiveskill.tres`). All other times live in `build.py`: change
them there, then `python3 pipeline/archer/light/build.py`. Seconds of the clip = seconds of the film minus 0.135.

| Time | Shot | Body | Camera | Effect | Two of three that work | Carries over the cut |
|---|---|---|---|---|---|---|
| 0-0.45 | Face, very close | arms up behind his head, looks at us | nearly still, tilted 5 degrees | none | body | starts from his idle |
| 0.45-0.55 | Throw | arms swing out wide, hands open | shoots back from 1 m to 12 m | cyan mist around him | body + camera | no cut |
| 0.55-1.217 | Flight | stands wide, gets tiny | on to 41 m, the horizon tips by 15 degrees | the swords fly to the upper left and lower right, keep pace, then rush at the lens and fill it | camera + effect | the swords cover the cut |
| 1.217-1.55 | Enemy | first sword goes through at 1.367, enemy bends | slow push in | sword, white cut | body + effect | sword still flying the same way |
| 1.55-2.0 | Cross | second blow | goes on pushing in | blue-white cross, burst, shards | camera + effect | burst holds the middle |
| 2.0 | Home | in his idle | the idle shot | gone | | |

**Weight chain:** wind-up 0-0.45, release 0.5, flight 0.55-1.217, hit 1.367 (freeze, flash, shake, wind on the enemy), cross and second hit
1.55, shards until 2.0.

**Seen in the battle strip (31 December):** the body gets its hip travel back through the camera track, so the face sits in the middle. Still
open: at 1.2 s the first sword's trail ends in a hard corner for a moment, and the mist behind him is fainter and more patchy than wanted.
