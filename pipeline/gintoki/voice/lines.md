# Gintoki's voice lines

Read by `tools/voice/voice.sh gintoki ...` (how: `.claude/skills/voice-lines/SKILL.md`). He is bored, deadpan and dry;
serious only in the ultimate. The words are our own, not quotes from the show. Only rows that start with
`V |`, `R |`, `K |` or `L |` count.

V: the hero. Folder with his real clips (`<n>_audio.wav` + `<n>_metadata.json` with the words), skin, colour of the subtitle.
The real clips are his English series dub voice (Michael Daingerfield, Ocean dub): 101-108 in character, 110-112 the actor
speaking in his own voice. They were cut from a video review that plays the dub clips. Sources are in each `_metadata.json`.

V | speaker | Gintoki
V | skin | gintoki_default
V | real | gintoki_en
V | colour | 0.75, 0.84, 0.95
V | loud | -17

R: a mood and the real clips that sound like it. The model copies the voice AND the mood of the clip.

R | bored | 103 105 108 102
R | serious | 110 112 103 108
R | hurt | 104 105 101 102

K: a sound of the game. Where it plays: `form <Name>` (the frame is the N row in that form), `ultimate` (the N row in the
ultimate's card) or a field of the skin (`hurt_sound`, `hurt_heavy_sound`, `defeat_sound`). Then volume dB, chance, priority
(a higher one cuts a lower one off; 2 and up makes the other sounds step back), seconds before it may come again.

K | gintoki_vo_basic | form Gintoki_Basic_OneCut | -2 | 0.8 | 1 | 0
K | gintoki_vo_light | form Gintoki_Light_VanishCut | -1 | 1 | 2 | 0
K | gintoki_vo_heavy | form Gintoki_Heavy_KickAndSend | -1 | 1 | 2 | 0
K | gintoki_vo_ult_sigh | ultimate | 0 | 1 | 3 | 0
K | gintoki_vo_ult_fine | ultimate | 1 | 1 | 3 | 0
K | gintoki_vo_ult_end | ultimate | 1 | 1 | 3 | 0
K | gintoki_vo_hurt | hurt_sound | -4 | 0.7 | 0 | 1
K | gintoki_vo_hurt_heavy | hurt_heavy_sound | -3 | 1 | 1 | 0.5
K | gintoki_vo_die | defeat_sound | -2 | 1 | 3 | 0

L: a sound file. Two files with the same key: the game picks one each time.
file | key | mood | words (the subtitle) | shortest-longest seconds | what the model says. ` / ` parts several ways to say
it; in a longer sentence the words to cut out stand in [ ].

L | gintoki_there | gintoki_vo_basic | bored | There. | 0.2-0.7 | [There.] All done. / There. / [There!] Next one. / There!
L | gintoki_dont_blink | gintoki_vo_light | bored | Don't blink. | 0.5-1.1 | Don't blink. / [Don't blink.] You'll miss it.
L | gintoki_next | gintoki_vo_heavy | bored | Next. | 0.25-0.8 | [Next.] Who else wants some? / Next. / All right, [next.]
L | gintoki_pain | gintoki_vo_ult_sigh | bored | What a pain. | 0.6-1.5 | What a pain. / [What a pain...] honestly. / Haah, [what a pain.]
L | gintoki_fine | gintoki_vo_ult_fine | serious | ...Fine. | 0.3-1.0 | [Fine.] Have it your way. / Fine. / [Fine.] You asked for it.
L | gintoki_weeks_issue | gintoki_vo_ult_end | bored | That was this week's issue. | 1.2-2.2 | That was this week's issue.
L | gintoki_ow | gintoki_vo_hurt | bored | Ow, ow. | 0.4-1.1 | Ow, ow. / [Ow, ow!] That stings. / [Ow, ow.] Seriously?
L | gintoki_hey | gintoki_vo_hurt | bored | Hey, watch it. | 0.6-1.4 | Hey, watch it. / [Hey, watch it!] I just washed this.
L | gintoki_that_hurt | gintoki_vo_hurt_heavy | bored | Okay, that hurt. | 0.8-1.8 | Okay, that hurt. / [Okay, that hurt!] Seriously.
L | gintoki_five_minutes | gintoki_vo_die | bored | Wake me in five minutes. | 1.2-2.8 | Wake me in five minutes. / [Wake me in five minutes...] or never.
