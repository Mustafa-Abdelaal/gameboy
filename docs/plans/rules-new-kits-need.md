# Which missing battle rules should be built first?

> **23:19: Train and Madara are now counted, and the build order did not change.**
>
> **Read this first.** Build "deals or takes more damage" first (17 wanted heroes use it), then "scales from health or defense" and
> "a hero's own counter". No hero is stuck: every kit plan has a simpler stand-in, so a new rule makes a hero truer, not possible.

## What do the words mean?

- **Kit:** a hero's four moves (basic, light, heavy, ultimate) and their numbers. The ultimate is the big move that needs a full energy bar.
- **Battle rule:** something the fight code knows how to do. A kit can only use rules that exist.
- **Status:** a timed effect sitting on one fighter, such as "attack up for 2 turns".
- **Stand-in:** a simpler rule a kit plan uses until the real one exists.
- **Wanted:** marked "want" in `docs/roster.md`. 56 kit plans were read: 51 are for wanted heroes, 5 for "yeah sure" ones (Blade,
  Gintoki, Kenshiro, Mash, Sonic). The counts below are wanted heroes only. Blade is noted as "+Blade".
- **Size:** small = a little data plus a few lines of rules. Medium = a new piece of the rules. Large = a new system that touches many places.

## Which rules are missing?

One hero usually appears in several rows, because most need more than one rule.

| Missing rule, in one sentence | Kits | Wanted heroes | Already there in part? | Size |
|---|---|---|---|---|
| **Deals or takes more damage:** a status that raises the damage someone does or suffers. | 18 | 17: Train, Bronya, Cyrene, Rin, Himeko Nova, Anaxa, Minato, Arlecchino, Candace, Furina, Mavuika, Nahida, Navia, Neuvillette, Skirk, Xiao, Zhongli (+Blade) | Only attack and defense changes, `game/content_types/stat_change_effect.gd` | Small |
| **Hero's own counter:** a number only that hero builds up and spends. | 17 | 16: Train, Anaxa, Cyrene, Rin, Jing Yuan, Himeko Nova, Silver Wolf 2nd, Alhaitham, Arlecchino, Cyno, Furina, Mavuika, Navia, Skirk, Varka, Yae Miko (+Blade) | Stacking statuses fake it | Medium |
| **Elements that react:** two elements mixing for an extra effect, borrowed elements, team element bonuses. | 12 | 12: Albedo, Alhaitham, Anastasya, Bennett, Candace, Cyno, Klee, Nahida, Navia, Neuvillette, Skirk, Varka | Moves have elements and enemies have weaknesses, `game/combat/README.md` | Large |
| **Follow-up attack:** a free extra attack that fires when something happens, such as being hit. | 12 | 11: Anaxa, Rin, Jing Yuan, Himeko Nova, Jolyne, Silver Wolf 2nd, Alhaitham, Anastasya, Candace, Cyno, Tartaglia (+Blade) | No. Full plan in `docs/plans/follow-ups-and-back-row.md` | Medium to large |
| **Changed moves for a while, or two stances:** the hero's moves change for some turns, or the player switches sides. | 13 | 12: Train, Cyrene, Silver Wolf 2nd, Cyno, Mavuika, Skirk, Tartaglia, Varka, Xiao, Anastasya, Furina, Arlecchino (+Blade) | Yes, but it lasts the whole battle, `game/content_types/transform_effect.gd` | Medium |
| **Lasting field:** something left on the battlefield that acts again each turn. | 8 | 8: Albedo, Bennett, Klee, Mavuika, Nahida, Navia, Zhongli, Anastasya | Damage and healing over time | Medium |
| **Random effects:** a move picks a target, a bonus or a second hit by chance. | 8 | 8: Silver Wolf 1st, Anaxa, Rin, Jing Yuan, Himeko Nova, Silver Wolf 2nd, Klee, Yuji | Dice exist for lucky hits only | Small to medium |
| **Scales from health or defense:** damage, shields or heals grow with the user's own maximum health or defense, not attack. | 8 | 7: Cyrene, Fu Xuan, Albedo, Bennett, Candace, Neuvillette, Zhongli (+Blade) | Heals and shields can use attack or the target's health, `game/content_types/heal_effect.gd` | Small |
| **Summon:** a helper creature that takes its own turns. | 6 | 6: Cyrene, Jing Yuan, Himeko Nova, Hashirama, Furina, Yae Miko | Only bosses call helpers, `game/combat/battle_sim.gd` | Large |
| **"Only if":** a move does something different below half health, on a burning enemy, and so on. | 6 | 6: Fu Xuan, Lancer, Albedo, Bennett, Sasuke, Sukuna | No | Small each, medium together |
| **Dodge or cancel a hit:** the next attack does nothing. | 6 | 6: Lancer, Berserker, Endou, Gojo, Minato, Sasuke | Shields soak damage, `game/content_types/shield_effect.gd` | Small to medium |
| **Raise critical hits:** a critical hit is a lucky hit that does extra damage; this raises its chance or strength for some turns. | 5 | 5: Bronya, Muramasa, Berserker, Anastasya, Silver Wolf 2nd | Lucky hits exist with a fixed value per hero, `game/combat/effect_context.gd` | Small |
| **Act sooner or again:** move someone's next turn forward or back, or give several actions in a row. | 5 | 5: Train, Bronya, Minato, Silver Wolf 2nd, DIO | Speed changes move turns a little | Small to medium |
| **Pay health:** a move costs the user's own health. | 4 | 3: Furina, Neuvillette, Xiao (+Blade) | No | Small |
| **Hit neighbours or a line:** only the enemies next to the target. | 4 | 3: Jing Yuan, Neuvillette, Gouenji (+Blade) | One or all only | Medium |
| **One-offs, two or three heroes each:** survive a killing blow (Lancer, Berserker); take allies' damage (Fu Xuan, Endou); strip buffs and ignore defense (Muramasa, Toji); add a weakness (Silver Wolf 1st, Anaxa, Train); two-hero moves (Gouenji, Rin); always-on extra (Fu Xuan, Berserker). | | | Taunt exists; run weapons already give always-on statuses (`innate_statuses`) | Small to large |

Smaller single-hero wishes: instant death (Lancer), a healing-debt bar and heal block (Arlecchino), firing allies' ultimates
(Cyrene), sealing allies (Anastasya), swapping places (Sasuke), and for Train: a real duel (only two fighters can force and hurt each other), extra shield wear and
break damage (damage that comes from breaking an enemy's guard), stacks kept into the next fight, and lucky hits raised by a stat the game
lacks. Train's "when an enemy dies or breaks" trigger is counted as part of his counter, not as a follow-up attack.

**Already built, so not missing:** healing over time, taunt (enemies must hit you), shields for the whole team, several shields on one
hero, less damage under a shield, speed up and down, stun, healing from damage dealt, giving energy to the team, a permanent move change.

## In what order should we build them?

Ranked by wanted heroes per amount of work. The sizes are estimates, so close scores (2nd and 3rd) could swap.
Before changing any rule, record today's fights so we can see nothing else changed (queue row C0 in `docs/queue.md`).

1. **Deals or takes more damage** (17 heroes, small).
2. **Scales from health or defense** (7, small).
3. **Hero's own counter** (16, medium).
4. **Raise critical hits** (5, small). The queue already has it right after rule 1.
5. **Changed moves for a while** (12, medium).

Follow-up attacks (11) come next. They already have a full plan and are the most visible, so the owner may want them sooner. Build the
counter's "when something happens" part from that plan, so follow-ups reuse it. Elements, summons and fields are large: leave them last.

### 1. Deals or takes more damage

- **Data:** no new type. Two new entries at the end of the stat list in `game/content_types/stat_change_effect.gd`.
- **Hook:** `deal_damage` in `game/combat/effect_context.gd`, plus the damage-over-time tick in `_start_of_turn_ticks` in
  `game/combat/battle_sim.gd`. Exact lines: `docs/research/2026-12-31/battle-rules-build-plan-first-two.md`.
- **Tests:** more taken, more dealt, two bonuses add up, it runs out, ticks respect it. The list is in that same page.
- **First proof:** Bronya (swap her attack-up stand-in for "deals more"), then Rin (swap defense down for "takes more").

### 2. Scales from health or defense

- **Data:** a "scale with" choice on `game/content_types/damage_effect.gd`, and "user's max health" and "user's defense" added at the
  end of the lists in `heal_effect.gd` and `shield_effect.gd`.
- **Hook:** `apply` in the effect files. No place in `battle_sim.gd` should need to change. The content check needs the new choices.
- **Tests:** one per source for damage, heal and shield; a buff to that stat raises the result; old kits give the same numbers.
- **First proof:** Fu Xuan. Zhongli and Albedo need the rule too, but cannot appear on screen yet.

### 3. Hero's own counter

- **Data:** a new type, `game/content_types/hero_counter.gd`: a name, a start value, what adds to it (the trigger type from the
  follow-ups plan) and a move effect that reads or spends it. No maximum, because nothing that stacks is capped.
- **Hook:** next to `_charge_supporters`, called from `_execute_move` in `battle_sim.gd`. `adopt_party` carries it between waves.
- **Tests:** it gains from the right events only, can be spent, resets each fight, is kept between waves, same result on a replay.
- **First proof:** Rin's gem count (rises when skill points change; skill points are the move-paying pool the team shares).

### 4. Raise critical hits

- **Data:** two more stats in `stat_change_effect.gd`: chance and strength. Needs rule 1 first.
- **Hook:** the lucky-hit dice roll in `deal_damage`, `game/combat/effect_context.gd`.
- **Tests:** chance up makes more lucky hits, strength up makes them bigger, both add up and run out.
- **First proof:** Bronya's ultimate.

### 5. Changed moves for a while

- **Data:** a number of turns on `game/content_types/transform_effect.gd` (0 keeps today's "rest of the battle"). Stances that the
  player flips and "three uses" are extra options, not covered by a turn count.
- **Hook:** `transform` in `game/combat/combatant.gd` plus a way back, counted down with `_count_down_statuses` in `battle_sim.gd`.
- **Tests:** moves and ultimate change and change back on time, across a wave, after defeat; old heroes are unaffected.
- **First proof:** Tartaglia (switches weapons for a few turns). The rule can be tested before his model arrives.

## Which heroes need no new rule at all?

"No rule needed" still needs a model (the 3D figure) and animations (its movements). Blockers are from `docs/plans/hero-build-order.md`.

**Not playable yet, and the plan says no new rule**

- **Kurama:** kit already in `content/characters/kurama.tres`; on hold, no animations.
- **Raiden Shogun:** waits for the tool that converts Genshin animations (queue row H10).
- **La Signora:** on hold, no animations.

**Already playable:** Kiana, Raiden Mei, Jotaro, Shirou, Madara, Gintoki, Kenshiro, Mash, Sonic. What their plans still ask for is
mostly looks. Madara's plan (`docs/plans/madara-moves.md`, "Rules this kit needs") confirms that he needs none.

**Can be built today with stand-ins** (the plans for other games and shows, and the Honkai: Star Rail ones)

| Hero | What is still lacking apart from rules |
|---|---|
| Train | Being built: his body is made from another model; Boothill's animations can be exported |
| Minato, Hashirama | Nothing blocking: model and animations are ready |
| Silver Wolf 1st | Already being built |
| Bronya, Fu Xuan, Rin, Jing Yuan, Himeko Nova, Anaxa, Cyrene | Their animation folders are empty; export them again |
| Silver Wolf 2nd | Export from the game |
| Lancer | Export again, plus spear animations borrowed from Dan Heng |
| Jolyne, DIO | Wait for the Josuke test of the JoJo files; DIO has no road roller model |
| Gojo | Needs a bone map (which bone is which) and has missing textures (skin pictures) |
| Yuji, Sukuna | Show the owner pictures of the model first |
| Toji | Model and three weapons not checked |
| Endou, Gouenji, Berserker | No animations |
| Sasuke | No body model |
| Muramasa | The model found is poor |

All 19 Genshin heroes also wait for the animation converter and the name list (queue rows H10 and H55), whatever rules exist.
## Which kits cheat around a missing rule?

Correct these when the rule exists. "Left out" means the plan simply drops that part.

| When this exists | Fix these kits (today's stand-in) |
|---|---|
| Deals or takes more | Bronya, Cyrene, Himeko Nova, Mavuika, Navia, Neuvillette, Xiao (attack up); Train, Rin, Zhongli (defense down); Nahida (ally attack up); Anaxa, Minato (left out); Skirk (piling attack boost); Arlecchino (higher base attack); Candace, Furina (team attack up); Blade (attack up) |
| Health or defense scaling | Cyrene (left out), Fu Xuan, Albedo, Neuvillette, Blade (use attack); Bennett, Candace, Zhongli (use each ally's health) |
| Counter | Rin, Anaxa, Himeko Nova, Varka (left out); Cyrene, Mavuika, Skirk (plain energy); Alhaitham, Navia, Silver Wolf 2nd (piling attack boost); Jing Yuan (light move only); Yae Miko (always three bolts); Train (every heavy adds attack up) |
| Critical hits | Bronya, Berserker (left out); Muramasa, Anastasya (attack up) |
| Timed changed moves | Cyno, Silver Wolf 2nd (lasts the whole battle or folded into the ultimate); Xiao, Varka, Blade (just attack up); Skirk, Tartaglia, Mavuika (no real switch); Train (the stronger basic is simply his light) |
| Follow-ups | Alhaitham, Cyno (extra hits inside one move); Jolyne, Candace, Silver Wolf 2nd (left out); Tartaglia (damage over time); Blade (a heal) |
| Field or summon | Albedo, Klee, Nahida, Furina, Yae Miko, Anastasya, Mavuika (damage over time or team attack up); Zhongli, Navia (all hits at once); Bennett (statuses on everyone); Hashirama (one heavy hit); Cyrene, Himeko Nova (shown only inside moves) |
| Dodge or cancel | Lancer (defense up), Endou, Gojo (shield), Sasuke, Minato (high speed) |
| Act sooner or again | Bronya, Minato, Silver Wolf 2nd (speed up); DIO (stuns every enemy instead of stopping time); Train (the duel shot ends the turn; speed down instead of pushing the turn back) |
| "Only if" | Fu Xuan (heal tied to ultimate), Lancer (flat attack), Sukuna (move usable any time) |
| Ignore or strip defences | Toji, Muramasa (defense down, or left out) |
| Add a weakness | Silver Wolf 1st, Anaxa (defense down); Train (wind as a second element) |

## What could not be worked out?

- How much each missing piece matters to a hero's feel. The plans do not rank them.
- Some "only if", random and field wishes could share one rule or need two or three. The sizes are guesses until someone designs them.
- The hero count says who **uses** a rule, not who is finished by it.
