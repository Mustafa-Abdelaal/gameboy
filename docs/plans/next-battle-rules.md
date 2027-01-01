# Next battle rules: build plan

> **Read this first:** build in this order: (1) deals or takes more damage, (2) numbers that grow from health or defense, (3) a hero's own counter.
> Rules 1 and 3 edit `game/combat/`, so one helper at a time, after the follow-ups build (queue row H56) has joined.
> Line numbers are from main on 31 December, before H56. Search by function name if they have moved.

A **status** is a timed effect on one fighter, and a **stack** is one copy of it when it piles up. The counts
come from [rules-new-kits-need.md](rules-new-kits-need.md) (Blade is extra on top of each).

## Order and size

| Order | Rule | Heroes | Queue rows | Helper turns (rough) |
|---|---|---|---|---|
| 1 | Deals or takes more damage | 16 | C0, C1a, C1b, C3 | about 110 |
| 2 | Grows from health or defense | 7 | part of H60 | about 60 |
| 3 | A hero's own counter | 15 | part of H60 | about 150 |

- **The counter goes last, although more heroes need it than rule 2.** It builds on the follow-ups' trigger
  code, which is not in main yet. Anaxa, Rin, Jing Yuan, Himeko Nova and Blade mostly count towards a
  **follow-up** (an extra attack that fires by itself), and that plan already covers it. Many other counter
  users are Genshin heroes, who cannot appear until the animation converter works. Rule 2 is small.
- **Side by side:** rule 2 does not touch `game/combat/`, so it can run next to rule 1 or H56. It shares
  `damage_over_time_effect.gd` and `balance_sim.gd` with rule 1's rows and `content_validator.gd` with both, so
  expect small merge clashes. Rules 1 and 3 must not run side by side.
- Critical-chance buffs (a **critical hit** is a lucky hit for extra damage) are rows C2a and C2b and are not
  covered here. They also edit `game/combat/`.

## For every step

- One step is one commit. Run the named test file with `tools/test.sh`. The coordinator runs `tools/verify.sh` after joining.
- Every number goes in `content/`. Only 0 and 1 may be typed in `game/combat/` and `game/content_types/`.
- New entries in an `enum` (a fixed list of choices) go at the **end**, because `.tres` files save the position number.
- Battle data checks live in `game/content/content_validator.gd` (`tools/validate_content.gd` runs it).
- When a rule lands, update `game/combat/README.md` and the `content-authoring` skill with the new fields.

## What must not change (all three rules)

- No existing hero's or enemy's numbers. New fields default to "behaves as before".
- No existing test is edited to make it pass.
- The recorded fight from row C0 (`tests/unit/combat/test_old_fights_unchanged.gd`) stays identical. If C0 is
  not in main yet, it comes first.
- Swapping a hero's stand-in for the real rule is a separate content change, made after the rule and its
  screen part are in.

## Rule 1: deals more damage and takes more damage

**Meaning:** a status can make its holder hit harder, or get hurt more, by a share such as 0.2 for 20%.

**Example (Rin and Bronya):** Rin's heavy move is 1.56 times her 158 attack, so 246 before defense. On an enemy
marked by her ultimate (takes 20% more) it is 296. With Bronya's buff on Rin too (deals 66% more) it is
246 x 1.66 x 1.2 = 491. Bonuses of the same kind add up, and "dealt" then multiplies with "taken".

**Exists today**

- `StatChangeEffect`, `game/content_types/stat_change_effect.gd:7` (`enum Stat { ATTACK, DEFENSE, SPEED }`), with `stat` and `share`.
- Stacks and duration: `game/content_types/status_effect.gd:12-25` and `:49-53`.
- Stat maths: `_stat_with_statuses()`, `game/combat/combatant.gd:256-263`. Leave it alone.
- Damage formula: `deal_damage()`, `game/combat/effect_context.gd:146-199` (class and type at line 163).
- Damage over time (hurt at the start of each turn): `game/content_types/damage_over_time_effect.gd:10-11`, and
  the tick in `_start_of_turn_ticks()`, `game/combat/battle_sim.gd:1159`.

**Data shape**

Add `DAMAGE_DEALT` (saved as 3) and `DAMAGE_TAKEN` (4) to the end of `StatChangeEffect.Stat`. No new fields.
Add `helps_holder()`: `return share < 0.0 if stat == Stat.DAMAGE_TAKEN else share > 0.0`.

```
[gd_resource type="Resource" script_class="StatChangeEffect" format=3]
[ext_resource type="Script" path="res://game/content_types/stat_change_effect.gd" id="1"]
[resource]
script = ExtResource("1")
id = &"rin_exposed"
display_name = "Exposed"
target = 1
timing = 1
good = false
duration = 3
max_stacks = 1
stat = 4
share = 0.2
```

**Checks:** a damage share must stay above -1. In `_check_status_in_move` (about line 990) replace `share > 0`
with `helps_holder()`, so "takes more" counts as a bad status.

**Steps** (the longer version is in
[battle-rules-build-plan-first-two.md](../research/2026-12-31/battle-rules-build-plan-first-two.md))

1. **C0, record today's fight** (skip if already in). `test_old_fights_unchanged.gd::test_a_recorded_fight_is_the_same_line_for_line`,
   log in `tests/fixtures/old_fight_log.txt`.
2. **C1a, data and check.** The two enum values, `helps_holder()`, the two validator changes. In
   `tests/unit/test_content_validator.gd`: `test_catches_damage_share_of_minus_one`, `test_damage_taken_up_must_be_marked_bad`.
3. **C1a, the maths.**
   - `combatant.gd`: add `status_share(stat)`, `damage_dealt_multiplier()` (1 + share, never below `lowest_damage_share`) and `damage_taken_multiplier()`.
   - `effect_context.gd:163`: also multiply by the caster's dealt and the target's taken multiplier.
   - `damage_over_time_effect.gd` `amount_for`: times the caster's dealt multiplier (fixed when applied).
   - `battle_sim.gd:1159`: `unit.soak(unit.reduced(roundi(s.tick_damage() * unit.damage_taken_multiplier())), events)`.
   - New `tests/unit/combat/test_damage_buffs.gd`: `test_damage_taken_up_raises_every_hit`,
     `test_damage_dealt_up_raises_the_casters_hits_only`, `test_two_bonuses_of_the_same_kind_add_up`,
     `test_dealt_and_taken_multiply_with_each_other`, `test_stacks_count_each_time`,
     `test_less_damage_never_goes_below_zero`, `test_bonus_ends_after_its_turns`,
     `test_damage_each_turn_keeps_the_casters_bonus_from_landing`, `test_damage_each_turn_reads_damage_taken_at_each_tick`.
4. **C1b, pictures.** `game/content_types/status_icons.gd` (`KINDS`), up and down arrow in `game/battle/status_icon.gd:40-42`,
   colour choice in `game/battle/effects_player.gd:1390-1395`, two new SVGs `assets/ui/status/damage_dealt.svg` and
   `damage_taken.svg`, `content/ui/status_icons.tres`, rows in `docs/assets/shared-ui.md`. Test
   `tests/unit/test_status_chips.gd::test_stat_changes_have_a_picture`. **No hero file uses the new stats before this is joined.**
5. **C3, balance bot** (the program that plays fights by itself). `tools/balance_sim.gd` `_move_damage()` (line 156)
   and `_pick_target()` (line 179) count both multipliers.

**Unlocks first:** Bronya and Rin (the proof pair, both need their animations exported again), and Minato, who
is ready now and whose kit plan left out a "later hits are stronger" mark. Then Himeko Nova, Cyrene, Anaxa
and Blade.

## Rule 2: damage, heals and shields that grow from health or defense

**Scaling** means which of a fighter's numbers a move's strength grows from. Today damage always grows from attack.
A **shield** is a pool that soaks damage before health does.

**Meaning:** a move may say "grow from my health" or "grow from my defense" instead of attack.

**Example (Fu Xuan):** attack 110, health 1200. Her basic is 0.9 x 110 = 99 today. As `0.083` of her own health it
is 99.6, about the same, but health buffs now make her hit harder. Ultimate: `0.156` x 1200 = 187, matching
today's 1.7 x 110. Zhongli's shield as 0.1 of his own 1300 health is 130 on every ally.

**Exists today**

- `HealEffect.ScaleWith { CASTER_ATTACK, TARGET_MAX_HP }`, `game/content_types/heal_effect.gd:7`, used at `:13-16`.
- `ShieldEffect.scale_with`, `game/content_types/shield_effect.gd:9`, used in `amount_for` (`:18-20`) and `innate_amount` (`:29-31`).
- `DamageEffect` (`game/content_types/damage_effect.gd`, attack typed in around line 29) and
  `DamageOverTimeEffect.amount_for` (`damage_over_time_effect.gd:10-11`): attack only.

**Data shape**

- Add `CASTER_MAX_HP` (2) and `CASTER_DEFENSE` (3) to the end of `HealEffect.ScaleWith`.
- Add `@export var scale_with: HealEffect.ScaleWith = HealEffect.ScaleWith.CASTER_ATTACK` to `DamageEffect` and `DamageOverTimeEffect`.
- One shared function in `HealEffect`, used by all four effects:

```gdscript
static func base_of(scale: ScaleWith, caster: Combatant, target: Combatant) -> float:
	match scale:
		ScaleWith.TARGET_MAX_HP:
			return target.max_hp
		ScaleWith.CASTER_MAX_HP:
			return caster.max_hp
		ScaleWith.CASTER_DEFENSE:
			return caster.effective_defense()
	return caster.effective_attack()
```

A shield from the caster's health, in a move file:

```
[sub_resource type="Resource" id="shield"]
script = ExtResource("shield_effect")
id = &"zhongli_jade"
target = 2
timing = 1
duration = 3
scale_with = 2
multiplier = 0.1
```

**Checks**

- Problem: damage or damage over time with `scale_with` = `TARGET_MAX_HP` (nobody needs it, and it is easy to set by mistake).
- Warning in `_check_move`: a `CASTER_MAX_HP` multiplier of 1 or more (it looks like an attack number left unchanged).
- `_total_damage` and `_total_healing` (about lines 1003-1016) add multipliers as if all were attack. For the two
  new choices, convert first: multiplier x that stat / attack, using the hero's base stats. Otherwise the "Light and
  Heavy differ" warnings go wrong. Leave `TARGET_MAX_HP` heals as they are.

**Steps** (tests in new `tests/unit/combat/test_scaling.gd` unless named)

1. Enum values, `base_of`, and heal and shield use it. `test_heal_grows_from_casters_max_health`,
   `test_shield_grows_from_casters_defense`, `test_old_heals_and_shields_give_the_same_numbers`.
2. The new field on `DamageEffect` and `DamageOverTimeEffect`. `test_damage_grows_from_max_health`,
   `test_damage_grows_from_defense`, `test_a_defense_buff_raises_defense_damage`,
   `test_damage_over_time_grows_from_defense`, `test_old_damage_gives_the_same_numbers`.
3. Validator. In `tests/unit/test_content_validator.gd`: `test_damage_from_targets_health_is_a_problem`,
   `test_warns_about_a_huge_health_multiplier`, `test_health_scaled_moves_compare_fairly`.
4. Balance bot and words. `tools/balance_sim.gd` uses `base_of`. `game/battle/support_text.gd:44-47` says
   "of attack", "of health" or "of defense" (today "x0.1" would mislead). Test
   new `tests/unit/test_support_text.gd::test_words_name_the_stat_damage_grows_from`.

**Unlocks first:** Fu Xuan (the proof hero, animations need exporting again) and Blade (already exportable). Then
Zhongli, Neuvillette, Albedo, Candace and Bennett once Genshin animations work.

## Rule 3: a hero's own counter

**Meaning:** a hero has a named pile of points that fills when something happens, and some of their moves spend it
or grow with it.

An **ultimate** is the big move. It normally costs **energy**, a bar that fills by fighting.

**Example (Navia):** her light move gains 1 point and her ultimate gains 2. Her heavy is 1.9 x 155 attack = 294
before defense. It spends every point, and each adds 0.2 (a first guess, easy to tune). With 4 points it is
2.7 x 155 = 418.

**Exists after H56 (not in main today)**

- `KitTrigger` (`game/content_types/kit_trigger.gd`): `event`, `by`, `points`. Made to be shared with counters.
- Point counting `_add_follow_up_points` at the end of `_execute_move`, resets on defeat in `_settle`, and new
  event types at the end of `BattleEvent.Type`. See [follow-ups-and-back-row.md](follow-ups-and-back-row.md).
  Read the real code first, since names may differ.

**Exists today**

- `_execute_move`, `game/combat/battle_sim.gd:647-680` (where costs are paid).
- `can_use` (`:265-272`) and `can_ultimate` (`:317-322`).
- Screen: "ultimate ready" in `game/battle/hero_card.gd:197-202`, voice line near `game/battle/battle.gd:2063`,
  timing in `game/battle/ultimate_pace.gd:27`.

**Data shape**

- New `HeroCounter` (`game/content_types/hero_counter.gd`): `id`, `display_name`, `description`,
  `triggers: Array[KitTrigger]`, `points_start: int = 0`. **No maximum**, following the no-caps rule.
- `CharacterData.counter: HeroCounter` (empty = none, one per hero).
- `MoveData.counter_cost: int = 0` (points needed and spent) and `MoveData.empties_counter: bool = false` (spend all held).
- `DamageEffect.multiplier_per_point: float = 0.0` (added to `multiplier` for each point held when the move was paid,
  then split over the hits as usual).
- An ultimate run by the counter has `energy_cost = 0` and `counter_cost = N`.

```
[sub_resource type="Resource" id="t_light"]
script = ExtResource("kit_trigger")
event = 1
by = 0
points = 1

[sub_resource type="Resource" id="t_ult"]
script = ExtResource("kit_trigger")
event = 3
points = 2

[sub_resource type="Resource" id="shrapnel"]
script = ExtResource("hero_counter")
id = &"shrapnel"
display_name = "Shrapnel"
triggers = Array[ExtResource("kit_trigger")]([SubResource("t_light"), SubResource("t_ult")])

# in the hero: counter = SubResource("shrapnel")
# in the heavy move: empties_counter = true
# on its damage effect: multiplier = 1.9, multiplier_per_point = 0.2
```

**Rules of play**

- Paying happens before the move's effects. New points are added at the end of the move.
- Counts reset each fight and are kept between waves. A defeated hero drops back to `points_start`.
- Back-row heroes (the ones not on the front line) do collect counter points, or their ultimate could never be
  ready. This differs from follow-up points. Supporters collect none.
- A back-row hero who lacks points for one move uses the other, then basic.

**Checks**

- Counter: id and name set, at least one trigger, every trigger gives points above 0, `points_start` not negative.
- `counter_cost`, `empties_counter` and `multiplier_per_point` are not negative, and are a problem on a move
  whose owner has no counter (enemies, supporters and weapon signature moves included).
- A basic move may never need points.
- The check "ultimate needs `energy_cost` above 0" becomes "`energy_cost` or `counter_cost` above 0".

**Steps** (sim tests in new `tests/unit/combat/test_hero_counter.gd`)

1. Data and checks. In `test_content_validator.gd`: `test_counter_needs_a_trigger`,
   `test_counter_cost_without_a_counter_is_a_problem`, `test_basic_may_not_need_points`,
   `test_ultimate_may_cost_counter_instead_of_energy`.
2. Points in the sim. Pull the follow-ups' trigger counting into one shared
   `_trigger_points(hero, triggers, events, first_event) -> int`. Add the points to `Combatant` and a
   `COUNTER_CHANGED` event at the end of the list. Tests: `test_counter_fills_from_its_triggers`,
   `test_supporter_move_gives_no_points`, `test_back_row_hero_collects_points`,
   `test_defeat_resets_the_counter`, `test_counter_is_kept_between_waves`, `test_new_fight_starts_fresh`.
3. Costs. `can_use`, `can_ultimate`, payment in `_execute_move`, back-row fallback. Tests:
   `test_move_is_refused_without_enough_points`, `test_counter_cost_spends_only_that_many`,
   `test_emptying_move_still_gains_its_own_points_after`, `test_counter_powers_the_ultimate`.
4. Damage per point. Put the count held on `EffectContext` as `counter_held`. Test:
   `test_each_held_point_adds_damage`.
5. Screen and bot. The hero card shows the number ("3", or "3/12" when the ultimate has a cost) and fills the ring
   from it. "Ultimate ready" and its voice line follow the counter. `ultimate_pace.gd` waits on the new event.
   Move buttons grey out through `can_use`. The balance bot counts the per-point damage. Test
   `tests/unit/battle/test_hero_counter_card.gd::test_card_is_ready_when_the_counter_is_full`.
6. First hero, as a content change: Cyrene (1 point for any hero's attack, ultimate `counter_cost = 12`,
   `energy_cost = 0`), once her animations exist. Also add "counter" to the glossary in `CONTEXT.md`.

**Unlocks first:** Cyrene, then Navia, Mavuika, Skirk, Alhaitham, Yae Miko and Varka once their animations work.
**The counter alone does not finish** Arlecchino (a healing debt), Furina (fills when health changes), Cyno
(a timed transformation) or Silver Wolf's second version (critical chance per point).

## Open choices (none blocks the build)

| Question | Options | My pick and why |
|---|---|---|
| How does a hero file say a status piles up with no limit? | `max_stacks = 0`, or a new "unlimited" switch | Settled and built: `max_stacks = 0` means no limit. The kit plans use it. |
| Do heroes on the back row fill their counter? | Yes, or no as with follow-up points | Yes. Otherwise a counter ultimate is dead on the back row. |
| What does a defeated hero keep? | Keep the points, or go back to the start number | Back to the start, the same as follow-ups. |
| How should "extra hits per point" work (Yae, one bolt each)? | Real extra hits, or more damage spread over the set hits | More damage. Same total, far less screen work. Add real bolts later if it looks flat. |
| Should damage over time also scale from defense? | Yes now, or wait for a hero | Yes. Albedo's flower needs it and it is one field. |

## Not checked

- Nothing was run: no tests, no Godot.
- The follow-ups code did not exist in main, so everything about it comes from its plan.
- The C0 recorded-fight test was not in main yet.
- Kit numbers are the kit plans' first guesses, and not every kit plan was read in full.
- The screen files were only skimmed.
