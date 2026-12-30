# Handoff: the demo build, from planning to a playable endless mode

> **Read this first.** The phase 1 demo is built and playable with capsules; `tools/verify.sh` says RESULT: PASSED. The owner is in "lean hobby mode" (fast, cheap, few tests). Nothing from the build is committed yet.
> Next step: the owner imports a rigged character and plays an animation on it (a by-hand lesson); then models go into the battle.

## Where things stand
- Plan and decisions: `docs/specs/01-demo.md`, `docs/wayfinder/map.md`, `docs/adr/` (0005 is the action queue), glossary `CONTEXT.md`. Architecture of what was built: `docs/architecture.md`.
- Built (all uncommitted, plus the planning commits `67607ca` and `2b6297b`): combat rules with hit counts and the action queue; six heroes and four enemies as data; the endless run with wave reward cards; main menu, team select, options, pause, end screen with best result; save file (`user://save.cfg`); a battle layout with hero cards, clickable ultimates, arc buttons and a move total.
- Nobody has looked at the latest battle layout on screen except the owner trying it; report anything they say looks off.
- `project.godot` has an unrelated change by the owner (renderer line removed). Never commit it unasked, never edit it.
- Not built: models in the battle, the "show only the acting hero" scene, back row, support zone, run mode.

## Rules for the next session
- **Lean hobby mode** (memory `lean-hobby-mode`): cheapest agent that works (Sonnet `implementer`), few tests, no big reviews.
- **Learning rule** (`docs/learning/unlocked.md`): first-time tasks are walked through, the owner does them, then they unlock them. Unlocked now: build a UI scene, save and load settings (waived). Still locked: import a model, set up an animation player, export a build, run the project and checks (not recorded).
- Commit only when the owner asks.

## Where the assets are
- `assets/animations/ual1/`, `ual2/`: Quaternius Universal Animation Library 1 and 2 (43 clips each, with root-motion `_RM` variants; use the non-RM ones). They include a mannequin mesh on the 65-bone rig.
- `assets/characters/mannequin/Mannequin_F.glb`: female mannequin, same rig, no animations.
- `assets/_extras/`: Unity files and readmes; Godot ignores it (`.gdignore`).
- `assets/characters/kiana_honkai_impact.*`: the owner's test import. It has no skeleton and no animations. It is from another game, so it is git-ignored and must never be committed. `game/battle/model_test.tscn` shows it (also ignored).

## Next steps, in order
1. **Owner lesson:** play an idle animation on a rigged character. New scene `game/battle/anim_test.tscn`, instance `assets/animations/ual1/UAL1_Standard.glb`, right-click it, Editable Children, find the AnimationPlayer, pick an idle clip, turn on Autoplay on load. Then mark the model-import and animation-player rows in `docs/learning/unlocked.md` once the owner says so.
2. **Owner lesson:** retarget. Put the same animations on `Mannequin_F.glb` (or another rigged body) with a BoneMap on the humanoid profile (`docs/wayfinder/research/02-godot-model-and-animation-import.md` section 3).
3. After unlock: an agent puts models into `combatant_view` (the skin's `model_scene`), plays idle, attack, hit and defeat clips from the battle events, and keeps capsules as the fallback. Enemy models come from the Quaternius Bestiary pack (not downloaded yet).
4. The owner's own model without a skeleton: use the skill `rig-humanoid` (Mixamo route; the Blender prep script `tools/blender/prep_for_mixamo.py` is untested and Blender is not installed).
5. Later, only if the owner likes the game: harden (tests, review, commit), then phase 2 (back row) from `docs/wayfinder/tickets/09` to `11`.

## Suggested skills
`godot-cli` (how to run Godot and the checks), `content-authoring` (all gameplay numbers in `content/`), `rig-humanoid`, `windows-wsl`. Planning skills (`wayfinder`, `to-spec`) only if new design is needed.

## Open small things
- The owner's play feedback on the new battle screen has not been collected.
- Wave size steps every 2 waves, upgrades compound slightly, ultimates give 5 energy: all first guesses, all in `content/`.

## Models in battle
- The six heroes now use the Quaternius mannequin (`assets/characters/mannequin/hero_model.tscn`), tinted per skin color. Clips: `Idle`, `Sword_Attack`, `Hit_Chest`, `Death01` (set in the presentation config; the real UAL1 names are `Idle`, `Pistol_Idle`, `Sword_Idle`, `Pistol_Shoot`, `Spell_Simple_Shoot`). Enemies now have primitive placeholder models (see 'Placeholder visuals and effects').
- Missing: per-character attack clips (everyone uses the sword swing), enemy models, retargeting `Mannequin_F` onto the clips, and a proper hit flash on models (they play the hit clip instead).

## Phase 2 chunk A (back row, simulation only)
Built: back row in `BattleSim` (`back_row`, constructor 5th argument, `SandboxConfig.back_row`, `EndlessConfig.back_row`,
`RunSetup.back_row`, `EndlessRun.back_squad`), move kind `ASSIST`, assist turns on the timeline, swap, replacement on defeat,
`assist_turn_delay_multiplier` in balance.tres, six placeholder `content/moves/<hero>_assist.tres` (referenced by each character),
validator checks (assist kind, no energy cost or skill points, warn if far above Light), tests in `tests/unit/combat/test_back_row.gd`.

Sim API for the UI:
- `sim.back_row`, `unit.in_back_row`, `sim.is_player_turn()` (false on enemy AND back-row turns), `sim.is_auto_turn()`.
- Auto turns (enemy or assist): `sim.run_enemy_turn()` (same as `run_auto_turn()`). The existing loop works unchanged.
- Swap: `sim.can_swap()`, `sim.replacement_choices()` (living back heroes), `sim.queue_swap(back_hero)` then `resolve_all()`.
- Replacement: check `sim.needs_replacement()` after every batch of events (or catch `REPLACEMENT_NEEDED`); until answered,
  `resolve_next/resolve_all/run_enemy_turn/queue_ultimate/queue_move` do nothing. Answer: `sim.queue_replacement(back_hero)` then `resolve_all()`.
- Events: `SWAPPED` (source = hero that went back, target = hero that came forward, amount 0 = swap, 1 = replacement),
  `REPLACEMENT_NEEDED` (source = the fallen hero). Assist plays as normal `ACTION_USED` + damage/heal events with a back-row source; a skipped assist is `TURN_SKIPPED`.
- Back-row ultimates: `queue_ultimate(back_hero)` works as for the front row.
- `Combatant` keys: front "party_<slot>_<id>", back "back_<slot>_<id>" (they do not change when units swap rows; slots do).
- Squads: `BattleSim.new(front, enemies, balance, seed, back)`; `adopt_party(front, back)`.

Choices made: all-allies/one-ally moves reach only the front row (a back-row hero is not healed by a front hero's heal);
assists count as "attacking" for the last-attacked rule; a defeated hero in the back row never acts; swap needs a living back hero.
Missing: all UI (back-row cards, Swap button, replacement prompt, turn strip for back heroes), team select for the back row,
default squads still have an empty back row, no statuses (chunk B).

## Phase 2 chunk B (statuses, simulation only)
Built: `StatusEffect` + `StatChangeEffect`, `DamageOverTimeEffect`, `ShieldEffect`, `TauntEffect` (`game/content_types/`),
`ActiveStatus` (`game/combat/`), `Combatant.statuses`, placeholder files in `content/statuses/` used by `bog_spitter_spray` (bleed),
`marsh_brute_swing` (defense down), `brann_assist` (self shield), `dax_assist` (self attack up); validator checks; tests in
`tests/unit/combat/test_statuses.gd`. Full rules: ticket 11 and ADR 0002.

For the UI:
- `unit.status_list()` -> array of dictionaries `{id, name, good, stacks, turns_left, shield, tick, kind}` (kind = class name).
  `unit.statuses` holds the live `ActiveStatus` objects; `unit.shield_pool()`, `unit.has_taunt()`,
  `unit.effective_attack()/effective_defense()`.
- New events: `STATUS_APPLIED` (source caster, target holder, `status`, amount = stacks, value = turns left; also on a refresh),
  `STATUS_EXPIRED` (target, `status`; also when a shield is used up), `DOT_TICK` (target, amount reaching HP, value = HP after;
  comes after TURN_STARTED of that unit; a kill adds UNIT_DEFEATED and the turn passes at once), `SHIELD_ABSORBED`
  (target, amount soaked, value = pool left; comes just before the DAMAGE_DEALT or DOT_TICK of that hit). `DAMAGE_DEALT.amount`
  is now what got past the shield (can be 0).
- Taunt: `sim.valid_targets(move)` / `valid_targets_for(actor, move)` already return only the taunters for single-target moves
  (show target rings only on those). All-target moves are unaffected.
- `sim.clear_all_statuses()` runs in `adopt_party` and in `EndlessRun.record_wave_result`.

Choices made: re-applying DoT updates the per-tick amount to the newest snapshot; a status applied during a unit's own turn does not
count down at the end of that turn; per-hit status on a target not being hit (e.g. caster) lands if the hit dealt damage anywhere;
a shield that fully soaks a hit makes `needs_damage` fail (0 reached HP); heal-from-damage counts only damage past the shield;
a back-row hero's taunt does nothing (back row is never targeted); the placeholder statuses have not been designed by the owner.
Missing: all UI (status icons with stack and turns, DoT numbers, shield bar), `placeholder_taunt.tres` is not used by any move yet.

## Phase 3 chunk A (support zone, simulation only)
Built: `BattleSim.support` (constructor 6th argument, `adopt_party(front, back, support)`, `SandboxConfig.support`,
`EndlessConfig.support` + `support_size` (1 in endless.tres), `RunSetup.support`, `EndlessRun.support_squad`, save key
`squad/support_ids` via `SaveStore.load_support()` / `save_squad(ids, back_ids, support_ids)`, old saves give an empty list),
move kind `SUPPORT`, `CharacterData.support_skill`, `SupportBuff` (effect type, stat ATTACK/DEFENSE/MAX_HP + share),
`SkillPointsEffect` (give skill points), charge fields on `MoveData` (`charge_source`, `charge_per_event`, `charge_needed`),
`support_buff_warn_total` in balance.tres, validator checks, three placeholder support skills (Ashbrand: +10% attack,
permanent; Liora: 1 charge per hit landed, 10 per fire, small heal on the lowest HP% ally; Tamsin: 1 charge per Light
move, 3 per fire, +1 skill point), tests in `tests/unit/combat/test_support_zone.gd`.

Sim API for the UI:
- `sim.support` (`Array[Combatant]`, `unit.in_support`, key "support_<slot>_<id>"). Supporters are not in `all_units()`,
  never on the timeline, never targeted. `unit.support_skill` is the skill, `unit.charge` the bar, `skill.charge_needed` its size,
  `skill.is_charging_support()` tells a charging skill from a permanent one (no bar for permanent ones).
- `BattleSim.can_be_support(character)` (same as `CharacterData.can_be_support()`): squad setup uses it to grey out heroes.
- Events: `SUPPORT_CHARGED` (source = supporter, amount = charge gained, value = charge now), `SUPPORT_FIRED` (source = supporter,
  move, amount = charge before, value = charge after one bar, targets empty = skipped, charge still spent). A real fire is
  followed by a normal `ACTION_USED` (source = supporter) and the usual damage / heal / status / skill-point events.
  Order after a hero's move: its own events, then per supporter CHARGED, then FIRED + action events for each bar.
  A move that covers several bars gives several FIRED in a row.
- Buffs: `unit.effective_attack()` / `effective_defense()` include support shares; max HP buff is applied when the sim is
  built (current HP rises by the same amount; `unit.support_max_hp_bonus`), and again safely on `adopt_party`.

Choices made: the supporter itself is not buffed (only front and back row); fires happen at the end of the triggering move
(before the turn ends and before queued enemies step in); support hits never update the "last attacked enemy"; ultimates of
front/back heroes count for hits, damage and defeats (only Basic/Light/Heavy kinds count for the "moves used" sources);
a defeat caused by an assist counts for "enemies defeated"; in endless the supporters and their charge live in
`EndlessRun.support_squad` so charge carries between waves; endless max HP upgrades are a percentage of the buffed max HP.
A support skill's damage/heal uses the supporter's own attack and crit numbers.
Missing: all UI (support column, charge bars, fire flash, SUPPORT_* events in the event player), team select for the support
zone (greying out with `can_be_support`, saving `support_ids`), a default support zone (the lists are empty), real support
designs (the three skills are placeholders), Kiana has no support skill.

## Phase 3 chunk B (support zone on screen)
Built: team select has a Support group (second toggle next to the back-row one; size from `support_size`; saved as `squad/support_ids`, handed over as
`RunSetup.support`; heroes without `support_skill` are greyed in support mode and show "no support skill" on hover). Every card and the detail panel
show a "Support:" line made by `SupportText` from the data. Battle: `SupportCard` per supporter in a column at the right edge (name, short label,
charge bar and "charge n / m", or a "permanent buff" tag), charge and fire follow `SUPPORT_CHARGED` / `SUPPORT_FIRED` playback with floating text
and a flash, and a line "Support: +10% attack" sits above the front cards. A supporter's `ACTION_USED` works without a model (no lunge).
Default squad in `endless.tres` changed so a support is on screen: front Ashbrand, Tamsin, Brann, Dax; back Mora, Kiana; support Liora.
Charge carries across waves through `EndlessRun.support_squad` (already there); autoplay and the whole-run autoplay test pass with a support.
Rough: cards are plain (no art), only one supporter tested on screen, a skipped fire only shows "no target" text, the support column
sits at a fixed place (240 px wide, from y=190) and could clash with a wide enemy wave. Not unit tested (lean mode); one existing scene test covers it by autoplay.

## Phase 2 chunk C1 (back row on screen)
Built: team select has a "Back row" group (a toggle says whether a card click picks front or back; size from
`EndlessConfig.back_row_size`, 2 in `endless.tres`), saved in `user://save.cfg` as `squad/back_ids` (old saves load fine) and passed
through `RunSetup.back_row`. Battle scene: back-row heroes are smaller models offset behind the front row (`back_row_offset`,
`back_row_scale` in the presentation config), a small card strip under the front cards (ultimate click works), name-only tags over
back models, "(back)" in the turn strip, auto assist turns (shorter `assist_turn_delay`, "no target" banner when skipped),
a fourth "Swap" button (pick a back hero by model, card or Enter; press again to cancel) and a replacement prompt that cannot be
dismissed. Views and cards move to the new slot on SWAPPED. Autoplay never swaps and answers a pending replacement with the first choice.
Dev default: `endless.tres` now has Dax and Mora as the back row, so screenshots, autoplay and tests have one.
Also changed: camera, party centre and slot spacing in `battle_presentation.tres` (the old view hid the fourth hero behind the bottom
panel and cut off enemies). Tests: 3 new scene tests in `tests/integration/test_battle_scene.gd`.
Missing: chunk C2 (status icons, DoT numbers, taunt rings); the replacement prompt was not looked at in a screenshot;
the front-row name tags still crowd each other; back-row heroes have no own attack clips.

## Kiana (private, local only)
A hero using the owner's own hand-rigged model from another game. None of her files may ever be committed; all are listed in `.gitignore`:
`assets/characters/kiana_rigged*` (model, textures, import files), `assets/characters/kiana_model.tscn`, `content/characters/kiana.tres`,
`content/skins/kiana_default.tres`, `content/moves/kiana_*.tres`. Stats and moves are placeholders copied from Tamsin. The skin sets `tint_model = false`
so her textures are kept. She has no animations yet (Mixamo skeleton, bind pose), retargeting is still to do by hand. Team select finds her by scanning `content/characters/`.

## Phase 2 chunk C2 (statuses on screen)
Built: a chip per status on each unit tag (front heroes and enemies; back-row tags stay name-only) and on every hero card, text like
"DOT x2 3t" (short label, stack count if above 1, own turns left) or "SHD 45" for a shield; green for buffs, red for debuffs. Floating
numbers: purple for bleed ticks, light blue "Shield -N" for soaked damage, a short text pop ("Bleed", "DEF down", "Shield") when a status
lands. Chips follow the playback (own copy of each status updated from played events), so nothing shows before the move plays. Defeat clears
the chips. Taunt: rings, clicks, Enter and autoplay already used `sim.valid_targets()`; confirmed in a screenshot (ring only on the taunter).
Small sim changes: event `STATUS_TICKED` (turns left after the end-of-turn countdown) and `BattleEvent.pool`. New status fields `short_label`, `pop_text`.
Taunt placeholder source: Hollow Sentinel's Quake Stomp now also taunts the Sentinel itself.
Decisions: chips sit at the bottom of the tag (enemy tags get `z_index = -slot` so a chip is not hidden by the next tag's bar); shield shown as a number on its chip.
Tests: 2 scene tests (chips follow events only, defeat clears chips).
Seen in screenshots: bleed chips and ticks, attack-up chip on a back card, taunt chip and the single ring. Not seen: shield, defense down, Marsh Brute.
Known: front-row name tags overlap, and hero chips partly overlap neighbouring tags (the cards at the bottom show them cleanly).

## Placeholders to design (nothing here is the owner's design yet)
- Assist moves of all 6 heroes (`content/moves/*_assist.tres`): small hit plus, for Brann (self shield) and Dax (self attack up), a status.
- The five statuses' numbers in `content/statuses/` (duration, stacks, 20% attack up, -15% defense down, 15% bleed per tick, shield 10%) and their labels.
- Enemy status moves: Bog Spitter's Spray (bleed), Marsh Brute's Swing (defense down), Hollow Sentinel's Quake Stomp (taunts itself).
- The back row of Dax and Mora in `endless.tres` (dev default) and the endless enemy pool and wave starts.


## Placeholder visuals and effects
Built (all placeholder; the owner replaces models and clips later):
- Heroes hold weapons: `assets/weapons/pistol.tscn` and `blade.tscn` (boxes and cylinders, a `Muzzle` Marker3D inside). `SkinData.weapon_scene`
  is attached to the `hand_r` bone with a BoneAttachment3D (`CombatantView._attach_weapon`); `weapon_offset` and `weapon_rotation_degrees` tune how it sits.
  Pistol heroes (Liora, Dax, Mora, Tamsin) use `Pistol_Idle`, `Pistol_Shoot`, `Spell_Simple_Shoot` (ultimate); Ashbrand and Brann carry the blade (`Sword_Idle`, `Sword_Attack`). Kiana has no weapon and falls back to the default gun style.
- Clip names per skin: `anim_idle/attack/hit/defeat/ultimate` on SkinData; empty means the presentation config. `CombatantView._resolve_clip` tries
  the skin's name, the config's, then `CLIP_ALIASES`, and only keeps names the model really has (so a missing clip is silently skipped). The old "Idle_Loop" worry was the wrong way round: the mannequin file has `Idle`, not `Idle_Loop`; the config stays `Idle`.
- Effects: `game/battle/effects_player.gd` (muzzle flash, tracer, sparks, slash crescent, ring, glob, screen flash, camera shake, hit-stop, dust). `battle.gd` calls it from `ACTION_USED`
  (ultimate burst) and every `DAMAGE_DEALT` (`_hit_effects`; hit_index > 0 replays the shot clip, so a 5-hit move fires 5 shots). Hit-stop and shake scale with crit/heavy/ultimate; hit-stop is skipped during autoplay.
- Data: `EffectStyle` (`game/content_types/effect_style.gd`) with one `.tres` per style in `content/presentation/styles/` (gun_amber/cyan/magenta, slash_ember/steel, bite_white, slam_stone/mud, stomp_dust, spit_green).
  `MotionStyle` in `content/presentation/motion/` (crawler, golem, toad, brute). Defaults for skins without a style: `default_hero_style` / `default_enemy_style` in battle_presentation.tres, plus `fallback_muzzle`, `chest_height`, `hitstop_time_scale`, `shot_windup`.
- Enemies: `assets/enemies/{mire_gnawer,hollow_sentinel,bog_spitter,marsh_brute}.tscn`, moved by `game/battle/placeholder_motion.gd` (bob, wind-up/strike, recoil, topple or shrink with dust). Models, weapons and enemy scenes were generated by `tools/build_placeholder_assets.gd` (rerun it after editing shapes).
  A skin with no model still gets the capsule.
- Hit flash on any model is now a white material overlay (heroes also play their hit clip).

How to add: a weapon = new scene with a `Muzzle` Marker3D, point a skin's `weapon_scene` at it, tune `weapon_rotation_degrees` by screenshot (pistols use (0, 90, 0), blades (-90, 0, 0)). An enemy model = new scene facing +Z, set `model_scene`, `model_scale`, `tint_model = false`, `motion_style` on its skin.
An effect style = copy a `.tres` in content/presentation/styles/, change `kind` and numbers, point `effect_style` (or `move_effect_styles` = move id -> style) at it.
Checks for the new fields are in `tools/validate_content.gd` (`_look_problems`), not in ContentValidator (another agent was editing it).

Rough: gnawer reads as a purple hippo; effect timings were only eyeballed from stills (a demo scene firing every style at once); crits/heavy hit-stop and tracers were not seen in a still frame;
blade held a little loosely; hero cards and enemy HP tags still overlap a bit (not touched); Kiana not seen in a battle (same code path, her own clips and no weapon).

## Audio
Placeholder sounds (`assets/audio/`, see its README) are wired in. Nobody has listened to it yet (built without ears): it was checked by code and a play log only.
- Where: `game/audio/audio_hub.gd` (`AudioHub`, no autoload; the first scene that calls `AudioHub.get_hub(get_tree())` creates it under the tree root, it stays). The map is `content/audio/audio.tres` (`AudioMap`, rows of `AudioEntry`: key, file, `volume_db`, `pitch_random`).
- Add a sound: put the file in `assets/audio/`, add an `AudioEntry` row to the map, call `AudioHub.play(get_tree(), &"key")` (or `_sfx(&"key")` in battle.gd). `tools/validate_content.gd` checks the files exist.
- Attack sound per hit comes from the unit's effect style kind (`kind_sounds` in the map: GUN pistol_shot, SLASH slash, BITE, SLAM/STOMP, SPIT). Hit size sound: crit, else heavy/ultimate move = heavy, else light.
- Music: `scene_music` in the map (scene path -> track); the hub checks the current scene and crossfades. Music loops (stream loop flag set in code plus replay on `finished`). End screen ducks the Music bus by `duck_db`.
- Buttons: the hub wires every `BaseButton` that enters the tree (click, hover; names in `back_button_names` make the back sound).
- Volumes: buses `Music` and `SFX` made in code, sent to Master. Three sliders in Options, saved in `user://save.cfg` section `[audio]` (`SaveStore.load_audio/save_audio`; old saves load fine), defaults in `content/options/options.tres`.
- Not done: `swing`, `pistol_reload`, `status_apply` are unused; no separate blade swing before the slash; reward cards use the normal click.


## Kiana's clips per move
- Her skin (`content/skins/kiana_default.tres`, private) sets `anim_idle/hit/defeat/attack` to the `custom/Kiana_*` clips and `move_anims`:
  basic = Slash (1 hit), light = Shoot (5 hits, the clip repeats per shot), heavy = Heavy_Slash then Heavy_Headshot (2 hits). Her ultimate falls back to Slash.
- Effect styles: default slash_steel (basic, ultimate), `move_effect_styles` gun_magenta for light and heavy.
- Weapons: `assets/props/placeholder_sword.tscn` (right hand, rotation 90,0,0) and `placeholder_pistol.tscn` (left hand, rotation 120,0,0), found by humanoid bone names. Offsets are still zero. Hands hang behind her skirt in idle, so the props show mostly during attacks.
- Her skeleton node is `GeneralSkeleton`, so `_attach_weapon` finds the Skeleton3D by type, not by name.

## Character pipeline (added after the demo build)
`tools/pipeline.sh <command> <id>` takes a static model through inspect, Mixamo (the one manual step), attach, Godot import with the humanoid BoneMap, model scene, standard animations, QA, contact sheets and the skin. State per character is in `pipeline/<id>/` (manifest.json, status.json, work/ ignored by git). Owner's guide: `docs/pipeline/README.md`; Claude skill: `.claude/skills/character-pipeline/SKILL.md`. Still manual: the Mixamo clicks, and designing each character's stats and moves.
