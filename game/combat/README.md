# Battle simulation (game/combat)

Moved from `docs/architecture.md` on 2026-12-13 (split by folder). Index: `docs/architecture.md`.

### Battle simulation (`game/combat/`)
- `Combatant`: one unit in a battle with its own copy of the stats (the data is never changed).
  `key` is unique per battle (e.g. `party_0_saber`) so the scene can map units to models.
- `BattleSim`: the rules. Built from party, enemies, a `BalanceConfig` and a seed, or with
  `BattleSim.from_sandbox(sandbox, balance)`.
  - Turn order: each unit's action value starts at `action_value_base / speed`; the lowest acts,
    time moves forward by that amount, and the actor resets. Ties go to the party, then slot order.
  - Skill points are shared by the party (start and cap from `BalanceConfig`). A skill's
    `skill_point_change` is added on use; a skill that would go below 0 can't be used.
  - Energy: gained from each skill's `energy_gain` and from each hit taken; an ultimate needs
    `energy >= energy_cost` and spends it.
  - Damage: `attack x multiplier` (or max HP or defense, see `scale_with` below), crit roll, then `x (1 - def / (def + defense_constant))`,
    rounded, at least `minimum_damage`.
  - Enemy AI: a random usable skill and a random valid target, through the seeded generator.
- `EffectContext`: what an effect gets while a skill resolves (caster, balance, random
  generator) plus `deal_damage()`, `heal()` and `change_energy()`, which apply the rules and
  record events. Every effect goes through these so the rules stay in one place.
- `BattleEvent`: one thing that happened. Types: `TURN_STARTED`, `ACTION_USED`, `DAMAGE_DEALT`
  (amount, crit flag, HP after), `HEALED`, `UNIT_DEFEATED`, `SKILL_POINTS_CHANGED`,
  `ENERGY_CHANGED`, `BATTLE_ENDED` (outcome), `TURN_SKIPPED` (the actor had no usable action
  and lost its turn, so bad data can never freeze a battle). `describe()` gives a one-line text form.

### The API the battle scene uses
```gdscript
var sim := BattleSim.from_sandbox(Content.registry.sandbox(), Content.registry.balance())
play(sim.start())                               # the first TURN_STARTED
# each turn:
sim.current_actor()                              # Combatant whose turn it is (null when over)
sim.is_player_turn()
sim.available_actions()                          # all the actor's skills, for buttons
sim.usable_actions() / sim.can_use(skill)        # which buttons are enabled
sim.valid_targets(skill)                         # for target selection
play(sim.perform(skill, target))                 # target ignored for ALL_* and SELF skills
play(sim.run_enemy_turn())                       # on enemy turns
play(sim.skip_turn())                            # hero turn with no usable action
sim.preview_turns(8)                             # the turn-order strip
sim.party, sim.enemies, sim.skill_points         # for HP bars and the skill-point display
sim.outcome                                      # ONGOING, VICTORY, DEFEAT
```
`perform()` returns an empty list and changes nothing when the action isn't allowed.
Every list of events ends with the next `TURN_STARTED` or with `BATTLE_ENDED`.
Equal action values (within a tiny float tolerance) go to the party first, then slot order.

## Combat rules and queue (demo slice A)

- One hit: its weight share of the multiplier, crit roll (own roll per hit, crit numbers from
  the hero or BalanceConfig), percentage defense, the target's `flat_damage_cut`, round, minimum
  `minimum_damage` (0). Every hit is one `DAMAGE_DEALT` event with `hit_index`, also a 0 hit.
- **Deals more, takes more** (`StatChangeEffect` with `DAMAGE_DEALT` or `DAMAGE_TAKEN`): a status can make its holder hit
  harder, or get hurt more, by a share (0.2 = 20% more, -0.2 = 20% less). Shares of the same kind add up over statuses and
  stacks, with no maximum; then the attacker's "dealt" multiplies with the target's "taken"
  (`Combatant.damage_dealt_multiplier()` and `damage_taken_multiplier()`, never below `lowest_damage_share`). Example: a hit of 246 by a hero who
  deals 66% more, on an enemy that takes 20% more, is 246 x 1.66 x 1.2 = 491. Applied after defense and the flat cut, before a
  shield. Damage each turn keeps the caster's "dealt" from the moment it landed, and reads the holder's "taken" at every tick.
- **Grows from another stat** (`scale_with` on `DamageEffect`, `DamageOverTimeEffect`, `HealEffect` and `ShieldEffect`): the
  multiplier counts the caster's attack (0, the normal one), the target's max HP (1, heals and shields only), the caster's max HP (2)
  or the caster's defense (3). One function reads the stat, `HealEffect.base_of()`, with statuses and support buffs counted; the
  rest of the hit is the same. Example: 0.156 of 1200 max HP is a hit of 187 before defense. Damage each turn and shields keep the
  number from the moment they landed.
- If the picked target dies mid-move, the remaining hits go to a random living opponent
  (seeded rng; a taunting one if there is any) and a `HIT_RETARGETED` event is added; none left means the rest are lost.
- Enemy field: the first `BalanceConfig.enemy_field_size` enemies are in `sim.enemies`, the rest
  wait in `sim.enemy_queue`. After an action, a queued enemy replaces each defeated one
  (same `slot`, fresh action value, `ENEMY_ENTERED` event). Defeated enemies stay in `sim.enemies`.
- Action queue (`docs/adr/0005`): `sim.queue_move(move, target)` (current actor's turn move),
  `sim.queue_enemy_turn()`, `sim.queue_ultimate(hero, target = null)` (any time, does not end the
  turn, re-checked with `can_ultimate(hero)` at the front and dropped silently if invalid),
  `sim.resolve_next()` (one action's events), `sim.resolve_all()`. Convenience wrappers:
  `perform(move, target)`, `run_enemy_turn()`, `skip_turn()`. The queue holds at most
  `BalanceConfig.action_queue_max` actions, and one turn action (move, swap, skip) per unit. A move whose picked target
  fell while it waited is dropped unpaid, unless it has hits that can go to another enemy. Turn moves are `usable_actions()` (not the ultimate);
  `valid_targets_for(actor, move)`, `ultimate_of(unit)`.

## Back row (phase 2 chunk A, simulation only)
- `BattleSim.party` is the front row, `BattleSim.back_row` the back row (`Combatant.in_back_row`). Enemies only
  ever see the front row; `allies_of()` for a hero is the front row too. Defeat needs both rows empty of living heroes.
- The computer plays every back-row hero. It is on the timeline like the others and its turn plays itself
  (`QueuedAction.Kind.ASSIST_TURN`, started by `run_enemy_turn()`/`run_auto_turn()`): light and heavy in turn, light first
  (`Combatant.back_row_move()`; a locked one gives way to the other, both locked = the basic). Energy from the move,
  target = last attacked enemy else a random one (seeded), lowest HP% ally for heals.
  Afterwards its wait is multiplied by `BalanceConfig.assist_turn_delay_multiplier`.
- Its ultimate fires by itself (`_fire_back_row_ultimates()`, called by `_after_action()`): right after any action, when
  its energy is full, before the next turn, in slot order, once each per action. A stunned hero waits until it is free;
  with no enemy left the energy is kept. `can_ultimate()` is false for the back row, so a click never fires it.
- Nothing a back-row hero does spends or earns skill points, effects inside its moves included.
- Swap: `queue_swap(back_hero)` on a front hero's turn (uses the turn, no skill points, fresh countdown for both). A stunned hero cannot swap, nor fire its ultimate.
- Replacement: when a front hero falls and a back hero lives, `needs_replacement()` is true, the queue stops resolving
  and `REPLACEMENT_NEEDED` is emitted; `queue_replacement(back_hero)` (goes to the front of the queue) answers it.

## Floors
- Statuses stack without a limit. `lowest_speed_share` and `lowest_damage_share` in `balance.tres` only keep the result sane: speed and
  attack never drop below that share of the fighter's base, and a shield's damage reduction lets at least that share of a hit through.
  `BattleSim._set_floors()` puts them on every fighter that joins; a new way to bring one in must call it too.

## Follow-up attacks
- An extra attack a front-row hero makes by itself. Data: `CharacterData.follow_ups` (`FollowUpAttack`: points at the start, points needed, move)
  with `KitTrigger`s (what happens, who does it, how many points; the counting rules are in `kit_trigger.gd`).
- After every whole move `_add_follow_up_points()` reads that move's events and fills `Combatant.follow_up_points` (event `FOLLOW_UP_POINTS`).
  Then `_after_action()` calls `_run_follow_ups()`: every full one fires in slot order (event `FOLLOW_UP_ATTACK`, then a normal `ACTION_USED`),
  before the back-row ultimates and before the next turn. Leftover points stay, so two full bars fire twice.
- No limit on how many fire. One that is running (`_follow_up_chain`) neither collects points nor fires again, so it can't set itself off,
  also not through another hero's, and every chain ends.
- A stunned hero collects but waits. A hero in the back row does neither and keeps what it has. A defeated hero starts over. Between waves the
  points stay; a new fight starts over. With no enemy left it doesn't fire.
- It fills supporters' bars like any other attack, and never earns the extra turn for breaking a boss (`FOLLOW_UP_TURN`, a different thing).

## A hero's own counter
- A pile of points only one hero has. Data: `CharacterData.counter` (`HeroCounter`: points at the start, and the same `KitTrigger`s as above).
  The points are `Combatant.counter_points`; every change sends `COUNTER_CHANGED`. There is no upper limit.
- After every whole move `_add_counter_points()` fills the counter of every living hero, front row and back row (an ultimate that runs on
  points could never be ready there otherwise). Follow-up attacks count like any attack. Supporters have no counter in a fight.
- A move costs points with `MoveData.counter_cost` (needed and spent) or `empties_counter` (all of them). `can_use()` and
  `_ultimate_charged()` refuse it when they are missing. `_execute_move()` pays before the effects, so what the move earns comes after.
- In the back row a move without its points is skipped for the other one, else the basic (`Combatant.back_row_move()`).
- `_settle()` puts a defeated hero back to `points_start`, also when that defeat ends the battle. Points stay between waves; a new fight
  starts over.

## Bosses (rules, and how the screen plays them)

The run's boss node uses one boss of `RunConfig.bosses` (the list is in `content/run/run.tres`, for example the Flame Reaver, `content/enemies/flame_reaver.tres`). `RunState` picks it once in its constructor with its own rng seeded from `hash([seed, "boss"])`, so it never moves the run's main rng and a loaded save (which rebuilds from the seed) gets the same boss. The Time Eater (`content/enemies/time_eater.tres`) is not in that list yet; its moves (`time_eater_*`), phase names and numbers are placeholders for the owner to tune. Data: `EnemyData.phases` (`BossPhase`: hp_threshold in percent, new move set, summons plus count, attack/speed/defense multipliers, heal share, shield status) and, on an `EnemyMoveEntry`, `telegraphed`, `break_threshold` (share of the boss's max HP) and `delay_turns`.
- Phases start inside `BattleSim._after_action`, right after the action that dropped the HP, in order (a big hit can start two). Damage over time at the start of the boss's turn starts them too, before the boss acts. A phase that changes the speed also shortens (or lengthens) the wait the boss is in. Summons use the free enemy slots and the normal `ENEMY_ENTERED`; `RunState` sets `sim.summon_scaler` so they get the layer scaling.
- A telegraphed move: the boss spends its turn marking a random living front-row hero, then fires on its next turn through the normal damage path (shield and taunt work; taunt wins over the mark). Damage that reaches the break threshold first cancels it and costs the boss one turn (the same turn when it is also stunned); damage over time counts. A marked hero who is no longer in the front row means the attack is skipped. A defeated marked hero is replaced by another random front-row hero. An attack on everyone (a move that picks nobody) marks nobody: it warns the same way, can be broken, and then hits whoever stands in the front row.
- New `BattleEvent` types (fields in `battle_event.gd`):
  - `BOSS_PHASE_STARTED`: source = boss, amount = index in `EnemyData.phases`, value = threshold percent, `phase` = the BossPhase. Fires after the action that caused it; its summon (`ENEMY_ENTERED`), heal (`HEALED`) and shield (`STATUS_APPLIED`) events follow (their `move` is null).
  - `BOSS_TELEGRAPH`: source = boss, target = marked hero, move, amount = HP of damage that breaks it, value = boss turns until it fires. Sent again with a new target if the marked hero falls.
  - `BOSS_BREAK`: source = boss, move, amount = damage dealt since the telegraph, value = threshold in HP. The boss's next turn is a `TURN_SKIPPED`.
  - `FOLLOW_UP_TURN`: source = the hero whose own turn move landed the breaking hit. Sent right before that hero's extra `TURN_STARTED` (ADR 0006). Data: `follow_up_turns_per_break` and `follow_up_chain_limit` in `balance.tres` (0 = off); the notice text and time are in `vfx.tres` ("Follow-up turn" group). Breaks by an assist, a support skill, an ultimate or damage over time give nothing.
  - A fired attack is a normal `ACTION_USED` plus damage events; a skipped one is `TURN_SKIPPED`.
- Check: `tools/check_boss.gd` (called by `tools/verify.sh`).
- On screen (`battle.gd`, `boss_hud.gd`, `effects_player.gd`; every number and text in the "Boss" groups of `vfx.tres`): `BossHud` is the wide HP bar at the top with tick marks at the phase thresholds (the boss's small tag keeps only its status chips), the telegraph banner ("DROWNING SLAM next turn!") with a break meter, and short notices. `BOSS_TELEGRAPH` adds a red pulsing aura and light on the boss and a red ring under the marked hero (a repeat moves the ring, the meter stays); `DAMAGE_DEALT`/`DOT_TICK` on the boss fill the meter; a fired `ACTION_USED` or a `TURN_SKIPPED` clears it ("Missed: ..." or "Stunned!"). `BOSS_BREAK`: shards, flash, ring (`named_effects[boss_break]`), "BROKEN!", stagger wobble. `BOSS_PHASE_STARTED`: the ultimate cinematic with the phase name in the phase's tint, then the skin's look for that phase. The skin has `body_scale` (size of the whole unit and its anchors), `phase_tints` and `phase_glow` (index 0 = opening). Summoned enemies pop in with dust (`_pop_in`).
- Preview: `tools/screenshot.sh out.png res://game/battle/battle.tscn <frames> --boss [--bossphase=<1|2>] [--bossfx=<telegraph|retarget|meter|break|miss|phase1|phase2>@<seconds, -1 = no freeze>]`. `--boss` starts a normal-length node-map run standing on the boss node (boss arena stage); `--bossphase=n` sets the boss's HP just above its n-th phase so the next hit starts it; `--bossfx` plays hand-made boss events through the real presentation.

## Support zone (phase 3 chunk A, simulation only)
- `BattleSim.support` holds supporters (`Combatant.in_support`). They take no turns, are never targeted and never count
  for defeat. Move kind `SUPPORT` (`CharacterData.support_skill`), either a permanent buff (`SupportBuff` effects, read by
  `_apply_support_buffs()` into `Combatant.support_*_share` and a max HP bonus) or a charging skill (`MoveData.charge_source`,
  `charge_per_event`, `charge_needed`). `_execute_move` ends with `_charge_supporters()`, which adds charge from the move's
  events and calls `_fire_support()` once per full bar (events `SUPPORT_CHARGED`, `SUPPORT_FIRED`). With nobody to use the skill on, the bar stays full and fires after the squad's next move that leaves somebody. Support skills never charge.
- Details and the UI API: `docs/handoffs/2026-12-12-demo-build.md`. Rules: `docs/adr/0004-supporters-take-no-turns-and-charge-from-events.md`.
