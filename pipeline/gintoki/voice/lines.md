# Gintoki's voice lines

Read by `tools/voice/voice.sh gintoki ...` (how: `.claude/skills/voice-lines/SKILL.md`). **He speaks Japanese** (voice actor
Tomokazu Sugita); the subtitles are English and say what the Japanese says. He is bored, deadpan and dry; serious only in the
ultimate. Most lines are **real recordings** (`real:<clip>[words]`); only the two that have no real line are spoken by the
voice model. Only rows that start with `V |`, `R |`, `K |` or `L |` count.

V: the hero. Folder with his real clips (`<n>_audio.wav` + `<n>_metadata.json` with the words), skin, colour of the subtitle,
language. The clips have no music and no other speakers: 1xx are his lines in the Mahjong Soul collaboration
(youtube.com/watch?v=ppHMI6tlbC0, digital silence between lines), 4xx his battle voice in The King of Fighters All Star
(bqJwKLdPd6Y), 5xx his serious lines in J-Stars Victory VS (XAA8L-elK-Q; later in that video other characters speak too).

V | speaker | Gintoki
V | skin | gintoki_default
V | real | gintoki_jp
V | language | Japanese
V | colour | 0.75, 0.84, 0.95
V | loud | -17

R: a mood and the real clips that sound like it. The model copies the voice AND the mood of the clip.

R | bored | 106 134 147 401
R | dry | 120 126 130 178
R | serious | 501 502 503
R | hurt | 402 403 404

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
it; in a longer sentence the words to cut out stand in [ ]. The file names are from the first, English list.

L | gintoki_there | gintoki_vo_basic | bored | And that's that. | 0.5-1.4 | real:115[0.0-2.0s]
L | gintoki_dont_blink | gintoki_vo_light | bored | Let's get this over with. | 0.8-1.7 | real:114[さっさと始めようぜ]
L | gintoki_next | gintoki_vo_heavy | bored | I win. | 0.7-1.7 | real:118[俺の勝ちだな]
L | gintoki_pain | gintoki_vo_ult_sigh | bored | What a pain. | 0.6-1.7 | めんどくせえな。 / [めんどくせえな。]まったく。 / はぁ、[めんどくせえな。] / ああ、[めんどくせえな。]
L | gintoki_fine | gintoki_vo_ult_fine | bored | ...Guess I've got no choice. | 0.5-1.6 | real:147[1.57-2.36s]
L | gintoki_weeks_issue | gintoki_vo_ult_end | bored | And that was this week's Jump. | 1.4-2.8 | 以上、今週のジャンプでした。 / [以上、今週のジャンプでした。]また来週。
L | gintoki_ow | gintoki_vo_hurt | hurt | Ow, that hurts! | 0.4-1.6 | real:404[いてえじゃねえか]
L | gintoki_hey | gintoki_vo_hurt | bored | Hey, hey, seriously? | 0.8-2.2 | real:162[おいおいマジかよ]
L | gintoki_that_hurt | gintoki_vo_hurt_heavy | hurt | I'm not down yet. | 0.6-1.8 | real:403[まだ倒れねえ]
L | gintoki_five_minutes | gintoki_vo_die | hurt | Guess I blew it... | 0.7-2.2 | real:402[0.0-2.0s]
