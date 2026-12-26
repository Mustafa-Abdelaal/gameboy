# Phainon's voice lines

These are **real recordings**, not takes of a voice model: Phainon's battle voice from Honkai: Star Rail, pulled from the
owner's own install with `tools/hsr_audio/resolve_event.py`. **He speaks Japanese** (all voices in the game are Japanese). The
subtitles are English and say what the Japanese says; the Japanese words stand in the last column. The game's own English text is
freer in places, so check a new line against `TextMapJP.json` (public TurnBasedGameData repo). So `say` and `check` are never
run for him. `tools/voice/voice.sh phainon mouth` trims, levels and times the files; `wire` writes them into the game. Which
move plays which sound is in `content/skins/phainon_default.tres` (`move_voice_sounds`). `wire` prints "NO N ROW YET" for the
moves: that is fine here, because the skin starts them.

V | speaker | Phainon
V | skin | phainon_default
V | real | phainon_hsr
V | colour | 0.98, 0.85, 0.5
V | loud | -17
V | language | Japanese

R | real | -

K | phainon_vo_basic | form Basic | -2 | 0.8 | 2 | 0
K | phainon_vo_light | form Light | -1 | 1 | 2 | 0
K | phainon_vo_heavy | form Heavy | -1 | 1 | 2 | 0
K | phainon_vo_ult | ultimate | 0 | 1 | 3 | 0
K | phainon_vo_hurt | hurt_sound | -4 | 0.7 | 0 | 1
K | phainon_vo_hurt_heavy | hurt_heavy_sound | -3 | 1 | 1 | 0.5
K | phainon_vo_die | defeat_sound | -2 | 1 | 3 | 0

file | key | mood | words (the subtitle) | shortest-longest seconds | the game's sound event (`Ev_archive_vo_avatar_` + this), then the Japanese

L | phainon_get_started | phainon_vo_basic | real | Here we go! | 0.3-3.0 | atk_cast_phainon_01 さあ行くぞ。
L | phainon_new_world | phainon_vo_light | real | A new world will surely come! | 0.5-4.0 | skill_cast01_phainon_01 新世界は必ず訪れる。
L | phainon_next_tomorrow | phainon_vo_light | real | For the tomorrow that is coming! | 0.5-4.0 | skill_cast01phainon_02 来るべき、明日のために！
L | phainon_eternal_night | phainon_vo_heavy | real | Burn away the long night! | 0.5-4.0 | skill_cast05_phainon_01 長夜を焼き尽くせ！
L | phainon_shatter_cage | phainon_vo_heavy | real | Break open the prison! | 0.5-4.0 | skill_cast05_phainon_02 牢獄を打ち破れ！
L | phainon_dawn | phainon_vo_ult | real | I'll bring a dawn that burns out every star. | 1.0-8.0 | ultra_skill_cast_phainon 星々を燃やし尽くす曙光をもたらそう。
L | phainon_fine | phainon_vo_hurt | real | I'm all right. | 0.2-2.0 | hit_light01_phainon_01 大丈夫さ。
L | phainon_let_down | phainon_vo_hurt_heavy | real | I can't let them down... | 0.5-4.0 | hit_heavy01_phainon_01 失望させるわけには……
L | phainon_forget | phainon_vo_die | real | I won't... forget... | 0.5-5.0 | die01_phainon_01 忘れ……ない……
