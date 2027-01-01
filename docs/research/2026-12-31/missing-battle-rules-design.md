# The battle rules the new heroes are missing, and how to add them

> **Read this first**
> 1. The arriving heroes all work without these rules, but most of them only imitate their real kit. Four new rules fix most of that: "deals or takes more damage", critical-hit buffs, a hero's own counter, and follow-up attacks.
> 2. You answered the four questions on 31 December. The answers are in the table just below. Follow-up attacks are built (`docs/plans/follow-ups-and-back-row.md`).
> 3. My order: the two damage rules first (small, and they change no fight until a hero uses them), then the counter, then follow-up attacks. Seven smaller rules come after.

## What was decided?

| Question | Your answer (31 December) |
|---|---|
| When several heroes make an enemy "take more damage", do the bonuses add up? | Yes, they add up |
| May heroes raise the chance and the strength of critical hits? | Yes, both |
| When does a hero's own counter go back to its start? | At the start of every new fight |
| When does a free follow-up attack happen, and how often? | Right away, before the next turn. No limit; one can't trigger itself |

Each is explained in its own section, with the other options. The seven smaller rules have one question each, further down. They can wait.

## What words do I need?

- **Rules part:** the code that works out a fight without drawing anything. Its name is `BattleSim`.
- **Event:** a note the rules part sends to the screen, such as "Feixiao hit the boss for 205". The screen plays the notes in order.
- **Status:** a lasting effect on someone, such as attack up. It has a small icon and lasts some turns.
- **Share:** a part of something, written as a number. 0.2 means 20%.
- **Stand-in:** what a hero uses today in place of the real rule.
- **Data file:** a `.tres` file in `content/` that holds the numbers. All numbers below go there, none in the code.
- **Content check:** `tools/validate_content.gd`, which reads every data file and complains about mistakes.
- **Balance bot:** `tools/balance_sim.gd`, a program that plays many fights by itself so we can compare heroes.
- **Star Rail:** Honkai: Star Rail, the game our combat is inspired by.

File and line numbers are from a clean copy of main at commit `e33fd7b1`. They will drift as people work.

## Can you show me with one real fight?

Bronya, Black Swan, Feixiao and Himeko fight the boss Cocolia (defense 40). Feixiao has 158 attack. Her heavy move, Waraxe, deals 1.56 times her attack.
I leave out shield layers, class and type bonuses, and the bonus against a broken enemy.

**Today:** 158 x 1.56 = 246. The boss's defense takes off a sixth, so the hit does **205**.

| What we add | How | Feixiao's hit |
|---|---|---|
| Black Swan's ultimate, as it is today | Boss defense down 20%, from 40 to 32 | **212** (+3%) |
| Rule 1: her real ultimate | Boss takes 25% more damage | **257** (+25%) |
| Rule 2: that same hit is a critical hit | Times 1.5 | **385** |
| Rules 3 and 4: the hit also breaks the boss's shield | Himeko's counter goes from 2 to 3, it is full, and she attacks for free with Victory Rush (155 attack x 1.3) | about **210** more, from Himeko |

The first two lines show why the first rule matters. **Defense down is a weak stand-in.** Our enemies have 20 to 80 defense, so taking away 20% of it adds only 2% to 6% damage.

---

# The four big rules

## 1. "Deals more damage" and "takes more damage"

### What is it?
A status that changes damage directly. In Star Rail, Black Swan's ultimate makes every enemy take 25% more damage for two turns. The whole squad's hits get bigger.

### What do we have today?
- Attack, defense or speed up or down: `game/content_types/stat_change_effect.gd:7`.
- A shield can cut the damage its holder takes: `game/combat/combatant.gd:296`. Nothing raises it.
- All of a hit's damage is worked out in one place: `deal_damage`, `game/combat/effect_context.gd:146`.

### What is the smallest way to build it?
- **Data:** in `StatChangeEffect`, add `DAMAGE_DEALT` and `DAMAGE_TAKEN` to the end of the `Stat` list. The end matters, because files save the position in the list. The existing `share` field holds the number, `duration` the turns, `max_stacks` the copies. Black Swan's `blackswan_epiphany` becomes `DAMAGE_TAKEN`, share 0.25.
- **Rules:** add up the shares x stacks for each side, never below zero in total. In `deal_damage`, multiply by (1 + attacker's "deals") x (1 + target's "takes"), next to the class and type bonus (line 163).
- **Damage each turn** (burn, shock): the attacker's "deals" is fixed when the status lands, as attack is today. The target's "takes" is read at each tick (`battle_sim.gd:1124`).
- **Events:** none new. `STATUS_APPLIED` already covers it.
- **What you see:** two new status icons, "damage dealt" and "damage taken", with the arrow that stat changes already have. A short text pops up, such as "Takes +25%". The damage numbers themselves are bigger.
- **Screen files that need the new kinds:** `status_icons.gd:8` and `:42` (a list of three that would fail on a fourth), two pictures in `assets/ui/status/` listed in `content/ui/status_icons.tres`, `effects_player.gd:1390` (it would show anything unknown as defense), `support_text.gd:52`.
- **Content check:** share is not 0 and is above -1. The check at `content_validator.gd:990` assumes "plus is good". For `DAMAGE_TAKEN` plus is bad, so that check must flip.
- **Tests:** add to `tests/unit/combat/test_damage.gd` and `test_statuses.gd`: +25% taken gives 257 in the fight above; two statuses add up; the two sides multiply; damage each turn follows both; it runs out on time; a fight without the status gives the same numbers as before.

### Who gets better?

| Hero | Uses until then |
|---|---|
| Black Swan | Enemy defense -20% (`blackswan_epiphany`) |
| Anaxa | Enemy defense -20% (`anaxa_sublimation`) |
| Boothill | Enemy defense -25% (`boothill_standoff`) |
| Rin | Enemy defense -20% (`rin_exposed`) |
| Blade, second version | Enemy defense -30% (`mortenax_balefire`) |
| Bronya | Ally attack +30% (`bronya_order`) |
| Blade | Own attack +25% (`ren_hellscape`) |
| Cyrene | Squad attack +20% (`cyrene_elysium`) |
| Feixiao | Own attack +20% (`feixiao_hunt`) |
| Himeko, Nova form | Squad attack +20% (`himekonova_semaphore`) |
| Himeko | Nothing. Hers belongs to an opening trick from before the fight, which our game doesn't have |

Anaxa's real bonus only counts against enemies with five weaknesses. That condition is not in this design.

### Your decision: when two heroes give the same kind of bonus, what happens?
- **A. They add up.** 25% and 20% make 45%. Pairing two helpers pays off, and the sum is easy to follow. Star Rail does this.
- **B. Only the strongest counts.** Safest for balance, but the second helper feels useless.
- **C. Each one multiplies the last.** 25% and 20% make 50%. Big teams of helpers get out of hand quickly.

**Answered: A.** "Deals more" and "takes more" still multiply each other, as in Star Rail.

### How big is it, and what could it break?
**Small.** No existing fight changes until a hero's data uses it. When we swap the stand-ins, heroes with "defense down" get much stronger: from about +3% to about +25% for the whole squad. So swap a few at a time and run the balance bot. The run's fights get easier for squads with these helpers.

## 2. Critical-hit buffs

### What is it?
A **critical hit** is a lucky hit that does more damage. In Star Rail, Bronya's ultimate makes the whole squad's critical hits stronger.

### What do we have today?
- Critical hits exist. Every hit rolls: 10% chance, 1.5 times the damage (`content/balance/balance.tres`, used in `effect_context.gd:149-154`).
- A hero can have its own numbers (`character_data.gd:33`). Only Dax does: 35% chance, 2.2 times.
- The screen already makes a critical hit look bigger.
- Nothing can raise either number during a fight.

### What is the smallest way to build it?
- **Data:** two more entries at the end of the same `Stat` list: `CRIT_CHANCE` and `CRIT_DAMAGE`. Here the share is added as points: 10% chance and +0.2 gives 30%.
- **Rules:** add two helpers in `combatant.gd` beside `effective_attack()`. `deal_damage` reads them. Chance stays between 0 and 1, and the multiplier never goes below 1. Keep exactly one dice roll per hit, so old fights with a fixed seed (the start number that makes the dice repeat) stay the same.
- **Events:** none new.
- **What you see:** two new icons, a text such as "Crit chance +20%", and more of the big hits we already show.
- **Content check:** a chance share is between -1 and 1 and not 0. A damage share is not 0.
- **Tests:** 100% chance always gives a critical hit; +0.5 damage turns 1.5 into 2.0; the buff runs out; moves marked "can't crit" still can't; the same seed gives the same fight when no one has the buff.

### Who gets better?

| Hero | Uses until then |
|---|---|
| Jingliu | Own attack +12%, up to twice |
| Bronya | Squad attack +35% (`bronya_march`) |
| Fu Xuan | Squad defense +15% (`fuxuan_matrix`) |
| Himeko, Nova form | Squad attack +20% |
| Blade, second version | Own attack +30% (`mortenax_fury`) |
| Silver Wolf, second version | Own speed +30% (`silverwolf999_godmode`) |
| Rin | Nothing |

### Your decision: may heroes raise critical hits?
- **A. Yes, both the chance and the strength.** You can build a squad around big lucky hits. This is what these seven heroes do.
- **B. Only the chance.** Simpler, but Bronya's real ultimate still won't fit.
- **C. No.** Heroes keep attack up instead. Fights stay easier to predict.

**Answered: A.** With numbers: today critical hits add 5% damage on average (10% of the hits do 50% more). With +20% chance they add 15%.

### How big is it, and what could it break?
**Small**, and best done by the same helper straight after rule 1, because it touches the same lines. Risk: Dax starts at 35% and 2.2 times, so he gains far more from a crit helper than anyone else. The balance bot ignores critical hits when it picks a move, so it will undervalue these heroes.

## 3. A hero's own counter

### What is it?
A small number that belongs to one hero. It goes up when certain things happen, and when it is full something special happens. (It counts things. It has nothing to do with hitting back.)

In Star Rail, Himeko gains one point each time an enemy's shield breaks. At three points she attacks for free. Feixiao gains points when teammates attack, and those points pay for her ultimate instead of energy.

### What do we have today?
- **Supporters** have almost exactly this: a bar that fills from hits, moves used, damage or defeated enemies, then fires by itself. See `move_data.gd:14` and `:47-51`, `battle_sim.gd:697-759`, and the ring on the support card.
- Heroes who fight have only energy. Acheron's real ultimate fills when enemies get bad statuses, so today she uses extra energy gain in its place.

### What is the smallest way to build it?
- **Data:** a new class `HeroCounter` (`game/content_types/hero_counter.gd`), and a list `counters` in `character_data.gd`. A list, because Feixiao needs two.

| Field | Meaning | Himeko, as an example |
|---|---|---|
| `id`, `display_name`, `icon`, `color` | What it is called and looks like | "Charge" |
| `triggers` | What fills it, and the points each time: a list of `KitTrigger`, the class follow-up attacks use | An enemy's shield broke, 1 point |
| `start`, `needed`, `maximum` | Points at the start, to be full, and the most it can hold | 1, 3, 3 |
| `when_full` | What it powers | Ultimate or effects |
| `effects` | For `when_full` = effects: what lands on the hero | empty |
| `shown` | Whether the player sees it | yes |

- **What can fill it (the events in `KitTrigger`; the last one still has to be added there):** a teammate attacked; she used her light, heavy or ultimate; she was hurt by an attack; an enemy's shield broke; skill points changed; an enemy was defeated; a bad status landed on an enemy.
- **What it can power (`when_full`):** `ULTIMATE` (it replaces energy), `EFFECTS` (puts statuses on the hero). Not follow-up attacks: those hold their own points.
- **Rules:** after each move, read that move's events and add points, as `_charge_supporters` does. An attack counts **once, however many hits it has**. Otherwise one five-hit attack would fill Blade's counter in one go. Hits from supporters fill nothing. Points over the maximum are lost.
- **For `ULTIMATE`:** `can_ultimate` (`battle_sim.gd:315`) checks the counter instead of energy, and `_execute_move` spends it. Such a hero gets no use from energy gifts, so say that in the description.
- **Events:** one new one, `COUNTER_CHANGED` (who, which counter, how much, new value). It also needs a place in `game/battle/ultimate_pace.gd:29`, so points gained during an ultimate show after it.
- **What you see:** small dots on the hero's card (three dots for Himeko), or a number when the maximum is above six. Dots light up with a "+1". If it powers the ultimate, it fills the round ultimate button on the card in place of energy. Hovering shows the name and what fills it.
- **Content check:** the points of each trigger and `needed` above 0; `start` and `needed` not above `maximum`; a name and icon if shown; at most one counter that powers the ultimate, and then the ultimate costs 0 energy; `effects` filled in only when they are used.
- **Tests:** a new `tests/unit/combat/test_hero_counter.gd`: each source adds the right points; a five-hit attack counts once; it stops at the maximum; it pays for the ultimate; supporters don't fill it; it resets in a new fight and stays between the waves of one fight.

### Who gets better?

| Hero | What the counter would do | Uses until then |
|---|---|---|
| Himeko | Shield breaks, then a free attack | Victory Rush is her light move |
| Feixiao | Teammates' attacks, then her ultimate | Normal energy, 108 |
| Blade | Hurt five times, then a free attack on everyone | His ultimate heals him |
| Jingliu | Uses her light twice, then a stronger state | Attack +12%, up to twice |
| Rin | Skill points changed, then many jewel hits | Nothing |
| Cyrene | Teammates' actions, then her ultimate | Normal energy |
| Blade, second version | Teammates' attacks, then free skills | Nothing |
| Boothill | Wins a duel, then stronger shots | Nothing |
| Jing Yuan | His moves add hits to his lightning spirit | His light move plays the spirit, 5 hits |
| Silver Wolf, second version | A meter that raises critical chance | Speed +30% |
| Himeko, Nova form | "Source Energy" for her craft | Nothing |
| Acheron (already in the game) | Bad statuses on enemies, then her ultimate | Extra energy gain |

The kit page doesn't say what fills the counters of the last two arriving heroes in the table. Look that up before writing their data.

### Your decision: when does the counter go back to its start?
- **A. At the start of every new fight.** Every fight starts the same, so it is easy to understand. A fight with several waves keeps it between the waves, as energy does there.
- **B. It is kept through the whole run.** You can save up for the boss, but you may waste time in easy fights just to fill it.
- **C. At the start of every wave.** Slow counters, such as Blade's, would almost never fill.

**Answered: A.** A defeated hero's counter also goes back to its start.

### How big is it, and what could it break?
**Medium:** one job for the rules, one for the hero card. Nothing changes for heroes without a counter. Feixiao and Acheron would get their ultimates at a different pace, so both need new numbers. Counters filled by teammates' attacks fill faster with four fast heroes than with two.

## 4. Follow-up attacks

### What is it?
A free attack that happens by itself. It costs no turn, no skill points and no click. In Star Rail, Himeko's Victory Rush hits by itself after three shield breaks, even on someone else's turn.

**Careful with the name.** A hero who breaks a boss's big attack gets an **extra turn**. That is a different thing. Its notice now says **"Extra turn!"** (`content/presentation/vfx.tres`).

### What do we have today?
- The extra turn described above (`battle_sim.gd:879` and `:1037`).
- Supporters attack by themselves when their bar is full (`_fire_support`, `battle_sim.gd:745`). This is the pattern to copy.
- Our rule for actions waiting in line already leaves room for follow-ups, but says their rules are not decided (`docs/adr/0005-actions-resolve-through-a-queue.md`).

### What is the smallest way to build it?
The trigger is always a full counter (rule 3). "After every teammate's attack" is just a hidden counter that needs 1 point. So one trigger covers most cases.

- **Data:** built as described in `docs/plans/follow-ups-and-back-row.md`, section "The data". A follow-up holds its own points, so it doesn't need the counter of rule 3.
- **Rules:** one new function runs the waiting follow-ups, in slot order. Call it at the start of `_finish_turn` and right after an ultimate's `_execute_move` in `resolve_next`. The hero must be alive, in the front row and not stunned. It aims at the enemy last attacked (`_auto_target`). It uses the hero's full counter. With no enemy left it doesn't fire, and the counter stays full.
- **Against endless loops:** a chain is a row of follow-ups that set each other off. A follow-up collects no points and doesn't fire inside a chain it is already part of.
- **Events:** a new `FOLLOW_UP_ATTACK` (who, move, target), then the normal move events.
- **What you see:** a short "Follow-up!" by the hero's name, the counter empties, and the hero plays the attack. `animation_resolver.gd:67` needs a line for the new kind. A hero without its own animation for it borrows the light move's.
- **Content check:** a hero with a counter that powers a follow-up has the move, and the reverse. The move is of the right kind, costs no skill points or energy, and does damage. The limit is at least 1.
- **Tests:** a new `tests/unit/combat/test_follow_up_attack.gd`: fires when full; costs nothing; happens before the next turn starts; fires on an enemy's turn; can't trigger itself; two heroes can't set each other off forever; doesn't fire when stunned, defeated or in the back row; killing the last enemy wins the fight. The existing extra-turn check, `tools/check_boss.gd`, must still pass.

**Two traps for the builder**
- An enemy whose shield is broken by a follow-up **during its own turn** would lose the delay it should get: `_lose_layer` adds the delay, then `_end_turn` (`battle_sim.gd:1036`) writes over it. Pass a longer wait there.
- A follow-up must not earn the extra turn. It won't, if it runs after `_turn_mover` is cleared (line 442).

### Who gets better?

| Hero | Uses until then |
|---|---|
| Himeko | Victory Rush is her light move (1.3 times, 4 hits) |
| Feixiao | Thunderhunt is her light move, plus own attack +20% |
| Blade | His ultimate heals him |
| Blade, second version | Nothing |
| Himeko, Nova form | Nothing |
| Anaxa | Nothing. He repeats his skill only against enemies with five weaknesses, so he also needs that condition |
| Rin | Nothing. Hers is a joint attack with Archer, which needs a rule for two heroes at once |

So this design fully serves the first five. Kafka, already in the game, is also missing her real follow-up.

### Your decision: when does the free attack happen?
- **A. Right away, before the next turn starts.** You see the cause and the result together: the shield breaks, Himeko attacks. Supporters already work this way.
- **B. At the back of the line of waiting actions.** This is what our glossary says today. But the next fighter's turn has already begun by then, so the free attack looks late and unconnected.

**Answered: right away (A).** The decision is written down in `docs/adr/0007-follow-up-attacks-and-normal-back-row-moves.md`.

### Your decision: how often?
- **A. Once per hero per turn, and it never sets off another.** Fights stay readable and can't loop.
- **B. As often as the counter fills.** Exciting, but fights get long and one squad could dominate.

**Answered: no limit.** A follow-up fires as often as its points allow, but it can't trigger itself, also not through another hero's follow-up. Follow-up hits fill the supporters' bars, as ultimates do.

### How big is it, and what could it break?
**Medium**, after the counter. It is the riskiest of the four, because it adds an action in the middle of the turn order. Free hits also break shields and charge supporters faster, so fights get shorter. Every follow-up adds seconds to watch. The bot will play these attacks, but won't plan for them.

---

# The seven smaller rules

Each is needed by five or more heroes. None blocks the four above. "Heroes" counts the 17 from Star Rail plus the 7 from Naruto Storm.

## 5. A stronger state that lasts a few turns (8 heroes)

- **What it is:** the hero's moves change for a while, then change back. In Star Rail, Blade's skill gives him a stronger basic attack for three turns.
- **Today:** `transform_effect.gd` changes the moves for the rest of the fight. Shirou uses it.
- **Data:** a new status, `ChangedStateEffect`, with the normal `duration`. It uses the `changed_` moves heroes can already have (`character_data.gd:39-57`).
- **Rules:** when it lands, call `transform()`. When it ends, a new `revert()` in `combatant.gd:190` gives the normal moves back and keeps the weapon's extra move. An ultimate already waiting in line must be looked up again.
- **Events and screen:** `TRANSFORMED` exists. Add `TRANSFORM_ENDED`. An icon counts the turns, the move buttons change, and the hero's look changes back.
- **Content check:** the hero has at least one changed move; it isn't used together with the permanent version.
- **Tests:** in `test_transform.gd`: ends on time, the weapon move stays, using it again adds time.
- **Heroes and stand-ins:** Jingliu, Blade, Boothill, Blade's second version, Mecha-Naruto (attack up, or defense down on the enemy); Silver Wolf's second version (speed up); Cyrene (squad attack up); Minato (squad speed up).
- **Decision:** count (A) the hero's turns, or (B) uses of the new move? **My pick: A**, like every other status.
- **Size: medium.** Could break Shirou, whose change must stay permanent.

## 6. Moving a turn forward or back (7 heroes)

- **What it is:** Bronya's skill makes a teammate act at once. Others push an enemy's turn later.
- **Today:** breaking a shield pushes a turn back 25% (`effect_context.gd:217`). Speed changes shift the order a little.
- **Data:** a new `TurnShiftEffect` with a `share`: -1 is "act next", 0.3 is "30% of a normal wait later". Enemies get `turn_push_resist`, from 0 to 1.
- **Rules:** change the target's `action_value` (its wait) by the share, never below 0. Skip the hero who is acting now, because the end of the turn writes over their wait. So "act again yourself" (Jingliu, Silver Wolf's second version) needs a small extra step in `_end_turn`.
- **Events and screen:** `TURN_SHIFTED`. The face slides along the turn-order strip, with "Acts next!" or "Delayed".
- **Content check:** share between -1 and 1 and not 0; resist between 0 and 1.
- **Tests:** in `test_turn_order.gd`: a pulled hero acts next, the preview strip agrees, a resisting boss moves less.
- **Heroes and stand-ins:** Bronya, Minato (speed up); Jingliu, Iruka (attack up); Boothill, Kushina (enemy speed down); Silver Wolf's second version (own speed up).
- **Decision:** can bosses be pushed back (A) fully, (B) by half, or (C) not at all? **My pick: B.** With A, a squad could keep a boss from ever acting.
- **Size: small to medium.** Two heroes who pull each other forward could act forever, so test that pair.

## 7. Random or bouncing hits (5 heroes, and Welt)

- **What it is:** each hit picks its own enemy. Welt's own description already says his bounce "is not built yet".
- **Today:** hits go to a random enemy only when the chosen one dies (`effect_context.gd:54`).
- **Data:** a new target choice, `RANDOM_ENEMY`, at the end of the list in `effect_data.gd:11`.
- **Rules:** `begin_hit` picks one living enemy per hit, so damage and status land on the same one. Dice are rolled only for moves that use this, so other fights don't change. `_affected` (`battle_sim.gd:602`) lists all living enemies.
- **Events and screen:** none new; each hit already says whom it hit. Moves need an animation that works on changing targets.
- **Content check:** only on per-hit effects of a move that has hits.
- **Tests:** in `test_damage.gd`: same seed gives the same targets; never a dead enemy; one enemy left takes every hit.
- **Heroes and stand-ins:** Anaxa, Jing Yuan, Himeko's Nova form, Rin, Silver Wolf's second version. All hit one enemy or all enemies today.
- **Decision:** (A) every hit random, or (B) the first hit on the enemy you picked and the rest random? **My pick: B**, when the move asks you to pick. You keep some control.
- **Size: small.** The bot must learn it.

## 8. Hitting the neighbours too, called "blast" (5 heroes)

- **What it is:** the picked enemy takes the full hit, and the enemies on either side take less.
- **Today:** "splash" stands in: one damage line on the picked enemy and one on all enemies.
- **Data:** a new target choice, `NEIGHBOURS`, with its own damage line. Example: 1.0 on the picked enemy, 0.4 on the neighbours.
- **Rules:** living enemies whose `slot` (place in the row) is one lower or higher. It still counts when the first line of that hit kills the middle enemy. An empty place is not skipped.
- **Events and screen:** none new. The neighbours need a fainter aim mark while you choose.
- **Content check:** the move picks an enemy and also has a damage line on it.
- **Tests:** in `test_damage.gd`: middle, edge, a gap in the row, the middle one dying.
- **Heroes and stand-ins:** Himeko, Jingliu, Blade, Black Swan, Jing Yuan. They use splash, or hit one or all enemies.
- **Decision:** (A) real neighbours, or (B) keep splash? **My pick: A.** Where you aim starts to matter. Splash also takes two shield layers per hit from the picked enemy, and blast fixes that.
- **Size: small.** These heroes get weaker against five enemies, so check their numbers.

## 9. Paying HP, and damage that grows with HP (5 heroes)

- **What it is:** Blade spends his own HP to attack, and hits harder the more HP he has.
- **Today:** damage uses attack only (`damage_effect.gd`). Heals can already use max HP (`heal_effect.gd`).
- **Data:** `scale_with` (attack or own max HP) in `DamageEffect`, and a new `HpCostEffect` with a `share` of max HP.
- **Rules:** the cost ignores defense and shields, and gives no energy.
- **Events and screen:** a new `HP_PAID`, so the hero doesn't flinch as if hit. The HP bar drops with a dark red number.
- **Content check:** share between 0 and 1. Warn when a max-HP multiplier looks like an attack one: 1.0 times max HP is about six times too strong.
- **Tests:** in `test_damage.gd`: damage follows max HP; the cost stops at 1 HP.
- **Heroes and stand-ins:** Jingliu, Blade, Cyrene, Fu Xuan, Blade's second version. All use attack, and none pay HP.
- **Decision:** can paying HP defeat the hero? (A) No, it stops at 1 HP. (B) Yes. **My pick: A**, as in Star Rail.
- **Size: small.** Weapons and run upgrades that raise HP would also raise these heroes' damage. Blade's "damage from HP already lost" is not included.

## 10. Adding or ignoring a weakness (5 heroes)

- **What it is:** Silver Wolf gives an enemy a new weak element. Feixiao breaks shields whatever the weakness.
- **Today:** weaknesses are fixed per enemy (`enemy_data.gd:24`). Only hits of a weak element take shield layers (`effect_context.gd:104`).
- **Data:** a new status, `WeaknessEffect`, with an `element`; and a yes/no `ignores_weakness` in `move_data.gd`.
- **Rules:** a new `effective_weaknesses()` in `combatant.gd`, used by `hits_weakness`. The preview of layers you would take then follows by itself.
- **Events and screen:** none new. The added element appears in the enemy's weakness row with a coloured edge. Three places read the fixed list today: `target_plate.gd:99`, `boss_hud.gd:74`, `unit_status.gd:35`.
- **Content check:** the element exists; the status is marked bad.
- **Tests:** in `test_stun_speed_layers.gd` and `test_layers_preview.gd`: an added weakness takes layers, runs out, and shows in the preview.
- **Heroes and stand-ins:** Silver Wolf, Anaxa, Boothill (defense down on the enemy); Feixiao, Himeko's Nova form (nothing).
- **Decision:** (A) build both, or (B) only adding? **My pick: A.** It also helps Boothill: his element, earth, is a weakness of only one enemy in the game.
- **Size: small.** Shields break sooner, so shielded bosses get easier.

## 11. Summoned helpers that act by themselves (5 heroes)

- **What it is:** Jing Yuan's lightning spirit has its own place in the turn order and attacks by itself.
- **Today:** only bosses can call in others (`battle_sim.gd:940`).
- **Data:** a new `SummonData` (name, model, speed, one move, number of turns), and a `SummonEffect` that calls it.
- **Rules:** the summon gets turns, uses its owner's attack, has no HP and can't be hit. It leaves when its owner falls.
- **Events and screen:** `SUMMON_ENTERED` and `SUMMON_LEFT`; a face on the turn-order strip; a model beside the hero.
- **Content check:** speed above 0, a valid move, at most one summon per hero.
- **Tests:** a new `test_summon.gd`: takes turns, can't be targeted, leaves with its owner, and doesn't stop defeat when all heroes are down.
- **Heroes and stand-ins:** Cyrene, Jing Yuan, Himeko's Nova form, Hashirama, Jiraiya. The creature is part of a normal move, or is left out.
- **Decision:** (A) the creature is only part of a move's animation, with no new rule; (B) it takes its own turns but has no HP; (C) it is a full fighter with HP. **My pick: A for now, B later** starting with Jing Yuan. A is also the first of the three summoner levels you described on 24 December.
- **Size: large,** mostly because of the models and the screen.

## What did you leave out?
Rules that fewer than five heroes need: a chance for a status to fail (3 heroes), extra damage against a marked or burning enemy (3), dodging (2), surviving a killing blow (2), and a few that only one hero uses.

---

# How do we build it?

## In what order, and why?
1. **Damage dealt and taken**, then **critical hits.** Small, same lines of code, and the most heroes gain.
2. **Teach the balance bot** about both, before heroes switch to them. Today the bot only adds up multipliers, so it can't show whether a hero became too strong. Its "run" and "endless" modes also never use ultimates.
3. **Switch the stand-ins** in the hero data, a few at a time.
4. **The counter**, with Feixiao and Acheron as the first two users.
5. **Follow-up attacks**, with Himeko first. They need the counter.
6. **Blast and random hits** together, then **weakness**, **paying HP**, **moving turns** and the **timed state**. Small ones first.
7. **Summons** last, or never if the animation-only version is enough.

For the demo due tonight, start only the two damage rules, and only if you approve them in time. The counter and follow-ups change how turns flow and need time to be played.

## What can be done side by side?
- **Only one helper at a time in the battle rules.** Nearly every rule here changes `battle_sim.gd`, `effect_context.gd` or `combatant.gd`.
- **At the same time, a second helper can** draw icons, write hero data for a rule that is already in, or teach the bot.
- **The screen part** of the counter and of follow-ups can start as soon as the new event names are in main. That is shared code too, so only one helper there as well.

Each rules job also adds its new words to `CONTEXT.md`. The follow-up job adds a decision record in `docs/adr/`.

## Queue rows to add

I found no rows starting with C in `docs/queue.md`, so C1 and up are free. (Four rows there mention "Finding C1" to "Finding C5". Those are findings on the rule-sweep page, not queue rows.) Opus is the stronger model, kept for shared battle code. Sonnet does data and simple work. "Page" means this page.

| Item | State | Model | Needs |
|---|---|---|---|
| C1 "Deals more" and "takes more" damage status: rules, icons, content check, tests (page, section 1) | FOR OWNER | Opus | Your yes on adding bonuses up |
| C2 Critical-hit buffs, same helper as C1 (page, section 2) | FOR OWNER | Opus | Your yes on critical buffs; after C1 |
| C3 Balance bot counts damage shares and critical hits when it picks a move | FOR OWNER | Sonnet | After C2 |
| C4 Swap the stand-ins in the hero data for the real statuses, with a bot run before and after | FOR OWNER | Sonnet | After C3; each hero's data in main |
| C5 A hero's own counter: rules, content check, tests; Feixiao and Acheron use it (page, section 3) | FOR OWNER | Opus | Your answer on when it resets; after C2 |
| C6 The counter on the hero card and the ultimate button | FOR OWNER | Opus | The event from C5 in main |
| C7 Follow-up attacks: rules, content check, tests, decision record (page, section 4) | Built by `docs/plans/follow-ups-and-back-row.md` | Opus | |
| C8 Follow-up attacks on screen, and the boss notice becomes "Extra turn!" | Built by `docs/plans/follow-ups-and-back-row.md` | Opus | |
| C9 Counters and follow-ups in the data of Blade, Blade's second version and Kafka (Himeko's is built by `docs/plans/follow-ups-and-back-row.md`) | FOR OWNER | Sonnet | |
| C10 Blast and random hits; Welt's bounce (page, sections 7 and 8) | FOR OWNER | Opus | Your yes; after C7 |
| C11 Adding and ignoring a weakness (page, section 10) | FOR OWNER | Opus | Your yes; after C10 |
| C12 Paying HP and damage from max HP (page, section 9) | FOR OWNER | Opus | Your yes; after C11 |
| C13 Moving a turn forward or back (page, section 6) | FOR OWNER | Opus | Your answer on bosses; after C12 |
| C14 A stronger state that lasts some turns (page, section 5) | FOR OWNER | Opus | Your yes; after C13 |
| C15 Summons with their own turns (page, section 11) | LOCKED | Opus | Your choice of summon type; after C14 |

## What was not checked?
- I only read code and pages. No test, content check or balance bot was run, so every "what it could break" is my judgement from reading.
- The Star Rail facts come from the kit page (`star-rail-kit-specs.md`) and from memory. Check a hero's real numbers before writing its data.

**Bottom line:** say yes to the two damage rules and most of the arriving Star Rail heroes get their real bonuses instead of stand-ins; the counter and follow-up attacks come next, and they are what make Himeko, Feixiao and Blade play like themselves.
