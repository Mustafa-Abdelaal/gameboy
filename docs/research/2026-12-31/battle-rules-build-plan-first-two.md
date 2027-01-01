# Build plan for the first two missing battle rules

> **Read this first.** Nothing here is built, and the build waits for the owner's yes, because these are core combat rules.
> The two rules are "deals or takes more damage" and "critical hits get likelier or stronger for a few turns".
> Two answers are needed from the owner (below). My picks: bonuses add up, and heroes may raise both critical numbers.

## What is already in the game

The request for this page called the two rules "damage that repeats each turn" and "critical hits". The code already has both, so there
is nothing to build for them. This plan covers the first two rules of the design page,
`docs/research/2026-12-31/missing-battle-rules-design.md`, which build on top of them.

- **Damage each turn** (burn, bleed, shock) is a status: a timed effect on one fighter. It hurts the holder at the start of each of
  their own turns, ignores defense and never crits. Example: the Flame Reaver's Scorch does 15% of his 160 attack per copy, so two
  copies burn for 48 a turn. Class: `game/content_types/damage_over_time_effect.gd`. Ticks: `game/combat/battle_sim.gd:1107-1143`.
- **Critical hits** (a hit that by chance does extra damage) happen on 10% of hits and do 1.5 times the damage. Values:
  `content/balance/balance.tres`. Dice roll: `game/combat/effect_context.gd:149-154`. The screen already shows them bigger.

What no hero can do yet is raise "damage" itself, or change the critical numbers during a fight.

## Two questions for the owner

**1. Two heroes both make an enemy take more damage, one by 25% and one by 20%. What happens?**
Example: one hit of Welt's Light attack, which does 65 today.
- **A. They add up: 45% more, so 94.** This is how Star Rail does it, and how our attack, defense and speed statuses work today.
- **B. Only the strongest counts: 25% more, so 81.** Safer, but the second hero feels useless.
- **C. They multiply: 50% more, so 98.** Grows fastest and is the hardest to keep fair.

My pick: A. Another answer changes one small function (step C1a shows the lines).

**2. May a hero raise critical chance and critical strength during a fight?**
- **A. Both.** Many Star Rail kits use both.
- **B. Only the chance.** Fewer numbers to follow.
- **C. Neither.** Steps C2a and C2b are dropped. The rest of the plan stays the same.

My pick: A. If there is no answer, nothing gets built.

The design page's other two questions (when a hero's own counter resets, and when follow-up attacks happen) don't touch these steps.

## Rule 1: deals more damage, takes more damage

### What the player will see

Think of a crack in a shield: everyone who hits it now does more. A hero marks Cocolia with "takes 25% more damage" for two turns.
A red square with its own picture and the turns left appears on her plate. Then Welt uses his Light attack, Edge of the Void:

| Step | Sum | Result |
|---|---|---|
| Welt's attack times the move | 150 x 1.56 | 234 |
| Split over 3 hits | 234 / 3 | 78 |
| After Cocolia's defense of 40 | 78 x 200 / (200 + 40) | 65 |
| Class and type (both casters, both magical) | 65 x 1 x 1 | 65 |
| **New: she takes 25% more** | 65 x 1.25 | 81 |

Three hits go from 195 to 243 (without a critical hit). The bonus works for the whole team. No hero has such a move today, so the mark
is made up; the other numbers are in today's files.

### The data

No new class. `StatChangeEffect` (`game/content_types/stat_change_effect.gd`), the status that raises or lowers a stat, learns two more
stats. Add them at the **end** of the list on line 7, because saved files store the position as a number.

| Field | Type | Meaning for the new stats |
|---|---|---|
| `stat` | list entry | `DAMAGE_DEALT` (saved as 3) or `DAMAGE_TAKEN` (saved as 4) |
| `share` | number | 0.25 = 25% more, -0.2 = 20% less |
| `duration`, `max_stacks` | whole numbers | turns it lasts, most copies at once (both exist already) |

- Values live in one file per status in `content/statuses/`, like today.
- The default stays `ATTACK`, and no existing file uses the new entries. So every fight stays as it is.
- Weapons can use it too, because their lasting effects are the same kind of status.

### The rules

- The attacker's "deals" and the target's "takes" are two separate sums. They are multiplied with each other, and neither goes below 0.
- They come after defense, next to the class and type bonus, before rounding and shields.
- Damage each turn: "deals" is fixed when the status lands, just as attack is today. "Takes" is read at every tick.
- A bonus that lands at the end of a move helps from the next move on. One that lands per hit already helps the move's next hit.
- No new events (messages from the rules to the screen): `STATUS_APPLIED` already reports it. No dice roll is involved.

## Rule 2: critical hits get likelier or stronger

### What the player will see

Think of a lucky streak: for two turns, Welt gets +20 points critical chance and +0.2 critical strength. His Heavy attack,
Gravitational Imprisonment, does 150 x 2.0 = 300, and 250 after Cocolia's defense.

| | Chance | A normal hit | A critical hit | Average |
|---|---|---|---|---|
| Today | 10% | 250 | 250 x 1.5 = 375 | 262.5 |
| With the buff | 30% | 250 | 250 x 1.7 = 425 | 302.5 |

That is about 15% more on average, with more big numbers on the screen.

### The data

Two more entries at the end of the same list: `CRIT_CHANCE` (saved as 5) and `CRIT_DAMAGE` (saved as 6). Here `share` is **added as
points**: 0.2 turns a 10% chance into 30%, and a strength of 1.5 into 1.7. Again no existing file uses them.

### The rules

- Start from the hero's own numbers, or the general ones when the hero has none (`crit_chance` and `crit_damage` below 0 mean "none").
- The chance stays between 0 and 1. The strength never goes below 1, so a critical hit is never weaker than a normal one.
- **Repeatable chance:** each fight has one dice roller, started from a fixed number called a seed (`battle_sim.gd:47` and `:93`). The
  same seed and the same choices give the same fight. So there must stay exactly one roll per hit, in the same place, even at 0% chance.
- Damage each turn still never crits.

## Steps

Each step is one commit that leaves all tests passing. Builders follow `docs/helper-brief.md`. A new test or picture also creates a
`.uid` or `.import` file, which goes in the same commit.

**Before anything starts:** join the row that takes the placeholder heroes out of the game (work folder `helper-11`). It changes
`game/combat/combatant.gd` and `game/content/content_validator.gd` too, so line numbers here can move a little; search for the function
name. It also deletes Kafka, Dax and Acheron, so don't use them in tests or examples.

### Step C0: record today's fights (Sonnet)

This proves later that old fights did not change, so it must be made on the untouched rules.

1. New test file `tests/unit/combat/test_old_fights_unchanged.gd` with one test, `test_a_recorded_fight_is_the_same_line_for_line`.
2. Build the fight in code with `tests/helpers/combat_fixtures.gd`, not from `content/`, so balance changes never break it. Start from
   the party and enemies of `test_same_seed_gives_the_same_battle` (`tests/unit/combat/test_battle_flow.gd:59`), critical chance 0.3,
   seed 7. Give the first hero's Light attack three more effects: damage each turn and defense down (both on
   all enemies) and attack up (on the hero), two turns each, fired once per move.
3. Play it with `F.auto_play(...)`, which returns one line of text per event.
4. Save those lines once to `tests/fixtures/old_fight_log.txt` with a temporary line in the test, then remove that line. The test reads
   the file, compares, and names the first line that differs.
5. Run the balance bot (a program that plays many fights by itself) and keep the output for steps C1a, C2a and C3:
   `tools/balance_sim.sh --mode=encounter --encounter=golden --runs=200 --seed=1`.

**Done when:** the test passes twice in a row, and the log contains `crit`, `DOT_TICK` and `STATUS_EXPIRED`.

### Step C1a: the rule for damage dealt and taken (Opus)

**`game/content_types/stat_change_effect.gd`**
- Line 7: `enum Stat { ATTACK, DEFENSE, SPEED, DAMAGE_DEALT, DAMAGE_TAKEN }`. Update the comment at the top.
- In `validate()`: a `DAMAGE_DEALT` or `DAMAGE_TAKEN` share must stay above -1. (A share of 0 is already refused.)
- New function, because "plus" is bad news for damage taken:

```gdscript
## True when this change is good for the one who has it.
func helps_holder() -> bool:
	return share < 0.0 if stat == Stat.DAMAGE_TAKEN else share > 0.0
```

**`game/combat/combatant.gd`**, after `effective_speed()` (line 233):

```gdscript
## The summed shares of every status that changes `stat` (0.0 = none).
func status_share(stat: StatChangeEffect.Stat) -> float:
	var total := 0.0
	for s in statuses:
		var change := s.effect as StatChangeEffect
		if change != null and change.stat == stat:
			total += change.share * s.stacks
	return total


func damage_dealt_multiplier() -> float:
	return maxf(1.0 + status_share(StatChangeEffect.Stat.DAMAGE_DEALT), 0.0)


func damage_taken_multiplier() -> float:
	return maxf(1.0 + status_share(StatChangeEffect.Stat.DAMAGE_TAKEN), 0.0)
```

Leave `_stat_with_statuses()` (line 256) alone. Making it use the new function adds the numbers in another order, which can change the
last digit and so an old fight.

**If the owner picks another answer to question 1**, only `status_share()` changes:
- **B, only the strongest:** keep the highest plus and the lowest minus, and return their sum:
  `up = maxf(up, value)`, `down = minf(down, value)`, `return up + down`, where `value` is `change.share * s.stacks`.
- **C, multiply:** for the two damage stats, start `total` at 1.0, do `total *= 1.0 + value`, and return `total - 1.0`. The critical
  stats of step C2a keep adding, because points can't be multiplied.
- In both cases the test for two bonuses expects another number (listed below).

**`game/combat/effect_context.gd`**, `deal_damage()`, line 163:

```gdscript
	after_defense *= by_class * by_type * caster.damage_dealt_multiplier() * target.damage_taken_multiplier()
```

**`game/content_types/damage_over_time_effect.gd`**, line 11: multiply by `ctx.caster.damage_dealt_multiplier()` as well.

**`game/combat/battle_sim.gd`**, line 1124: the tick becomes

```gdscript
		var through := unit.soak(unit.reduced(roundi(s.tick_damage() * unit.damage_taken_multiplier())), events)
```

**The checker** (the program that looks for mistakes in the data). `tools/validate_content.gd` calls
`game/content/content_validator.gd`, where the battle checks live. Line 990 warns when a status is marked good but its share is a minus.
Replace `((status as StatChangeEffect).share > 0)` by `(status as StatChangeEffect).helps_holder()`.

**Words:** add "damage dealt" and "damage taken" to the Status entry in `CONTEXT.md`, and to the damage lines in
`game/combat/README.md`.

**Tests**, in a new file `tests/unit/combat/test_damage_buffs.gd`. The test hero has 200 attack and the test enemy 100 defense, so a
plain hit does 100.

| Test | What it proves |
|---|---|
| `test_damage_taken_up_raises_every_hit` | +25% taken: 100 becomes 125 |
| `test_damage_dealt_up_raises_the_casters_hits_only` | +20% dealt: the caster does 120, a second hero still 100 |
| `test_two_bonuses_of_the_same_kind_add_up` | +25% and +20% taken: 145 (answer B: 125, answer C: 150) |
| `test_dealt_and_taken_multiply_with_each_other` | +20% dealt and +25% taken: 150 |
| `test_stacks_count_each_time` | 2 copies of +10% taken: 120 |
| `test_less_damage_never_goes_below_zero` | two statuses of -60% taken give 0, with `minimum_damage` set to 0 |
| `test_bonus_ends_after_its_turns` | after the last turn the hit does 100 again |
| `test_damage_each_turn_keeps_the_casters_bonus_from_landing` | a tick of 100 lands as 120 and stays 120 after the caster's bonus ends |
| `test_damage_each_turn_reads_damage_taken_at_each_tick` | the tick is 125 while the mark lasts, then 100 |

In `tests/unit/test_content_validator.gd`:

| Test | What it proves |
|---|---|
| `test_catches_damage_share_of_minus_one` | a share of -1 is refused |
| `test_damage_taken_up_must_be_marked_bad` | "takes more" marked good gives the warning, marked bad does not |

**Done when:** these tests and the step C0 test pass, `tools/check_magic_numbers.sh` is clean, and the balance bot prints exactly the
same text as in step C0.

### Step C1b: show it on the screen (Sonnet)

The only step for rule 1 that touches shared battle code. Until it is joined, **no file in `content/` may use the new stats**: the
picture lookup has a list of three and fails on a fourth.

- `game/content_types/status_icons.gd`: add `damage_dealt` and `damage_taken` to `KINDS` (line 8), and in the same order to the list on
  line 42. The checker then demands both pictures by itself.
- `assets/ui/status/damage_dealt.svg` and `damage_taken.svg`: white, same size and style as `attack.svg`. A burst for dealt, a cracked
  shield for taken. List both in `content/ui/status_icons.tres`, and correct the count in `docs/assets/shared-ui.md`.
- `game/battle/effects_player.gd`, around line 1392: `up` becomes `change.helps_holder()`. Otherwise "takes more damage" gets the rising
  arrows of a good status. On line 1395, use the defense colour for `DEFENSE`, `SPEED` and `DAMAGE_TAKEN`, else the attack colour.
- Nothing else. The words that pop up come from the status file (`pop_text`, for example "Takes more damage"). The damage number
  keeps its look.

**Tests** in `tests/unit/test_status_chips.gd`: `test_stat_changes_have_a_picture` builds one status for each stat in a written list
(attack, defense, speed, damage dealt, damage taken) and finds a picture for it. Don't loop over the whole `Stat` list: step C2a may
be joined first, and its two stats get their pictures only in step C2b.

**Done when:** the tests pass, and one still picture of a battle shows both icons readable at normal size.

### Step C2a: the rule for critical hits (Opus, only with answer A or B to question 2)

**`game/content_types/stat_change_effect.gd`:** add `CRIT_CHANCE, CRIT_DAMAGE` at the end of the list. In `validate()`, a
`CRIT_CHANCE` share must be between -1 and 1. `helps_holder()` is already right for both.

**`game/combat/combatant.gd`**, below the functions of step C1a:

```gdscript
## Chance from 0 to 1 that a hit of this unit is a critical hit, statuses included.
func effective_crit_chance(balance: BalanceConfig) -> float:
	var own := crit_chance if crit_chance >= 0 else balance.base_crit_chance
	return clampf(own + status_share(StatChangeEffect.Stat.CRIT_CHANCE), 0.0, 1.0)


## What a critical hit multiplies the damage by, statuses included.
func effective_crit_multiplier(balance: BalanceConfig) -> float:
	var own := crit_damage if crit_damage >= 0 else balance.base_crit_multiplier
	return maxf(own + status_share(StatChangeEffect.Stat.CRIT_DAMAGE), 1.0)
```

**`game/combat/effect_context.gd`**, lines 150-151: `chance` and `multiplier` call these two functions with `balance`. Line 152, the
dice roll, stays exactly as it is.

**With answer B (only the chance):** leave out `CRIT_DAMAGE`, `effective_crit_multiplier()`, their two tests and their picture. Line 151
stays as it is.

**Words:** add both to the Status entry in `CONTEXT.md`.

**Tests**, in a new file `tests/unit/combat/test_crit_buffs.gd`. The test strength is 2.0 and the test chance 0.

| Test | What it proves |
|---|---|
| `test_crit_chance_adds_points` | 0.1 plus 0.2 gives 0.3; a hero with their own 0.35 gets 0.55 |
| `test_crit_chance_stays_between_zero_and_one` | 0.9 plus 0.2 gives 1; 0.1 minus 0.5 gives 0 |
| `test_crit_damage_adds_to_the_multiplier` | a certain critical hit does 200, and 220 with +0.2 |
| `test_crit_damage_never_drops_below_a_normal_hit` | with -5.0 a critical hit does 100 |
| `test_a_crit_buff_uses_no_extra_dice` | after one hit, `sim.rng.state` is the same with and without the buff |
| `test_crit_buff_ends_after_its_turns` | the chance is back to the old number |

In `tests/unit/test_content_validator.gd`: `test_catches_crit_chance_share_above_one` (a share of 20, typed instead of 0.2, is refused).

**Done when:** these tests and the step C0 test pass, and the balance bot prints exactly the same text as in step C0.

### Step C2b: show the critical buffs (Sonnet)

- The same places as step C1b: add `crit_chance` and `crit_damage` to `KINDS` and to the list, with two pictures (a target with a dot, a
  star). `effects_player.gd` needs no change, because its "else" already gives the attack colour.
- Add both stats to the list in `test_stat_changes_have_a_picture`. Until this step is joined, no file in `content/` may use them.

**Done when:** the tests pass, and one still picture shows both icons readable.

### Step C3: teach the balance bot (Sonnet)

The bot plays through the real rules, so its fights count the new bonuses by themselves. Only its **choices** ignore them. All changes
are in `tools/balance_sim.gd`:
- `_move_damage()` (line 156): a move that hits everyone adds up `damage_taken_multiplier()` of the living enemies instead of counting
  heads. A move on one enemy uses the highest one among them. The total is also multiplied by the hero's `damage_dealt_multiplier()`.
- `_pick_target()` (line 179): the guess "can this move kill it?" uses the same two multipliers.
- Leave critical chance out. It raises all of a hero's moves by the same part, so it never changes which move is best.

**Two limits to remember when reading results.** The bot picks a damaging move for its damage, never for the mark it leaves, so heroes
who weaken enemies look worse than they are. And only `--mode=encounter` picks moves with care; the other modes take the first
move that works and never use ultimates.

**Done when:** the bot's text is still the same as in step C0, because no hero has the new statuses yet.

## What can run side by side

| When | Steps | Why it is safe |
|---|---|---|
| First | C0 | Must record the untouched rules |
| Then | C1a | Everything else needs it |
| Side by side | C1b, C2a, C3 | Screen files, rules files and the bot: no file in common |
| Last | C2b | Same files as C1b, and needs C2a |

Only one helper at a time may change shared battle code (`game/battle/`), so C1b waits if another helper is in there. After the last
step, the design page's row for replacing the heroes' stand-ins, a few at a time, can start.

## Risks

- **Saved runs: low.** I found nothing in `game/run/` that writes statuses to a save, only code that clears them or adds weapon effects.
  The real danger is adding a stat in the middle of the list: every status file would silently change meaning. Always add at the end.
- **Old heroes' numbers: low.** Without a new status the extra multipliers are exactly 1, which changes nothing. The step C0 test and
  the unchanged bot text prove it.
- **The owner's own heroes: untouched.** Shirou, Mash, Jotaro, Madara and Alice keep their files. They do gain when a teammate
  marks an enemy, as everyone does.
- **Fights get shorter: likely, once heroes use this.** Many bonuses that add up grow fast. More damage also breaks a boss's announced
  big attack sooner. That is why stand-ins are replaced a few at a time, with a bot run before and after.
- **Heroes with their own high critical numbers gain most** from rule 2. Only Dax has them today, and he is being taken out.
- **Not tested.** This page comes from reading the code. No test, bot run or game was started for it.

## Rows for the work list

These replace the design page's first three rows (the damage status, the critical buffs, the balance bot).

| Row | State | Model | Notes |
|---|---|---|---|
| C0 Record today's fights | WAITS FOR OWNER | Sonnet | After the placeholder heroes are taken out. A saved fight that proves the new rules change nothing old |
| C1a Rule: deals or takes more damage | WAITS FOR OWNER | Opus | After C0. Needs the answer on whether bonuses add up |
| C1b Screen: pictures for damage dealt and taken | WAITS FOR OWNER | Sonnet | After C1a. Shared battle code, one helper at a time |
| C2a Rule: critical hits likelier or stronger | WAITS FOR OWNER | Opus | After C1a. Needs the answer on critical buffs; dropped if it is "neither" |
| C2b Screen: pictures for critical buffs | WAITS FOR OWNER | Sonnet | After C1b and C2a |
| C3 Balance bot counts damage dealt and taken | WAITS FOR OWNER | Sonnet | After C1a. Can run beside C1b and C2a |

All of it is in `docs/research/2026-12-31/battle-rules-build-plan-first-two.md`.
