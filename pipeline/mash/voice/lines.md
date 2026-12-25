# Mash's voice lines

These are **real recordings**, not takes of a voice model: Mash's Japanese battle voice from Fate/Grand Order (voice actor
Rie Takahashi), default outfit, downloaded from Atlas Academy into `inbox/mash/atlas/` (git-ignored). So `say` and `check`
are never run for her. `tools/voice/voice.sh mash mouth` made the files in `assets/audio/mash/voice/` from the mp3s named in
the last column (trimmed and levelled); it finds the mp3 through `picks.json` and `report.json` in `$VOICE_HOME/takes/mash/`,
so on another PC write those two again first.

Two settings were added by hand in `content/audio/audio.tres` and `voice.sh mash wire` would drop them: the key
`vo_mash_vo_light` has `layers = Array[StringName]([&"mash_vo_taunt"])`, and `vo_mash_vo_taunt` has `delay = 0.75` (seconds),
so she shouts on the flurry and then says the shield line. `wire` also ends in an error for her (she has no move forms);
everything is written before that. Which move plays which key is in `content/skins/mash_default.tres` (`move_voice_sounds`)
and `content/presentation/timelines/mash_ultimate.tres` (the two ultimate lines).

V | speaker | Mash
V | skin | mash_default
V | real | mash_atlas
V | colour | 0.72, 0.62, 0.92
V | loud | -17

R | real | -

K | mash_vo_basic | form basic | -2 | 1 | 2 | 0
K | mash_vo_light | form light | -2 | 1 | 2 | 0
K | mash_vo_taunt | form light | -1 | 1 | 2 | 0
K | mash_vo_heavy | form heavy | -1 | 1 | 2 | 0
K | mash_vo_assist | form assist | -1 | 1 | 2 | 0
K | mash_vo_ult | ultimate | 0 | 1 | 3 | 0
K | mash_vo_ult_name | ultimate | 1 | 1 | 3 | 0
K | mash_vo_hurt | hurt_sound | -4 | 0.7 | 0 | 1
K | mash_vo_hurt_heavy | hurt_heavy_sound | -3 | 1 | 1 | 0.5
K | mash_vo_die | defeat_sound | -2 | 1 | 3 | 0

file | key | mood | words (the subtitle) | shortest-longest seconds | source file under inbox/mash/atlas/JP/Audio/

L | mash_hah | mash_vo_basic | real | Hah! | 0.1-1.0 | Servants_800100/0_B010.mp3
L | mash_hrmph | mash_vo_basic | real | Hrmph! | 0.1-1.0 | Servants_800100/0_B020.mp3
L | mash_yaa | mash_vo_light | real | Yaaaaaa! | 0.3-2.0 | Servants_800100/0_B030.mp3
L | mash_not_yet | mash_vo_light | real | Not yet...! | 0.2-2.0 | Servants_800100/0_B410.mp3
L | mash_shield_effect | mash_vo_taunt | real | Shield effect initiated. | 1.0-4.0 | Servants_800100/0_B090.mp3
L | mash_just_fall | mash_vo_heavy | real | Just, FALL! | 1.0-3.0 | Servants_800100/0_B040.mp3
L | mash_status_up | mash_vo_assist | real | Status up. Here I go! | 1.0-4.0 | Servants_800100/0_B080.mp3
L | mash_noble_phantasm | mash_vo_ult | real | Unleash the Noble Phantasm! | 1.0-3.0 | NoblePhantasm_800100/0_B050.mp3
L | mash_lord_camelot | mash_vo_ult_name | real | Lord Camelot! | 0.4-2.0 | NoblePhantasm_800100/0_B064.mp3
L | mash_nhh | mash_vo_hurt | real | Nhh! | 0.1-1.0 | Servants_800100/0_B140.mp3
L | mash_aah | mash_vo_hurt_heavy | real | Aah! | 0.1-1.0 | Servants_800100/0_B150.mp3
L | mash_sorry | mash_vo_die | real | No... I'm sorry... | 0.8-3.0 | Servants_800100/0_B160.mp3
L | mash_not_yet_must | mash_vo_die | real | No... not yet! I must... ngh... | 2.0-6.0 | Servants_800100/0_B170.mp3
