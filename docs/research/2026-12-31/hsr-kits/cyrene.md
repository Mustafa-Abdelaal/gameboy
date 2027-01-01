# Cyrene (`cyrene`): kit plan

The cheerful, mysterious girl of memories from Amphoreus, joined by her companion Demiurge.

## Words used here

- **Basic attack:** the free front-row move that earns a skill point.
- **Light / heavy:** the two stronger moves you pick instead of the basic; a light is quick with many hits, a heavy is usually one big hit.
- **Ultimate:** the hero's showpiece move (5 to 8 seconds on screen), usable once the energy bar is full.
- **SP (skill points):** a pool the whole squad shares; the basic adds 1, a light or heavy spends 1.
- **Energy:** each hero's own bar; moves fill it and the ultimate spends it.
- **Multiplier (x):** damage as a share of attack, so 1.5x with 150 attack is 225 before defense.
- **Status:** a timed effect on someone, such as attack up; it lasts a number of that unit's own turns.
- **Front row / back row:** front-row heroes take turns now; back-row heroes wait behind and can swap in.
- **Support buff:** a small permanent boost a hero gives the squad from the separate support place, where they never take turns.
- **Summon:** a separate creature or machine that fights beside the hero.
- **Counter:** a hero's own points, filled by things that happen in the fight, that power something when full.

## Role and row

Support (buffs the squad and fills their ultimates). Likes the back row or the support place.

## Real Star Rail kit

Star Rail calls its one in-between move the **skill**. The **talent** is an always-on extra, and the **technique** is a trick used before a fight starts (our game has nothing like it, so it is left out).

- **Basic, Lo, Hope Takes Flight!:** one Ice hit for 50% of her maximum health, and builds Recollection, her own counter.
- **Skill, Bloom, Elysium of Beyond:** a zone for 2 turns: every ally hit does 24% extra "true damage" (damage that defense can't reduce).
- **Ultimate, Verse, Vow:** summons Demiurge (who hits all enemies), fires every teammate's ultimate, and switches her to a stronger basic. Once per fight.
- **Talent, Hearts Gather as One:** allies' actions fill her Recollection; 24 points unlock the ultimate, which uses no energy.
- **Technique, Peace at West Wind's End:** stops nearby enemies and makes allies stronger while walking around.

## Our version

| Slot | Name | What it does | SP / energy | Damage |
|---|---|---|---|---|
| Basic | Lo, Hope Takes Flight! | One bright spark | +1 / +22 | 1.0x, 1 hit |
| Light | Minuet of Blooms and Plumes | A quick shower of petals on one enemy | -1 / +29 | 1.3x, 4 hits |
| Heavy | Bloom, Elysium of Beyond | A blessed field: all allies attack +0.2 for 2 turns (`cyrene_elysium`) | -1 / +29 | none |
| Ultimate | Verse, Vow | Demiurge appears: hits all enemies, every ally +25 energy, squad +2 SP | costs 120, +5 back | 1.7x all, 1 hit |

**Support only:** support buff "Remembrance" (name made up), squad attack +0.10, permanent. No follow-up. The content check will warn that her light and heavy differ in damage; that is expected for a helper.

## First numbers

Health 900, attack 135, defense 55, speed 102, max energy 120. Element ice, class caster, combat type magical, weapon class catalyst. Set `pending_roster = true` (not in the run yet).

## Animation clips

To be matched at import. Check whether Demiurge's model comes with the export (not checked).

## What our rules can't do yet

| Missing | Simplest stand-in |
|---|---|
| Summon | Demiurge is shown only in the ultimate. |
| Own counter | Normal energy. |
| Firing allies' ultimates | Give them energy instead. |
| True damage / "deals more damage" (queue row C1a) | Attack up. Once built, the heavy gives damage dealt +0.24. |
| Stronger moves for a few turns; once per fight; damage from max health | Leave out. |
