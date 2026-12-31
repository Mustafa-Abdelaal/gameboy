# Bug hunt in the battle rules

31 December 2026. I read all the code in `game/combat/` beside the glossary, the specs and the written decisions. Nothing was changed and no game or test was run: every "proved" below means I followed the code step by step with the real numbers from `content/`.

> **Read this first**
> The basics are sound: turn order, damage, skill points and winning or losing all work as written. I found 6 faults a player can meet today and 7 that are asleep until new content wakes them.
> The worst one: damage over time fills the bar for stopping a boss's big attack, but the attack fires anyway.
> Five small things need your decision. They are marked FOR OWNER in the work list near the end.

## Words used on this page

- **The rules:** the part of the code that decides what happens in a fight. **The screen** only shows it and passes on your clicks.
- **Status:** a temporary effect on a fighter, such as a slow or a shield.
- **Damage over time:** a status that hurts its holder at the start of each of its own turns. Kafka's Shock is one. Each time it hurts is a **tick**.
- **Stack:** one copy of a status on top of another, making it stronger.
- **Wait:** how long a fighter must wait for its next turn. It is 10,000 divided by its speed, so speed 100 waits 100.
- **Charged attack:** a boss spends one turn warning you, then hits hard on its next turn. Enough damage in between stops it. That is **breaking the charge**.
- **Boss phase:** a boss changes its moves and strength when its health falls below a set line.
- **Shield layers:** some enemies carry layers that hits on their weakness remove. When the last one goes, the enemy's next turn is pushed back.
- **Core rule:** a basic rule of how fights work. Changing one needs your word first.

## Faults a player can meet today

### 1. Damage over time fills the boss's break bar, but does not stop the attack

**Example.** The Hollow Tyrant has 4,000 health and is charging its big attack, Drown. Stopping it takes 12% of that health, which is 480 damage. Your team has dealt 450. The Tyrant's turn starts and three stacks of Kafka's Shock hurt it for about 65 (15% of her 145 attack, three times). The bar on screen now shows 515 of 480, so it is full. The rules still count 450, and Drown fires.

- **Where:** `_track_charge_damage()` in `game/combat/battle_sim.gd:861` counts only direct hits. The ticks happen in `_start_of_turn_ticks()` at line 1107, which never calls it. The screen does count ticks: `game/battle/battle.gd`, the `DOT_TICK` part that calls `_boss_hit()`.
- **How sure:** proved. The written decision `docs/adr/0006` also says a break can come from "a damage-over-time tick" (it just gives no extra turn).
- **What the player notices:** a full bar that did nothing. It needs Kafka and a close call. In the run, bosses have 5.2 times the health, so the bar is about 2,500 and a tick is a small part of it. The bar and the rules still drift apart every time.
- **Smallest fix:** count ticks in `_track_charge_damage()` and call it at the end of the start-of-turn ticks. No hero gets an extra turn from it.
- **Changes a core rule:** no, it makes the code follow the written one.
- **Tests:** none under `tests/unit/`. The boss checks are in `tools/check_boss.gd`, and none of them uses damage over time.

### 2. A boss pushed into its next phase by damage over time acts once as its old self

**Example.** Cocolia has 4,000 health and changes at half, 2,000. She stands at 2,010. Her turn starts, Shock takes 65, and she is at 1,945. She should change now. Instead she takes this whole turn with her old moves and strength, and changes after it.

- **Where:** `_start_of_turn_ticks()` in `game/combat/battle_sim.gd:1139` stops early when the fighter survives, so `_check_phases()` (line 900) is not reached until after her action.
- **How sure:** proved. This confirms a suspicion already noted in `docs/research/2026-12-31/test-gaps.md`.
- **What the player notices:** the health bar passes the phase mark and nothing happens for one turn. It works in the player's favour.
- **Smallest fix:** when the fighter survives its ticks, call `_check_phases()` before it acts. Do it together with the first fault, because it is the same few lines; count the break first.
- **Changes a core rule:** no. `game/combat/README.md` says a phase starts right after whatever dropped the health.
- **Tests:** none under `tests/unit/`. `tools/check_boss.gd` tests phases only with direct hits.

### 3. A boss that speeds up in a new phase still finishes its old, slower wait

**Example.** The Tyrant has speed 90 and 60 units of waiting left when you push it into its last phase, which makes it 1.2 times faster (speed 108). A speed status would shorten the rest of the wait to 50. The phase leaves it at 60. Only the wait after that is right (92.6 instead of 111.1).

- **Where:** `_start_phase()` in `game/combat/battle_sim.gd:921` sets the speed but never calls `rescale_wait()` (`game/combat/combatant.gd:238`), which every speed status does.
- **How sure:** the behaviour is proved. That it is a mistake is a guess: no document says how a phase should treat the current wait.
- **What the player notices:** very little. The boss's first turn after "speeding up" comes slightly late.
- **Smallest fix:** remember the speed before the change and call `rescale_wait()` after it.
- **Changes a core rule:** slightly, since bosses become a bit harder. My pick is to fix it, so speed always works the same way.
- **Tests:** `test_stun_speed_layers.gd` checks this for speed statuses only, not for phases.

### 4. Two statuses with the same name stack past their limit

The game compares the data file behind a status, not its name. Some heroes have one file for their light attack and another for their ultimate.

**Examples.**
- **Welt:** his light attack slows by 30% and his ultimate slows by 30%. Both show as "SPD-". Together they slow by 60%: a boss with speed 90 drops to 36, and its wait grows from 111 to 278.
- **Kafka:** Shock is limited to 3 stacks. Three from her light or heavy attack plus one from her ultimate make 4, so about 87 damage a turn instead of 65.
- **Acheron:** her light attack twice and her ultimate once lower defence by 39% (12 + 12 + 15). Both parts are called Crimson Knot.

- **Where:** `matches()` in `game/content_types/status_effect.gd:44`. The files are in `content/statuses/`: `placeholder_speed_down` and `welt_gravity_slow`, `kafka_shock` and `kafka_shock_all`, `acheron_knot` and `acheron_knot_all`.
- **How sure:** the behaviour is proved. Whether you want it is a guess: the code notes say different statuses add up, but not whether these pairs are meant to be different.
- **What the player notices:** two identical labels on one enemy, and Welt slowing a boss far more than either move promises.
- **Smallest fix:** give a status an optional "counts as" name in its data and compare that. If you like the stacking, only give each pair two different names.
- **Changes a core rule:** yes, and it changes how strong these heroes are.
- **Tests:** `test_statuses.gd` and `test_welt_slow.gd` cover stacking and Welt's slow. I saw none that puts both files of one pair on the same enemy.

### 5. Damage over time ticks once too often when an ultimate delays an enemy's turn

**Example.** An enemy carries one Shock with 2 turns left. Its turn starts and Shock hurts it for 22. Before it acts, your ultimate removes its last shield layer, so its turn is pushed back and someone else goes first. When its turn comes again, Shock hurts it again. Only now does the first turn count as used. It ticks once more next turn: 3 ticks from a 2-turn status, 66 damage instead of 44.

- **Where:** `_delay_current()` in `game/combat/battle_sim.gd:1070`. It prevents this only when the same enemy is still next in line.
- **How sure:** proved.
- **What the player notices:** almost nothing, about 22 extra damage per stack, in the player's favour. It needs Kafka, shield layers and good timing.
- **Smallest fix:** remember that this enemy already had its ticks for the delayed turn, and skip them once.
- **Changes a core rule:** no. The glossary says once per turn of its own.
- **Tests:** `test_stun_speed_layers.gd` and `test_attributes.gd` cover the delay, but not together with damage over time.

### 6. Being hit gives energy for every hit, not for every attack

**Example.** Energy is what fills the ultimate. Being hit gives 10. The two-hit basic attack in `content/moves/aml_minion02_basic.tres` gives your hero 20, while the one-hit `aml_minion03_basic` gives 10. A hit that a shield takes completely also gives 10. Ultimates cost about 101 to 115, so one two-hit attack is nearly a fifth of one.

- **Where:** `deal_damage()` in `game/combat/effect_context.gd:186`.
- **How sure:** the behaviour is proved. The documents can be read both ways: `docs/specs/01-demo.md` says "Energy comes from the move, not from each hit. Getting hit still gives energy", while the note beside the setting in `balance_config.gd` says "each time it takes a hit".
- **What the player notices:** ultimates fill faster against enemies with quick, many-hit attacks.
- **Smallest fix:** none if you like it; then correct the spec. Otherwise give the energy once per attack. My pick is to keep it, because the current balance was set with it.
- **Changes a core rule:** yes.
- **Tests:** `test_damage.gd:137` checks a single hit, so it cannot show the difference.

## Faults that are asleep today

These cannot happen with the heroes and enemies now in the run. They will bite when something new is added.

### 7. A one-turn stun can cost an enemy two turns

A stun makes a fighter lose its turn. **Example:** an enemy's turn starts, and before it acts your ultimate stuns it for 1 turn. It loses this turn. The rules don't count down a status on the turn it was given, so the stun is still there next turn, and it loses that one too.

- **Where:** `_count_down_statuses()` in `game/combat/battle_sim.gd:1086`, together with `_resolve_enemy_turn()` at line 762.
- **How sure:** proved. **Asleep because** no hero has a stun yet.
- **Smallest fix:** when a turn is lost to a stun, always count that stun down.
- **Changes a core rule:** no. **Tests:** `test_stun_speed_layers.gd` stuns only before the holder's turn.

### 8. A boss that is both broken and stunned loses two turns

**Example:** you break the Tyrant's charge, which costs it one turn, and it also has a 1-turn stun. The first turn is lost to the stun. The broken charge is still remembered, so the second turn is lost as well.

- **Where:** `game/combat/battle_sim.gd:764` checks the stun first and leaves before line 834 can clear the broken charge.
- **How sure:** proved. **Asleep because** no hero has a stun.
- **Smallest fix:** clear a broken charge when a stunned turn is skipped.
- **Changes a core rule:** maybe. You could want both penalties. My pick is one lost turn.
- **Tests:** none; `tools/check_boss.gd` has no stun in it.

### 9. The rules let a stunned hero swap places

A stunned hero may not attack, but the rules still say yes to trading places with a back-row hero. Only the screen prevents it, by skipping the hero's turn at once.

- **Where:** `can_swap()` in `game/combat/battle_sim.gd:222`. Compare `can_use()` at line 267, which does ask about stuns.
- **How sure:** proved. **Asleep because** the screen covers it, and the only stun is on an enemy outside the run.
- **Smallest fix:** add the stun question to `can_swap()`.
- **Changes a core rule:** no; the glossary says a stun loses the turn. **Tests:** `test_back_row.gd` covers swaps, never with a stun.

### 10. The first fighter of a new wave misses its healing or damage for that turn

In a fight of several waves, heroes keep their statuses. The first fighter to act in the new wave gets no tick, yet the status still counts one turn down. **Example:** a 2-turn heal gives only one heal.

- **Where:** `adopt_party()` at `game/combat/battle_sim.gd:150` and `start()` at line 337. Neither runs the start-of-turn ticks.
- **How sure:** proved. **Asleep because** the only fight that keeps statuses is the golden battle (Alice, Archer, Welt, Madara), and none of them has a heal or damage over time.
- **Smallest fix:** run the ticks in `start()`.
- **Changes a core rule:** no. **Tests:** `test_fixed_encounter.gd:90` checks that statuses are kept in wave two, not that they tick.

### 11. A supporter wastes a full bar when enemies are still waiting to enter

A supporter fills a bar and then fires a skill for free. If your attack kills everyone standing while more enemies wait outside, the skill fires at nobody and the bar is spent. The new enemies walk in a moment later.

- **Where:** `_fire_support()` in `game/combat/battle_sim.gd:745`.
- **How sure:** proved, and written down as intended in `battle_event.gd`. **Asleep because** only Liora, Orrin and Tamsin have such skills, and they are not in the run.
- **Smallest fix:** keep the bar full until there is a target. My pick is to do that before those heroes are released.
- **Changes a core rule:** yes. **Tests:** `test_support_zone.gd:76` expects the bar to be spent, so that test must change too.

### 12. The turn-order strip ignores one setting

A setting can make back-row heroes wait longer after they help. The strip showing who acts next does not use it. **Example:** set to 1.5, a hero with speed 100 really waits 150, but the strip shows 100.

- **Where:** `preview_turns()` in `game/combat/battle_sim.gd:242`. The setting is `assist_turn_delay_multiplier`.
- **How sure:** proved. **Asleep because** the setting is 1.0 today.
- **Smallest fix:** multiply by the setting for back-row heroes.
- **Changes a core rule:** no. **Tests:** `test_turn_order.gd` checks the strip, but never touches this setting.

### 13. Four places where the rules trust the screen

The rules should refuse a wrong request themselves. All four are proved by reading, and the screen or the data avoids each one today.

- **The same turn move can be queued twice.** If the hero is up again straight away, the leftover move plays by itself. `queue_move()`, `game/combat/battle_sim.gd:347`. Fix: refuse a second turn action from the same hero.
- **Changing the target of something that is not a move crashes.** A swap or an enemy turn has no move to check. `retarget_next()`, line 405. Fix: refuse when there is no move.
- **An ultimate that costs skill points could be used without them.** It would play and take the pool to 0. `can_ultimate()`, line 315. No ultimate costs skill points today. Fix: add the same check that normal moves have.
- **A move that only gives a status can be paid for and do nothing** if its target died while it waited in the queue. `resolve_next()`, line 421. The screen picks the target only when the ultimate's turn comes. Fix: check the target again before paying.

**Changes a core rule:** no. **Tests:** they send valid requests, or refusals the rules already handle.

## Checked and fine

- **Turn order:** ties go to your team first, then by position. Defeated fighters are skipped. Speed statuses shorten or lengthen the current wait correctly. Heroes who swap in and enemies who enter get a fresh wait.
- **Skill points and energy:** both stay between 0 and their maximum. A move pays and earns once, however many hits it has. An ultimate does not use up the turn.
- **Damage:** the steps run in the order the attributes plan gives. Damage is never below 0 and a defeated fighter is never hit again.
- **Statuses:** they end on time in normal play, are removed on defeat, and a shield takes damage over time first.
- **A stunned hero can still fire an ultimate.** This was suspected in `test-gaps.md`. It is done on purpose: the note at the top of the stun's code says so. Whether you like it is already a question in the work list (`T6`).
- **Taunt** (forcing enemies to aim at one fighter) limits who can be picked. When a target dies halfway through a move, the remaining hits go to a random enemy and ignore taunt. That is also written as intended.
- **End of a fight:** killing the last enemy with damage over time wins. Waiting enemies enter properly. Two heroes falling one after the other can both be replaced.
- **Extra turns** from breaking a charge cannot chain past the limit.
- **Gameplay numbers in code:** a search of `game/combat/` found none outside the lines marked as agreed exceptions.

## Ready rows for the work list

| Item | State | Model | Notes |
|---|---|---|---|
| BR1 Damage over time counts toward breaking a boss's charge and starts its next phase at once | READY | Opus | Faults 1 and 2 in `docs/research/2026-12-31/battle-rules-bug-hunt.md`; one place in `battle_sim.gd`; add a test for each |
| BR2 A status ticks once per turn, also when an ultimate delays that turn | READY | Opus | Fault 5, same page; small; after BR1 (same function) |
| BR3 A one-turn stun costs one turn, and a stunned hero cannot swap | READY | Opus | Faults 7 and 9, same page; must be done before any hero gets a stun |
| BR4 The rules refuse wrong requests themselves | READY | Opus | Fault 13, four small checks, same page |
| BR5 First fighter of a new wave gets its healing and damage over time; turn strip uses the assist delay setting | READY | Opus | Faults 10 and 12, same page |
| BR6 Should two slows, Shocks or Knots with the same name add up? | FOR OWNER | Opus | Fault 4, same page. Pick: no, they share one limit. Until answered they keep adding up |
| BR7 Should a boss's speed-up also shorten the wait it is already in? | FOR OWNER | Opus | Fault 3, same page. Pick: yes. Until answered nothing changes |
| BR8 Energy for each hit taken, or for each attack taken? | FOR OWNER | Opus | Fault 6, same page. Pick: keep each hit and correct the spec. Until answered nothing changes |
| BR9 Should a supporter keep a full bar when nobody is there to hit? | FOR OWNER | Opus | Fault 11, same page. Pick: yes, before Liora, Orrin or Tamsin are released |
| BR10 Should a boss that is broken and stunned lose one turn or two? | FOR OWNER | Opus | Fault 8, same page. Pick: one. Only matters once a hero has a stun |

## What I could not check

- **I ran nothing.** The PC had no memory free, so no fault has been seen happening in the game. Each fix should start with a test that fails.
- **How often the faults happen.** I used the heroes' and bosses' starting numbers. In the run, levels, weapons and boss health change them.
- **Test coverage outside the battle tests.** I read the battle rule tests in full and only searched the others, so a test elsewhere may touch one of these areas.
- **The screen as a whole.** I read only the parts of `game/battle/battle.gd` that pass requests to the rules or show boss charges, ticks and skipped turns.
