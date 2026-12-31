# Voice and sound picks for Acheron, Kafka, Himeko and Jingliu

## Read this first

- **Nobody has listened to any of these files, and the helper who wrote this cannot.** Every pick is chosen from text and file names only.
- A "(corrected)" subtitle means the game's English drifted from the Japanese, so it was rewritten.
- Listen before wiring, above all to the in-fight takes (`Ev_vo_...`), which have no text.

## How to read this

- Files are in `inbox/hsr_exports/<hero>/audio/`. Voice names below are shortened: `...atk_cast_acheron_01_01.wav` means `Ev_archive_vo_avatar_atk_cast_acheron_01_01.wav`.
- A **take** is one recording of a line. An **archive line** (`Ev_archive_vo_`) has its words in the game's text tables. An **in-fight take** (`Ev_vo_`) does not.
- A **layer** is a sound meant to play at the same time as others. Several numbered files under one move sound name may be layers, not choices.
- Move sounds follow Star Rail's animation names: `Skill01` is the basic attack, `Skill02` the heavy, `Skill03` the ultimate. We use `MazeAttack01` (her attack outside battle) as our light attack.
- **The light attack has no sound of its own** for any of the four: the move settings list none for `MazeAttack01`. Reusing the basic attack's sounds is the suggestion.
- **The light attack's line** is her "Technique" line, the one Star Rail says for the move used outside battle. This is our choice, not the game's use of it.
- **Sounds marked "guessed"** were found under a made-up-by-pattern name, not one listed in the move settings. They may belong to something else.

## Acheron

### Voice

| Moment | File | Japanese | Subtitle |
|---|---|---|---|
| Basic attack | `...atk_cast_acheron_01_01.wav` | どこへ行く？ | Where are you going? |
| Light attack | `...skill_maze_acheron_01.wav` | 迸れ…過去の電閃。 | Surge forth... lightning of days past. (corrected) |
| Heavy attack | `...skill_cast_acheron_01_01.wav` | その生、朝露と消え失せぬ。 | That life has vanished like the morning dew. (corrected) |
| Ultimate, choosing it | `...ultra_skill_select_acheron_01.wav` | 涙雨 … | Rain of tears... (corrected) |
| Ultimate, the blow | `...ultra_skill_cast_acheron_01.wav` | 降りて溢るる、渡り川… | ...pour down, and flood the river of the dead... (corrected) |
| Light hit taken | `...hit_light_acheron_01_01.wav` | またか。 | Again? |
| Heavy hit taken | `...hit_heavy_acheron_01_01.wav` | 懐かしい感覚だ… | How familiar... |
| Defeated | `...die_acheron_01_01.wav` | 塵は…いずれ大地へ還る… | Dust... returns to the earth in time... (corrected) |
| Start of her turn | `...turn_begin_acheron_02_01.wav` | 出発の時間だ。 | Time to set out. (corrected) |
| Winning | `...battle_victory_maze_acheron_01.wav` | また罪を背負ってしまった。 | I've taken on yet another sin. (corrected) |

- **Second heavy line:** `...skill_cast_acheron_02_01.wav`, 凪いだ渡り川で、引導を渡そう。 "On the still river of the dead, I will send you on your way." (corrected)
- **Second turn line:** `...turn_begin_acheron_01_01.wav`, ここに来たのは、あなた…それとも運命の意志か？ "What brought you here... your own will, or fate's?" (corrected)
- The light line lasts 2.4 seconds, long for a light attack. If it drags, reuse the basic attack's line.

### Move sounds

| Move | Files (all start `Ev_sfx_avatar_`) |
|---|---|
| Basic, swing | `Skill01_Acheron_01`, `_02` |
| Basic, hit | `Skill01_Hit_Acheron_01` to `_03` (guessed) |
| Light | reuse the basic's |
| Heavy, swing | `Skill02_Acheron_01`, `_02` |
| Heavy, hit | none found |
| Ultimate, start | `Skill03_Acheron_01`, `_02`, `_08` |
| Ultimate, waiting | `Skill03_loop_Acheron_01` |
| Ultimate, first slash | `Skill03_Hit_01_Acheron_01` to `_09` |
| Ultimate, second slash | `Skill03_Hit_02_Acheron_01` to `_04` |
| Ultimate, third slash | `Skill03_Hit_03_Acheron_01` to `_04` |
| Defeated | `Die_Acheron_01`, `_02` |

- `Skill03_Hit_01_Acheron_05` to `_09` are also used by the second slash and the start of the ultimate.
- `Skill03_Acheron_08` is 38 seconds long, so check what it is before using it.
- `Skill03_Hit_Acheron_01` is a further guessed hit sound for the ultimate.

### Gaps

- No hit sound for the heavy (`Skill02`).
- 8 pieces of the ultimate's hit sounds are in no pack (2 from the first slash, 2 from the second, 4 from the third).
- No sound of its own for the start of her turn (voice only).

## Kafka

### Voice

| Moment | File | Japanese | Subtitle |
|---|---|---|---|
| Basic attack | `...atk_cast_kafka_01_01.wav` | 一瞬よ。 | This won't take long. |
| Light attack | `...skill_maze_kafka_01.wav` | 痛い？ | Does that hurt? |
| Heavy attack | `Ev_vo_avatar_skill_cast_kafka_01.wav` | unknown | none until someone listens |
| Ultimate, choosing it | `...ultra_skill_select_kafka_01.wav` | 素晴らしい時は…やがて過ぎ去る。 | Wonderful times... always pass. (corrected) |
| Ultimate, the blow | `...ultra_skill_cast_kafka_01.wav` | お別れの時間よ…ポン！ | Time to say goodbye... Bang! (corrected) |
| Light hit taken | `...hit_light_kafka_01_01.wav` | 痛くないわ。 | That didn't hurt. |
| Heavy hit taken | `...hit_heavy_kafka_01_01.wav` | 面白い。 | Interesting. (corrected) |
| Defeated | `...die_kafka_01_01.wav` | これは…終わりじゃない。 | This... isn't the end. |
| Start of her turn | `...turn_begin_kafka_01_01.wav` | 皆殺しにしてあげる。 | I'll kill every last one of you. (corrected) |
| Winning | `...battle_victory_maze_kafka_01.wav` | 人体はみな、脆いが故に美しい。 | Every human body is beautiful because it is so fragile. |

- **Second turn line:** `...turn_begin_kafka_02_01.wav`, 呼吸するその感覚、覚えておいて。 "Remember how it feels to breathe." (corrected)
- **Heavy line:** the game's tables have no archive line for her heavy, only the in-fight takes `skill_cast_kafka_01` to `_04`.

### Move sounds

| Move | Files |
|---|---|
| Start of turn | `Ev_sfx_avatar_turn_begin_kafka_01`, `_02` |
| Basic, swing | `Ev_sfx_avatar_atk_cast_kafka_01` to `_06` |
| Basic, hit | `EV_sfx_avatar_atk_cast_hit_kafka_01` to `_03` |
| Light | reuse the basic's |
| Heavy, swing | `Ev_sfx_avatar_skill_cast_kafka_01`, `_02` |
| Heavy, hit | `EV_sfx_avatar_skill_cast_hit_kafka_01`, `_02` |
| Ultimate, waiting | `Ev_sfx_avatar_ultra_skill_loop_kafka_01`, `_02` |
| Ultimate, start | `Ev_sfx_avatar_ultra_skill_cast_kafka_01`, `_02` |
| Ultimate, hit | `Ev_sfx_avatar_ultra_skill_hit_kafka_01` to `_03` |
| Defeated | `Ev_sfx_avatar_die_kafka_01`, `_02`, then `die_sampo_01`, `_02` |

- The defeat sounds play partway through the fall. `die_sampo` is another character's thud that the game reuses.
- **Gunshots:** `EV_sfx_avatar_gun_hit_kafka_04` to `_09`, plus the three ultimate hit files, belong to her follow-up shot (an extra attack she makes on her own).

### Gaps

- No subtitle for the heavy line.
- 2 pieces of the ultimate's hit sound are in no pack.
- The sound that stops the waiting loop has a name but no audio.

## Himeko

### Voice

| Moment | File | Japanese | Subtitle |
|---|---|---|---|
| Basic attack | `...atk_cast_himeko_01_01.wav` | 順番にね！ | One at a time! |
| Light attack | `...skill_maze_himeko_01.wav` | 燃やし尽くせ。 | Burn it all to ash. (corrected) |
| Heavy attack | `...skill_cast_himeko_02_01.wav` | もちろん、誰でも構わないわ。 | Of course. I don't mind who it is. (corrected) |
| Ultimate, choosing it | `...ultra_skill_select_himeko_01.wav` | まだ、分かってないのね… | You still don't get it, do you... |
| Ultimate, the blow | `...ultra_skill_cast_himeko_01.wav` | 人間は星空を掌握する欲望を隠さない…もちろん、私もよ。 | Humans don't hide their desire to seize the stars... and neither do I. (corrected) |
| Light hit taken | `...hit_light_himeko_01_01.wav` | 軽傷よ。 | Just a scratch. (corrected) |
| Heavy hit taken | `...hit_heavy_himeko_01_01.wav` | いい度胸ね。 | You've got some nerve. |
| Defeated | `...die_himeko_01_01.wav` | これからっ…と言うのに… | And I was... only just getting started... |
| Start of her turn | `...turn_begin_himeko_02_01.wav` | 戦闘は精巧なデザインなの。 | Combat is a finely crafted design. (corrected) |
| Winning | `...battle_victory_maze_himeko_01.wav` | 星々に一歩近づけたわね。 | That's one step closer to the stars. |

- **Second turn line:** `...turn_begin_himeko_03_01.wav`, ちゃんと直さないと。 "I'll have to fix this properly." (corrected)
- Leave out the two files with `himekonova` in the name. They are used with the other Himeko.

### Move sounds

| Move | Files (all start `Ev_sfx_avatar_`) |
|---|---|
| Start of turn | `turn_begin_himeko_01` to `_04` |
| Basic, swing | `atk_cast_himeko_01` |
| Basic, hit | none found |
| Light | reuse the basic's |
| Heavy, swing | `skill_cast_himeko_01` to `_05` |
| Heavy, hit | `skill_hit_himeko_01` to `_03` |
| Heavy, strong hit | `skill_hit_hvy_himeko_01`, `_02` |
| Ultimate | `ultra_skill_cast_himeko_01`, `_02` |
| Defeated | `die_himeko_01`, `_02` |

- `bonus_cast_himeko_01`, `_02` are for her follow-up attack.

### Gaps

- No separate hit sound for the basic attack.
- 2 pieces of the ultimate's sound are in no pack. For her these are pieces of the start sound.
- No separate hit sound for the ultimate either. The start sound is long (up to 9.65 seconds) and may already contain the blast.

## Jingliu

She has a powered-up state that the game's tables call "Spectral Transmigration". The picks below are for her normal state.

### Voice

| Moment | File | Japanese | Subtitle |
|---|---|---|---|
| Basic attack | `...atk_cast_jingliu_01_01.wav` | 切先は戻らぬ！ | The sword's point does not turn back! (corrected) |
| Light attack | `...skill_maze_jingliu_01.wav` | 乗月返真。 | Ride the moon, return to truth. (corrected) |
| Heavy attack | `...skill_cast_jingliu_01_01.wav` | 飛光よ、差せ！ | Flying light, pierce! (corrected) |
| Ultimate, choosing it | `...ultra_skill_select_jingliu_01.wav` | この月華で… | With this moonlight... (corrected) |
| Ultimate, the blow | `...ultra_skill_cast_jingliu_01.wav` | すべてを照らさん！ | ...I will light up all things! (corrected) |
| Light hit taken | `...hit_light_jingliu_01_01.wav` | 支障ない。 | No harm done. (corrected) |
| Heavy hit taken | `...hit_heavy_jingliu_01_01.wav` | 我は殺せぬぞ！ | You cannot kill me! |
| Defeated | `...die_jingliu_01_01.wav` | 遂に、解脱か… | Release... at last... (corrected) |
| Start of her turn | `...turn_begin_jingliu_02_01.wav` | 今退けば、見逃そう。 | Withdraw now, and I will let you go. |
| Winning | `...battle_victory_maze_jingliu_01.wav` | 勝負事など、気にする必要なし。 | Winning and losing are not worth a thought. (corrected) |

- **Second turn line:** `...turn_begin_jingliu_01_01.wav`, くだらない。 "Pointless." (corrected)
- **Powered-up turn lines:** `...turn_begin02_jingliu_01_01.wav`, どこにも逃げられぬ！ "There is nowhere to run!" and `...turn_begin02_jingliu_02_01.wav`, 死出の準備をしろ… "Prepare for your road to death..." (corrected)

### Move sounds

| Move | Files (all start `Ev_sfx_avatar_`) |
|---|---|
| Start of turn | `turn_begin_jingliu_01`, `_02` |
| Basic, swing | `skill01_cast_jingliu_01` to `_04` |
| Basic, hit | `Skill01_Hit_01_Jingliu_01` to `_03` (guessed) |
| Light | reuse the basic's |
| Heavy, swing | `skill02_cast_jingliu_01` to `_04` |
| Heavy, hit | `Skill02_Hit_Jingliu_01` to `_03` (guessed) |
| Powered-up heavy | `skill12_cast_jingliu_01` to `_04` |
| Ultimate | `ultra_skill_cast_jingliu_01` to `_06` |
| Ultimate, hit | `ultra_skill_hit_jingliu_01` (guessed) |
| Defeated | `die_01_jingliu_01`, `_02` |

- `skill_passive_cast_jingliu_01` to `_06` play on her `Passive` animation, which is likely the change into the powered-up state.

### Gaps

- 2 pieces of the ultimate's hit sound are in no pack.
- No line of its own for the powered-up heavy. Only untitled in-fight takes (`Ev_vo_avatar_skill_cast_jingliu_...`) might hold one.
