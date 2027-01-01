# Kiana: kit, beat by beat, and what the game still needs

> **Read this first.**
> - A helper wrote this on 30 December 2026, on the owner's order. **The owner may change any of it.** The owner had not written anything
>   about her moves; `docs/specs/06-animation-assign.md` only says that a hero such as Kiana can use both a gun and a sword. This kit does.
> - **None of this is built.** She can be played today, with stand-in moves and placeholder numbers in `content/`. Those stay until her own
>   moves exist (see "The kit in our game").
> - **Films, pictures and voice:** `inbox/kiana/references/`; its `NOTES.md` says what is where and how sure we are.
> - **The idea:** her teacher Himeko handed her a flame. Kiana hands it on to the team.
>
> Words used here: a **clip** is one recorded movement of the body. The **timeline** is a move's script, and a **cue** is one timed
> instruction in it (play a sound, shake, change the light). A **prop** is a separate little scene a cue can show. A **preset** is a saved
> effect. A **skin** is an outfit. To **break** an enemy is to empty its weakness layer. **Slice** = one piece of work for one helper.

## Who she is, and what fans want to see

Kiana Kaslana is the heroine of Honkai Impact 3rd (born 7 December, voice Rie Kugimiya). She starts as a loud, always hungry pistol girl who
says "Kiana's turn!". Then she finds out that the Herrscher of the Void, a being that tears space open, lives inside her, and her teacher
Murata Himeko dies to bring her back ("Kiana, be brave. Push on."). She travels alone, ashamed, using the void only in small doses. In
the end she takes up Himeko's flame and greatsword as the Herrscher of Flamescion.

What fans want: the **gun dance**; the **golden rings and lances** of the void; the **giant leg** that comes down when she kicks; the **white
armour with the burning cape and the greatsword**; that she is thinking of Himeko; and that she is still the hungry goof.

**Her body for the kit is the black dress,** her default look: the traveller with guns, a small figure hiding something big. **The white
armour appears in her ultimate,** for everybody to see, and stays a skin for the player who wants to wear it all the time. The black dress is
not the exact Void Drifter outfit of the films (that one has a black and orange jacket); its name in the game was not found.

## Her place in a team

She **opens enemies up** for the others.
- **Two elements in one hero.** Guns and rings are cosmic, the sword is fire, the kick is both. Of the ten enemies in the game, nine are weak
  to one or the other (only `aml_minion02` is not). So the first question of each turn is: which of the two does this enemy fear?
- **"Kiana's turn!"** The game already gives an extra turn to the hero who breaks an enemy in their own turn, once. She is built to earn it: the
  heavy fits both weaknesses and hits the layer hardest. The player's plan: light first (the mark makes the enemy softer), let the others
  work on the layer, then the heavy as the last push, and the extra turn for a free basic.
- **The ultimate is worth holding back.** It makes the whole team stronger for two turns, so it wants to come just **before** another hero's
  ultimate, not whenever it is full.
- Good beside Raiden Mei (story, and strong single blows), Madara and Archer (big ultimates after hers). Weak alone: no healing, no shield.

## The kit in our game

| Button | Name | Element | Who it hits | Hits | Length |
|---|---|---|---|---|---|
| Basic (gains 1 skill point) | Void Kata | cosmic | one, from her place | 1 | 2.2 s |
| Light (costs 1) | Void Flechette | cosmic | one, from her place | 5, last one hardest | 2.9 s |
| Heavy (costs 1) | Comet Fall | cosmic and fire | one | 1 | 3.9 s |
| Ultimate | The Blade Supreme, Rekindled (薪炎王剣の凱旋) | fire | all | 2, the second hardest | 9.2 s |
| Extra turn after a break | "Kiana's turn!" (キアナのターン！) | | | | the rule exists; she only gets a line |

**Numbers for later.** Same scale as Raiden Mei and Kenshiro. They go into `content/moves/kiana_*.tres` **in the slice that builds the move,
not before**: she is in live fights now, and with the stand-in clips the
blows on screen and the numbers above the enemy would no longer match.

| | Damage (times her attack) | Shares of the hits | Points, energy | Push on the layer | Extra |
|---|---|---|---|---|---|
| Basic | 0.95 | 1 | +1, +22 | 10 | none |
| Light | 1.5 | 1, 1, 1, 1, 3 | -1, +29 | 5 | **Voidmark**: 15% less defence for 2 turns, does not add up |
| Heavy | 1.68 | 1 | -1, +29 | 30 | none; drop the speed-up it has today |
| Ultimate | 1.8 to every enemy | 1, 3 | full energy, +5 | 45 | **Ember**: burns at the start of the enemy's turns, 0.15 a turn, 3 turns. **Passed flame**: 20% more attack for all heroes, 2 turns |
| Assist | 0.42 | 1 | +15 | as today | cosmic, uses the basic's clip |

Light and ultimate hit a little softer than Mei's (1.68 and 2.11) because they also leave something behind.

Hero file (`content/characters/kiana.tres`): elements cosmic and fire (today: ice), 850 health (800), **attack 150 (today 1100, a leftover;
everybody else has about 150)**, 50 defence (45), speed 115 (130), energy 100 (the same). Class, weapon and signature weapon stay. Until all
four moves exist, this change goes in with slice 2, the basic, and the run's own row for her in `content/run/run.tres` must be looked at then.

## Which rules it uses, and new ones

All of it works with today's rules: a move may name its own elements (`elements` in `MoveData`; empty means the hero's), a change of defence
or attack (`StatChangeEffect`, the way `content/statuses/placeholder_defense_down.tres` does it), damage at the start of a turn
(`DamageOverTimeEffect`, like `placeholder_bleed.tres`) and the extra turn after a break. **No new rule is needed.** To make: three status
files with names and icons (Voidmark, Ember, Passed flame).

Not needed, only an idea: her heavy could set off a burning Ember at once for the rest of its damage. That would be a new rule. Not in this plan.

## In every move

- **Light on her feet, never delicate.** She lands on one foot, hops, grins. She enjoys it, except in the ultimate, where she is quiet.
- **Four different pictures:** a line (basic), a ring with a spear through it (light), one huge thing from above (heavy), one wide cut from
  left to right (ultimate). Different speeds too: a snap, a drum roll, a drop, a long breath.
- **Colours:** cosmic is gold with a black middle, as in the films, not purple. Her flame starts white-blue and burns orange and red.
- **The ponytail is her cape:** every turn ends with it swinging on. It is her best tool for showing speed.
- **The camera stays at chest height or above, or far to the side.** Never below her, never up her legs, no lingering on the body. She wears a short
  dress: in the jump she is seen from the side with knees together until the kick.
- The hands stay clear of the body (see "Traps").

In the tables, seconds count from the main hit: -0.5 is half a second before it.

## Basic: Void Kata (2.2 s, one enemy, 1 hit)

**Chain:** she whirls, both arms snap out, one gun finds the enemy, the shot throws its shoulder back, she is already spinning the gun away.
**Is it hard for her?** No. It is a dance step she has done ten thousand times; the gun kicks her wrist, not her body.

Look at: `clips/void_drifter_slow` 2.5 to 5.5 s, `clips/void_drifter_pv_jp` 44.5 to 46.5 s; stills `basic_arms_wide_two_guns`, `basic_gun_up`.

| Seconds | Body | Face | Effect and light on her | Camera | Sound | Enemy |
|---|---|---|---|---|---|---|
| -1.10 to -0.75 | steps side-on, both guns drop into her hands | eyes go to the enemy first | small gold glint in each hand | slides in beside her, chest height | two clicks | idle |
| -0.75 to -0.25 | low, fast whirl on the front foot, arms close | flashes past | a thin gold line drawn by each muzzle | goes round with her a little | cloth, air | guard comes up |
| -0.25 to -0.10 | **both arms snap out in one line**, one gun at the enemy, one behind her | over the front gun | none | stops dead | nothing | too late |
| -0.10 | the front gun fires, wrist jumps | half a grin | gold muzzle light on face, dress and floor; a straight gold line | tiny kick | sharp shot | |
| 0 | holds the line | the same | small burst with a black middle | short freeze | dry hit | **shoulder thrown back** |
| 0.10 to 0.45 | gun goes straight up beside her head, one knee up | looks past it | a thread of smoke | eases back | shell on the floor | catches itself |
| 0.45 to 1.10 | spins both guns away, foot down, waiting pose | the grin | gone | battle view | spin | stands |

What carries the work: body and camera up to the shot, effect and enemy after it. **Must read:** arms like a clock at a quarter to three.

## Light: Void Flechette (2.9 s, one enemy, 5 hits, shared 1, 1, 1, 1, 3)

**Chain:** four shots leave four gold marks around the enemy, the marks join into a ring, the ring drags it into the middle, a lance comes down
through the ring and nails the spot. **Is it hard for her?** The guns no, the void a little: for the ring her grin goes and her eyes turn
gold. She uses it in small doses.

In her game the fourth shot leaves a ring that pulls enemies in, and the lances are the next attack. This is both, in the right order.
Look at: `clips/void_drifter_pv_jp` 51 to 58 s (four shots and ring), 63 to 69.5 s (lances); `clips/void_drifter_slow` 118 to 133 s;
stills `light_golden_ring`, `light_ring_flat`, `light_lance_falls`.

| Seconds | Body | Face | Effect and light | Camera | Sound | Enemy |
|---|---|---|---|---|---|---|
| -1.75 to -1.45 | strides forward, guns already up | bright | none | low behind her shoulder, enemy ahead | two quick steps | idle |
| -1.45, -1.25, -1.05, -0.85 | right, left, right, then both arms crossed; each shot turns her a bit further | one eye shut | each shot leaves a **gold mark hanging** in the air by the enemy: left, right, above, below | jumps a hand's width with each | four shots, climbing in tone | four small jolts, each the other way |
| -0.85 to -0.40 | pulls the crossed arms apart | **eyes gold, no grin** | the marks run together into a **gold ring with a black middle**; stones lift off the floor; gold light on the enemy's underside | cut on the fourth muzzle flash to the enemy's side, ring filling the picture | deep hum pulling inwards | dragged into the middle, bent |
| -0.40 to -0.12 | one arm up, two fingers | the same | a second small ring opens high above, the tip of a lance looks out | tilts up with her arm | everything holds its breath | looks up |
| -0.12 to 0 | the arm falls | the same | the lance falls at a slant, a white-gold streak | tilts down with it | falling whistle | |
| 0 | knee bent, hand on the floor side | the same | **lance stands in the enemy's place**, floor bursts into gold tiles, light on everything | hard kick, short stop | heavy metal blow | pinned, then thrown down on one knee |
| 0.12 to 0.55 | rises, shakes the hand as if it had burnt her | eyes blue again, breathes out | ring shrinks to a point; **a small gold mark stays over the enemy** (Voidmark) | battle view | hum closes with a click | gets up |
| 0.55 to 1.15 | waiting pose | | last tiles fade | | | |

**Must read:** count to four, ring, spear. On a very large enemy the ring lies round its chest.

## Heavy: Comet Fall (3.9 s, one enemy, 1 hit)

**Chain:** she runs, jumps and kicks at nothing; space opens above the enemy; her own boot, as tall as a house, comes down with the kick;
the floor breaks and the dust hides everything; she lands on one foot and dusts off her toe. **Is it hard for her?** No, it is
the most fun she has all day. The weight belongs to the boot and the ground, not to her.

This is Comet Fall, the kick of her White Comet suit (its neighbour is called Neko Stomp). Look at: `clips/neko_barrage_trailer` 38.4 to
39.4 s, 34.3 to 36.0 s and 7.0 to 7.8 s; stills `heavy_kick_wide`, `heavy_giant_leg_film`, `heavy_giant_leg_lands`. It is a leg,
not a cat's paw: her game has no giant paw.

| Seconds | Body | Face | Effect and light | Camera | Sound | Enemy |
|---|---|---|---|---|---|---|
| -2.10 to -1.45 | three running steps, guns away | mischief | dust from the heels | far to the side, runs along | steps, faster | guard up |
| -1.45 to -1.05 | jumps, knees together, arms back | the same | a dust ring under her | rises with her, still from the side | push-off, wind | looks up at her |
| -1.05 to -0.60 | **hangs**, one knee drawn up to the chest | winks at the enemy | behind her the sky darkens; high above the enemy a wide gold ring opens | slow push, she is small, sky above | voice from -1.00: なめるなよ～！, "Don't underestimate me!" | **looks past her, further up** |
| -0.60 to -0.30 | still hanging | the same | a round shadow grows on the floor round the enemy | cut on the ring's flash: from above over the enemy's head | wind stops | takes half a step back |
| -0.30 to 0 | **kicks straight out** | shouts | the giant boot falls out of the ring at the same speed, white-gold with an orange edge, ending below the knee in light | cut on the kick, carried by the downward line: low by the enemy, boot filling the top | deep falling roar | arms over its head |
| 0 | leg stretched | | **the boot lands.** Floor cracks in a ring, white flash of 3 pictures, light on the whole arena | longest stop of her kit, then the hardest shake | huge dull blow, glass on top | flat under it, then thrown up a hand's height |
| 0.10 to 0.60 | falls slowly out of the picture | | dust rolls out past the camera; the boot breaks into gold sparks from the top down | shakes out, pulls back | stones, long low tail | lies |
| 0.60 to 1.10 | lands on one foot, hops once | very pleased | dust round her | back to the side view | one tap | gets to its knees |
| 1.10 to 1.80 | taps the toe of her boot on the floor twice, home, waiting pose | | dust thins | battle view | two small taps | staggers up |

**Must read:** her kick and the boot are one movement. If the boot comes a moment later, it looks like a lucky accident.
**The turn of the joke is the enemy looking past her.** Give it the full half second.

## Ultimate: The Blade Supreme, Rekindled (9.2 s, every enemy, 2 hits, shared 1 to 3)

**Chain:** an ember drifts to her, she closes her hand round it, it burns her clean and leaves the armour and the sword, she lights the
blade, draws it back, one cut goes through all of them, for a moment there is only a star, the star becomes a wall of fire, and out of the
burning ground one ember flies to every friend. **Is it hard for her?** Yes, but not in the arms. She has decided. No shaking, no shouting; her
calm is what differs from the other three moves.

0 is the fire. Look at: `sheets/ult_slow_136_158` (the body, slowed down), `clips/flamescion_moveset` 106 to 112 s (the real speed),
`clips/everlasting_flames_jp` 273.8 to 290 s (the change); stills `ult_*`.

| Shot, seconds | Kiana | Effect and light | Camera | Sound and voice | Enemies | What carries over the cut |
|---|---|---|---|---|---|---|
| **1.** -6.90 to -5.60 | black dress, guns lowered. An ember drifts past; she turns her head after it | the arena goes dark, **the ember is the only light, on her cheek** | close, from the side, chest and up | fire far away, soft | not seen | the ember's path |
| **2.** -5.60 to -4.90 | holds out her hand, closes the fist round it, eyes shut, then open: bright blue | **white-blue flame shoots up from the fist** and fills the picture | goes in on hand and eyes | a breath in, then the flame roars | not seen | cut at full flame; **behind it the armour takes her place** |
| **3.** -4.90 to -3.60 | armour. The sword lies across the picture before her, hand on the hilt | black and dark red world; **light runs along the blade from hilt to tip**, on her face too | in front, slowly round | voice from -4.75: 私は夜空を燃やし尽くし、光を彼方へと届ける, "I will burn away the night sky and carry the light far beyond." Speech 3.3 s | not seen | the burning blade |
| **4.** -3.60 to -2.40 | draws the sword back past her hip, one long step | the blade drags sparks over the ground | beside her, going back with the sword | metal hum rising | small, ahead of her | the turn of the hips |
| **5.** -2.40 to -1.45 | winds up with her back to us; the cape wraps round her | the cape's burning edge crosses the picture | follows the turn, cape almost at the lens | cloth like a sail; the voice ends at about -1.45 | hidden | the cape sweeps the picture |
| **6.** -1.45 to -0.75 | **one cut, left to right, whole body** | a line of fire through the whole picture, **hit 1 at -0.90** | wide and far, she is small under the line | the swing, then one clean cut | all jolt the same way | the line stays |
| **7a.** -0.75 to -0.55 | end of the swing, cape high | **black figures on white, then white on black** | still | the sound is cut off | black shapes | her outline |
| **7b.** -0.55 to 0 | the same, not moving | black; **one white star** where the cut ended | still | **nothing** | frozen | the star |
| **8.** 0 to 0.80 | dark before the fire | **the star bursts: a wall of fire along the whole row, hit 2**; white at first, then yellow, orange | wide, low behind her, hardest shake | the deepest blow in her kit, long roar | thrown back and down | the light |
| **9.** 0.80 to 1.50 | stands with her back to us, sword down, cape burning | red ground; **one ember flies to each hero** and goes into the chest | pulls back over the heroes | fire settles; a soft tone for each ember | lie | the embers |
| **10.** 1.50 to 2.30 | the flame falls together; black dress again. She opens her hand: the last ember goes out | the arena's light comes back | battle view | wind | get up, still smoking (Ember) | |

- **Shot 7 is the move.** The reference holds the star on black for nearly half a second, longer than our rule of 4 pictures allows for plain black.
  Here it may, because the star stands in the picture and grows.
- **Shot 1 and 9 are the story:** she gets a flame, she gives it away. The game's own film begins with "I still remember that flame".
  Himeko herself is not shown: we have no body for her, and those who know will know.
- **With four heroes** the others stand in the way in shots 1 to 8: hide them (`hide` with the right `scope`) and film it with four before polishing.
- **If the player wears the armour skin,** she closes her hand and only the sword and the fire come. Same shots, nothing breaks.
- **Must read without the subtitle:** small ember, big sword, one cut, silence, everything burns.

## What the game cannot do today

| Missing | What there is | Smallest way to add it |
|---|---|---|
| **The armour in the ultimate** | A hero can't change body in a fight: `Transform` never swaps the model. A **companion** is hidden together with its hero, so it won't do. A **creature prop** (`game/battle/prop_fx/creature_prop.gd`, used by `content/presentation/props/madara_susanoo.tscn`) is a skeleton that plays its own clips and is **not** hidden with her | One prop scene with the `kianahi2` body and the sword in its hand; `hide` her in shot 2, `show` her in shot 10. No change to the battle code. **Three things to try first, on day one:** it has no cloth simulation, so cape and ponytail must be moved in the clip itself; there is no place called "where the hero stands" (nearest: `beside_hero`, `behind_hero`), which the dark world hides; the sword must hang on a hand bone in that scene |
| **Gold ring with a black middle** | `magic_circle`, `shock_floor`, nothing with a hole | One preset with one value for how far it is open. Used by light and heavy |
| **Lance** | nothing | A long thin shape made in Blender, as a prop that flies. No code |
| **Giant boot** | nothing | A prop: her own boot below the knee (mesh `kianahi_boots`), flat white-gold with an orange edge, made about 5 m tall. Check whether the boot can be cut off alone. No code |
| Black and white pictures | `impact` cue, black figures on white | the second half (white on black) is not there; the star alone is enough without it |
| Embers to each hero | an entry in an effects list can go to each ally in turn (`attach = 9`, see Mash's heavy in `flow-and-impact.md`) | nothing to add |
| Dark red world, red ground | `takeover` (own light, hidden arena), `overlay` | her own light files, settings only |
| **A line only when Mei is in the team** | lines are picked by moment only | already in the queue as its own job (`L40`: a line that plays only when a certain hero is in the team) |

## Traps (from the job that joined her two bodies)

- **The move tools look up `kiana` and find the old body.** Point them at `kianahi` (black dress), and at `kianahi2` for the ultimate's armour.
- **When she gets a new waiting pose,** take the line `anim_idle = &"fitted/Kiana_Idle"` out of **both** `content/skins/kiana_black_dress.tres` and
  `kiana_armour.tres`, or the old pose stays.
- **Keep `assets/characters/kiana_model.tscn`.** The third skin and several tests still use it.
- **Her arms go 0.15 to 0.19 m into her body** in the stock slash, shoot, heavy and hit clips. Don't build on those; make new clips and look at the elbows
  from the front and from above.
- **`tools/anim/fit_clip.gd` can't open a scene that names a missing `_fitted.res`.** Don't delete `kianahi_fitted.res` or `kianahi2_fitted.res` to start afresh.
- **Neither body has movable face shapes** (checked in both `.glb` files). The black dress has separate mouth pieces (`kianahi_mouth_a`, `_b`, `_c`), brows and
  eyes; the armour has eyes and mouth in one piece. So today no grin, no closed eyes, no gold eyes: slice 1 must add them, or the ultimate's second shot
  turns her face away.
- Today's default skin holds her own greatsword (right hand) and her own pistol (left hand). The black dress takes them over from it (`base = kiana_default.tres`).

## References

All in `inbox/kiana/references/`; every film with its link and seconds is in `NOTES.md` there.

| For | Best one | How good |
|---|---|---|
| Basic | `clips/void_drifter_slow` 2.5 to 5.5 s | good for the poses. **Weak:** slowed down, so the real speed must be taken from `void_drifter_pv_jp` 44.5 s |
| Light, ring | `clips/void_drifter_pv_jp` 51 to 62 s | very good, official |
| Light, lance | the same, 63 to 69.5 s | very good |
| Heavy | `clips/neko_barrage_trailer` 34 to 39.4 s | medium: a fan's cut with effects laid over it. Kick and leg are clear |
| Ultimate, from the sword to the fire | `clips/flamescion_motions_slow_jp` 138 to 157 s, `clips/flamescion_moveset` 106 to 112 s | very good, slow and at real speed |
| Ultimate, the change | `clips/everlasting_flames_jp` 273.8 to 290 s | very good, drawn. The ember in her hand is our own staging |
| The sword | `stills/sword_whole.jpg`, `ult_blade_lit.jpg` | good |

## Sounds still to find

Real recordings only, from games or free libraries: two light pistols (shot, click, spinning on a finger, shell on stone), a deep hum pulling inwards, a
long metal spear hitting stone, a very large dull blow with stone, a big flame catching at once, a heavy glowing sword swung once, one clean cut, a small bell-like
tone for the embers. The best source is her own game; the films only have them under music. Not searched in this job.

## Voices

All Japanese, by Rie Kugimiya, her voice in the game. Files are in `inbox/kiana/references/voice/`.

**In the game since 30 December** (files in `assets/audio/kiana/voice/`, record in `pipeline/kiana/voice/lines.md`, nobody has listened):
her turn, "Kiana's turn!" on a break (now found, from a Herrscher of Finality voice video), ultimate ready, the ultimate's line (plays when
today's ultimate starts) and victory. Long wait (`kiana_vo_long_wait`) and Mei (`kiana_vo_with_mei`) have sound and subtitle but nothing
plays them yet. **Missing, so silent:** fight begins, the heavy, being hit. (The same video has 「この一撃はかなり痛いよ」, "This one's going to
hurt!", which could serve the heavy if the owner likes it.) **Her mouth does not move:** her face has no mouth shape yet (slice 1); the timings
are ready in `content/audio/mouth/kiana.tres`, and a new `content/presentation/faces/kiana.tres` must name them.
A small speech-to-text program wrote down what they say. **Nobody has listened to them,** and there is music behind them, louder in the three
marked with a star. Clean recordings would be better; whoever puts a line in listens first.

| When | Line | File | Speech |
|---|---|---|---|
| Fight begins | 「キアナ、行きまーす！」, "Kiana, ready to go!" | no recording yet | |
| Her turn, not every time | みんなの希望を背負って戦い続けるよ, "I'll keep fighting, carrying everyone's hopes." | `carry_everyones_hope.wav` | 3.4 s |
| **She breaks an enemy** | 「キアナのターン！」, "Kiana's turn!" | **no recording yet, the most wanted one** | |
| Basic | none, or a short breath | | |
| Heavy | 「なめるなよ～！」, "Don't underestimate me!" | no recording yet | |
| Ultimate ready | 今でもあの炎を覚えてる, "I still remember that flame, even now." | `i_still_remember_that_flame.wav` * | 2.9 s |
| **Ultimate, shots 3 to 5** | 私は夜空を燃やし尽くし、光を彼方へと届ける, "I will burn away the night sky and carry the light far beyond." | `ult_burn_the_night_sky.wav` * | 3.3 s |
| She is hit | 「かすり傷だよ」, "Just a scratch." | no recording yet | |
| Victory | 見てくれてるよね！, "You're watching, right?" (to Himeko) | `you_are_watching_right.wav` * | 1.2 s |
| Long wait | あ、お腹すいた。冷蔵庫に食べ物があるかな, "Ah, I'm hungry. I wonder if there's food in the fridge." | `hungry_fridge.wav` | 3.8 s |
| With Raiden Mei in the team | メイ先輩を信じてる。私たちは最高のパートナーだから, "I believe in Mei. We're the best partners there are." | `mei_best_partner.wav`, cut after the second sentence | about 6 s |
| Spare | choose your own fate; hair that burns; snapping fingers; learning the sword | see `NOTES.md` | 3 to 5 s |

The lines without a recording are written on the game's wiki, https://honkaiimpact3.fandom.com/wiki/Kiana_Kaslana/Quotes.

## Models to fetch or make

| What | Pick | Note |
|---|---|---|
| Two pistols | "Cyberpunk Stylized Pistol" by Homewarriors, Creative Commons Attribution-NonCommercial, 7,236 faces: https://sketchfab.com/3d-models/none-7d0313bd5bf74e5aaba9a8b9a07b3992 | page data opened, picture `stills/candidate_pistol_cyberpunk.jpg`; repaint white, black and orange. Not needed any more: since 31 December she holds `assets/weapons/kiana_pistol.tscn`, "Tranquil Arias / Rhapsody" (see below), in her left hand; the greatsword is in the right |
| Greatsword | **made in Blender** (31 December) | `assets/weapons/kiana_greatsword.tscn`, built by `tools/blender/make_kiana_greatsword.py` from `stills/sword_whole.jpg` (black hilt with the long curved end piece, three gems, white-edged orange blade with glowing lines). In her right hand on all three looks, 1.88 m long (she is about 1.75 m). In some clips the point dips up to 0.19 m into the floor for a moment (most in the heavy swing and the pistol shot); left so, to keep it taller than her. No free copy of hers was found |
| Void lance, giant boot | make them | see "What the game cannot do today" |

**Looked again on 31 December (queue row P1), nothing changed in the game.** Neither of her two model files (nor the two `.fbx`) holds
a gun or a sword. No free copy without a login was found: Sketchfab needs a login to download, models.spriters-resource.com refuses
automated visits, GitHub searches showed none. One real Honkai Impact 3rd pistol, for the owner to download (logged in; fan remake,
Creative Commons Attribution, 36,000 faces; not checked which of her outfits it belongs to): "Tranquil Arias / Rhapsody" by Yuniesque,
https://sketchfab.com/3d-models/none-7c3ffc96d6a7495c92df687a6c023c95 . The owner downloaded it the same day into `inbox/kiana/weapons/`, and `tools/blender/make_kiana_pistol.py` made the prop from it.

## Build order (one helper each, about 60 turns)

| Slice | What | Main files | Done when |
|---|---|---|---|
| 1. Body and guns | two pistols in the hands of the black dress, waiting pose with guns, a grin, closed eyes and gold eyes if the face pieces allow | her skins, `assets/weapons/`, `content/presentation/` | stills from three sides: guns sit in the hands, no arm inside the body; the face pieces' answer is written here |
| 2. The basic | form, clip, timeline, muzzle light; the hero file and the basic's numbers | `pipeline/kianahi/`, `content/presentation/timelines/kiana_basic.tres`, `content/characters/kiana.tres`, `content/moves/kiana_basic.tres` | in the film at normal speed the wide arms are readable, enemy's shoulder flies back on the shot; the content check passes |
| 3. Ring and lance | the ring preset, the lance prop | `content/presentation/fx_presets/`, `content/presentation/props/` | stills of both on a small and a large enemy, opening and closing |
| 4. The light | clip, timeline, Voidmark, numbers | as slice 2, `content/statuses/` | four shots can be counted, the ring is seen before the lance, it ends in the waiting pose at 1.15 s |
| 5. The heavy | the boot prop, clip, timeline, numbers | as above | her kick and the boot land in the same picture; the camera is never below her; the blow is louder than anything in the light |
| 6. Sword and armour | the sword, then the prop scene with the armour body; try the three open points | `assets/weapons/`, `content/presentation/props/` | a still and a short film: the armour stands, swings once, cape and ponytail move, the sword stays in the hand |
| 7. The ultimate, body and camera | shot card, clips for both bodies, camera, light | `content/lighting/`, timeline, `content/moves/kiana_ultimate.tres` | a film at normal speed without polish flows from ember to fire; the change can't be seen |
| 8. The ultimate, fire and sound | star, wall of fire, embers, Ember and Passed flame, voice | effects, `content/statuses/`, `content/audio/` | as above beside the reference, on one and on three enemies, with four heroes; the voice ends before the cut |
| 9. Voices and small moments | find the missing lines, rows for each moment, subtitles; toe tap, hungry wait, look up at victory | `content/audio/`, her skins | each line plays with its subtitle; the break says "Kiana's turn!" |

What waits for what: 1 first. Then 2, 3 and 6 can go side by side. 4 and 5 need 3 (both use the ring). 7 needs 6, 8 needs 7. 9 can start any time
for the search and ends last. **If there is only time for one, take 1 and 2:** the basic is the move people see most.

## Small touches

- **Victory:** she looks up at the sky, one hand shading her eyes: "You're watching, right?"
- **Long wait:** she holds her stomach. With Mei beside her, she looks over to Mei.
- **Win with the extra turn:** a second, faster gun spin.
- **Voidmark icon:** ring with a black middle. **Ember icon:** small flame. **Passed flame icon:** a flame in an open hand.

## Decided

- Black dress as her body, armour only in the ultimate and as a skin.
- Two elements, and the button decides. The present ice goes.
- The Void Drifter's rings and lances are in the light, not in the ultimate, so that the ultimate can be only the sword.
- A leg and not a cat's paw, because her game shows a leg.
- The sleeping Herrscher shows only in her eyes in the light. She never loses control in our game.
- The assist takes the basic's clip; the signature move of her weapon stays as it is for now.
- Two hits in the ultimate, the cut and the fire, because that is what one sees.

## Do not

No sexualised poses or shots. No numbers in `.gd` files. No live change to her moves before the clip for it exists. No purple void. No Himeko stand-in. No
sound made by a computer.

## Questions for the owner (nothing waits for them)

1. **Which Kiana is the normal one:** the girl with guns in the black dress who becomes the white armoured one for her ultimate, or the armoured
   one all the time? **My pick:** the change in the ultimate, as planned; it is the moment her story is about. Without an answer that is built.
2. **Her attack value is 1100 today,** everyone else has about 150, so she wins every fight alone. Is that on purpose, for testing? **My pick:** a leftover; it goes to
   150 when the basic is built. Without an answer that happens.
3. **The giant boot** in the heavy is silly and big, right out of her game (`F:\Projects\gameboy\inbox\kiana\references\stills\heavy_giant_leg_film.jpg` shows
   it: the big white leg on the right, Kiana kicking on the left). Is that the tone you want? **My pick:** yes; everything else about
   her is serious, and she needs one move that laughs. Without an answer that is built.
