# Sound and voice audit, 1 January 2027

> **Read this first.** Nobody listened to anything for this audit: it only says which file plays when, never whether it sounds good.
> The gaps: 11 of 34 heroes have no sound of their own, and 12 have no voice.
> Cheapest big win: seven moves start a sound or line more than once, and Archer's light and ultimate lines never play.

## How this was checked

- **Counted by a script:** the sound names in every outfit file, the sound lists, the subtitle lists, the mouth lists and the move timelines. That covers 34 heroes and 48 looks (a look is one hero in one outfit).
- **Judged from names only:** whose sound a file is, and what a file in `inbox/` contains. A file called `..._saber_...` is counted as Saber's.
- **Not done:** no listening, no running the game, no opening of packed game sound files. Support skills are not covered.
- **Extra outfits** take over everything their hero's normal outfit has, unless they set something else. The script follows that rule, so their rows show what the game would use.
- A **timeline** is the small list that says at which moment of a move each sound and effect starts.

## Who plays what in the four moves

Each cell is "swing / hit". The **swing** is the sound of the attack starting; the **hit** is the sound of it landing.

- **own**: from the hero's own set of sounds. Alice's, Shirou's and Kurama's sets contain borrowed recordings, so the lender is named where the file name shows one.
- **a name**: borrowed from that character.
- **stock**: a shared sound any hero can play. Most are real Star Rail recordings, but nobody in particular owns them.
- **stock + own**: both play.
- **none**: nothing plays there.
- When a move mixes sounds from several lenders, only one is named.

| Look | Basic | Light | Heavy | Ultimate |
|---|---|---|---|---|
| Acheron | own / own | own / own | own / own | own / own |
| Alice | stock / Welt | stock / stock | own / stock | own / Clara |
| Archer | stock / own | stock / own | own / own | stock + own / own |
| DIO | stock / Jotaro | stock / Jotaro | stock / Saber | stock / Mydei |
| Gilgamesh | Archer / Archer | Archer / Archer | Archer / Archer | stock / stock |
| Gintoki | stock / stock | stock / stock | stock / stock | stock / Xuanlu |
| Giorno | stock / Jotaro | stock / Jotaro | stock / stock | stock / Mydei |
| Hashirama | Naruto / Naruto | Naruto / Naruto | Naruto / Madara | Naruto / Naruto |
| Himeko | own / own | own / own | own / own | own / own |
| Jingliu | own / own | own / own | own / own | own / own |
| Jiraiya | none / Naruto | none / Naruto | none / Naruto | stock / Naruto |
| Jolyne | stock / Jotaro | stock / Jotaro | stock / Mydei | stock / Mydei |
| Joseph | none / Jotaro | none / Jotaro | none / Mydei | stock / Mydei |
| Josuke | stock / Jotaro | stock / Jotaro | stock / Mydei | stock / Mydei |
| Jotaro | stock / own | stock / stock | stock / stock | stock + own / own |
| Jotaro, white coat | stock / own | stock / stock | stock / stock | stock + own / own |
| Kafka | own / own | own / own | own / own | own / own |
| Kenshiro | stock / Jotaro | stock / Jotaro | stock / Mydei | stock / Mydei |
| Kiana, black dress | Acheron / Saber | none / stock | none / stock | Welt / Saber |
| Kiana, armour | Acheron / Saber | none / stock | none / stock | Welt / Saber |
| Kiana | Acheron / Saber | none / stock | none / stock | Welt / Saber |
| Kurama | none / Madara | none / Clara | a monster / a monster | a monster / a monster |
| Lancer | Saber / Saber | Saber / Saber | Saber / Saber | Saber / Saber |
| Madara | stock + own / own | stock + own / own | stock + own / own | stock + own / own |
| Mash | own / Saber | own / Saber | own / own | stock / Fuxuan |
| Mash, gauntlets | own / Saber | own / Saber | own / own | stock / Fuxuan |
| Mash, full armour | own / Saber | own / Saber | own / own | stock / Fuxuan |
| Mash, ringmaster | own / Saber | own / Saber | own / own | stock / Fuxuan |
| Minato | Naruto / Naruto | Naruto / Naruto | Naruto / Naruto | Naruto / Naruto |
| Mydei | stock / stock | stock / own | stock / own | stock + own / own |
| Mydei, midnight | stock / stock | stock / own | stock / own | stock + own / own |
| Naruto | own / own | own / own | own / own | own / own |
| Naruto, Hokage | own / own | own / own | own / own | own / own |
| Phainon | own / own | own / own | stock + own / own | own / own |
| Raiden Mei | Acheron / Acheron | Acheron / Acheron | Acheron / Acheron | Acheron / Acheron |
| Raiden Mei, thunder | Acheron / Acheron | Acheron / Acheron | Acheron / Acheron | Acheron / Acheron |
| Raiden Mei, acheron | Acheron / Acheron | Acheron / Acheron | Acheron / Acheron | Acheron / Acheron |
| Saber | none / own | none / own | none / own | stock + own / own |
| Shirou | Luka / Luka | stock + borrowed / Saber | stock / stock + Mydei | borrowed mix / stock + Mydei |
| Shisui | Naruto / Naruto | Naruto / Naruto | Naruto / Naruto | Naruto / Naruto |
| Silver Wolf | own / own | own / own | own / own | own / stock |
| Sonic | own / own | own / own | own / own | own / own |
| Super Sonic | own / own | own / own | own / own | own / own |
| Shadow | own / own | own / own | own / own | own / own |
| Super Shadow | own / own | own / own | own / own | own / own |
| Train | none / Jotaro | none / stock | none / stock | stock / stock |
| Train, Boothill | none / Jotaro | none / stock | none / stock | stock / stock |
| Welt | own / own | own / own | own / own | own / own |

Notes on the table:

- **Naruto's "own" sounds** are general Naruto Storm 1 battle effects, not recorded for him in particular.
- **Shirou** changes moves after his heavy. His row shows the pipe strike, the twin blades, the heavy and the ultimate. Before the change, his heavy is the "Trace, on" cast with a stock hit.
- **Jotaro's ultimate** is mostly his own. His light and heavy still use the stock heavy hit, although he owns three punch sounds.
- **Critical hits** add the same stock sound for everybody.

## Hurt, defeat, turn start and win

- **voice**: the hero cries out or speaks. A name after it means the recording is borrowed.
- **a name alone**: a borrowed thud, with no voice.
- **silent**: nothing plays when the hero is hurt.
- **stock**: the shared defeat sound.
- **chime** and **jingle**: only the shared sound everyone gets. Heroes with a line get that too.

Turn start lines play about one time in three, on purpose.

| Look | Hurt | Heavy hurt | Defeat | Turn start | Win |
|---|---|---|---|---|---|
| Acheron | voice | voice | voice | line | line |
| Alice | voice | voice | voice | line | line |
| Archer | voice | voice | voice | line | line |
| DIO | silent | silent | stock | chime | jingle |
| Gilgamesh | voice | voice | voice | line | line |
| Gintoki | voice | voice | voice | line | line |
| Giorno | silent | silent | stock | chime | jingle |
| Hashirama | Naruto | Naruto | Naruto | chime | jingle |
| Himeko | voice | voice | voice | line | line |
| Jingliu | voice | voice | voice | line | line |
| Jiraiya | silent | silent | stock | chime | jingle |
| Jolyne | silent | silent | stock | chime | jingle |
| Joseph | silent | silent | stock | chime | jingle |
| Josuke | silent | silent | stock | chime | jingle |
| Jotaro | voice | voice | voice | chime | line |
| Jotaro, white coat | voice | voice | voice | chime | line |
| Kafka | voice | voice | voice | line | line |
| Kenshiro | voice | voice | voice | line | jingle |
| Kiana, black dress | Naruto | Naruto | Naruto | line | line |
| Kiana, armour | Naruto | Naruto | Naruto | line | line |
| Kiana | Naruto | Naruto | Naruto | line | line |
| Kurama | silent | silent | stock | chime | line |
| Lancer | silent | silent | stock | chime | jingle |
| Madara | voice | voice | voice | line | line |
| Mash | voice | voice | voice | line | line |
| Mash, gauntlets | voice | voice | voice | line | line |
| Mash, full armour | voice | voice | voice | line | line |
| Mash, ringmaster | voice | voice | voice | line | line |
| Minato | Naruto | Naruto | Naruto | chime | jingle |
| Mydei | voice | voice | voice | line | line |
| Mydei, midnight | voice | voice | voice | line | line |
| Naruto | own | own | own | chime | jingle |
| Naruto, Hokage | own | own | own | chime | jingle |
| Phainon | voice | voice | voice | line | line |
| Raiden Mei | voice, Acheron | voice, Acheron | voice, Acheron | line | line |
| Raiden Mei, thunder | voice, Acheron | voice, Acheron | voice, Acheron | line | line |
| Raiden Mei, acheron | voice, Acheron | voice, Acheron | voice, Acheron | line | line |
| Saber | voice | voice | voice | line | line |
| Shirou | voice | voice | voice | line | line |
| Shisui | Naruto | Naruto | Naruto | chime | jingle |
| Silver Wolf | voice | voice | voice | line | line |
| Sonic | voice | voice | stock | line | line |
| Super Sonic | voice | voice | stock | line | line |
| Shadow | silent | silent | stock | chime | line |
| Super Shadow | silent | silent | stock | chime | line |
| Train | silent | silent | stock | chime | jingle |
| Train, Boothill | silent | silent | stock | chime | jingle |
| Welt | voice | voice | voice | line | line |

## What they say during moves

From the file names and asset lists, the voices are Japanese. Five heroes' asset lists (Gilgamesh, Phainon, Mydei, Saber and Sonic's Shadow looks) do not all say the language per line, so those are an assumption.

- **Recordings** is how many takes the game picks from.
- **Mouth** says whether mouth timings exist. Mouth timings are a list of numbers that opens the mouth in step with the voice.
- Heroes missing from this table say nothing during their moves. Extra outfits say the same as the normal one. Super Shadow says the same as Shadow.

| Look | Move | Subtitle (first recording) | Recordings | Mouth |
|---|---|---|---|---|
| Acheron | basic | Where are you going? | 1 | no |
| Acheron | light | Surge forth... lightning of days past. | 1 | no |
| Acheron | heavy | That life has vanished like the morning dew. | 2 | no |
| Acheron | ultimate | ...pour down, and flood the river of the dead... | 1 | no |
| Alice | basic | Boom, boom! | 2 | yes |
| Alice | light | Well then, off we go! | 1 | yes |
| Alice | heavy | Just a tiny bit more... | 1 | yes |
| Alice | heavy | ...Oh? | 1 | yes |
| Alice | heavy | Oh dear, now I'm in trouble. | 1 | yes |
| Alice | ultimate | Once upon a time... | 1 | yes |
| Alice | ultimate | ...The end. | 1 | yes |
| Archer | basic | Kanshou! Bakuya! | 3 | yes |
| Archer | heavy | Caladbolg! | 2 | yes |
| Gilgamesh | basic | Boring. | 1 | yes |
| Gilgamesh | light | This is mere play. Enjoy it. | 2 | yes |
| Gilgamesh | heavy | Come forth, Chains of Heaven! | 2 | yes |
| Gilgamesh | ultimate | Know the truth of the beginning... Enuma Elish! | 1 | yes |
| Gintoki | basic | And that's that. | 1 | yes |
| Gintoki | light | Let's get this over with. | 1 | yes |
| Gintoki | heavy | I win. | 1 | yes |
| Gintoki | ultimate | What a pain. | 1 | yes |
| Gintoki | ultimate | ...Guess I've got no choice. | 1 | yes |
| Gintoki | ultimate | And that was this week's Jump. | 1 | yes |
| Himeko | basic | One at a time! | 1 | no |
| Himeko | light | Burn it all to ash. | 1 | no |
| Himeko | heavy | Of course. I don't mind who it is. | 1 | no |
| Himeko | ultimate | Humans never hide their hunger to seize the stars... and neither do I. | 1 | no |
| Jingliu | basic | The sword's point does not turn back! | 1 | no |
| Jingliu | light | Ride the moon, return to truth. | 1 | no |
| Jingliu | heavy | Flying light, pierce! | 1 | no |
| Jingliu | ultimate | ...I will light up all things! | 1 | no |
| Jotaro | basic | Ora! | 5 | yes |
| Jotaro | light | Ora ora ora ora ora! | 1 | yes |
| Jotaro | heavy | Orraaa! | 5 | yes |
| Jotaro | ultimate | Star Platinum... | 1 | yes |
| Jotaro | ultimate | The World! | 1 | yes |
| Jotaro | ultimate | Ora ora ora ora! | 1 | yes |
| Kafka | basic | This won't take long. | 1 | no |
| Kafka | light | Does that hurt? | 1 | no |
| Kafka | heavy | (cry, left empty) | 1 | no |
| Kafka | ultimate | Time to say goodbye... Bang! | 1 | no |
| Kenshiro | basic | (cry, left empty) | 1 | no |
| Kenshiro | light | (cry, left empty) | 1 | no |
| Kenshiro | heavy | (cry, left empty) | 1 | no |
| Kenshiro | ultimate | (cry, left empty) | 1 | no |
| Kiana | ultimate | I will burn away the night sky and carry the light far beyond. | 1 | yes |
| Kurama | ultimate | This damned seal! | 1 | yes |
| Madara | basic | How unsightly. | 3 | yes |
| Madara | light | Fire Style: Great Fire Annihilation! | 1 | yes |
| Madara | heavy | Let me put an end to it. | 3 | yes |
| Madara | ultimate | Tengai Shinsei. | 1 | yes |
| Madara | ultimate | And what will you do about the second one? | 1 | yes |
| Mash | basic | Hah! | 1 | yes |
| Mash | light | Hmph! | 1 | yes |
| Mash | light | Yaaah! | 1 | yes |
| Mash | heavy | Shield effect, activating! | 1 | yes |
| Mash | ultimate | Unleash the Noble Phantasm! | 1 | yes |
| Mash | ultimate | Lord Camelot! | 1 | yes |
| Mydei | basic | Hmph! | 3 | yes |
| Mydei | light | Burn! | 3 | yes |
| Mydei | heavy | Burn! | 3 | yes |
| Mydei | ultimate | I'll grant you... the right to die! | 2 | yes |
| Phainon | basic | Here we go! | 1 | yes |
| Phainon | light | A new world will surely come! | 2 | yes |
| Phainon | heavy | Burn away the long night! | 2 | yes |
| Phainon | ultimate | I'll bring a dawn that burns out every star. | 1 | yes |
| Raiden Mei | heavy | Cut in two with one stroke! | 1 | yes |
| Raiden Mei | ultimate | Roar, Kurikara. | 3 | yes |
| Saber | basic | Take this! | 3 | yes |
| Saber | light | Rise, raging winds! | 3 | yes |
| Saber | heavy | Rise, raging winds! | 3 | yes |
| Saber | ultimate | Excalibur! | 2 | yes |
| Shirou | basic | Hah! | 1 | no |
| Shirou | light | Hah! | 1 | yes |
| Shirou | heavy | Trace, on. | 1 | yes |
| Shirou | heavy | Hah! | 1 | yes |
| Shirou | ultimate | I am the bone of my sword. | 1 | yes |
| Silver Wolf | light | A hundred percent weakness break. | 1 | no |
| Silver Wolf | heavy | Let's go with one that really hits. | 1 | no |
| Silver Wolf | ultimate | Hmph, at that speed? Way too slow! | 1 | no |
| Sonic | basic | Too slow! | 1 | no |
| Sonic | light | Dawdle and I'll leave you behind! | 1 | no |
| Sonic | heavy | All right, let's do this in one go! | 1 | no |
| Sonic | ultimate | I'll finish this! | 1 | no |
| Shadow | basic | Disappear. | 1 | no |
| Shadow | light | Chaos Control! | 1 | no |
| Shadow | heavy | Playtime is over. | 1 | no |
| Shadow | ultimate | It's about time I got serious. | 1 | no |
| Welt | basic | Hmph. | 3 | yes |
| Welt | light | You should cool your head. | 3 | yes |
| Welt | heavy | You should cool your head. | 3 | yes |
| Welt | ultimate | Life or death... you don't get to choose. | 2 | yes |

## Problems the script found

### Sounds or lines that start more than once

| Who | Move | What happens |
|---|---|---|
| Acheron | ultimate | cast sound and spoken line start 3 times |
| Kafka | ultimate | cast sound and spoken line start 2 times |
| Phainon | heavy | the same stock swing plays twice |
| DIO | heavy | the same stock swing plays 3 times |
| Gintoki | basic | the same stock swing plays twice |
| Gintoki | heavy | stock swing and stock hit both double |
| Gintoki | ultimate | the same stock blast plays twice |

- **Acheron and Kafka are the worst.** The game has one voice player, so each restart cuts the line and begins it again. Acheron's three starts fall within about 1.2 seconds.
- **Phainon's heavy is not fixed.** His outfit file names the stock heavy swing, and his timeline plays the same one just before the hit. Emptying the outfit entry would not help, because sword moves then fall back to that same stock swing. DIO's heavy goes wrong through that same fallback. Remove the timeline's copy, or give the outfit entry his own sound.
- **Maybe on purpose:** the light attacks of Alice, DIO, Gintoki, Giorno, Jolyne, Josuke and Jotaro add stock light hits on top of the normal hit, and so does Giorno's ultimate. It may be meant as a flurry of punches. It needs one listen.
- **A smaller overlap:** Alice's ultimate has one sound layer that plays twice.

### Lines that never play

- **Archer says nothing in his light attack or his ultimate.** Lines are recorded and listed for both. Their timelines never give the signal that starts a line, so they stay silent. Check that this was not a choice before fixing it.
- Other unused entries: Alice's ultimate cast sound, and the ultimate hit sounds listed for Jotaro and Welt. Their timelines play other sounds instead, so nothing is missing. Madara's listed hits are played by his timelines directly.

### Subtitles

- **No voice file lacks a subtitle entry.**
- **35 entries are empty.** Most look like grunts or cries, where empty is the rule. Two look like real words by file name: **Kafka's heavy line** and **one of Welt's skill lines**. Someone must listen to those two.
- **Two subtitles belong to recordings no longer used:** one in Madara's defeat, one in Welt's ultimate. They do no harm.
- The script cannot tell whether a translation is right. The Fate heroes (Saber, Archer, Gilgamesh, Mash, Shirou) need a separate check of the Japanese words.

### Mouth timings

- **Kenshiro is the real gap:** he has a face setup, and all 8 of his lines lack timings.
- Shirou's one missing timing in this copy was already added in the main folder tonight.
- Acheron, Himeko, Kafka, Jingliu, Silver Wolf, Sonic, Shadow and part of Raiden Mei also lack timings, but these heroes have no face setup file. Timings alone would probably show nothing.

### Lines longer than their move

The script found 40 cases over all looks; the longest are below. The game lets a line run on after the move, until another line cuts it, so this is only a fault if it gets cut or feels late.

| Who | Move | Line | Move lasts |
|---|---|---|---|
| Himeko | ultimate | 6.8 s | 2.4 s |
| Gilgamesh | ultimate | 4.7 s | 2.4 s |
| Acheron | heavy | 3.8 s | 1.6 s |
| Phainon | ultimate | 4.0 s | 2.4 s |
| Kiana | ultimate | 3.8 s | 2.4 s |
| Kafka | ultimate | 5.1 s | 3.7 s |
| Sonic | heavy | 2.8 s | 1.6 s |
| Saber | ultimate | 7.0 s | 5.8 s |

### Sounds on a fixed delay

Some sounds wait a fixed time instead of following the move. If the move is later made shorter, they land late.

- **Kenshiro's ultimate:** "already dead" starts at 1.6 s and lasts 2.3 s, in a move of 2.4 s. It ends about 1.5 s after the move.
- **Lancer's heavy:** he borrows Saber's sounds, and one part waits 0.8 s in a 1.6 s move.
- The other fixed delays are under 1 second, in long moves.

### Two lines at the same moment

The script found none that start together within one move. The repeated starts of Acheron and Kafka are listed above.

### Loudness settings that differ a lot

Loudness is set in **decibels** (0 is the recording as it is, minus is quieter; 10 lower sounds about half as loud). These are only the settings. The recordings themselves were not measured, so a quiet setting may be correct.

| Who | What | Setting |
|---|---|---|
| DIO, Giorno, Jolyne, Joseph, Josuke | ultimate blast against the hit | +1 against -12 |
| Kenshiro | ultimate swing against the hit | -3 against -12 |
| Hashirama | heavy hit against his other hits | -17.5 against -6 or -7 |
| Archer | heavy hit against his light hit | +1 against -5 |
| Kurama | tail hit against paw hit | -12 against -4 |

The first two matter most: the final blow may be quieter than its own wind-up.

## Rankings

### Heroes with nothing of their own

Eleven: **DIO, Giorno, Jolyne, Joseph, Josuke, Hashirama, Jiraiya, Minato, Shisui, Lancer and Train.**

- The five JoJo heroes play nearly the same punches, so they sound like one person.
- Hashirama, Minato and Shisui share Naruto's set almost completely.
- Close behind: Kenshiro (own voice, no own effects) and Raiden Mei (Acheron's effects, own lines).

### Heroes with no voice at all

Twelve: the eleven above, plus **Naruto**.

- **Partly silent:** Kiana speaks only in her ultimate and at some moments, and gets hurt with Naruto's thud. Kurama makes no sound when hurt.
- Shadow and Super Shadow make no sound when hurt. That is set on purpose, so that they don't cry out with Sonic's voice.
- Silver Wolf has no line on her basic. Raiden Mei has none on her basic or light.

### Ten basic and light moves still on stock sounds

The game keeps no record of how often a move is used, so this order is a judgement: whole-stock moves first, then half-stock. Extra outfits are left out, because they follow their hero.

1. Gintoki basic: swing and hit
2. Gintoki light: swing and hit
3. Jotaro light: swing and hit
4. Alice light: swing and hit
5. Mydei basic: swing and hit, with one borrowed layer
6. Kiana light: a stock pistol shot, which may suit her gun
7. Train light: a stock pistol shot
8. Kenshiro basic: swing
9. Archer basic: swing
10. Madara basic: swing, under his own sounds

## Where own sounds could come from

Judged from folder and file names only. The only approved tool for opening game sound files is `vgmstream-cli`, which was not run tonight.

| Hero | Best source | How sure |
|---|---|---|
| Jiraiya | a Japanese voice file on this PC | name fits |
| Hashirama, Minato | Storm packs hold play lists, not audio | a download is needed |
| Shisui | nothing found by name | a download is needed |
| Naruto | the two mods the owner is downloading | unknown until opened |
| DIO, Giorno, Jolyne, Joseph, Josuke | online game voice collections | worked for Jotaro |
| Lancer | Atlas Academy, a Fate game archive site | worked for Mash |
| Train | Boothill's guns in the Star Rail install | likely |
| Mydei, Silver Wolf | the Star Rail install | likely |
| Kenshiro | 15 recordings on this PC; effects need a source | voices yes |
| Gintoki | nothing of his own found by name | borrow better ones |

Where the files are, all under `/mnt/f/Projects/gameboy/inbox/`:

- **Jiraiya's voice:** `Side Combo Pack #02 by littledamien/Jiraiya (Sage Mode) [NSC Characters]/Jiraya (Sage Mode) Mod/Resources/Files/data/sound/Voice/JP/jrv2_pl.xfbin` (1.4 MB).
- **Storm play lists:** files ending in `_ev.xfbin` in the same pack. At about 20 KB each, they are too small to hold many sounds.
- **JoJo play lists:** `jojo_eoh_intros/EoH Intros/data_win32/sound/`, the same kind of small file.
- **Naruto Storm 1 effects, already opened:** `sounds_2026-12-29/nuns1/wav`.
- **Kenshiro's recordings:** `kenshiro/references/voice`.

Star Rail sounds come out of the installed game with `tools/hsr_audio/pull_sounds.py`. One run takes about 25 minutes.

## Plan for the next three sessions

The order is what the player notices most for each hour spent. Hours are for the helper, running checks included, and are rough guesses. Listening time is the owner's.

**Checks without ears, for every job:** the content check finds no missing files; every new line has a subtitle entry; and this audit's table, redone for that hero, shows "own" where it should. The `voice-lines` skill and `tools/voice/` cover cutting, subtitles and mouth timings.

### Session 1: wiring only, no new files

| Job | Model | Helper time | Owner listens |
|---|---|---|---|
| 1. Stop the double starts | Sonnet | 0.5 h | 5 min |
| 2. Archer's silent lines | Sonnet | 0.25 h | 2 min |
| 3. Jotaro's own punches | Sonnet | 0.25 h | 2 min |
| 4. Silver Wolf's ultimate hit | Sonnet | 0.25 h | 2 min |
| 5. Kenshiro's mouth timings | Sonnet | 0.25 h | none, look |

1. **Double starts.** The ultimates of Acheron and Kafka, the heavies of Phainon and DIO, and Gintoki's basic, heavy and ultimate. Files: `content/presentation/timelines/`. Done when a script counts one start of each line, and no stock sound coming from both places.
2. **Archer.** Light and ultimate timelines. First look for a note saying the silence was wanted. The ultimate line must not clash with its blast.
3. **Jotaro.** Light and heavy use `jotaro_punch_2` and `jotaro_punch_3` in both his outfit files in `content/skins/`, instead of the stock hit.
4. **Silver Wolf.** Her ultimate's hit is a stock pistol shot today, because no hit sound is listed for it. Use her own heavy hit for now, in `content/skins/silwolf_default.tres`.
5. **Kenshiro.** Run `tools/voice/voice.sh kenshiro mouth`. Check that all 8 lines have timings.

### Session 2: sounds already on this PC

| Job | Model | Helper time | Owner listens |
|---|---|---|---|
| 6. One Star Rail pull for three heroes | Sonnet | 1.5 h | 10 min |
| 7. Jiraiya's Japanese voice | Opus | 1.5 h | 10 min |
| 8. Check Fate subtitles | Opus | 1 h | none |
| 9. Gintoki and Kiana off stock | Sonnet | 1 h | 10 min |

6. **Star Rail pull.** Ask for everything in one run: Boothill's guns for Train, Mydei's basic, Silver Wolf's ultimate hit and basic line. Tool: `tools/hsr_audio/pull_sounds.py`.
7. **Jiraiya.** Try `vgmstream-cli` on the file above. If it cannot read it, stop and report; do not fetch another tool. Otherwise cut hurt, defeat, turn start, win and one line per move.
8. **Fate subtitles.** Saber, Archer, Gilgamesh, Mash, Shirou: compare each subtitle with the Japanese words in the hero's voice notes. Also settle the empty lines of Kafka and Welt.
9. **Gintoki and Kiana.** Pick wooden-sword and gun sounds from files already in the game. These stay borrowed, but stop being the sounds everyone has.

### Session 3: heroes that need downloads

| Job | Model | Helper time | Owner listens |
|---|---|---|---|
| 10. Voices for five JoJo heroes | Opus | 4 h | 20 min |
| 11. Lancer's voice | Opus | 1 h | 5 min |
| 12. Naruto, Minato, Hashirama, Shisui | Opus | 4 h | 20 min |
| 13. Even out the loudness | Sonnet | 1 h | 10 min |

10. **JoJo.** The same kind of source as Jotaro's. One helper per hero. Start with DIO and Joseph, then Josuke, Giorno and Jolyne.
11. **Lancer.** The same site as Mash's voice. Subtitles must be translated from the Japanese words.
12. **Naruto group.** Open the owner's two new mods first and list what sound they hold. Naruto goes first, since a new version of him is planned.
13. **Loudness.** Last, because every job before it changes the sounds. Measure each recording with a script, then correct the settings in the loudness table above.

## What the owner should listen to first

Ten minutes, in this order:

1. Acheron's ultimate: does her line stutter at the start?
2. Kenshiro's ultimate: does "already dead" come too late?
3. DIO, then Josuke, basic attack: can you tell them apart?
4. Gintoki's heavy: is it too loud or muddy?
5. Kafka's heavy: does she say words? It has no subtitle now.
