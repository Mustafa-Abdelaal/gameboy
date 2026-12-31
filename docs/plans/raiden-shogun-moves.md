# Raiden Shogun: kit, beat by beat, and what the game still needs

> **Read this first.** A helper wrote this kit on 30 December 2026, on the owner's order to give a kit to every hero who had none.
> The owner may change any of it. Nothing here is built. Films, pictures and voice lie in
> `/mnt/f/Projects/gameboy/inbox/raiden_shogun/references/` (list, links and seconds in its `NOTES.md`).
>
> The idea in one line: **a goddess who stands still while the storm does the work, and who gives her power back to the team.**
>
> Words used here: a **clip** is one recorded body movement. A **timeline** is the list that says at which frame each thing of a move
> happens; one line in it is a **cue**. A **preset** is a ready-made effect with settings. A **prop** is a thing shown only during a move.
> A **skin** is another look for the same hero. A **slice** is a piece of work small enough for one helper. The **push** on an enemy's layer
> is how much a hit empties the bar under its health; at zero the layer **breaks**.

## Hero or outfit?

**A hero of her own.** She is Raiden Ei, ruler of Inazuma in Genshin Impact. The body in our game is a complete person with her own face
and clothes, no hero file uses it, and the owner's list of heroes' elements has a line of its own for her. Raiden Mei comes from another
game (Honkai Impact 3rd) and only shares the family name, the colour violet and the voice actor.

## Who she is, and what fans want to see

Two people live in one body. **Ei** is the goddess. She lost her twin sister Makoto and everyone she loved, and decided that nothing may
ever change again. She went to live inside her own mind, a red world without sound. **The Shogun** is the puppet she built to rule in her place. It has
her face and never doubts. Later Ei comes back out, a little lost, and very fond of sweets.

What people remember, and what this kit is made of:

- She pulls a sword **out of her own chest**. It is Musou Isshin, once her sister's. She draws it only when she means it.
- **One cut** with it split an island in two. The gorge is still there and still full of thunder. The cut is called Musou no Hitotachi.
- The **Eye**, a violet eye of lightning that opens above her and strikes along with her friends.
- She takes in the will of her companions (the game calls it Resolve): one light after another goes on in a ring behind her. Afterwards she gives the power back to all.
- The rest of the time she fights with a **naginata**, a long pole with a curved blade.
- She walks, she never runs. Her face does not move. A small bird sits down on her hand.

## Her place in a team

**She fills the team's energy bar.** Energy is what the ultimate costs, and no hero gives it to the others today. So she
is the one you take to see everybody's ultimate more often. She hits one enemy well and all of them with her ultimate, but others hit harder.

- Lightning is a weakness of only 2 of our 10 enemies (Bog Spitter, Hollow Sentinel). She should be worth taking without it. That is why her use is energy.
- **How she differs from Raiden Mei**, the other violet one with a sword:

| | Raiden Mei | Raiden Shogun |
|---|---|---|
| Job | hits hard, only for herself | gives energy to all |
| Weapon | a sheathed sword, always there | a long polearm; the sword only in the ultimate |
| How she moves | fast, she rushes and draws | walks, one gesture, then silence |
| Where lightning comes from | down from the sky, up along her blade | out of a crack: in the air (the Eye) or in the ground |
| Ultimate | rides a red dragon | one cut in a silent world |
| Class | Saber | Lancer |

## The kit in our game

| Button | Name | Element | Who it hits | Hits | Length |
|---|---|---|---|---|---|
| Basic (gains 1 skill point) | Origin (源流) | lightning | one, she goes to it | 1 | 2.3 s |
| Light (costs 1) | Baleful Omen (悪曜開眼) | lightning | one, from her place | 4, last one hardest | 3.1 s |
| Heavy (costs 1) | The Gorge | lightning | one, from her place | 1 | 3.8 s |
| Ultimate | Musou no Hitotachi (無想の一太刀) | lightning | all | 2, the second hardest | 9.6 s |

"The Gorge" is our own name; the others are from her game (the light's in short form).

**Numbers for later.** Same scale as the other heroes. They go into `content/moves/raiden_shogun_*.tres` in the slice that builds the move.

| | Damage (times her attack) | Shares of the hits | Points, her own energy | Push on the layer | Extra |
|---|---|---|---|---|---|
| Basic | 0.95 | 1 | +1, +22 | 10 | none |
| Light | 1.5 | 1, 1, 1, 3 | -1, +20 | 5 | **6 energy for every hero**, her too (so she gets 26) |
| Heavy | 1.68 | 1 | -1, +29 | 30 | none |
| Ultimate | 1.9 to every enemy | 1, 3 | costs 110, +0 | 45 | **20 energy for every hero**, her too |
| Assist | 0.42 | 1 | +15 | as the others | uses the basic's clip |

Why so: one basic gives a hero about 22 energy, so her ultimate is worth almost one turn to each friend, and her light a quarter of one. To pay for it, light and ultimate hit
a little softer than the usual 1.68 and 2.11. **To watch when testing:** two heroes with cheap ultimates beside her (101 energy). If
ultimates come in an endless chain, lower the 20 first.

Hero file (`content/characters/raiden_shogun.tres`): element lightning, class lancer, type physical, 950 health, attack 145, defence 60, speed 95,
energy 120 at most, critical chance and damage left at their default. For the weapon class only four words are allowed today (sword, gun, catalyst,
shield_spear): take `shield_spear`. Set `pending_roster = true` as in Mei's file until the moves exist, so she can't be picked half finished.

## Which rules it uses, and new ones

**No new rule is needed.** Energy for others exists (`EnergyEffect` in `game/content_types/energy_effect.gd`), with the target "all allies". In
the code "all allies" includes herself, so her own gain is set lower. No status files are needed.

Only an idea, not planned: in her own game the Eye strikes each time a friend strikes. That would be a new rule. **The version without it** is a
damage-over-time status (`DamageOverTimeEffect`), where the Eye strikes the marked enemy at the start of its turn. It is left out because Kiana and La
Signora already do damage over time, and one clear job is easier to understand.

## In every move

- **She never shows effort.** No leaning, no shouting, no heavy breath. Power shows in light, ground, camera and the enemy.
- **One gesture at a time, then she stands still.** Her stillness is the sign that something huge is coming.
- **Four different pictures:** a flat ring of steel (basic), an eye in the air (light), a straight line on the ground (heavy), a silent world cut in two
  (ultimate).
- **Colours:** violet with a white middle; pale pink only in petals. **Red only in the world of the ultimate.** Mei's lightning is thick and jagged. Hers is thin,
  straight and clean, like a crack in glass.
- **Sleeves, back hair and the bow at the back do the moving.** When she stops, they swing on for a third of a second.
- **The camera stays at chest height or above.** Never from below. For the sword from the chest it shows her from the collarbones up, or from the side with
  the light covering her; the hand stays a palm's width in front of her body. No lingering on the body anywhere.
- The naginata is about 2.2 m long. It comes and goes in violet sparks, as in her game, and it must not cut through sleeves, hair or floor.

In the tables, seconds count from the main hit: -0.5 is half a second before it.

## Basic: Origin (2.3 s, one enemy, 1 hit)

**Chain:** she opens her hand, the naginata is there → one long gliding step → a flat half circle → she has already turned her back to the blow → home.

**Is it hard for her?** No. She sweeps something off a table.

| Seconds | Body | Face | Effect and light | Camera | Sound | Enemy |
|---|---|---|---|---|---|---|
| -1.2 to -0.7 | right hand opens at the side; the pole forms from the hand outwards; second hand takes hold | calm, eyes on the enemy | violet sparks along the pole, 0.3 s | behind her right shoulder | soft crackle, a low tone | stands |
| -0.7 to -0.2 | one long low step, almost a glide; blade far behind her, hips lead | the same | thin streaks at the feet | goes with her, a little to the side | cloth, one step | lifts its guard |
| -0.2 to 0.0 | hips, shoulders, arms, then the blade: a flat half circle from her right to her left at the enemy's chest | the same | the trail follows the blade, white in the middle, violet at the edge | side view, 3 m wide | blade in the air | |
| 0.0 to 0.1 | the blade is through; the picture holds for 5 frames | | cut line and sparks on the enemy | tiny push | hard cut, short thunder | head and chest thrown to her left |
| 0.1 to 0.5 | the pole swings on behind her back and stops there; sleeves catch up | she has already looked away | sparks die | stays | cloth | staggers one step |
| 0.5 to 1.1 | glides home, naginata breaks into sparks on the way | calm | sparks | back to the team | soft crackle | back to standing |

**Must read:** one long weapon, one flat ring. The broad side of the blade faces the camera at -0.1, or it is only a stick on the screen.

## Light: Baleful Omen (3.1 s, one enemy, 4 hits)

**Chain:** her sleeve sweeps → a thin line opens in the air → it is an eye → it looks at the enemy → three quick cuts and one large → a small light flies to each friend.

**Is it hard for her?** No. She only gives permission.

| Seconds | Body | Face | Effect and light | Camera | Sound | Enemy |
|---|---|---|---|---|---|---|
| -2.6 to -2.0 | empty hands; left arm rises in front of her and sweeps slowly outwards, sleeve hanging long (36 frames) | eyes nearly closed | the arena gets a little darker | in front of her, chest height, slightly to the side | silk; the wind stops | stands |
| -2.0 to -1.5 | arm stands out, hand flat | eyes open | behind her fingers a thin violet line opens sideways, 2 m wide | slowly closer | one thin high tone | looks up |
| -1.5 to -1.0 | she does not move | looks at the enemy | the line bends open into the **Eye**; three comma marks (tomoe) turn inside it; a ring of light bursts from it | the Eye above her head, both in the picture | deep hit, the tone drops | shrinks back |
| -1.0 to -0.6 | two fingers lower towards the enemy | the same | the Eye looks: its middle turns to the enemy, thin line of light to it | cut: from the side, both in the picture | crackle climbs | |
| -0.54, -0.36, -0.18 | still | the same | three thin cuts of light on the enemy, each another angle, each with its number | small jolts | three sharp cracks, each higher | jerks left, right, left |
| 0.0 | hand closes to a fist, slowly | the same | the fourth cut, three times as large, from top to bottom; the Eye shuts at once | push of 0.3 m, 6 frames held | thunder close by | thrown back half a step |
| 0.05 to 0.5 | arm sinks, sleeve swings on; waiting pose at 0.5 | calm | one small violet light goes down into each hero | wide on the team | a soft bell for each hero | smokes a little |

**Must read:** line, then eye. If the line can't be seen for half a second alone, it is just a flash. The last cut is clearly larger than the other three.

## Heavy: The Gorge (3.8 s, one enemy, 1 hit)

**Chain:** she raises the naginata with one hand → lets it fall → nothing happens → she turns the blade away → a line runs over the ground → the line opens.

**Is it hard for her?** No. The ground needs a moment to understand that it has been cut.

| Seconds | Body | Face | Effect and light | Camera | Sound | Enemy |
|---|---|---|---|---|---|---|
| -2.4 to -1.9 | naginata forms in the right hand, one step to the front | calm | sparks | behind her shoulder | crackle | stands |
| -1.9 to -1.2 | she lifts it straight up in one hand, the other sleeve behind her; at the top she stops for 20 frames | looks past the blade at the enemy | light gathers at the tip only, a small white point; the arena darkens | from the side, whole pole in the picture | low hum rises | braces itself |
| -1.2 to -1.0 | shoulder, arm, blade: one straight cut down in front of her; the blade stops a finger above the floor | | one thin upright line hangs in the air | does **not** move | one blade sound, then **no sound at all** | |
| -1.0 to -0.45 | quite still for 33 frames; then she turns the blade aside | eyes close | the line fades; some dust falls | very slowly closer | silence | looks down at itself: nothing |
| -0.45 to -0.05 | lets the pole sink | closed | a violet crack runs over the floor from her to the enemy, dead straight, small stones jump beside it | low beside the crack, looking along it at the enemy, she is behind the camera | stone tearing, fast, towards the enemy | looks up too late |
| 0.0 | still | closed | the whole line opens: a thin wall of light, 4 m high at the enemy, 1 m at her end; the arena is violet for 4 frames | hard jolt, 8 frames held | thunder that was missing before, all at once | lifted and thrown back |
| 0.1 to 0.9 | turns sideways, pole breaks into sparks | opens the eyes | wall gone after 0.25 s; the crack in the floor glows for 0.8 s | wide: crack, hero, enemy | thunder rolls away | falls to a knee |
| 0.9 to 1.4 | waiting pose | calm | glow fades, floor whole again | back to the team | rain-like crackle | stands up |

**Must read:** the pause. Cut, silence, then the blow. Without the silence it is any other slash.

**Not like Mei's heavy:** no drawn sword, no colourless picture, no bolt climbing up a blade. **Not like Kiana's ultimate:** no fire, no swing across the picture.

## Ultimate: Musou no Hitotachi (9.6 s, all enemies, 2 hits)

**Chain:** the friends' lights go on in a ring behind her → she closes her eyes → a second self stands at her back → a red world → she draws the sword out of
her chest → the Eye opens → her own eyes → she is already behind them → time stands still → everything comes at once → the lights go back.

**Is it hard for her?** Not the cut. Only the drawing: it was her sister's sword. One breath, eyes closed. That is all we see of it.

| Shot, seconds | Hero | Effect and light | Camera | Sound and voice | Enemies | What carries over the cut |
|---|---|---|---|---|---|---|
| **1. The ring**, -7.2 to -5.8 | stands, back half turned to us, hands folded in front | a violet light rises from each hero; for each one, marks go on in a **ring of tomoe lights** behind her, left and right together, until it is full | behind the team at head height, slowly closer to her | one deep drum for each light | small, in the distance | the full ring |
| **2. Two selves**, -5.8 to -4.7 | close, from the side: eyes closed. Back to back with her a second, grey Shogun appears, eyes open | everything dark, only edges of light; the ring is behind both | head and shoulders, half a circle round them | wind stops. 「無我の境地へ。」 "To the state of no self." | not seen | the closed eyes |
| **3. The red world**, -4.7 to -3.4 | alone now. Right hand comes to in front of her chest, fingers open; the hilt grows out of a small violet light; she takes it and pulls it out to the side | red sky, grey raked sand, broken red gates (torii); no wind; the light from the blade is the only violet | first wide and far, she is small; cut to collarbones and face; the hand and hilt in front | a heartbeat, then a long blade tone | not seen | the hilt and the hand |
| **4. The Eye**, -3.4 to -2.6 | sword held upright before her face, eyes still closed | black; a thin white line; it opens into a giant **Eye**, as high as the screen; three tomoe turn once | does not move | total silence, one crack | not seen | a line of light in the middle of the picture |
| **5. Her eyes**, -2.6 to -1.9 | opens her eyes, they glow | the giant Eye bursts like glass and behind it are her own eyes | fast push into the eyes | 「ここより、寂滅の時！」 "From here on: the hour of extinction!" began at -4.3 and ends at -2.0 | not seen | white-violet fills the picture |
| **6. Through them**, -1.9 to -1.4 | already on the far side, back to the enemies, sword low and stretched out, one knee bent | one thin flat line of light across the whole picture; **first hit** | from the side, low at the enemies' chest height, all of them in the picture | one clean cut, nothing else | frozen in the middle of a movement | the flat line |
| **7. Time stands still**, -1.4 to 0.0 | does not move; slowly straightens | the arena dark blue; **six thin beams** appear one after another through the enemies and hang there; dust hangs in the air | crawls round the enemies | silence, six fine tones, each higher | grey, still | the six beams |
| **8. The blow**, 0.0 to 0.8 | black shape in front of white | full white for 5 frames, then all beams open at once: violet with a white middle; **second hit** on every enemy | hard jolt, wide | thunder, for the first time in the whole move | thrown apart | the light from behind |
| **9. The thunder**, 0.8 to 1.9 | stands before a pillar of light, face in the shadow, only the eyes shine; the sword sinks | the pillar gets narrow and dies; the ring's lights loosen and **fly back**, one to each hero | in front of her, chest height, slowly away | no voice: the thunder that was held back all along, slowly rolling away | on the ground, smoking | the lights |
| **10. Home**, 1.9 to 2.4 | in her place; the sword dissolves in her hand; waiting pose | daylight comes back; each hero glows once | the team | rolling thunder far away, then the wind again | stand up | |

**The line in shot 5** is 2.3 s long: it starts in shot 3 at -4.3 and is over at -2.0.
The line of shot 2 (1.4 s) ends at -4.4, so the two don't touch. After the cut nobody speaks.

**Must read:** (1) the lights come **from the friends** and go **back to them**; this is her whole job in one picture. (2) The hilt comes out of the
light in front of her chest. (3) The order cut, silence, blow. (4) At no point does she look angry.

**Cheap version, if the red world is too much for one slice:** leave out shot 3's gates, keep the red sky and sand from the light settings.

## What the game cannot do today

| Missing | What there is | Smallest way to add it |
|---|---|---|
| **Her naginata** | no polearm in `assets/weapons/`. Free copies need a login at Sketchfab | Make it in Blender from `stills/naginata_whole.jpg`, or the owner downloads one (see "Models") |
| **Her sword as a weapon** | the real model is on disk: `/mnt/f/Projects/gameboy/inbox/Raiden Shogun/Objects/Katana/Katana.fbx` with its picture | bring it into `assets/weapons/`, one job |
| **The Eye** | `magic_circle`, `glint`, nothing that opens from a line | One preset with one value for how far it is open: 0 is a line, 1 the full eye. Used by the light and the ultimate |
| **Ring of tomoe lights** | effects can sit at a fighter; marks one by one do not exist | A small scene with 8 marks in a ring that go on in pairs. No code beyond the scene |
| **Straight crack that runs and opens** | `ground_crack` (spreads round a point) | One long flat strip that uncovers itself from one end, and a thin upright wall on the same line. La Signora's heavy needs the same strip (`docs/plans/la-signora-moves.md`): build it once |
| **The second self** | `FrozenCopy` (`game/battle/frozen_copy.gd`): a second body of a fighter, still in one pose of a clip, with tint and edge light | nothing to add; settings: grey tint, violet edge |
| **The red world** | cue `set` (own scenery, real arena hidden) and `takeover`; examples in `content/presentation/stage_sets/` | One scenery scene: sand floor, red sky, three broken gates |
| Time standing still | cue `world_stop` (all but the attacker stand still, blows wait until it is let go) | it turns the picture grey, with one setting for the whole game (`content/presentation/world_stop.tres`), while shot 7 is dark blue: lay a blue `overlay` over it. **Try first** whether the first hit in shot 6 may show its number before the stop; hits during the stop wait |
| A light to each hero | an effect entry can go to each ally (`EACH_ALLY`) | nothing to add. It starts **at** each hero; the flight from her to them must be faked by a streak above each hero |
| Nice waiting pose | none usable: today she has stock clips | `tools/pipeline.sh idle raiden_shogun`, see slice 1 |
| Hair, sleeves, bow | loose bones `+HairB` (6 long), `+SleeveB`, `+HemB`, `+Bowknot`, none of them simulated (moved by the computer like real cloth) | a cloth file like `content/presentation/kianahi_cloth.tres` |

## Traps

- **Her body may be doubled.** The model has two body meshes, `Body` and `Body.002`, with the same number of triangles (18,324). Look at this first: two
  equal skins in one place flicker, and hiding one costs nothing.
- **Her file has only stock moves** (`custom/Idle`, `Slash`, `Hit`, `Defeat`). They are stand-ins. Don't build on them.
- **She has real face shapes** (15 brow, 17 mouth, 15 eye), so closed eyes in the ultimate need no trick. No face set is made yet.
- **"All allies" includes her.** Don't also give her the full 28 energy.
- **A `hide` cue also hides what hangs on the hero** (shadow, trail, glow). The ring of shots 1 and 2 must stand on the stage, not on her.
- **Mei and the Shogun have the same voice actor** (Miyuki Sawashiro). Don't mix up the files.
- **The weapon's broad side to the camera** in the basic and in shot 6; a thin blade edge-on can't be seen.
- **Bright pictures:** shot 8 is white for 5 frames. It has to follow the player's option for weaker flashes.

## References

All in `inbox/raiden_shogun/references/`; every film with its link and seconds is in `NOTES.md` there.

| For | Best one | How good |
|---|---|---|
| Basic | `clips/attacks_skills` 0.24 to 2.9 s, `clips/tutorial_jp` 140 to 146 s | good for the body. The first is a test version of the game |
| Light | `clips/tutorial_jp` 151.5 to 158 s, `clips/attacks_skills` 6.6 to 8.0 s | very good, from the front and at real speed. The four cuts are ours |
| Heavy, body | `clips/attacks_skills` 3.36 to 4.1 s | medium: there the blade goes up; ours comes down |
| Heavy, lightning along the ground | `clips/demo_jp` 91.6 to 98.4 s | very good for light and speed, in a real gorge |
| Ultimate, ring | `clips/duel_signora_jp` 41 to 42.6 s | very good, official scene |
| Ultimate, two selves and red world | `clips/demo_jp` 35 to 47 and 85.2 to 89.4 s | very good, official |
| Ultimate, sword and Eye | `clips/tutorial_jp` 200.4 to 203.6 s, slow in `clips/burst_slow` 3.6 to 9.6 s | very good |
| Ultimate, from the eyes to the pillar | `clips/duel_signora_jp` 53 to 58.6 s, `sheets/hitotachi_execution.jpg` | very good; this is the film to put beside ours |
| Waiting pose | `clips/idles` 2 to 7 and 23 to 35 s | good |

## Sounds still to find

Real recordings only: a thin crackle, one close thunder, thunder rolling away, stone tearing along a line, a long pole through the air, one clean cut, a deep
drum, a glassy high tone, a soft bell for the energy. `assets/audio/sfx/` has no thunder or electric sound by name today. The best source is her own game. Not
searched in this job.

## Voices

Japanese, by Miyuki Sawashiro, her voice in the game. Files are in `inbox/raiden_shogun/references/voice/`; none is in the game yet. The words are from the
game's wiki. **Nobody has listened to the cuts;** whoever puts a line in listens first.

| When | Line | File | Speech |
|---|---|---|---|
| Fight begins | 今こそ出陣の時。 "Now is the time to march out." | `join_time_to_march.wav` | 1.8 s |
| Her turn, not every time | なにか用ですか？ "Do you need something?" | `join_do_you_need_something.wav` | 1.3 s |
| Basic | 見切りました。 "I have seen through you." | `skill_i_see_through_you.wav` | 1.0 s |
| Light, as the Eye opens | 裁きの雷。 "Lightning of judgement." | `skill_lightning_of_judgement.wav` | 1.4 s |
| Heavy, **before** the cut (-2.4 to -1.0; then silence) | 逃げ道はありません。 "There is no way to escape." | `skill_no_way_to_escape.wav` | 1.4 s |
| **Ultimate, shot 2** | 無我の境地へ。 "To the state of no self." | `ult_to_the_state_of_no_self.wav` | 1.4 s, so it runs 0.3 s into shot 3 |
| **Ultimate, shots 3 to 5** | ここより、寂滅の時！ "From here on: the hour of extinction!" | `ult_the_hour_of_extinction.wav` | 2.3 s |
| Victory | 稲光、すなわち永遠なり。 "The flash of lightning is eternity itself." | `ult_lightning_is_eternity.wav` | 2.8 s |
| She is hit | 無礼者… "How insolent..." or 愚かな… "Foolish..." | `hit_how_rude.wav`, `hit_foolish.wav` | 0.8, 0.7 s |
| Little health left | 悪を…斬らねば… "Evil... must be cut down..." | `low_evil_must_be_cut.wav` | 1.8 s |
| She falls | 浮世の夢のごとし… "Like a dream of this fleeting world..." | `fallen_like_a_dream.wav` | 2.3 s |
| Spare | cut the chains; those in the way; no thoughts, no attachments; the thunder falls silent; follow me; you may leave alive | see `NOTES.md` | 1.7 to 15.7 s |

**Better recordings, each line alone, are on the wiki** (`VO_JA_Raiden_Shogun_*.ogg`, on
https://genshin-impact.fandom.com/wiki/Raiden_Shogun/Voice-Overs/Japanese ). The server refuses programs, but a person can save them in a browser.

## Models to fetch or make

| What | Pick | Note |
|---|---|---|
| Naginata "Engulfing Lightning" (草薙の稲光), her own | **make it in Blender** from `stills/naginata_whole.jpg` | quicker: the owner downloads the free copy by imagi_101 (Creative Commons Attribution, 5,382 triangles), https://sketchfab.com/3d-models/none-7f57e0036f6141ebb6ea515f2af55f21 ; it needs a login. Its page was read, the file not opened |
| Sword Musou Isshin | already on disk, `/mnt/f/Projects/gameboy/inbox/Raiden Shogun/Objects/Katana/` | not opened in this job |
| Torii gates, sand | make them, simple shapes | the gates are broken and lean |

## Build order (one helper each, about 60 turns)

| Slice | What | Model | Main files | Done when |
|---|---|---|---|---|
| 1. Body | look at the doubled mesh; waiting pose; cloth file for hair, sleeves and bow; closed eyes and glowing eyes in a face set | Sonnet (animator) | `pipeline/raiden_shogun/`, `content/skins/raiden_shogun_default.tres`, `content/presentation/` | a film of 10 s standing: no flicker, hair and sleeves swing, she blinks; a still with closed eyes |
| 2. Weapons | naginata made or fetched, sword brought in; both sit in the hand; sparks in and out | Sonnet (implementer) | `assets/weapons/`, `docs/assets/raiden_shogun.md` | stills from three sides for each weapon, nothing cuts through hand, sleeve or floor |
| 3. The basic, and she becomes a hero | clip, timeline, hero file, the basic's numbers | Opus (implementer-hard) | `content/characters/raiden_shogun.tres`, `content/moves/raiden_shogun_basic.tres`, `content/presentation/timelines/` | film at normal speed beside `tutorial_jp` 140 to 146: the flat ring is seen; `tools/verify.sh` passes |
| 4. The Eye and the ring of lights | the preset and the small scene | Opus (implementer-hard) | `content/presentation/fx_presets/`, `effects/` | stills: line, half open, open, on dark and bright ground; ring with 2, 4, 8 lights |
| 5. The light | clip, timeline, energy for all, numbers | Opus (implementer-hard) | as slice 3 | in the film the line, the eye and four cuts can be counted; each hero's bar goes up by 6; waiting pose at 0.5 s |
| 6. The heavy | running crack, wall of light, clip, timeline, numbers | Opus (implementer-hard) | as above | with the sound off, a viewer can tell cut, pause and blow apart; the crack is dead straight |
| 7. The red world and the second self | scenery scene, light file, `FrozenCopy` settings | Opus (implementer-hard) | `content/presentation/stage_sets/`, `content/lighting/` | stills of shots 2 and 3 beside `ult_two_selves.jpg` and `ult_red_world.jpg` |
| 8. The ultimate, body and camera | shot card, clips, cameras, no polish | Opus (implementer-hard) | timeline, `content/moves/raiden_shogun_ultimate.tres` | film at normal speed: the story can be told back by someone who has not read this plan |
| 9. The ultimate, light and sound | Eye, beams, white, pillar, lights back to the heroes, voice | Opus (implementer-hard) | effects, `content/audio/` | beside `duel_signora_jp` 53 to 58.6, on one and on three enemies, with four heroes; every voice line ends where the table says |
| 10. Voices and small touches | the other lines, subtitles, bird, sweets | Sonnet (implementer) | `content/audio/`, her skin | each line plays with its subtitle; the bird sits on the hand, not in it |

What waits for what: 1 and 2 first, they can go side by side. 3 needs both. 4 needs nothing. 5 needs 3 and 4. 6 needs 3. 7 needs 1. 8 needs 2, 4 and 7. 9 needs 8. 10 can start
after 3. **If there is only time for one more after 1 to 3, take 5:** the light shows the Eye and her job.

## Small touches

- **Victory:** she says her line about lightning and eternity, and the naginata is gone. She holds out her hand, a small violet bird sits down on it, she looks at it for a long time.
- **Long wait:** a small ball of lightning over her left hand, she closes the hand (`idles` 2 to 7 s).
- **With Raiden Mei in the team:** both look at each other once at the start, then away. No line.
- **With La Signora in the team:** the Shogun once executed her after a duel. At the start La Signora looks away first; the Shogun nods, once.
  A line only for this pair needs the queued job `L40` (a line that plays only when a certain hero is in the team).
- **She never eats in battle.** But on the victory screen, now and then, a stick of tricolour dango lies in her hand in place of the bird.

## Decided

- Her own hero, not a skin of Raiden Mei.
- Naginata in the normal moves, sword only in the ultimate, as in her own game.
- Her job is energy for all. Damage over time is left to others.
- Two hits in the ultimate, the cut and the thunder, because that is what one sees.
- She does not stay in the sword form after the ultimate (see question 2).
- Ei and the puppet are not two heroes. They are shown together once, in shot 2.

## Do not

No sexualised poses or shots, no camera from below, no close look at the sword coming out of her chest from the front. No numbers in `.gd` files. No dragon, no
sheathed sword, no colourless world: those are Mei's. No roar and no angry face. No sound made by a computer.

## Questions for the owner (nothing waits for them)

1. **Her class.** A class decides against whom a hero does more or less damage. Your list of attributes (an exported chat, `docs/handoffs/2026-12-26-owner-review/attributes-output.md`) says
   Saber for her, the sword class. That makes her the same as Raiden Mei: lightning and Saber. **My pick:** Lancer, the polearm class, because she fights with a polearm and we have no
   Lancer yet. Without an answer Lancer is built; changing it later is one word in one file.
2. **After the ultimate, should she keep the sword for the rest of the fight?** In her own game she fights with it for some seconds. Our game can swap a hero's buttons after the
   ultimate, but only until the end of the fight, and it would need three more moves. **My pick:** no, one perfect cut and the sword is gone. Without an answer it stays so.
3. **Could you save her voice files in your browser?** The page is https://genshin-impact.fandom.com/wiki/Raiden_Shogun/Voice-Overs/Japanese . They are clean single recordings.
   Put them into `F:\Projects\gameboy\inbox\raiden_shogun\references\voice\`. **Without an answer** the cuts from the films are used.
