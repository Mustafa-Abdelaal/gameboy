# Madara's voice lines

Read by `tools/voice/voice.sh madara ...` (how: `.claude/skills/voice-lines/SKILL.md`). **He speaks Japanese** (voice actor
Naoya Uchida); the subtitles are English and say what the Japanese says. He is calm, deep, bored and superior; he never
shouts and never sounds tired (`pipeline/madara/briefs/Madara_design.md`). Most lines are **real recordings**
(`real:<clip>[words]`); only the one that has no real line is spoken by the voice model. The ultimate's
second line is cut from the anime scene itself (`inbox/madara/footage/voice/1_second_meteor_voice_only.wav`, 2.05 to 3.80 s). Only rows that start with
`V |`, `R |`, `K |`, `L |` or `H |` count.

V: the hero. Folder with his real clips (`<n>_audio.wav` + `<n>_metadata.json` with the words), skin, colour of the subtitle,
language. The clips have no music and no other speakers: 1xx are from his voice in Ultimate Ninja Storm Connections
(youtube.com/watch?v=p3782qliGRg), 2xx from the card voices of Naruto Shinobi Collection (g0HgZy2g4XY, dead silent between
lines), 3xx are longer calm lines from the first video, used only to copy the voice.

V | speaker | Madara
V | skin | madara_default
V | real | madara_jp
V | language | Japanese
V | colour | 0.92, 0.36, 0.3
V | loud | -17

R: a mood and the real clips that sound like it. The model copies the voice AND the mood of the clip.

R | amused | 301 303 302
R | low | 304 305 306

K: a sound of the game. Where it plays: `form <Name>` (the frame is the N row in that form), `ultimate` (the N row in the
ultimate's card) or a field of the skin (`hurt_sound`, `hurt_heavy_sound`, `defeat_sound`). Then volume dB, chance, priority
(a higher one cuts a lower one off; 2 and up makes the other sounds step back), seconds before it may come again.
K | madara_vo_basic | form Madara_Basic_GunbaiStrike | -2 | 0.8 | 1 | 0
K | madara_vo_light | form Madara_Light_GreatFireAnnihilation | 0 | 1 | 2 | 0
K | madara_vo_heavy | form Madara_Heavy_SusanooSweep | -1 | 1 | 2 | 0
K | madara_vo_ult_fall | ultimate | 0 | 1 | 3 | 0
K | madara_vo_ult_second | ultimate | 1.5 | 1 | 3 | 0
K | madara_vo_hurt | hurt_sound | -4 | 0.7 | 0 | 1
K | madara_vo_hurt_heavy | hurt_heavy_sound | -3 | 1 | 1 | 0.5

L: a sound file. Two files with the same key: the game picks one each time.
file | key | mood | words (the subtitle) | shortest-longest seconds | what the model says. ` / ` parts several ways to say
it; in a longer sentence the words to cut out stand in [ ].

L | madara_unsightly | madara_vo_basic | amused | How unsightly. | 0.5-1.8 | real:105[醜いな]
L | madara_dull | madara_vo_basic | amused | A dull opponent. | 0.8-2.0 | real:104[つまらぬ相手だ]
L | madara_your_limit | madara_vo_basic | amused | So that is your limit. | 1.0-2.6 | real:109[それがお前の限界]
L | madara_katon | madara_vo_light | amused | Fire Style: Great Fire Annihilation! | 1.5-2.9 | real:201[火遁、豪火滅却]
L | madara_end_it | madara_vo_heavy | amused | Let me put an end to it. | 0.7-2.0 | real:101[終わらせてやろう]
L | madara_blow_away | madara_vo_heavy | amused | I will blow you away. | 0.9-2.0 | real:106[消し飛ばしてやる]
L | madara_shatter | madara_vo_heavy | amused | Shatter. | 0.5-1.5 | real:107[砕け散れ]
L | madara_fall | madara_vo_ult_fall | amused | Tengai Shinsei. | 0.8-1.8 | real:102[天碍震星]
L | madara_second_one_anime | madara_vo_ult_second | amused | And what will you do about the second one? | 1.0-2.6 | real:1_second_meteor_voice_only
L | madara_oh | madara_vo_hurt | amused | Oh? | 0.3-1.4 | real:202[ほう]
L | madara_not_bad | madara_vo_hurt | amused | Oh, not bad. | 1.0-2.4 | real:103[なかなかやるな]
L | madara_you_wretch | madara_vo_hurt_heavy | amused | Why, you... | 0.8-2.2 | real:108[こやつめ]

H: a sound set by hand in `content/audio/sounds/madara.tres`; `wire` leaves its sound, subtitle and skin field alone.
The defeat cry is two wordless real recordings from Storm (`madara_death_cry.wav`, `madara_death_cry_2.wav`, sources in
`docs/assets/madara.md`), with no shared defeat sting under them. It replaced the spoken `madara_die.wav`, which is unused.

H | madara_vo_die
