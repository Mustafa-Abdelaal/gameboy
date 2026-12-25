# Phainon's voice lines

These are **real recordings**, not takes of a voice model: Phainon's English battle voice from Honkai: Star Rail, pulled from
the owner's own install with `tools/hsr_audio/resolve_event.py`. So `say` and `check` are never run for him. The words are the
game's own text (`VoiceAtlas.json` and `TextMapEN.json` of the public TurnBasedGameData repo).
`tools/voice/voice.sh phainon mouth` trims, levels and times the files; `wire` writes them into the game. Which move plays
which sound is in `content/skins/phainon_default.tres` (`move_voice_sounds`). `wire` prints "NO N ROW YET" for the moves:
that is fine here, because the skin starts them.

V | speaker | Phainon
V | skin | phainon_default
V | real | phainon_hsr
V | colour | 0.98, 0.85, 0.5
V | loud | -17

R | real | -

K | phainon_vo_basic | form Basic | -2 | 0.8 | 2 | 0
K | phainon_vo_light | form Light | -1 | 1 | 2 | 0
K | phainon_vo_heavy | form Heavy | -1 | 1 | 2 | 0
K | phainon_vo_ult | ultimate | 0 | 1 | 3 | 0
K | phainon_vo_hurt | hurt_sound | -4 | 0.7 | 0 | 1
K | phainon_vo_hurt_heavy | hurt_heavy_sound | -3 | 1 | 1 | 0.5
K | phainon_vo_die | defeat_sound | -2 | 1 | 3 | 0

file | key | mood | words (the subtitle) | shortest-longest seconds | the game's sound event (`Ev_archive_vo_avatar_` + this)

L | phainon_get_started | phainon_vo_basic | real | Let's get started! | 0.3-3.0 | atk_cast_phainon_01
L | phainon_new_world | phainon_vo_light | real | The new world will arrive! | 0.5-4.0 | skill_cast01_phainon_01
L | phainon_next_tomorrow | phainon_vo_light | real | For the next tomorrow! | 0.5-4.0 | skill_cast01phainon_02
L | phainon_eternal_night | phainon_vo_heavy | real | Melt the eternal night! | 0.5-4.0 | skill_cast05_phainon_01
L | phainon_shatter_cage | phainon_vo_heavy | real | Shatter this cage! | 0.5-4.0 | skill_cast05_phainon_02
L | phainon_dawn | phainon_vo_ult | real | I grant you a dawn where all stars burn to ash. | 1.0-8.0 | ultra_skill_cast_phainon
L | phainon_fine | phainon_vo_hurt | real | I'm fine. | 0.2-2.0 | hit_light01_phainon_01
L | phainon_let_down | phainon_vo_hurt_heavy | real | I can't... let them down... | 0.5-4.0 | hit_heavy01_phainon_01
L | phainon_forget | phainon_vo_die | real | I won't... forget... | 0.5-5.0 | die01_phainon_01
