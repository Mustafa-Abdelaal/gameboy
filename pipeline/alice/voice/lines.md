# Alice's voice lines

Read by `tools/voice/voice.sh alice ...` (how: `.claude/skills/voice-lines/SKILL.md`). She is relaxed and amused; the
bigger the bang, the smaller her voice. Only rows that start with `V |`, `R |`, `K |` or `L |` count.

V: the hero. Folder with her real clips (`<n>_audio.wav` + `<n>_metadata.json` with the words), skin, colour of the subtitle.

V | speaker | Alice
V | skin | alice_default
V | real | alice_en
V | colour | 0.98, 0.62, 0.55
V | loud | -17

R: a mood and the real clips that sound like it. The model copies the voice AND the mood of the clip.

R | playful | 74440 180375 347938 247222
R | story | 344431 180375 120790
R | dry | 60733 248698 220260
R | cross | 72559 347902 141168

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

L | alice_pop | alice_vo_basic | playful | Pop! | 0.2-0.8 | Pop! / And now, it goes... [Pop!]
L | alice_boop | alice_vo_basic | playful | Boop. | 0.2-0.8 | Boop! / And then I gave it a little... [Boop!] / [Boop!] Right on the nose.
L | alice_off_you_go | alice_vo_light | playful | Prototype B. Off you go. | 1.0-1.8 | Prototype B, off you go! / Prototype B! Off you go!
L | alice_pinch | alice_vo_heavy_pinch | playful | Just a pinch more... | 0.9-2.2 | Just a pinch more...
L | alice_oh | alice_vo_heavy_oh | dry | ...Oh. | 0.15-0.42 | [Oh.] That was not supposed to happen. / [Oh.] Well, that is not ideal. / Oh.
L | alice_oops | alice_vo_heavy_oops | dry | Hehe... oops! | 0.8-1.5 | real:344431[0.0-0.62s] + Oops! / real:60733[1.42-1.92s] + [Oops!] That was a bit much. / real:180375[0.0-0.6s] + Oops!
L | alice_once | alice_vo_ult_once | story | Once upon a time... | 0.9-1.6 | Once upon a time... / [Once upon a time,] there was a little girl.
L | alice_the_end | alice_vo_ult_end | story | ...The end. | 0.4-0.75 | The end. / And they lived happily ever after. [The end.]
L | alice_hey | alice_vo_hurt | cross | Hey! | 0.2-0.7 | [Hey!] What was that for? / [Hey!] That was my favorite hat! / Hey!
L | alice_rude | alice_vo_hurt | cross | How rude! | 0.4-1.1 | [How rude!] I was in the middle of something. / My, my. [How rude!] / How rude!
L | alice_ow | alice_vo_hurt_heavy | cross | Ow! | 0.15-0.7 | [Ow!] That really hurt, you know. / [Ow!] My hat! / Ow!
L | alice_noted | alice_vo_die | dry | Well... noted. | 0.8-2.0 | Well... noted.
