# Gilgamesh's voice lines

These are **real recordings**, not takes of a voice model: his battle voice from Honkai: Star Rail, pulled from the owner's own
install with `tools/hsr_audio/resolve_event.py`. **He speaks Japanese**: the Fate heroes (Saber, Archer, Gilgamesh, Mash) have no
English voice. The subtitles are English and say what the Japanese says; the Japanese words stand in the last column. The game's
own English text is freer in places ("The stage is yours, Enkidu!" for "Come forth, Chains of Heaven!"), so check a new line
against `TextMapJP.json`, not only `TextMapEN.json` (public TurnBasedGameData repo). Never run an English speech-to-text on it.
`tools/voice/voice.sh gilgamesh mouth` trims, levels and times the files; `wire` writes them into the game. Which move plays
which sound is in `content/skins/gilgamesh_default.tres` (`move_voice_sounds`). `wire` prints "NO N ROW YET" for the moves:
that is fine here, because the skin starts them.

V | speaker | Gilgamesh
V | skin | gilgamesh_default
V | real | gilgamesh_hsr
V | colour | 1, 0.78, 0.25
V | loud | -17

R | real | -

K | gilgamesh_vo_basic | form Basic | -2 | 0.8 | 2 | 0
K | gilgamesh_vo_light | form Light | -1 | 1 | 2 | 0
K | gilgamesh_vo_heavy | form Heavy | -1 | 1 | 2 | 0
K | gilgamesh_vo_ult | ultimate | 0 | 1 | 3 | 0
K | gilgamesh_vo_hurt | hurt_sound | -4 | 0.7 | 0 | 1
K | gilgamesh_vo_hurt_heavy | hurt_heavy_sound | -3 | 1 | 1 | 0.5
K | gilgamesh_vo_die | defeat_sound | -2 | 1 | 3 | 0

file | key | mood | words (the subtitle) | shortest-longest seconds | the game's sound event (`Ev_archive_vo_avatar_` + this), then the Japanese

L | gilgamesh_boring | gilgamesh_vo_basic | real | Boring. | 0.2-2.5 | atk_cast_gilgamesh_01 くだらん。
L | gilgamesh_play | gilgamesh_vo_light | real | This is mere play. Enjoy it. | 0.5-4.0 | skill_cast01_gilgamesh_01 遊びだ。楽しめ。
L | gilgamesh_piqued | gilgamesh_vo_light | real | Heh... now I'm amused. | 0.5-4.0 | skill_cast01_gilgamesh_02 フッ、興が乗ったわ。
L | gilgamesh_chains | gilgamesh_vo_heavy | real | Come forth, Chains of Heaven! | 0.5-4.0 | skill_cast02_gilgamesh_01 いでよ、天の鎖！
L | gilgamesh_worship | gilgamesh_vo_heavy | real | Worship me! Hahahahaha! | 0.5-6.0 | skill_cast02_gilgamesh_02 拝せよ——フハハハハハハ！
L | gilgamesh_enuma_elish | gilgamesh_vo_ult | real | Know the truth of the beginning... Enuma Elish! | 1.0-12.0 | ultra_skill_cast_gilgamesh 原初の理を知るがいい——エヌマ・エリシュ！
L | gilgamesh_tch | gilgamesh_vo_hurt | real | Tch. | 0.1-1.5 | hit_light_gilgamesh_01 チッ。
L | gilgamesh_curse_you | gilgamesh_vo_hurt_heavy | real | Curse you, curse you, curse you! | 0.5-4.0 | hit_heavy_gilgamesh_01 おのれおのれおのれぇ！！
L | gilgamesh_withdraw | gilgamesh_vo_die | real | I shall withdraw first...! | 0.5-4.0 | die_gilgamesh_01 先に退くぞ……！
