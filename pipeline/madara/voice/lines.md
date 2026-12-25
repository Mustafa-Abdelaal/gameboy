# Madara's voice lines

Read by `tools/voice/voice.sh madara ...` (how: `.claude/skills/voice-lines/SKILL.md`). He is calm, deep, bored and
superior. He never shouts and never sounds tired (`pipeline/madara/briefs/Madara_design.md`). Only rows that start with
`V |`, `R |`, `K |` or `L |` count.

His moves are not built yet, so nothing here is wired into the game. The idle row names a form that does not
exist yet (`Madara_Idle_Gunbai`); rename it to whatever that form gets called.

V: the hero. Folder with his real clips (`<n>_audio.wav` + `<n>_metadata.json` with the words), skin, colour of the subtitle.
The real clips are his English game voice (Neil Kaplan, Naruto Shippuden). Sources are in each `_metadata.json`.

V | speaker | Madara
V | skin | madara_default
V | real | madara_en
V | colour | 0.92, 0.36, 0.3
V | loud | -17

R: a mood and the real clips that sound like it. The model copies the voice AND the mood of the clip.

R | bored | 104 112 107 110
R | command | 102 103 105 108
R | amused | 205 111 206 107
R | low | 108 109 110

K: a sound of the game. Where it plays: `form <Name>` (the frame is the N row in that form), `ultimate` (the N row in the
ultimate's card) or a field of the skin (`hurt_sound`, `hurt_heavy_sound`, `defeat_sound`). Then volume dB, chance, priority
(a higher one cuts a lower one off; 2 and up makes the other sounds step back), seconds before it may come again.
The game has no slot for a line said while standing idle, so `madara_vo_idle` will be saved but never played until there is one.

K | madara_vo_basic | form Madara_Basic_GunbaiStrike | -2 | 0.8 | 1 | 0
K | madara_vo_light_burn | form Madara_Light_GreatFireAnnihilation | -1 | 1 | 2 | 0
K | madara_vo_light_katon | form Madara_Light_GreatFireAnnihilation | 0 | 1 | 2 | 0
K | madara_vo_heavy | form Madara_Heavy_AshenWarden | -1 | 1 | 2 | 0
K | madara_vo_ult_fall | ultimate | 0 | 1 | 3 | 0
K | madara_vo_ult_second | ultimate | 1 | 1 | 3 | 0
K | madara_vo_idle | form Madara_Idle_Gunbai | -3 | 1 | 0 | 0
K | madara_vo_hurt | hurt_sound | -4 | 0.7 | 0 | 1
K | madara_vo_hurt_heavy | hurt_heavy_sound | -3 | 1 | 1 | 0.5
K | madara_vo_die | defeat_sound | -2 | 1 | 3 | 0

L: a sound file. Two files with the same key: the game picks one each time.
file | key | mood | words (the subtitle) | shortest-longest seconds | what the model says. ` / ` parts several ways to say
it; in a longer sentence the words to cut out stand in [ ].

L | madara_hmph | madara_vo_basic | bored | Hmph. | 0.25-0.9 | real:301[Hmm.] / [Hmph.] How very dull. / Hmph. / [Hmm.] Is that the best you can do? / [Hmph.] Child's play. / Hmm.
L | madara_pathetic | madara_vo_basic | bored | Pathetic. | 0.45-1.2 | [Pathetic.] Is that all you have? / Pathetic. / How utterly [pathetic.]
L | madara_is_that_all | madara_vo_basic | bored | Is that all? | 0.6-1.4 | Is that all? / [Is that all?] Then stand aside.
L | madara_burn | madara_vo_light_burn | command | Burn. | 0.3-0.9 | [Burn.] All of you. / Burn. / Now, all of you, [burn.] / [Burn.] Every last one of you. / Let the whole field [burn.]
L | madara_katon | madara_vo_light_katon | command | Katon: Gouka Mekkyaku! | 1.2-2.8 | Katon: Gouka Mekkyaku! / Katon! Gouka Mekkyaku. / カトン、ゴウカメッキャク! / 火遁、豪火滅却!
L | madara_place | madara_vo_heavy | command | Know your place. | 0.8-1.8 | Know your place. / [Know your place.] You stand before an Uchiha.
L | madara_behold | madara_vo_heavy | command | Behold the power of the Uchiha. | 1.4-3.0 | Behold the power of the Uchiha.
L | madara_withstand | madara_vo_heavy | command | You cannot withstand this. | 1.1-2.4 | You cannot withstand this.
L | madara_fall | madara_vo_ult_fall | command | Fall. | 0.3-1.0 | [Fall.] From the heavens. / Fall. / Now, let the heavens [fall.] / [Fall.] All of you. / And now, you [fall.]
L | madara_second_one | madara_vo_ult_second | amused | What will you do about the second one? | 1.7-3.4 | What will you do about the second one?
L | madara_disappointing | madara_vo_idle | amused | How disappointing. | 0.8-1.9 | How disappointing. / [How disappointing.] I expected more.
L | madara_oh | madara_vo_hurt | amused | Oh? | 0.2-0.8 | [Oh?] So you can fight. / Oh? / [Oh?] You can still stand. / [Oh?] How did you manage that?
L | madara_not_bad | madara_vo_hurt | amused | Not bad. | 0.4-1.2 | [Not bad.] For a child. / Not bad.
L | madara_interesting | madara_vo_hurt_heavy | amused | Interesting. | 0.6-1.5 | [Interesting.] You may yet amuse me. / Interesting.
L | madara_die | madara_vo_die | low | So... it ends here. | 1.1-2.8 | So... it ends here. / So, this is where it ends. [So... it ends here.]
