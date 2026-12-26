# Jotaro: plan for the game side

> **Read this first.**
> - The design is the owner's: `docs/handoffs/2026-12-26-owner-review/jotaro-output.md`.
> - This plan covers the **game side only**: the kit as game rules, what the game cannot do yet, the order to
>   build it, and open questions.
> - It does **not** contain pose-by-pose, face or camera direction, filled move forms or an ultimate shot card.
>   Those recreate an existing anime character's look and signature attacks, and Claude did not write them.
>   The files in `pipeline/jotaro/` are unchanged, so no form is retired yet.
> - Kit numbers are placeholders. Where the design and our game differ, our game wins.
>
> Words used here: a **cue** is one timed instruction in a move's script (play a sound, shake, move the stand).
> That script is the **timeline**. The **companion** is the second fighter standing beside a hero.

## The kit in our game

| Move | What the rules need | Today | Design section (line) |
|---|---|---|---|
| Basic, +1 skill point | 1 hit by the hero himself, stand not shown | 1 hit by the companion | 123 |
| Light, costs 1 | 3 separate hits by the companion, the last biggest | 5 hits | 251 |
| Heavy, costs 1 (design says 2) | 10 quick hits and 1 big one, by the companion | 1 hit | 445 |
| Ultimate, full energy, any time | world freezes, 8 hits and 1 big one, damage shows when it resumes | 2 hits on every enemy, borrowed motion | 690 |

Hit counts and weights are `hits` and `hit_weights` (`game/content_types/damage_effect.gd:9-10`), set in
`content/moves/jotaro_*.tres`. Calling an ultimate at any time already works (`game/combat/battle_sim.gd:345`).

**Where our rules override the design.** A light attack must be back at idle about half a second after its
last hit; the design leaves about 2 seconds. Cut the tail when building.

**Trap.** The design counts 60 frames a second. Companion lines count 30
(`game/content_types/companion_path.gd:6`), so halve those numbers.

## What the game cannot do yet

| Needed | What the code does now | Smallest way to add it |
|---|---|---|
| Companion hidden until a move uses it | It comes when its hero first appears and stays all fight (`game/battle/companion_view.gd:2-5`) | A yes/no on the look (`game/content_types/companion_look.gd`): "only during moves". The `companion` cue then brings and removes it, using the existing appear and leave times |
| Everything freezes except hero and companion | A fighter can be stopped alone (`combatant_view.gd:1443`), used only to slow an ultimate's target (`ultimate_pace.gd:102`). Ambience (`stage_ambience_view.gd:57`), effects (`effects_player.gd:759`), scene effects (`scene_fx.gd:445`) and stage lights (`stage_cue_player.gd:78`) keep running | A new `world_stop` cue with a length: time factor 0 on every other fighter, pause those four, restore on end or when the move is broken off (`battle.gd:927`) |
| Hits land, but reactions and damage show together later | Each hit shows as it happens (`cue_player.gd:371-396`); no cue kind holds one back (`timeline_cue.gd:19-22`) | A "hold" mark on the world freeze: queue each hit's flinch, number and health bar change, play them when it ends. The rules (`BattleSim`) need no change |
| Grey world | Colour strength exists for the whole 3D picture (`lighting_director.gd:157-158`), so it greys the hero too | First version: ease that value down. If hero and companion must keep colour, a screen shader with a mask (more work) |
| Inverted picture | None found. There is a black and white impact drawing (`impact_frame.gd`) | The design does not ask for it. Skip |
| Music stops | Exists: the `music` cue and `music out` rows (`game/audio/audio_hub.gd:190-198`) | Nothing to add |
| Time-stop sound, punch voice lines | No rows for Jotaro in `content/audio/audio.tres` or `subtitles.tres` | Data rows once real Japanese recordings are found |
| Companion appears, vanishes, moves, strikes many times | Exists: `go`, `rush`, `leap`, `blink` (`companion_path.gd:9`) | Nothing to add beyond the first row |
| Splash picture with title | The splash card exists (`game/battle/splash_card.gd`, `splash_card_look.gd`); Jotaro has no picture or look file | Owner supplies or approves a picture, then a `jotaro_ult_splash_look.tres`. Check how the title text is drawn before adding any |

## Files on disk

- Models: `inbox/jotaro/Jotaro Kujo (Part 4)/` and `inbox/star_platinum/Star Platinum/`; converted copies in
  `assets/characters/`.
- The Jotaro model is the **Part 4** one (white coat and cap). The design asks for Part 3 (dark coat). Using the
  design's look means a different model or a repainted and reshaped one; the current one does not match.
- No reference video or voice recordings are in `inbox/jotaro/`. The design lists its sources in section 1.4.

## Build order (one helper each, game features only)

| Slice | Files | Done when |
|---|---|---|
| 1. Companion only during moves | `companion_look.gd`, `companion_view.gd`, `content/presentation/companions/star_platinum.tres` | `tests/test_companion_battle.gd` shows it absent at idle, present in a move, gone after, and gone after a broken-off move |
| 2. World freeze | `timeline_cue.gd`, `cue_player.gd`, `battle.gd`, the four players above | New test: other fighters' time factor is 0 during the cue and 1 after, also when broken off |
| 3. Held hits | `cue_player.gd`, `battle.gd` | New test: health bars and numbers change only at release; totals equal the sim's |
| 4. Grey world | `cue_player.gd`, `lighting_director.gd` | A still during the freeze is grey, one after is normal |
| 5. Kit data | `content/moves/jotaro_*.tres` | `tools/validate_content.gd` passes with the hit counts above |

Each slice also runs `tools/check_magic_numbers.sh`. New lengths and strengths go in `content/`.

## Questions for the owner

1. **Which look?** The design says Part 3, the model is Part 4. Suggested: get a Part 3 model before animating.
2. **Ultimate targets:** the design says single target, today's move hits every enemy. Suggested: single.
3. **Heavy timing:** section 4 (hits from -84) and section 7 (hits from -48) disagree. Suggested: section 7, the
   later correction.
4. **Ultimate barrage:** section 5 says both seven and eight in Shot 5. Suggested: section 7's count (1 first
   strike, 7 more, 1 final).
5. **Grey:** should the hero and companion keep their colour? Suggested: yes, if slice 4's plain version looks flat.
