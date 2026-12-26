# Alice's voice lines

Read by `tools/voice/voice.sh alice ...` (how: `.claude/skills/voice-lines/SKILL.md`). **She speaks Japanese** (her Genshin
Impact voice actor, Kikuko Inoue); the subtitles are English and say what the Japanese says. She is relaxed and amused; the
bigger the bang, the smaller her voice. Five lines are **real recordings** (`real:<clip>[words]`); the other seven are spoken by
the voice model. Only rows that start with `V |`, `R |`, `K |` or `L |` count.

V: the hero. Folder with her real clips (`<n>_audio.wav` + `<n>_metadata.json` with the words), skin, colour of the subtitle,
language. The clips are her Japanese lines in the dataset huggingface.co/datasets/simon3000/genshin-voice (speaker Alice);
each metadata file names the game's own file.

V | speaker | Alice
V | skin | alice_default
V | real | alice_jp
V | language | Japanese
V | colour | 0.98, 0.62, 0.55
V | loud | -17

R: a mood and the real clips that sound like it. The model copies the voice AND the mood of the clip.

R | playful | 260 240 243 437
R | story | 39 327 356
R | dry | 289 265
R | cross | 50 42 294

K: a sound of the game. Where it plays: `form <Name>` (the frame is the N row in that form), `ultimate` (the N row in the
ultimate's card) or a field of the skin (`hurt_sound`, `hurt_heavy_sound`, `defeat_sound`). Then volume dB, chance, priority
(a higher one cuts a lower one off; 2 and up makes the other sounds step back), seconds before it may come again.

K | alice_vo_basic | form Alice_Basic_TinySpark | -2 | 0.8 | 1 | 0
K | alice_vo_light | form Alice_Light_PrototypeB | -1 | 1 | 2 | 0
K | alice_vo_heavy_pinch | form Alice_Heavy_TooMuchPowder | -1 | 1 | 2 | 0
K | alice_vo_heavy_oh | form Alice_Heavy_TooMuchPowder | -2 | 1 | 2 | 0
K | alice_vo_heavy_oops | form Alice_Heavy_TooMuchPowder | 0 | 1 | 2 | 0
K | alice_vo_ult_once | ultimate | 0 | 1 | 3 | 0
K | alice_vo_ult_end | ultimate | 2.5 | 1 | 3 | 0
K | alice_vo_hurt | hurt_sound | -4 | 0.7 | 0 | 1
K | alice_vo_hurt_heavy | hurt_heavy_sound | -3 | 1 | 1 | 0.5
K | alice_vo_die | defeat_sound | -2 | 1 | 3 | 0

L: a sound file. Two files with the same key: the game picks one each time.
file | key | mood | words (the subtitle) | shortest-longest seconds | what the model says. ` / ` parts several ways to say
it; in a longer sentence the words to cut out stand in [ ]; `real:<clip>[words]` cuts words out of a real clip, and
`real:<clip>[words] + ...` puts them in front (models are bad at laughs). `real:<clip>[0.0-0.6s]` cuts by seconds, for laughs.

L | alice_pop | alice_vo_basic | playful | Boom, boom! | 0.2-0.9 | real:257[ボンボン] / [ボンボーン！]もっと派手にいくわよ。
L | alice_boop | alice_vo_basic | playful | Ta-ta-daa! | 0.2-1.0 | [じゃじゃーん！]できあがりよ！
L | alice_off_you_go | alice_vo_light | playful | Well then, off we go! | 0.6-1.8 | [それじゃあ、しゅっぱーつ！]楽しみにしてるわよ。
L | alice_pinch | alice_vo_heavy_pinch | playful | Just a tiny bit more... | 0.9-2.2 | あとちょっとだけ… / [あとちょっとだけ…]入れちゃおうかしら。
L | alice_oh | alice_vo_heavy_oh | dry | ...Oh? | 0.15-0.6 | real:176[あら]
L | alice_oops | alice_vo_heavy_oops | dry | Oh dear, now I'm in trouble. | 0.8-1.8 | real:96[おっと、困っちゃった]
L | alice_once | alice_vo_ult_once | story | Once upon a time... | 0.8-1.35 | むかしむかし… / [むかしむかし、]あるところに、小さな魔女がいました。
L | alice_the_end | alice_vo_ult_end | story | ...The end. | 0.4-0.9 | real:66[ちゃんちゃん] / めでたし、めでたし。[ちゃんちゃん。]
L | alice_hey | alice_vo_hurt | cross | Hey! | 0.2-0.7 | real:50[ちょっと]
L | alice_rude | alice_vo_hurt | cross | Eek! | 0.15-1.1 | real:65[きゃっ]
L | alice_ow | alice_vo_hurt_heavy | cross | Owww! | 0.15-0.9 | いったーい！ / [いったーい！]もう、なにするのよ。
L | alice_noted | alice_vo_die | dry | Goodbye... | 0.6-2.0 | real:298[さようなら]
