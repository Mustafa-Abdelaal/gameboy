# Build plan: follow-up attacks, and a back row that uses its normal moves

> **Read this first**
> 1. Two owner rules of 31 December 2026: heroes make extra attacks by themselves straight after the action that triggered them, and back-row heroes use their normal moves.
> 2. Start only when helper-2's battle fixes are in main (queue rows BR1 to BR5) and the old fights are recorded (queue row C0). Then build the ten steps in order, one commit each.
> 3. Nothing here has been run. Find code by function name, because line numbers move. "Builder checks" marks what I did not verify.

## The two rules in plain words

### Rule 1: follow-up attacks

A **follow-up attack** is an extra attack that a hero makes by itself when something from its kit happens (its **trigger**).

- It fires straight after the action that triggered it, before the next fighter's turn. It does not wait in the turn order.
- It costs no turn, no click, no skill points (the squad's shared pool) and no energy (the bar for the ultimate).
- There is no cap on how many fire. The only limit is that a follow-up can't trigger itself.
- The hero collects **follow-up points** until it has enough. The points start again each fight and are kept between waves.

**Example: Himeko.** She gets 1 point when any hero breaks an enemy's shield. She starts a fight with 1 and needs 3.

1. It is Welt's turn. His heavy hits everyone and breaks the shields of two Silvermane Soldiers. Himeko goes from 1 to 3.
2. Welt's action is over, but the next turn has not started. Himeko attacks a soldier with Victory Rush: 4 hits, 1.3 times her attack in total.
3. One hit: attack 150 x 1.3 / 4 = 48.75. The soldier's defense of 80 leaves 200/280 of it, a broken shield multiplies it by 1.4, and magical against physical by 1.2. That is about 58 a hit, about 234 in total (no critical hits counted).
4. Her points go to 0, and the next fighter's turn starts. Today she would need her own turn and 1 skill point for this.

### Rule 2: the back row

> **Owner's answer, 31 December 22:50** (this wins over anything older):
> "the computer plays them. they use either light or heavy attack (without consuming SP) and have their own energy and use ultimate when it's fully charged".
> SP means skill points, the team's shared pool that moves cost. So:
> - The player clicks nothing for a back-row hero.
> - On its turn the computer picks light or heavy. The basic attack is not used.
> - No skill points are spent or earned (also confirmed: yes).
> - Each hero fills its own energy, and its ultimate fires by itself when full.
>
> **My defaults, the owner can change them:**
> - The hero alternates, light first, starting again each fight. This replaces the `back_row_move` data field, which is not built.
> - If light or heavy is still locked, it uses the other one; if both are, the basic.
> - A full ultimate fires as soon as the action that filled it ends, before the next turn. A stunned hero waits until it is free. With no enemy left, the energy is kept. Several at once fire in back-row slot order.

A back-row hero acts with its light or heavy move, and its ultimate. Only a hero in the support place has a special extra move.

**Example: Welt in the back row against Cocolia (defense 40).**

| | Today | After |
|---|---|---|
| Move he uses by himself | "Pull Chip", 0.42 times attack | His light and heavy attacks in turn (numbers in his move files) |
| Energy he gains | 15 | What that light or heavy gives |
| Wait until his next turn | 1.0 of his normal wait | 1.5 of his normal wait |

The longer wait is my pick, so the back row doesn't outrun the front row. His ultimate fires by itself when his energy is full. Raiden Mei, Gintoki and Sonic, who have no assist, can now stand there too.

**Also part of the rules:** a stunned hero or enemy can't fire its ultimate. Helper-2's change already does this.

## What exists today, and what is missing?

Line numbers are from helper-2's version. On 31 December that change was not committed: it was only in the folder `~/gameboy-work/helper-2`. Read the joined code before you start.

**Words used below**
- **BattleSim**: the class that runs the rules (`game/combat/battle_sim.gd`), with nothing on screen.
- **Event**: one line in the list BattleSim returns ("A hit B for 120"). The battle screen plays the list.
- **Combatant**: one fighter in a fight (`game/combat/combatant.gd`).

### Follow-up attacks

| Exists | Where |
|---|---|
| Supporters fill a bar and fire by themselves: the pattern to copy | `battle_sim.gd`: `_charge_supporters` 718, `_fire_support` 766 |
| One function that runs after every action | `battle_sim.gd`: `_after_action` 990 |
| A rule that picks a target without the player | `battle_sim.gd`: `_auto_target` 578 |
| An **extra turn** after breaking a boss's big attack, today called "Follow-up!" | `docs/adr/0006-follow-up-turn-on-break.md`, `content/presentation/vfx.tres:136` |

**Missing:** the data, the points, the firing, the events, the screen part, the checks.

**Name clash.** `FOLLOW_UP_TURN`, `_follow_ups_left`, `_follow_chain`, `_in_follow_up`, `follow_up_turns_per_break` and `follow_up_chain_limit` all belong to the extra turn. Leave them alone. New names say `follow_up_attack` or `follow_up_points`.

### Back row

| Exists | Where |
|---|---|
| Back-row turns that play by themselves, only with an assist move | `battle_sim.gd`: `timeline_units` 174, `_resolve_assist_turn` 565 |
| Back-row ultimates, clicked by the player | `battle_sim.gd`: `can_ultimate` 317 |
| A run refuses a hero without an assist in the back row | `game/run/board.gd:34` |
| Back-row moves that leave skill points alone, tested by move kind | `battle_sim.gd`: `_execute_move` 659 |

**Missing:** choosing a normal move, turns for everyone, and a body on screen. Today a back-row hero is **invisible** during its own turn (`BattleCamera.party_visible`, `battle_camera.gd:56`).

## The data

No gameplay number goes in a script. An **enum** is a fixed list of choices that `.tres` files save as a position number, so new entries always go at the END.

### New class `KitTrigger`: `game/content_types/kit_trigger.gd`

"When this happens, give this many points." It is separate so that the later hero counters (section 3 of the design page) can use the same class.

```gdscript
class_name KitTrigger
extends Resource
## One thing that happens in a fight, and the points it gives. New entries go at the end.
enum Event { ATTACK_USED, LIGHT_USED, HEAVY_USED, ULTIMATE_USED, HIT_LANDED, HURT_BY_ATTACK,
	ENEMY_LAYERS_BROKEN, ENEMY_DEFEATED, SKILL_POINTS_CHANGED }
## Who has to do it (for HURT_BY_ATTACK: who has to be hurt).
enum By { SELF, TEAMMATE, ANY_HERO }

@export var event: Event = Event.ATTACK_USED
@export var by: By = By.SELF
@export var points: int = 0
```

| Event | How often it counts |
|---|---|
| `ATTACK_USED` | Once per move that did at least one hit on an enemy, however many hits it has. A follow-up attack counts as an attack |
| `LIGHT_USED`, `HEAVY_USED`, `ULTIMATE_USED` | Once per use |
| `HIT_LANDED` | Once per hit on each enemy |
| `HURT_BY_ATTACK` | Once per enemy attack, however many hits |
| `ENEMY_LAYERS_BROKEN` | Once per enemy whose shield breaks |
| `ENEMY_DEFEATED` | Once per enemy defeated by a hero's move |
| `SKILL_POINTS_CHANGED` | Once per point really spent or gained. This event doesn't say who did it, so `by` must be `ANY_HERO` |

What a supporter does counts for nothing, and neither does damage over time (such as burn). One exception: skill points given by a supporter do count, because the event has no name on it.

### New class `FollowUpAttack`: `game/content_types/follow_up_attack.gd`

```gdscript
class_name FollowUpAttack
extends Resource
@export var id: StringName
@export var display_name: String
@export_multiline var description: String
@export var triggers: Array[KitTrigger] = []
@export var points_start: int = 0
@export var points_needed: int = 0
@export var move: MoveData
```

`triggers` is a list because Jing Yuan needs two with different points (heavy +2, ultimate +3).

### Changed classes

- `game/content_types/move_data.gd`: add `FOLLOW_UP` at the end of `Kind`, so it is 7. Keep `ASSIST` in the list forever: removing it would shift every saved number after it.
- `game/content_types/character_data.gd`:
  - `@export var follow_ups: Array[FollowUpAttack] = []`. Keep it **out of** `all_moves()`, or it becomes a button.
  - No `back_row_move` field (owner's answer, 22:50): the back row alternates light and heavy, light first, so no hero file needs an edit.

### Sample: Himeko

`content/characters/himeko.tres` (added parts):

```
[ext_resource type="Script" path="res://game/content_types/follow_up_attack.gd" id="follow_up_type"]
[ext_resource type="Script" path="res://game/content_types/kit_trigger.gd" id="trigger_type"]
[ext_resource type="Resource" path="res://content/moves/himeko_follow_up.tres" id="follow_up_move"]

[sub_resource type="Resource" id="on_break"]
script = ExtResource("trigger_type")
event = 6
by = 2
points = 1

[sub_resource type="Resource" id="victory_rush"]
script = ExtResource("follow_up_type")
id = &"himeko_victory_rush"
display_name = "Victory Rush"
description = "After three broken shields, Himeko attacks by herself."
triggers = Array[ExtResource("trigger_type")]([SubResource("on_break")])
points_start = 1
points_needed = 3
move = ExtResource("follow_up_move")

[resource]
follow_ups = Array[ExtResource("follow_up_type")]([SubResource("victory_rush")])
```

`content/moves/himeko_follow_up.tres`: copy `himeko_light.tres`, then set `id = &"himeko_follow_up"`, `kind = 7`, `skill_point_change = 0`, `energy_gain = 5`. Keep 1.3 times over 4 hits. Leave out the burn, which stays the light's own extra.

## Rules I picked (reversible, not questions)

| Case | Pick | Why |
|---|---|---|
| Points above what is needed | Kept. Two full bars fire twice | Supporters' bars do the same |
| Stunned hero | Keeps collecting, doesn't fire. Fires after the next action once free | A stun delays it, but doesn't waste it |
| Back-row hero | Doesn't collect or fire, keeps what it has | The owner's back-row list has no follow-ups |
| Defeated hero | Points go back to the start number | Same as the design page |
| Several heroes ready at once | Front slot order, left to right | Predictable, and the player controls it by placing heroes |
| Target | The enemy the squad attacked last, else a random living one (`_auto_target`) | Same as back-row turns and supporters |
| No enemy left | Doesn't fire, points stay for the next wave | Nothing wasted |
| Supporters' bars | Follow-up hits fill them | Same as ultimates |
| Extra turn for breaking a boss's big attack | Never from a follow-up | It wasn't that hero's turn |
| Locked back-row move (an empty slot until the hero changes) | Uses the other of light or heavy; if both are locked, the basic | The hero always has something to do |

### What stops endless chains without a cap?

**The problem.** Himeko's follow-up triggers Blade's, and Blade's triggers Himeko's. With no rule, this never ends.

**Options**
- **A. "Itself" also counts through another hero (my pick).** A chain is a row of follow-ups that set each other off. A follow-up can't collect points or fire inside a chain it is already part of. Himeko sets off Blade, and Blade can set off a third hero, but not Himeko again.
- **B. Only block direct self-triggering.** Two heroes could go back and forth until all enemies are dead, or freeze the game.
- **C. A follow-up never triggers another one.** Safe, but it removes the combinations the owner asked for.

**Why A always ends:** each step deeper has one follow-up fewer that may fire, and each fire spends points. When it returns, every follow-up below it has run dry.

**Size of the worst case:** heroes that each need only 1 point per attack by anyone give 3 follow-ups from one attack with two heroes, and 15 with four. Real kits need 3 to 10 points. The content check warns about the 1-point case.

## Build steps

Each step ends with its tests green and its own commit. Helpers don't run `tools/verify.sh`: the coordinator runs it in the main folder.

### Step 1. Back-row turns use a normal move (rules)

**Tests first**, in `tests/unit/combat/test_back_row.gd`. `F` is `tests/helpers/combat_fixtures.gd`: `F.hero(id, hp, attack, defense, speed)`. Its basic gives 20 energy and +1 skill point.

| Test | Setup | Assert |
|---|---|---|
| `test_back_row_turn_plays_the_light` (replaces `test_assist_turn_plays_itself_...`) | Front speed 50, back speed 200, no assist, enemy 100000 HP, skill points 0; `run_enemy_turn()` | One `ACTION_USED` by the back hero, kind LIGHT; the light's energy; skill points stay 0; no `SKILL_POINTS_CHANGED` |
| `test_back_row_alternates_light_and_heavy` | Three back-row turns, skill points 0 | LIGHT, HEAVY, LIGHT; points stay 0 |
| `test_every_back_row_hero_takes_turns` (replaces `test_back_row_hero_without_assist_takes_no_turns`) | Back speed 500, no assist | `preview_turns(8)` contains the hero |
| `test_changed_move_is_used_from_the_back_row` | A hero with `changed_basic`; call `transform()` | The changed basic is used |
| `test_locked_move_falls_back` | `heavy = null`, two back-row turns; then `light = null` too | LIGHT both times; then BASIC |
| `test_back_row_ultimate_fires_by_itself` | Energy full after a back-row turn; then the same with a stun | The ultimate is used before the next turn, without `use_ultimate` being called; stunned, it waits |
| `test_stunned_back_row_hero_skips` | Stun on the back hero | `TURN_SKIPPED`, no `ACTION_USED` |

Also change `test_enemies_never_hit_the_back_row` so it uses a plain hero.

**Changes**

| File, function | Today | Must do |
|---|---|---|
| `combatant.gd`, new `back_row_move() -> MoveData` | - | For a hero: light and heavy in turn, light first. If one is locked, the other; if both, the basic. Reads `moves`, so changed moves count. Null for non-heroes |
| `battle_sim.gd`, after each action | A back-row ultimate waits for a click | A back-row hero with full energy, not stunned, uses its ultimate by itself (the computer picks the target). It ignores the shared skill points, and a click on it is refused. When it fires: "The order after one action" in step 6 |
| `battle_sim.gd`, `timeline_units` | Back row only with an assist | Returns `all_units()`: everyone in the front row, back row and enemy row |
| `battle_sim.gd`, `_resolve_assist_turn` | Uses `actor.assist_move()` | Uses `actor.back_row_move()`. The skip rules and the wait multiplier stay |
| `battle_sim.gd`, `_execute_move`, the skill-point line | Skips kinds ASSIST and SUPPORT | Skip when the actor is in the support place or the back row. An effect inside a move that gives skill points still works |
| `character_data.gd` | `all_moves()` and `changed_moves()` include the assist | Take the assist out of both lists. The `assist` field stays until step 4 |
| `content/balance/balance.tres` | `assist_turn_delay_multiplier = 1.0` | `1.5` |

Keep the names `assist_turn_delay_multiplier` and `ASSIST_TURN`: renaming them touches many files for no gain. Correct the comments in `balance_config.gd:20` and `game/combat/README.md`.

**Side effect to expect:** supporters whose bar fills from basic, light or heavy moves now also fill from the back row. That is right.

**Recorded fights (C0):** fights with a back row change on purpose. Fights without one must stay the same, line for line.

### Step 2. Any hero may stand in the back row (run, tools)

| File | Change |
|---|---|
| `game/run/board.gd:5,34` | `return character.assist != null` becomes `return true`; fix the comment |
| `game/run/run_team.gd`, about 88 | Comment |
| `game/run_ui/team_hub.gd:13` | Text: "Cannot go there: the support slot needs a support skill" |
| `tools/check_roster.gd:3,21` | Always fight the back-row case too |
| `tools/balance_sim.gd`, `_arrange`, about 328 | Comment only: it asks `can_place`, so it follows by itself |
| `tools/check_boss.gd:308,349-355` | Its back-row hero now breaks the charge with a light or heavy. The result must stay "no extra turn". Fix the wording |
| `tests/unit/run/test_run_economy.gd:160` | Rename to `test_any_hero_may_stand_in_the_back_row_and_support_needs_a_support_skill`; the hero without an assist is now accepted |
| `tests/unit/run/test_player_level.gd:36` | `_all_round()` only asks `can_be_support()` |

### Step 3. The back-row hero on screen

All in `game/battle/battle.gd`. This is shared code, so only one helper works on it at a time.

**Problem:** the hero's full move plays (camera, effects, animation) around a hero nobody can see, because back-row heroes are only shown while they hold the **ultimate view** (`_ult_focus`: the variable that gives one hero the camera and the stage).

**Change:** add a small `_take_view(unit)`. If another hero holds the view, end that hero's ready pose (as `_leave_ult_focus` does), then call `_enter_ult_focus(unit, true)`. In `_present`, at the top of `ACTION_USED`, call it when the source is in the back row and doesn't hold the view yet.

It gives the view back by itself: `TURN_STARTED` already clears `_ult_focus`, and `_play` calls `_leave_ult_focus()` at the end.

**Builder checks:** the turn list at the side still reads right while the view is taken, and the back-row place (`config.back_row_offset`) doesn't put the hero behind a front-row body. Take one still picture for each.

### Step 4. Retire the assist data

Do this in one commit, because a hero file that points to a missing move file won't load.

1. Remove the `assist` line and its `ext_resource` line from the 26 hero files that have one.
2. Remove the `<hero>_assist` lines from the 10 skin files in `content/skins/` that have one.
3. Move the 26 `content/moves/*_assist.tres` files to `trash/`. Only the owner empties it.
4. Remove the code:

| File | What goes |
|---|---|
| `character_data.gd` | The `assist` field |
| `combatant.gd` | `assist_move()`. `turn_moves()` can keep its ASSIST test |
| `content_validator.gd` | The `if c.assist != null` block and the slots row. Add: a hero move of kind ASSIST is an error |
| `character_panel.gd:61`, `hero_info.gd:13,80,87` (both `game/ui/`) | The assist row becomes one line: "Back row: light and heavy in turn, ultimate by itself" |
| `move_template.gd:9,73`, `hsr_guess_limits.gd:69,164`, `animation_rule.gd:15` (all `game/content_types/`) | The assist entries |
| `run_config.gd:28`, `battle_presentation_config.gd:119` (both `game/content_types/`) | Comments: "back-row turn" |
| `animation_resolver.gd:7,74` (`game/battle/`) | The `&"assist"` line |
| `content/presentation/workshop_look.tres:8-11` | The "assist" moment |
| `tools/make_character.gd:9-10`, `tools/make_character.sh:5` | The assist slot and option |
| `tests/helpers/combat_fixtures.gd:101` | `with_assist`; replace its uses in `test_transform.gd:71` and helper-2's `test_wave_start_and_assist_wait.gd` with plain heroes |

**Builder checks:** ready-made assist moves for the character maker (files that use `move_template.gd`), and any animation timeline named after an assist. Remove those the same way.

### Step 5. Follow-up data and content checks

Add the two classes, `Kind.FOLLOW_UP` and `follow_ups` (see "The data"). In `game/content/content_validator.gd`, add `_check_follow_ups(c, problems, checked)`, called from `_check_character` next to `_check_support_skill`, which is the model.

**Errors**
- No `id`, no `display_name`, no `move` or no trigger. Two follow-ups on one hero with the same `id`.
- The move's kind is not FOLLOW_UP, or a FOLLOW_UP move sits in a normal slot (basic, light, heavy, ultimate, support, or an enemy's move).
- `points_needed` is not above 0, or `points_start` is below 0 or not below `points_needed`.
- A trigger with `points` not above 0, or `SKILL_POINTS_CHANGED` with `by` not `ANY_HERO`.
- The move costs energy, changes skill points, or does no damage. Also run `_check_move` on it.

**Warnings**
- An `ATTACK_USED` or `HIT_LANDED` trigger that fills the bar in one go (`points >= points_needed`).
- The move does more than 1.5 times the damage of the hero's heavy. This is the guideline support skills already have.

**Tests**, in `tests/unit/test_content_validator.gd`: `test_a_correct_follow_up_passes`, one test per error above.

### Step 6. Follow-up rules

**Tests first**, in a new `tests/unit/combat/test_follow_up_attack.gd`. Add to `combat_fixtures.gd`:
- `F.trigger(event, by, points)`
- `F.with_follow_up(hero, triggers, needed, start := 0, hits := 1)`: adds a 1.0x follow-up on one enemy, no energy.

With the fixtures, attack 200 at 1.0x against defense 100 does 100 damage. Give the enemy 100000 HP unless the test says otherwise.

| Test | Setup | Assert |
|---|---|---|
| `test_fires_straight_after_the_action` | A: `ATTACK_USED` by TEAMMATE, needs 1. B uses its basic | Order: B's `ACTION_USED`, `FOLLOW_UP_ATTACK`, A's `ACTION_USED`, then `TURN_STARTED`. 100 damage |
| `test_costs_nothing` | Same | A's energy and wait are as in the same fight without the follow-up; skill points only changed by B's basic |
| `test_an_attack_counts_once_but_hits_count_each` | B's move has 5 hits; once with `ATTACK_USED`, once with `HIT_LANDED`, needs 100 | 1 point, then 5 points |
| `test_two_full_bars_fire_twice_and_the_rest_stays` | `HIT_LANDED`, needs 2, 5 hits by B | 2 follow-ups, 1 point left |
| `test_fires_on_an_enemy_turn` | A: `HURT_BY_ATTACK` by SELF, needs 1 | Fires inside `run_enemy_turn()` |
| `test_fires_after_an_ultimate` | B's ultimate, on another unit's turn | Fires; the unit whose turn it was is still up |
| `test_never_triggers_itself` | A: `ATTACK_USED` by ANY_HERO, needs 1. A uses its basic | Exactly 1 follow-up, 0 points left |
| `test_two_heroes_setting_each_other_off_ends` | A and B both like that. A uses its basic | Exactly 3 follow-ups, and the call returns |
| `test_four_heroes_setting_each_other_off_ends` | Four such heroes | Exactly 15 |
| `test_stunned_hero_waits` | A stunned with full points | None now; it fires after the first action once the stun is gone |
| `test_back_row_hero_neither_collects_nor_fires` | A in the back row | 0 points gained; after a swap to the front it collects |
| `test_supporters_give_no_points` | A charging supporter fires with damage (copy `_charger` from `test_support_zone.gd`) | Only B's own attack counted |
| `test_killing_the_last_enemy_wins_once` | Enemy HP 150 | One `BATTLE_ENDED`, victory, no `TURN_STARTED` after it |
| `test_no_enemy_left_keeps_the_points` | B's attack kills the last enemy | No follow-up, points stay |
| `test_replacement_is_asked_once_after_the_follow_up` | An enemy defeats front hero B; living A reacts; one hero in the back row | One `REPLACEMENT_NEEDED`, after the `FOLLOW_UP_ATTACK` |
| `test_gives_no_extra_turn` | The follow-up breaks a boss's charged attack | `BOSS_BREAK`, no `FOLLOW_UP_TURN` |
| `test_enemy_broken_in_its_own_turn_keeps_the_delay` | A reacts to being hurt and breaks that enemy's last shield layer | Compared with the same fight without the break, the enemy's `action_value` is 0.25 of a normal wait higher (`break_delay` in the fixtures) |
| `test_points_reset_each_fight_and_stay_between_waves` | Start 1, needs 5, collect 1, then `adopt_party` into a second sim; then a new Combatant | 2, then 1 |
| `test_defeat_resets_the_points` | A is defeated with 2 points, start 1 | 1 |
| `test_same_seed_same_fight` | Two sims, same seed, 40 actions | Same `describe()` lines |

**Changes in `combatant.gd`**
- `var follow_ups: Array[FollowUpAttack] = []` and `var follow_up_points: Array[int] = []`, both filled in `from_character`.
- `reset_follow_up_points()` sets every entry to its `points_start`.
- This gives the owner's reset rule for free: a run makes new Combatants for each fight (`run_state.gd`, `make_combatant`), and endless mode hands the same ones to the next wave (`adopt_party`).

**Changes in `battle_event.gd`**, both at the end of `Type`, and in the header comment and `describe()`:
- `FOLLOW_UP_ATTACK`: source = the hero, move, target, targets. The normal `ACTION_USED` and hits follow it.
- `FOLLOW_UP_POINTS`: source = the hero, move = the follow-up's move, amount = change (minus when spent), value = points now.

**Changes in `battle_sim.gd`, in this order**

1. **Points.** At the end of `_execute_move`, where `_move_depth == 0`, call new `_add_follow_up_points(events, first_event)` after `_track_charge_damage`:
   - Remember `events.size()` first, so its own new events are not read.
   - For each living front-row hero and each of its follow-ups that is not in `_follow_up_chain`: add up `trigger.points` x how often it happened (table in "The data"). Skip events whose source is `in_support`.
   - If the sum is above 0, add it and send `FOLLOW_UP_POINTS`.
2. **Split `_after_action`.** Everything up to and including the queued enemies stepping in moves to new `_settle(events) -> bool` (true = the battle ended). `_settle` also resets the points of defeated front-row heroes. What is left:

```gdscript
func _after_action(events: Array[BattleEvent]) -> bool:
	if _settle(events) or _run_follow_ups(events) or _fire_back_row_ultimates(events):
		return true
	if needs_replacement():
		_announce_replacement(events)
	return false
```

   **The order after one action.** After an action: first everything it caused (boss phases, waiting enemies stepping in), then the follow-up attacks in front-row slot order, then the full back-row ultimates in slot order, each at most once per action. After each of those ultimates the follow-ups get another go. Last comes the question who steps in for a fallen hero, then the next turn.

3. **Firing.** `_can_follow_up(unit, i)` is true when the unit is alive, not stunned, in the front row, not in the chain with this follow-up, has enough points, and `valid_targets_for(unit, move)` is not empty.

```gdscript
## Fires every follow-up attack that is ready, in slot order. True if the battle ended.
## _follow_up_chain holds the ones now running: they neither collect points nor fire again inside it.
func _run_follow_ups(events: Array[BattleEvent]) -> bool:
	for unit in party.duplicate():
		for i in unit.follow_ups.size():
			while _can_follow_up(unit, i):
				_follow_up_chain.append(_follow_up_id(unit, i))
				_fire_follow_up(unit, i, events)
				var ended := _settle(events) or _run_follow_ups(events)
				_follow_up_chain.pop_back()
				if ended:
					return true
	return false
```

   - `_follow_up_id` joins `unit.key` and the index `i`.
   - `_fire_follow_up` spends the points and sends `FOLLOW_UP_POINTS`, picks the target with `_auto_target`, sends `FOLLOW_UP_ATTACK`, then calls `_execute_move`.
4. **Keep the break delay.** In `_end_turn`, inside `if not _in_follow_up:`, the wait is written over, so an enemy broken by a follow-up during its own turn would lose its delay. Use `wait_multiplier + (balance.break_delay if _current.broken else 0.0)`.

**Why this place is right**
- `_after_action` already runs after turn moves, ultimates, enemy turns, back-row turns, swaps and skips, so follow-ups work after all of them.
- It doesn't use the action queue: the next `TURN_STARTED` is sent inside the same `resolve_next()` call, so a queued follow-up would come too late.
- `_turn_mover` is already null there, so no extra turn can be earned.
- Random numbers are only drawn when a follow-up fires. Fights without follow-ups must match the recorded ones (C0) line for line.

### Step 7. Follow-ups on screen

| File | Change |
|---|---|
| `battle.gd`, `_present` | New case `FOLLOW_UP_ATTACK`: `await _return_lunger()`, then the usual `_generation` check, then `_take_view(ev.source)` from step 3, then a short "Follow-up!" over the hero. The attack plays through the normal `ACTION_USED` |
| `battle.gd`, `FOLLOW_UP_POINTS` | No case needed: unknown events are passed over |
| `ultimate_pace.gd` | `closes`: add `FOLLOW_UP_ATTACK`, so an ultimate finishes first. `plays_after`: add `FOLLOW_UP_POINTS` |
| `animation_resolver.gd`, `slot_for_kind`, and the slot list in `animation_rule.gd` | `FOLLOW_UP` gives `&"follow_up"`. Don't return `&"light"`: that would win over the skin's own clip |
| `vfx_config.gd`, `vfx.tres` | New fields `follow_up_attack_text = "Follow-up!"`, `follow_up_attack_time = 0.4`. The old `follow_up_text` becomes "Extra turn!" |
| `tests/unit/battle/test_ultimate_pace.gd` | One check for each new event |

**Why `_take_view` is needed:** during a hero's turn, only that hero's body is shown. Without it, Himeko would attack unseen on Welt's turn.

**Builder checks:** the "Follow-up!" text can reuse a pop-up text the screen already has (`_support_pop` only works over support cards). A follow-up that ends a wave must still play the normal wave ending (`_wave_ending_defeat`).

A points display on the hero card is **not** in this plan. It is design page row C6.

### Step 8. The first real one: Himeko

- Add the data from "Sample: Himeko".
- In `content/skins/himeko_default.tres`, under `move_anims`, add `&"himeko_follow_up": [&"imported/Ani_Skill02"]`, the same animation as her light.
- Run the content check and `tools/check_roster.gd`. Record a short film of a shield break setting off her attack.
- Compare the balance bot (`tools/balance_sim.gd`) with Himeko in the squad before and after. If her squad wins far more often, raise `points_needed` first.

### Step 9. Glossary and decision records

**`CONTEXT.md`** (find by entry name)

| Entry | New text |
|---|---|
| Back row (22) | "Characters waiting behind the front row, who can be swapped in. The computer plays them: they take their own turns with light or heavy, and fire their ultimate when their energy is full. 10 places in a run." |
| Role (33) | Replace "Every character has a move set for each role" with "The front and back row use the same normal moves; only the support zone has a special move" |
| Move (39) | "...ultimate, support skill or follow-up attack" |
| Assist (48-49) becomes **Back-row turn** | "A back-row character's turn. It plays itself: the character uses its light or heavy move in turn and picks its own target. It gives the move's energy, never costs or earns skill points, and is followed by a longer wait than a front-row turn. _Avoid_: assist" |
| Ultimate (126) | After "at any time": "except while the character is stunned" |
| Action queue (129-131) | Replace "and later follow-up attacks and counters" with "a back-row turn or a swap". Replace the sentence "An action that triggers another puts it at the back of the queue." with "Follow-up attacks don't wait in it: they fire straight after the action that triggered them." |
| Animation slot (205) | "assist" becomes "follow-up" |

New entries:
- **Follow-up attack**: "An extra attack a front-row character makes by itself when it has enough follow-up points. It fires straight after the action that triggered it, before the next turn, and costs nothing. There is no limit on how many fire, but one can't trigger itself, also not through another character's follow-up. _Avoid_: counter-attack, extra turn"
- **Follow-up points**: "What a follow-up attack collects from its triggers. They start again each fight, are kept between waves, and leftovers carry over. _Avoid_: charge (that is a supporter's bar)"
- **Extra turn**: "The free turn a character gets for breaking a boss's big attack on its own turn. _Avoid_: follow-up"

**Decision records in `docs/adr/`**
- New `0007-follow-up-attacks-and-normal-back-row-moves.md`: the two owner rules, the chain rule with its three options, and why it isn't queued.
- `0003` and `0005`: add "Changed by 0007" under the status line.
- `0006`: one line saying this turn is now shown as "Extra turn!".

### Step 10. Research pages and queue

**`docs/research/2026-12-31/missing-battle-rules-design.md`**

| Place | Change |
|---|---|
| "Read this first", point 2, and the decision table | Mark the four questions as answered on 31 December. The follow-up row says: "Right away, before the next turn. No limit; one can't trigger itself" |
| Section 3, data | `source` and `per_event` become a list of `KitTrigger`. Take `FOLLOW_UP` out of `when_full`: follow-ups hold their own points |
| Section 3, decision | "Answered: A" |
| Section 4, data | Replace with a link to this plan; delete `follow_up_attack_limit` |
| Section 4, "Against endless loops" | Replace with the chain rule from this plan |
| Section 4, tests | "only once per turn" becomes "can't trigger itself" |
| Section 4, both decisions | "Answered: right away" and "Answered: no limit" |
| Queue rows C7 and C8, and Himeko in C9 | "Built by this plan". C5 and C6 stay: hero counters that power ultimates or states, and the display on the card |

**`docs/research/2026-12-31/hsr-kits/README.md:31`**: replace the "once per hero per turn" sentence with "No limit per turn. A follow-up can't trigger itself, also not through another hero's follow-up. Data: `docs/plans/follow-ups-and-back-row.md`".

**`docs/queue.md`**: other sessions edit this file, so report the change instead of making it. R15 (normal moves in the back row) is done after step 4, and the follow-up part of H56 (new battle rules) after step 8.

## What should today's kit plans use?

Replace "once per hero per turn" with "no limit; it can't trigger itself". "Then it empties" becomes "it spends what it needs and keeps the rest".

| Hero | Trigger (`event`, `by`, points) | Needs | Move |
|---|---|---|---|
| Himeko | `ENEMY_LAYERS_BROKEN`, ANY_HERO, 1 | 3, starts at 1 | One enemy, 1.3x over 4 hits |
| Anaxa, "Disclosure" | `HIT_LANDED`, SELF, 1 | 10 | His light at half damage: 0.78x over 5 hits |
| Himeko Nova, "Source Energy" | `ATTACK_USED`, ANY_HERO, 1 | 4 | All enemies, 0.6x |
| Jing Yuan, "Lightning-Lord" | `HEAVY_USED`, SELF, 2 and `ULTIMATE_USED`, SELF, 3 | 5 | All enemies, 1.0x over 5 hits |
| Rin, "Gem Energy" | `SKILL_POINTS_CHANGED`, ANY_HERO, 1 | 7 | All enemies, 0.9x over 3 hits |
| Blade | `HURT_BY_ATTACK`, SELF, 1 | 5 | All enemies; numbers in his own row |

- The numbers are first tries. All of them are data.
- Each move gets `energy_gain = 5` and no skill points.
- No kit gets a back-row move: the back row uses the kit's light, heavy and ultimate.

## Questions for the owner

Both were answered on 31 December at 22:50 (the block under "Rule 2: the back row").
1. **Who picks the move?** The computer: light or heavy, plus the ultimate when full.
2. **Does a back-row move touch the shared skill points?** No.

## How do I know it is finished?

- All tests in steps 1 to 7 are green, and the coordinator's `tools/verify.sh` passes.
- Recorded fights without a back row or a follow-up hero are unchanged.
- Every hero passes `tools/check_roster.gd` in the back row.
- A film shows a back-row hero acting in full view, and Himeko's attack coming straight after a shield break, before the next turn.
