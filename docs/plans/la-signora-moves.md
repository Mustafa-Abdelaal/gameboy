# La Signora: kit, beat by beat, and what the game still needs

> **Read this first.** A helper wrote this kit on 30 December 2026, on the owner's order to give a kit to every hero who had none.
> The owner may change any of it. Nothing here is built. Films, pictures and voice lie in
> `/mnt/f/Projects/gameboy/inbox/lasignora/references/` (list, links and seconds in its `NOTES.md`).
>
> The idea in one line: **she is ice with a fire asleep inside, and in the end she makes her enemies the same.**
>
> Words used here: a **clip** is one recorded body movement. A **timeline** is the list that says at which frame each thing of a move
> happens; one line in it is a **cue**. A **preset** is a ready-made effect with settings. A **prop** is a thing shown only during a move.
> A **status** is something that stays on a fighter for some turns. A **skin** is another look for the same hero. A **slice** is a piece of work small enough
> for one helper. The **push** on an enemy's layer is how much a hit empties the bar under its health; at zero the layer **breaks**.

## Hero or outfit?

**A hero of her own.** She is Rosalyne-Kruzchka Lohefalter, "the Fair Lady", one of the big enemies in the story of Genshin Impact. The body is a complete person with her own
face, hair and mask, no hero file uses it, and no hero of ours is her or wears her clothes. She was never playable in her own game, so her moves here are taken from her boss
fight and her film scenes.

## Who she is, and what fans want to see

500 years ago Rosalyne was a girl from Mondstadt who loved to sing. She loved a knight, Rostam, and went abroad to study. While she was away, monsters came and he died.
Her grief became fire: she burned her own life to hunt every monster, and people called her the Crimson Witch. When there was almost nothing
left of her, a man offered her a tool of ice to keep the fire down. She took it, and became the cold lady of the Fatui, who serve the Ice Empress (the Tsaritsa). In the end she
lost a duel before the Raiden Shogun's throne and was put to death. A burning moth in the snow is how her game remembers her.

What people remember, and what this kit is made of:

- **One step of her heel and the street is ice.** Then a snap of her fingers, and the feet of everyone around are frozen to the ground.
- She **turns away** before it is over. She doesn't need to look.
- **The black moth mask** over one eye, the fur cloak with red inside, and the pale ornament like a moth's wing that floats at her right shoulder.
- **Ice spears** that hang in the air and wait.
- **The cocoon:** she closes herself in ice, orange cracks run through it, and the fire comes out with wings.
- **"Don't call me a witch."** Her pride is a lid on something sad.

## Her place in a team

**She makes enemies suffer over time and stops them once.** Her light leaves cold that burns for turns and adds up. Her ultimate
sets everybody on fire and then freezes them, so they lose their next turn, and burn while they stand there.

- **Gaps she fills:** we have no ice hero (Kiana loses her ice), nobody who stops enemies, and nobody whose main job is damage over time.
- Fire or ice is a weakness of 7 of our 10 enemies. She has both, so she is a good first hero to break layers with.
- **She is slow to pay.** Her hits are a little weaker than others'; whoever wants one big number takes someone else.
- **How she differs from Kiana**, the other one who burns enemies in her ultimate: Kiana cuts with a burning sword, a wall of fire runs along the ground, and her
  friends get stronger. La Signora has no weapon and no wall: many small lights fly and settle down softly, nothing happens, then they all burn at once. And it ends in ice.
- **How she differs from Welt**, who slows: he pulls enemies about; she stops them.

## The kit in our game

| Button | Name | Element | Who it hits | Hits | Length |
|---|---|---|---|---|---|
| Basic (gains 1 skill point) | Frostblade | ice | one, from her place | 1 | 2.1 s |
| Light (costs 1) | The Tsaritsa's Benevolence | ice | one, from her place | 5, last one hardest | 3.3 s |
| Heavy (costs 1) | The Frozen Void | ice | one, from her place | 1 | 4.0 s |
| Ultimate | Carmine Chrysalis | fire and ice | all | 2, the second hardest | 9.8 s |

The names are attacks from her boss fight (the first one shortened from "Frostblade Hailstorm"). "The Frozen Void" there is also ice that waits and bursts later; how
ours looks comes from the street in Mondstadt.

**Numbers for later.** Same scale as the other heroes. They go into `content/moves/la_signora_*.tres` in the slice that builds the move.

| | Damage (times her attack) | Shares of the hits | Points, energy | Push on the layer | Extra |
|---|---|---|---|---|---|
| Basic | 0.95 | 1 | +1, +22 | 10 | none |
| Light | 1.4 | 1, 1, 1, 1, 3 | -1, +29 | 5 | **Frostburn**: 0.15 at the start of each of the enemy's turns, 3 turns, adds up to 3 times |
| Heavy | 1.68 | 1 | -1, +29 | 30 | none |
| Ultimate | 1.7 to every enemy | 1, 3 | costs 120, +5 | 45 | **Ember in the ice**: 0.2 at the start of each turn, 3 turns. **Frozen**: the enemy loses its next turn |
| Assist | 0.42 | 1 | +15 | as the others | uses the basic's clip |

Light or heavy? The light is better in a long fight (three lights in a row make 0.45 a turn), the heavy is better for an enemy that is nearly dead or nearly broken.

**To watch when testing: Frozen works on bosses too, also while they charge their big attack.** The rules have no protection for them (the big attack then comes a turn later).
Therefore it is only in the ultimate, for one turn, and the ultimate costs the full 120 energy. It must never go into the light or the heavy: used every turn, a
boss would never move again. Test her beside the Raiden Shogun, who gives the team energy.

Hero file (`content/characters/la_signora.tres`): elements ice and fire, class pretender, type magical, 880 health, attack 145, defence 50, speed 98, energy 120 at most, critical chance and damage left at their default.
Weapon class: only sword, gun, catalyst and shield_spear are allowed today; take `catalyst` (she uses no weapon). Set `pending_roster = true` until the moves exist, so she
can't be picked half finished.

## Which rules it uses, and new ones

**No new rule is needed.**

- Frostburn and Ember in the ice: `DamageOverTimeEffect`, like `content/statuses/flame_reaver_scorch.tres`. It ignores defence and is never a critical hit.
- Frozen: `StunEffect`, like `content/statuses/placeholder_stun.tres`, 1 turn, never more.
- Read in the code: the damage at the start of a turn comes **before** the lost turn. So a frozen enemy still burns, as wanted.

To make: three status files. Pictures for the small status signs exist for stun and for damage over time (`content/ui/status_icons.tres`).

**A version without losing a turn,** if that proves too strong: the ultimate slows everyone by 30% for 2 turns instead (`StatChangeEffect`). Nothing in the pictures changes.

## In every move

- **She does as little as possible.** Hand, fingers, chin. Her elbows stay close to her body. The bigger the effect, the smaller the gesture.
- **She looks down on things.** Chin up, eyes half closed. She smiles with one corner of the mouth, or not at all.
- **She doesn't look at the hit.** In the heavy she has already turned away. **The one exception** is the end of the ultimate, when she looks at the last moth.
- **Four different pictures:** one spear from above (basic), a ring of spears (light), a street of ice with an enemy inside (heavy), a cocoon and a hundred moths (ultimate).
- **Colours:** pale blue and white, with sharp edges, like glass. Red only as the lining of her cloak, until the ultimate. Her fire is a deep red with an orange middle, never
  gold like Kiana's.
- **The floating ornament is the source of the ice.** It opens a little before every ice attack and closes afterwards. It has bones of its own (`+FloatS R`).
- **The long skirt hides the legs,** so walking looks like gliding: small steps, still shoulders. Cloak, fur and skirt swing on for a third of a second when she stops.
- **The camera stays at chest height or above.** Never from below, no lingering on the body. The one low shot, her heel in the heavy, stands beside the shoe, shows
  the floor, and ends at the ankle under the hem.

In the tables, seconds count from the main hit: -0.5 is half a second before it.

## Basic: Frostblade (2.1 s, one enemy, 1 hit)

**Chain:** she looks at the enemy → the ornament opens → one flick of two fingers → a spear of ice comes down → she is already looking at her glove.

**Is it hard for her?** No. She shoos away a fly.

| Seconds | Body | Face | Effect and light | Camera | Sound | Enemy |
|---|---|---|---|---|---|---|
| -1.1 to -0.6 | right hand rises to shoulder height, palm up, elbow close to her | chin up, bored | ornament opens; high above the enemy a spear of ice, 2 m long, grows out of mist | behind her right shoulder | fine cracking of ice | stands |
| -0.6 to -0.3 | hand waits, two fingers bent | the same | the spear turns its point down and stops | the same, a little closer | cracking stops | looks up |
| -0.3 to 0.0 | two fingers flick down, only the wrist moves | the same | the spear falls (18 frames), a white line behind it | goes with the spear to the enemy | falling whistle | |
| 0.0 to 0.15 | hand still down | | it hits from above at an angle, bursts into flat pieces; a flower of ice, 1 m wide, stands on the floor for a moment | small jolt, 5 frames held | glass and one dull blow | head down, shoulder thrown back |
| 0.15 to 0.5 | hand turns, she looks at her fingertips | looks away | pieces fall and are gone | stays | small pieces on stone | one step back |
| 0.5 to 1.0 | waiting pose | calm | ornament closes | back to the team | | stands again |

**Must read:** the spear hangs still for a third of a second before it falls. Without that it is only a flash.

## Light: The Tsaritsa's Benevolence (3.3 s, one enemy, 5 hits)

**Chain:** she curtsies → five spears appear round the enemy, one after another → she closes her fingers one by one → each finger is a spear.

**Is it hard for her?** No. She plays a scale on a piano.

| Seconds | Body | Face | Effect and light | Camera | Sound | Enemy |
|---|---|---|---|---|---|---|
| -2.8 to -2.2 | a short bow of the head with one hand at the cloak, as before a dance (36 frames) | a thin smile | snow begins to fall round the enemy, the floor there turns white | in front of her, chest height | wind, one breath | stands |
| -2.2 to -1.2 | left hand comes up, fingers spread wide, back of the hand to us | looks through her fingers at the enemy | **five spears** appear in a ring round the enemy, at chest height, points inwards: one each 0.2 s | first over her hand; at -1.6 cut to a wide view from above the shoulder, whole ring in the picture | one glass tone for each, climbing | turns its head from one to the next |
| -1.2 to -1.0 | little finger bends | the same | all five draw back by half a metre | still | the tones stop | pulls itself together |
| -1.0, -0.78, -0.56, -0.34 | with each hit one finger closes | the same | one spear after the other, from opposite sides, goes in and breaks; each has its number | jolts slightly to the side the spear came from | four hits of glass, same rhythm | thrown left, right, forward, back |
| -0.34 to 0.0 | the thumb is still open; a short wait | smile goes | the last spear is twice as big and turns slowly once | closer to the enemy | a single high tone | frost on its shoulders |
| 0.0 | the hand is a fist | | the last goes in, everything bursts outward; white flakes stay on the enemy: Frostburn | jolt, 6 frames held | heavy glass blow with a deep tone | bent backwards |
| 0.05 to 0.5 | hand opens, shakes off the frost, waiting pose at 0.5 | bored again | flakes on the enemy glow faintly blue | back to the team | quiet crackle | shivers |

**Must read:** five fingers, five spears. The wait before the last one is what makes it the largest.

## Heavy: The Frozen Void (4.0 s, one enemy, 1 hit)

**Chain:** a heel on the ground → ice runs to the enemy → it stands frozen in the middle of a movement → a snap of the fingers → she turns her back → it bursts.

**Is it hard for her?** No, and she wants you to know it.

| Seconds | Body | Face | Effect and light | Camera | Sound and voice | Enemy |
|---|---|---|---|---|---|---|
| -2.7 to -2.2 | one step forward; the heel comes down | chin up | from the heel a white star of frost opens on the floor | beside the shoe, close to the floor, up to the ankle only | heels, two steps; the third is loud and rings. 「寒淵に堕ちなさい。」 "Fall into the cold abyss." begins | |
| -2.2 to -1.6 | stands, hands low | calm | the ice **races along the floor** to the enemy (36 frames), behind it a row of sharp ice as high as a knee grows up | cut: along the line of ice towards the enemy, she is behind the camera | ice cracking, faster and faster | wants to jump back |
| -1.6 to -1.1 | not in the picture | | the ice climbs up: feet, knees, chest, at last the face | on the enemy, from the feet to the head | crackle climbs, then **stops** | stands frozen in the middle of its jump |
| -1.1 to -0.7 | right hand raised beside her face, thumb on finger (24 frames) | one corner of the mouth | the whole picture is still, only snow falls | close: hand and half her face | voice, quite dry in the silence | still |
| -0.7 | **she snaps** | | one thin white line runs through the ice block | the same | the snap, nothing else | still |
| -0.7 to 0.0 | turns away from the enemy, the cloak opens in a half circle, red inside (42 frames) | eyes closed | more lines run through the block behind her | in front of her: she is large, the enemy small and blurred behind her | cloth; the voice ends at 0.0 at the latest | still |
| 0.0 | stands with her back to it | does not look | the block **bursts** behind her: white, blue, large flat pieces fly past her | hard jolt, 8 frames held; the camera stays in front of her | the loudest sound of all her normal moves | thrown away with the pieces |
| 0.1 to 0.8 | the cloak comes to rest | opens her eyes | pieces fall and melt, mist on the floor | wide: she, the ice road, the enemy | pieces raining on stone | on one knee |
| 0.8 to 1.3 | back to her place, waiting pose | calm | the ice road is gone | back to the team | wind | stands up |

**Must read:** the enemy is frozen **within this move** and free again after it: it loses no turn here. The burst happens behind her back, in the same picture as her calm face.

## Ultimate: Carmine Chrysalis (9.8 s, all enemies, 2 hits)

**Chain:** snow → she lets the ice close over herself → a red crack → darkness and one burning moth → the cocoon breaks, she opens her arms, wings of fire → a flock of moths
settles on the enemies, quite softly → they all burn at once → the cold comes back and closes over the fire → one moth is left.

**Is it hard for her?** Yes, the only time. Not the magic; opening the door is. She has kept this fire locked in for centuries. We see it in one closed eye and in the last look.

| Shot, seconds | Hero | Effect and light | Camera | Sound and voice | Enemies | What carries over the cut |
|---|---|---|---|---|---|---|
| **1. Snow**, -7.4 to -6.3 | stands still, the ornament opens wide; she crosses her arms over her shoulders | the arena turns blue and dim, snow falls straight down | in front of her, chest height, slowly closer | wind; 「繭から出るまで、震えて待つといいわ！」 "Tremble and wait until I come out of the cocoon!" (3.6 s, from -7.3 to -3.7) | small behind the camera, not seen | the crossed arms |
| **2. The cocoon closes**, -6.3 to -5.1 | large sheets of ice grow up round her like petals; the last thing one sees is her uncovered eye, it closes | ice blue, light comes from outside | close on her face; ice comes between | glass growing; her voice gets dull, as if behind ice | not seen | the eye behind the ice |
| **3. The crack**, -5.1 to -3.9 | not seen, only a shadow in the ice | the cocoon stands alone, 3 m high. Three heartbeats: at each a thin **orange line** runs through it; on the third the ice glows from inside | from outside, at the cocoon's half height, does not move | heartbeat; the voice ends | stare, one takes a step back | the orange glow |
| **4. One moth**, -3.9 to -2.9 | | black; snow; **one burning moth** flies across the picture, slowly, wings beating twice; it flies towards us until its light fills everything | follows the moth | no sound but the wings and a crackle | not seen | red light over the whole picture |
| **5. Wings**, -2.9 to -1.9 | the ice is gone, pieces hang in the air. She unfolds her arms, slowly; behind her **two wings of fire** open, each 3 m wide, like a moth's | red and dark; her clothes are the same, but her edges glow orange | from the front, chest height, moves back as the wings open | a flame that catches at once; 「痛くても止めないわよ！」 "I won't stop, even if it hurts!" (about 2 s of speech, from -2.6) | not seen | the wings |
| **6. The flock**, -1.9 to -0.9 | arms wide; she lowers both hands | hundreds of small burning moths leave the wings and fly in an arc over the ground to the enemies; **first hit** as they pass (-0.9) | from the side, wide: she on the left, enemies on the right | a rush of wings, like heavy rain | arms before their faces | the moths |
| **7. They settle**, -0.9 to 0.0 | not in the picture | the moths sit down on enemies and floor and **fold their wings**; it gets almost dark, small red dots everywhere | crawls round the enemies | silence. One small crackle | dare not move | the red dots |
| **8. They burn**, 0.0 to 0.6 | black shape far behind with wings | all moths flare up at the same moment: many small fires that become one high flower of flame round each enemy; **second hit** | hard jolt, wide, all enemies | a deep blow, then the flames | thrown up and back | the flames |
| **9. The cold comes back**, 0.6 to 1.4 | close: she draws a breath and closes her hand; the ornament at her shoulder shuts | from the edges of the picture frost grows; flames turn pale, then stand still; **ice closes over the enemies with the fire still glowing inside** | from her hand over to the enemies | fire goes out in one breath; cracking of ice | frozen, a red light in each chest | the glow inside the ice |
| **10. The last one**, 1.4 to 2.4 | the wings fall apart into snow; one moth is left and sits down on her finger. She looks at it: for half a second Rosalyne, not the lady. She closes her hand; waiting pose at 2.4 | daylight comes back, a few flakes fall | near, at the side, her face and the moth; then the team | no voice; a music box tone, or nothing | stand frozen: they lose their next turn | |

**Must read:** (1) ice first, fire out of the ice, ice again. (2) The moths **settle** and nothing happens; then all at once. (3) In shot 9 the fire is still
burning inside the ice: that is what the two statuses do. (4) Her face in shot 10.

**Her other body.** In her own game she comes out of the cocoon as the Crimson Witch, in another dress, with a horned mask. We don't have that model (question 2). The plan works without it: she comes out as
she went in, with wings. If it is found one day, the change can happen in shot 4, when the picture is black.

**Cheap version:** the flock as flat pictures that beat their wings by themselves (a particle effect: many small copies of one picture), only the moths of shots 4 and 10 as real models.

## What the game cannot do today

| Missing | What there is | Smallest way to add it |
|---|---|---|
| **Everything made of ice** | no ice preset and no ice style; `glint`, `splinters`, `debris_rocks` are near | Four shapes made in Blender: spear, sheet, row of spikes, flat piece; one glassy look (`game/battle/prop_fx/prop_glass.gdshader` exists: a **shader** is the small program that says how a surface looks). Used by all four moves |
| **Ice that runs along the floor** | `ground_crack` spreads round a point | a strip that uncovers itself from one end, with the spikes growing up behind. The Shogun's heavy needs the same strip (`docs/plans/raiden-shogun-moves.md`): build it once |
| **An enemy inside ice** | a stunned enemy today gets a ring on the floor, a word and the status sign; nothing stays on its body | For the heavy: a prop at the enemy and a held pose (cue `react` or `world_stop`). For the lost turn after the ultimate: ice at the feet as long as the status lasts, in the place where `game/battle/effects_player.gd` picks the lasting effect of each status. A small code change; the kit works without it |
| **Burning moth** | nothing | One model with two wings that beat, and one flat picture of it for the flock. Real shape and beat: `clips/lazzo_jp` 4 to 14 s |
| **Wings of fire** | nothing; Kiana's armour plan has no wings | A prop behind her, two flat shapes with a flame picture that moves; opens with one value. Shape: `stills/ult_wings.jpg` |
| **Cocoon** | nothing | Five ice sheets that grow up and close, with an orange crack picture that can be turned up. Prop, no code |
| Moths that sit on every enemy | an effect entry can go to each enemy (`EACH_ENEMY`) | nothing to add |
| Blue and red arena | `takeover`, `dim`, `overlay` | her own light files |
| Nice waiting pose | none usable: today she has stock clips | `tools/pipeline.sh idle lasignora`, see slice 1 |

## Traps

- **Two spellings.** Body, skin and folders are called `lasignora`; hero and moves here `la_signora`. The tools look for the body's name. Decide in slice 3 which one the hero file gets, and write it
  into this plan; the skin's shown name "Lasignora (Default)" should become "La Signora".
- **Her skirt already moves by itself** (`content/presentation/lasignora_skirt.tres`, 5 chains). Cloak (`+AmiceB`) and hair (`+HairB`, `+HairS`) do not yet. The turn in the heavy depends on the cloak.
- **She is tall:** 2.05 m with the headdress. Check that name, health bar and camera leave room.
- **The mask hides one eye.** Every look at her face must come from the side of the free eye, or she has none.
- **A clip library lies unused beside her** (`assets/characters/lasignora/lasignora_stock.res` is not linked in `lasignora_model.tscn`). Her four clips of today are stock moves; don't build on them.
- **A prop is not simulated like cloth.** Wings and cocoon must move by their own settings.
- **Red and white pictures quickly after one another** (shots 4, 5 and 8): they have to follow the player's option for weaker flashes.
- **A flock can cost speed.** Measure shot 6 with three enemies and four heroes before polishing.

## References

All in `inbox/lasignora/references/`; every film with its link and seconds is in `NOTES.md` there.

| For | Best one | How good |
|---|---|---|
| Basic | `clips/boss_attacks` 144 to 158 s, `sheets/ice_spear.jpg` | good for the spear, **weak** for her body: she is far away |
| Light | `clips/boss_attacks` 162 to 176 s | medium: there the pieces come one by one from her; the ring is told in the wiki's text on the attack, no clear film found. The fingers are ours |
| Heavy | `clips/venti_jp` 6.5 to 15 s, 61.4 to 62.6, cape 90 to 92; row of ice `clips/boss_clean` 241 to 242 s | very good, official scene |
| Ultimate, cocoon to wings | `clips/voice_boss_jp` 86 to 111 s, `sheets/transform_in_full.jpg` | very good; from 103 s on it shows her other body |
| Ultimate, one moth in the snow | `clips/lazzo_jp` 4 to 14 s, `sheets/moth_in_snow.jpg` | very good, drawn film |
| Ultimate, the flock | `clips/boss_attacks` 297 to 306 s, `sheets/witch_attacks.jpg` | **weak**: only lumps of fire. Settling and burning at once are ours |
| Face, entry | `clips/venti_jp` 20 to 24 and 55.8 to 57.4 s, `clips/boss_clean` 232 to 238 s | good |

## Sounds still to find

Real recordings only: ice cracking slowly and fast, a large piece of ice breaking, small pieces on stone, a heel on stone, a snap of the fingers, a flame that catches at once, many
small wings, a heartbeat. `assets/audio/sfx/` has nothing with ice in its name today. The best source is her own game. Not searched in this job.

## Voices

Japanese, by Yui Shoji, her voice in the game. Files are in `inbox/lasignora/references/voice/`; none is in the game yet. **Nobody has listened to the cuts**, and there are
battle sounds behind most of them. Whoever puts a line in listens first.

| When | Line | File | Speech |
|---|---|---|---|
| Fight begins | お望み通り、執行官の権能と優雅さを見せてあげるわ。 "As you wish, I'll show you a Harbinger's power and elegance." | `film_as_you_wish.wav` | 5.4 s, long; only when nothing else speaks |
| Her turn, not every time | 踊りなさい。 "Dance." | `dance.wav` | 1.6 s |
| Basic | none | | |
| Light, as the ring appears | 震えてるじゃない "You're trembling." | `youre_trembling_short.wav` | 1.6 s |
| Heavy, -2.7 to 0.0 | 寒淵に堕ちなさい。 "Fall into the cold abyss." | `film_into_the_cold_abyss.wav` | 2.7 s with its pauses |
| **Ultimate, shots 1 to 3** | 繭から出るまで、震えて待つといいわ！ "Tremble and wait until I come out of the cocoon!" | `ult_until_i_leave_the_cocoon.wav` | 3.6 s |
| **Ultimate, shots 5 and 6** | 痛くても止めないわよ！ "I won't stop, even if it hurts!" | `i_wont_stop_if_it_hurts.wav` | 2.6 s, speech about 0.3 to 2.0 |
| Little health left | 私を魔女と…呼ぶな…！ "Don't... call me... a witch!" | `dont_call_me_witch.wav` | 3.3 s |
| She falls | 救済は…いらない…いらないの… "I need no salvation... I don't need it..." | `i_need_no_salvation.wav` | 5.2 s |
| Victory | でも敗者は…死ぬのよ？わかってるのかしら？ "But the loser... dies. Do you understand that?" | `film_the_loser_dies.wav` | 4.3 s |
| She is hit | 無礼者！ "How insolent!" | no recording yet | |
| Spare | one dance; the throne of ice; not even ashes; hellfire; grit your teeth; this pain, you too; the pale flame; before the knights come | see `NOTES.md` | 1.9 to 14.1 s |

**Better recordings, each line alone, are on the wiki** (15 files `VO_JA_La_Signora_-_*.ogg`, from
https://genshin-impact.fandom.com/wiki/La_Signora ). The server refuses programs, but a person can save them in a browser.

## Models to fetch or make

| What | Pick | Note |
|---|---|---|
| Spear, sheet, spikes, flat pieces of ice | **make them in Blender** | few triangles, sharp edges |
| Moth, wings of fire, cocoon | **make them in Blender** from `stills/ult_moth_in_snow.jpg`, `ult_wings.jpg`, `ult_cocoon_cracks.jpg` | the cocoon out of the same ice sheets |
| Her other body, the Crimson Witch | none | no free copy found at Sketchfab; https://models-resource.com shows a browser check to programs and was **not** searched |

## Build order (one helper each, about 60 turns)

| Slice | What | Model | Main files | Done when |
|---|---|---|---|---|
| 1. Body | waiting pose (chin up, hands low); cloth for cloak and hair; ornament that opens; face set with half-closed eye and one-sided smile, if the face allows | Sonnet (animator) | `pipeline/lasignora/`, `content/skins/lasignora_default.tres`, `content/presentation/` | a film of 10 s standing: she looks down on us, cloak and hair swing, the ornament opens and closes; the answer about the face is written here |
| 2. The ice | four shapes, glassy look, the running strip with spikes | Opus (implementer-hard) | `assets/`, `content/presentation/fx_presets/`, `props/` | stills on a dark and a bright floor: clearly ice, not blue glass bottles; the strip runs 11.5 m in 0.6 s |
| 3. The basic, and she becomes a hero | clip, timeline, hero file, numbers | Opus (implementer-hard) | `content/characters/`, `content/moves/`, `content/presentation/timelines/` | film at normal speed: the spear is seen hanging, then falling; `tools/verify.sh` passes |
| 4. The light | ring of spears, five fingers, Frostburn | Opus (implementer-hard) | as slice 3, `content/statuses/` | five spears and five fingers can be counted; Frostburn adds up to 3 and ends; waiting pose at 0.5 s |
| 5. The heavy | heel, running ice, frozen enemy, snap, turn, burst | Opus (implementer-hard) | as slice 3 | beside `venti_jp` 6.5 to 15: same calm; the burst is behind her; the heel shot ends at the ankle; the enemy keeps its turn |
| 6. Moth, wings, cocoon | the three props, the flock | Opus (implementer-hard) | `content/presentation/props/`, `effects/` | stills and a short film of each; the flock runs without the game slowing down (numbers written here) |
| 7. The ultimate, body and camera | shot card, clips, cameras, light, no polish | Opus (implementer-hard) | timeline, `content/lighting/`, the ultimate's move file | film at normal speed: ice, fire, ice can be told back by someone who has not read this plan |
| 8. The ultimate, fire, frost and rules | settling, burning, frost over the fire, both statuses, voice | Opus (implementer-hard) | effects, `content/statuses/`, `content/audio/` | on one and on three enemies with four heroes; enemies burn, then lose exactly one turn; a boss too |
| 9. Ice on a frozen enemy, voices, small touches | ice at the feet while Frozen lasts; the other lines, subtitles, victory | Opus (implementer-hard): it changes shared effect code | `game/battle/effects_player.gd`, `content/audio/` | ice goes away exactly when the turn is lost; other heroes' statuses look as before; each line plays with its subtitle |

What waits for what: 1 and 2 first, side by side. 3 needs both. 4 and 5 need 3. 6 needs 2. 7 needs 1 and 6. 8 needs 7. 9 needs 8 for the ice; the search for voices can start at any time.
**If there is only time for one more after 1 to 3, take 5:** the frozen street is her most famous scene.

## Small touches

- **Victory:** she straightens her glove and turns away before the picture is over; the cloak follows.
- **Long wait:** a moth of ice sits on her finger. For a moment it glows red inside. She closes her hand.
- **She hums.** Rosalyne loved to sing. If a clean recording is ever found, two bars of humming in the long wait, never explained. Not made by a computer.
- **With the Raiden Shogun in the team:** the Shogun put her to death. At the start La Signora looks away first; the Shogun nods, once. A line only for this pair needs the queued job
  `L40` (a line that plays only when a certain hero is in the team).
- **When she falls,** one burning moth rises from the place, with a few flakes of snow (`stills/ult_moth_in_snow.jpg`).

## Decided

- Her own hero; no hero of ours is her.
- Ice in the normal moves, fire only in the ultimate. The fire is her secret, not her weapon.
- Losing a turn only in the ultimate, only one turn.
- No weapon: hand, heel, fingers.
- No whip and no whirl of fire, though she has them as a boss: too much like other fire moves of ours.
- She wears her own clothes in the ultimate.
- Two hits in the ultimate, the flock and the burning, because that is what one sees.

## Do not

No sexualised poses or shots, no camera from below, the heel shot never above the ankle. No numbers in `.gd` files. No burning sword, no wall of fire, no gold
fire: those are Kiana's. No mad laughter in the ultimate. No sound made by a computer.

## Questions for the owner (nothing waits for them)

1. **May she make enemies lose a turn?** No hero of ours can do that today. In her ultimate all enemies are frozen and miss their next turn, bosses too. **My pick:** yes, only there
   and only one turn, because it is the thing everyone knows her for. If it turns out too strong, enemies are slowed instead. Without an answer the freezing is built.
2. **Her second body, the burning witch with the horned mask, is not on your disk**
   (picture: `F:\Projects\gameboy\inbox\lasignora\references\stills\ult_wings.jpg`). If you have or find the model, she could change into it inside the cocoon. **My pick:** go without; she gets the wings of fire on her own
   clothes. Without an answer that is built.
3. **Her class.** A class decides against whom a hero does more or less damage. **My pick:** Pretender, someone who plays a role, because the cold lady is Rosalyne's mask, and we have no
   Pretender yet. The other choice is Caster, simply someone who uses magic. Without an answer Pretender is built; changing it is one word in one file.
4. **Could you save her voice files in your browser?** The page is https://genshin-impact.fandom.com/wiki/La_Signora ; 15 clean recordings without battle noise. Put them into
   `F:\Projects\gameboy\inbox\lasignora\references\voice\`. **Without an answer** the cuts from the films are used.
