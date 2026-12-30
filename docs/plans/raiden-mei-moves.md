# Raiden Mei: the build plan

> **Read this first.**
> - **Source:** `pipeline/raiden_mei/briefs/Raiden_Mei_design.md`, written by a helper on the owner's order of
>   30 December 2026. The owner may change any of it.
> - **Built so far:** her hero file, four moves with placeholder numbers, and borrowed clips. None of the moves below exist.
> - **Pictures and films:** `inbox/raiden_mei/references/`; its `NOTES.md` says what is where and how sure we are.
> - **The idea:** how far the blade leaves its sheath. Not at all, a thumb's width, all the way, and then the dragon.

Times are seconds from the main hit (0.00). Enemies stand about 11.5 m away.

## The kit in our game

| Button | Name | Who it hits | Hits | Length | Stand-in clip today |
|---|---|---|---|---|---|
| Basic (gains 1 skill point) | Sheathed Blade | one | 1 | 2.2 s | `Set_Attack`, no sword shown |
| Light (costs 1) | Narukami's Mark | one, from her place | 5, last one hardest | 2.6 s | `Stock_Magic_Spell_Casting`, no sword shown |
| Heavy (costs 1) | Shinzan Strike | one | 1 | 4.2 s | `HeavySlash` |
| Ultimate | Amaterasu's Ride | all | 4, last one hardest | 9.0 s | `Stock_Sword_And_Shield_Casting` |

## What the game cannot do today

Each row is a small job of its own. A **cue** is a line in a move's timetable that makes something happen at a set moment.
A **companion** is a second model that belongs to a hero, like Jotaro's Star Platinum.

| Missing | Where in the code | Smallest way to add it |
|---|---|---|
| **"Seat": a hero riding a companion** | companions fly by `game/content_types/companion_path.gd`, heroes by `body_path.gd`; nothing ties the two | one new companion verb, `carry`: while it runs, the hero's body follows a named bone of the companion |
| **"Bolt": lightning that falls or climbs** | Welt has bolts of his own (`content/presentation/welt_ult_bolts_look.tres`); there is no shared one | one shared look file with a direction, down for the light, up for the heavy, thick and red for the ultimate |
| **"Mark over the head"** | a `prop` cue can show a small scene at the enemy | no code: one prop scene with the three-comma mark |
| **"Sheath": a sword that is partly out** | skins have a main weapon and one for the other hand (`offhand_weapon_scene` in `skin_data.gd`), each fully shown or hidden | sheath and hilt as the other-hand weapon, bare blade as the main weapon shown only in the heavy. The thumb's width is a light at the mouth of the sheath. No code for this version |
| **"Teammate line"** | `game/content_types/voice_rules.gd` picks a line by moment only | an optional "only if this hero is in the team" field on a rule |
| **Dragon model** | nothing in the project | free candidate below; import as a companion shown only in the ultimate |

## Move by move

### Sheathed Blade (basic), 2.2 s

| Seconds | Body and weapon | Face, effect, camera, sound, enemy |
|---|---|---|
| -1.40 to -0.95 | one unhurried step out of her waiting pose, left hand keeps the sheath | eyes on the enemy; camera slides to her side |
| -0.95 to -0.85 | gone in a violet flash, standing at arm's length | small crack of air; enemy starts to raise its guard |
| -0.85 to -0.20 | right hand opens, arm draws in to the ribs, hips turn | thin sparks between the fingers; enemy's guard is too late |
| -0.20 to 0.00 | the palm lands flat, elbow still a little bent | no swing trail |
| 0.00 to 0.12 | nobody moves | short freeze, dull thud |
| 0.12 to 0.40 | arm stays out | lightning bursts out of the enemy's back, away from her; flinch |
| 0.40 to 0.80 | flash, home, hand back on the hilt | camera returns; last sparks still running on the enemy |

- Must read: palm first, lightning second, **behind** the enemy.
- Reference: `clips/lament_of_the_fallen_jp.mp4` 0:56.5 to 0:58 and 1:17 to 1:22, `stills/basic_open_hand_behind.jpg`.

### Narukami's Mark (light), 2.6 s

0.00 is the first bolt.

| Seconds | Body and weapon | Face, effect, camera, sound, enemy |
|---|---|---|
| -1.00 to -0.45 | turns side on, left thumb on the guard, right hand loose over the hilt | camera close on the hand |
| -0.45 to -0.35 | thumb pushes: a thumb's width of blade | **click**; violet light at the mouth of the sheath |
| -0.35 to 0.00 | still | cut to the enemy, seen low from the front with sky above; mark lights over its head |
| 0.00, 0.20, 0.40, 0.60 | still, seen small in the distance | four thin bolts straight down, each a little to one side of the last; small jolts |
| 0.60 to 1.00 | right hand lowers | the mark closes to a point; the drum stops |
| 1.00 | thumb lets go, blade shuts | **click** and the big bolt in the same frame; stagger, strongest shake |
| 1.00 to 1.60 | already back in her waiting pose at 1.25 | scorch and rising smoke; camera home |

- Must read: click, four and one, click. If the clicks can't be heard, the move has failed.
- Reference: `clips/hot_pv_jp.mp4` 0:52 to 0:58 and 1:24 to 1:32; `stills/light_lightning_on_target.jpg`. The mark itself
  has no good still (weak reference).

### Shinzan Strike (heavy), 4.2 s

| Seconds | Body and weapon | Face, effect, camera, sound, enemy |
|---|---|---|
| -2.60 to -1.90 | glides low to 3 m from the enemy and plants the front foot | camera beside her at knee height |
| -1.90 to -0.90 | sinks, sheath pushed back, hand closes on the hilt | colour drains from the world; wind and music fade out |
| -0.90 to -0.20 | **does not move at all** | close on the eyes, then wide; seam of the sheath glows; 「一刀両断！！」 starts at -0.75 |
| -0.20 to 0.00 | the draw, from low left to high right, hips first | one frame of white |
| 0.00 | blade high, arm long | **the hit**: one thin white line across the whole picture; longest freeze of her kit |
| 0.00 to 0.35 | holds the end pose | silence |
| 0.35 to 0.80 | holds | lightning climbs from the ground through the enemy to the clouds; roar; the enemy lifts and falls back |
| 0.80 to 1.30 | turns the blade and slides it home | camera close on the sheath |
| 1.30 | sheath and guard meet | **click**; colour returns in one step |
| 1.30 to 1.60 | home, waiting pose | battle view |

- Must read: stillness, one line, up. Damage is on 0.00, never on the click.
- Keep the elbow and knees at 110 degrees of bend or less: this model has no helper bones and folds beyond that.
- Reference: `sheets/hot_shinzan_close.jpg` (the dark and the line), `sheets/origin_sheathe_23_28.jpg` (black world, then the
  blade goes home, then light), `stills/heavy_upward_lightning.jpg`.

### Amaterasu's Ride (ultimate), 9.0 s

0.00 is the red bolt.

| Seconds | She and the dragon | Camera | World, sound, enemy |
|---|---|---|---|
| -7.60 to -6.90 | | splash card | her in profile, the dragon's eye opens behind her |
| -6.90 to -5.70 | stands, sheathed sword upright before her | low, in front | storm clouds roll in; 「吠えなさい、倶利伽羅」 at -6.70 |
| -5.70 to -4.80 | the dragon rises behind her, she steps back onto it | pulls away as the wings open | roar; wing blades catch the light |
| -4.80 to -3.90 | first pass, left to right, **hit at -4.20** | beside the dragon, fast | wind, violet arcs jump from wing to enemy |
| -3.90 to -3.20 | turn, second pass, right to left, **hit at -3.50** | from the enemy side, the dragon passes over the lens | enemies stagger the other way |
| -3.20 to -2.00 | the dragon hovers and breathes, **hit at -2.50** | over her shoulder, along the row | a red and white beam sweeps the whole line |
| -2.00 to -0.90 | the dragon climbs out of the picture; she floats alone and lifts one open hand | slow push in on her | everything goes quiet |
| -0.90 to 0.00 | the hand comes down | cut to black | nothing at all |
| 0.00 | | wide, still | **one red bolt, top to bottom**, on black; biggest shake; all enemies thrown down |
| 0.00 to 0.60 | lands softly, back to us | wide | thunder rolls away |
| 0.60 to 1.40 | looks up | low, behind her, sky in the picture | the clouds open, warm sunlight, one red petal drifts through; battle view |

- Must read: she calls it, she rides it, she ends it herself, the sun comes out.
- On one enemy both passes aim at that enemy. On a very large one the dragon passes at chest height.
- Reference: `clips/hot_pv_jp.mp4` 2:06 to 3:14, `clips/hot_motions_voice_jp.mp4` 0:25 to 1:00,
  `clips/lament_of_the_fallen_jp.mp4` 3:28 to 3:53 (dragon, storm, sunlight).

## Voice

Her voice actor in Japanese is Miyuki Sawashiro. Lines, times and how sure each one is: `NOTES.md` in the references.
Never use Acheron's recordings for this Mei.

| When | Line | Subtitle |
|---|---|---|
| Ultimate ready | 「雷鳴が来る…」 | The thunder is coming... |
| Heavy | 「一刀両断！！」 | Cut in two with one stroke! |
| Ultimate | 「吠えなさい、倶利伽羅」 | Roar, Kurikara. |
| Victory | 「今日の夕飯はなにがいいですか？」 | What would you like for dinner tonight? |
| Long wait | 「食費、キアナちゃんの分だけでなくなっちゃった。」 | The food budget is gone on Kiana's share alone. |

**Cut on 2026-12-30** (`pipeline/raiden_mei/voice/build.py`): all of the above plus 「強風よ…」, 「千鳥、抜刀！！」, two
"your turn" lines, a battle-start line, the Kiana line and the sunlight line. Files in `assets/audio/raiden_mei/voice/`
(`raiden_mei_vo_<key>.wav`), sounds, subtitles and mouth data under `content/audio/`. Nobody has listened to them.

Still to wire:
- Skin file (when her model lands): `battle_start`, `turn_start`, `turn_start_2`, `ultimate_ready`, `battle_won`.
- Slice 5 (heavy): `heavy` (一刀両断).
- Slice 8 (ultimate): `ult_wind`, `ult_kurikara`, `ult_chidori`.
- Slice 9 and row L40 (long wait, Kiana in the team): `idle_food`, `idle_sunlight`, `kiana_safe`.
- No line found for: basic, light, hurt, defeat.

## Models to fetch

| What | Candidate | Note |
|---|---|---|
| Dragon | "RoboWyvern" by amzarraif99, Creative Commons Attribution, 31,000 faces, 6 animations: https://sketchfab.com/3d-models/robowyvern-d26194f1149e4daa91237861f9e4ab94 | picture: `stills/dragon_candidate_robowyvern.jpg`. Mechanical and two-legged like hers; needs black and red paint, longer wing blades and horns. Not downloaded: that needs a login |
| Sword and sheath | "Katana and Sheath" by mSameja, Creative Commons Attribution, 1,700 faces: https://sketchfab.com/3d-models/47d7242b62b44722be5da1f49a4694a8 | found by search, not looked at. First check whether her new models or the Acheron model in `inbox/raiden_mei/` bring a sheathed sword |

## Build order (one helper each)

| Slice | What | Main files | Done when |
|---|---|---|---|
| 1. Body and sword | choose between the present body and the two new models; sword and sheath in the left hand; waiting pose | `assets/characters/raiden_mei/`, `assets/weapons/`, her skin | stills from three sides: the sheath sits in the hand, nothing cuts through |
| 2. Bolt and mark | shared bolt look (down, up, thick red), mark prop | `content/presentation/effects/`, `props/` | stills of each on a small and a large enemy |
| 3. Basic | clip and timetable | `pipeline/raiden_mei/recipes/`, `content/presentation/timelines/` | film judged at normal speed beside the reference |
| 4. Light | clip, bolts, clicks | as above | same; the two clicks are heard |
| 5. Heavy | clip, colour drain, climbing bolt | as above | same; the wait really is still |
| 6. Dragon | fetch, repaint, import as companion, flying clips | `assets/characters/`, `content/presentation/companions/` | stills: standing, flying, breathing |
| 7. Riding | the `carry` verb and its test | `companion_path.gd`, `cue_player.gd` | she stays on its back through a whole pass |
| 8. Ultimate | splash card, passes, breath, bolt, sunlight | timeline, stage light | film judged as above, on one and on three enemies |
| 9. Voice and touches | cut the lines, subtitles, bento, teammate line | `content/audio/`, `voice_rules.gd` | each line plays with its subtitle; Kiana's line only with Kiana there |

Slices 1 and 2 come first. 3, 4 and 5 can then run side by side. 8 needs 6 and 7.

## Decided

- Her present body (Herrscher of Origin) stays the stand-in, and the kit uses powers of both her Herrscher forms.
- Violet for her, red for the dragon and its last bolt.
- The heavy's damage lands on the cut, not on the click, so it doesn't copy Gintoki's delayed cuts.
- One target for basic, light and heavy, everyone for the ultimate. No status effect: the mark is only a picture for now.
- Acheron is one petal, nothing more.

## Questions for the owner

1. **Should the mark do something in the rules?** In her game a marked enemy keeps being struck. Ours could deal a little
   damage at the enemy's next turns. My pick: not yet; first see whether the light feels good. If you don't answer, it stays
   a picture.
2. **Which form is her normal look?** White and gold (Origin, what we have) or black and red with horns (Thunder, which
   matches the dragon). My pick: Origin as normal, Thunder as a skin. If you don't answer, that is what happens.
