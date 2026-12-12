# Spec 05: weapons (draft, waiting for the owner)

> **Read this first.** The owner's weapon idea. Nothing is built yet. The owner decided the classes, the signature skill and one weapon per character (2026-12-12, see "Decided"). Two small questions are still open. Next step: build once spec 04 (hub and shops) is in.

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
3. The item shop sells extra copies. It is only open after some reward nodes (spec 04).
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

## Build order (after the owner answers)

1. Weapon data type and content files; class on each character.
2. Weapon bag, equip, merge and drops in the run state and save.
3. Stat bonuses, normal effects and signature skills in the battle simulation.
4. Item shop and reward-node access.
5. Equip screen in the hub; the model holding the weapon.
