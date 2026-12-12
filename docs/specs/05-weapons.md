# Spec 05: weapons (rules, data and UI built; real models still to do)

> **Read this first.** The rules and data are built (2026-12-12): weapon data and content, the bag, drops, merging, equipping, the item shop, battle effects and the run save. UI built (2026-12-12): the equip screen (Weapons button in the hub), the item shop screen, the fourth battle button for the signature move, and a placeholder weapon shape in the hero's right hand (hub board and battle). Real weapon models are not made yet. Placeholder numbers are in `content/run/run.tres` (weapon group) and `content/weapons/`. Open question defaults used: question 1 (weapons drawn at random by rarity weight, no limited stock), question 2 (a merged character keeps the weapon of its board copy, else of its first copy; the other copies' weapons go back to the bag). Details for builders: `docs/architecture.md`, "Weapons".

## The idea in one paragraph

Every character has a **weapon class** (sword, gun, catalyst and so on). A character can equip any weapon of their class. Each weapon is the **signature weapon of exactly one character**: that character gets a signature skill from it, on top of their normal skills. The other characters of the same class only get the weapon's normal effect. A character from a different class can still equip it, but only gets its stats. The character's model holds the weapon in the fight. Every won node drops a weapon, and the item shop sells extra copies, so the run has a second puzzle: matching the weapons you find with the characters you have.

## Words used here

| Word | Meaning |
|---|---|
| Weapon class | A group of weapons, such as sword or gun. Each character belongs to one class. |
| Signature weapon | The one weapon that belongs to one character and unlocks their extra skill. |
| Normal effect | A passive effect (for example "+10% crit") that any wielder of the same class gets. |
| Rank | Merging three copies of the same weapon makes a higher-rank weapon, like characters (spec 04). |

## What a weapon has

- A class, a rarity and a rank.
- Flat stat bonuses (for example attack, HP, speed). Everyone who equips it gets these.
- A normal effect. Only same-class wielders get it.
- Optionally a signature owner and a signature skill. Only that owner gets the skill.

## Where weapons come from

1. Each node you win drops one random weapon into your weapon bag.
2. Duplicates merge: three copies of the same weapon at the same rank become one of the next rank.
3. The item shop sells extra copies. It is a special shop inside some reward nodes (spec 04): a separate screen you visit at that node, gone when you leave it.
4. Reward nodes raise the chance of higher-rarity weapons.

## Decided (owner, 2026-12-12)

- **Classes:** sword, gun, catalyst, shield and spear, with the character mapping below (my first guess, the owner said "sure").
- **Signature skill:** an extra move the character can pick next to their basic, light, heavy and ultimate. It gets its own special animation.
- **One weapon per character.**

## Class of each existing character

| Class | Characters |
|---|---|
| Sword | Kael Ashbrand, Vexa Ro, Brann Oakhollow |
| Gun | Dax Ravel, Zephyra Quill, Kiana |
| Catalyst | Liora Fen, Mora Thistle, Orrin Vale |
| Shield and spear | Garrow Thane, Tamsin Vale |

## Open questions (defaults are used until the owner answers)

1. How many weapons exist and how are they drawn? Default: weapons are drawn at random using rarity weights in content, with no fixed pool of copies.
2. What happens to a weapon when its holder merges up? Default: the weapon stays equipped on the merged character.

## The model holding the weapon

Each weapon needs a 3D mesh and a bone on the model to attach to (the hand). The first version uses simple placeholder shapes (a stick for a sword, a box for a gun). This comes last, after weapons work in the rules.

## Built so far, and guesses made

- Any hero can hold any weapon; the class decides only the normal effect. Signature move and normal effects need the owner or the class.
- Drops come from won fight and boss nodes (not reward nodes), 1 each. Selling a weapon works any time; buying and refreshing work only while you are inside an item shop (a reward node that has one).
- Weapon stats and normal effect strength both use the rank multiplier list (`weapon_rank_multipliers`). The normal effect is a status that lasts the whole fight.
- A full bag: a drop that does not fit is lost; weapons returned by a merged or sold hero are always kept (the bag may then be over its cap).
- Normal-effect statuses are small placeholder files `content/statuses/weapon_*.tres`.

## Build order (after the owner answers)

1. Weapon data type and content files; class on each character.
2. Weapon bag, equip, merge and drops in the run state and save.
3. Stat bonuses, normal effects and signature skills in the battle simulation.
4. Item shop and reward-node access.
5. Equip screen in the hub; the model holding the weapon. DONE (placeholder shapes; item shop screen and the signature battle button too).
