# Anaxa (`anaxa`): kit plan

A blunt, brilliant scholar of Amphoreus with an eyepatch and a gun, who takes enemies apart by studying them.

## Words used here

- **Basic attack:** the free front-row move that earns a skill point.
- **Light / heavy:** the two stronger moves you pick instead of the basic; a light is quick with many hits, a heavy is usually one big hit.
- **Ultimate:** the hero's showpiece move (5 to 8 seconds on screen), usable once the energy bar is full.
- **SP (skill points):** a pool the whole squad shares; the basic adds 1, a light or heavy spends 1.
- **Energy:** each hero's own bar; moves fill it and the ultimate spends it.
- **Multiplier (x):** damage as a share of attack, so 1.5x with 150 attack is 225 before defense.
- **Status:** a timed effect on someone, such as attack up; it lasts a number of that unit's own turns.
- **Front row / back row:** front-row heroes take turns now; back-row heroes wait behind and can swap in.
- **Weakness and break:** hits of an enemy's weak element strip its shield layers, and at zero it is pushed back and takes more damage.
- **Counter:** a hero's own points, filled by things that happen in the fight, that power something when full.
- **Follow-up attack:** a free hit that fires by itself straight after the action that triggered it.

## Role and row

Damage that also strips defense. Front row.

## Real Star Rail kit

Star Rail calls its one in-between move the **skill**. The **talent** is an always-on extra, and the **technique** is a trick used before a fight starts (our game has nothing like it, so it is left out).

- **Basic, Pain, Brews Truth:** one Wind hit, 100%.
- **Skill, Fractal, Exiles Fallacy:** 70% on one enemy, then 4 more 70% hits bouncing to random enemies.
- **Ultimate, Sprouting Life Sculpts Earth:** 160% to all enemies and gives them every kind of weakness.
- **Talent, Tetrad Wisdom Reigns Thrice:** every hit adds a random weakness for 3 turns. Enemies with 5 kinds take 30% more from him, and his skill fires again on them for free.
- **Technique, Prism of the Pupil:** frightens nearby enemies so they flee; attacking one starts the fight with a weakness hit.

## Our version

| Slot | Name | What it does | SP / energy | Damage |
|---|---|---|---|---|
| Basic | Pain, Brews Truth | One shot | +1 / +22 | 1.0x, 1 hit |
| Light | Fractal, Exiles Fallacy | Five fast ricochet shots on one enemy | -1 / +29 | 1.56x, 5 hits |
| Heavy | Qualitative Disclosure | One blast that exposes every enemy | -1 / +29 | 1.56x all, 1 hit |
| Ultimate | Sprouting Life Sculpts Earth | The whole enemy side laid bare: defense -0.2 for 2 turns (`anaxa_sublimation`) | costs 115, +5 back | 1.7x all, 2 hits |

Now: no extra move. Later, with counters and follow-ups: **Disclosure** counter, +1 per hit he lands, full at 10, then a free follow-up of the light move's ricochet at half damage; it spends those points and keeps the rest. No back-row or support move.

## First numbers

Health 870, attack 155, defense 48, speed 101, max energy 120. Element wind, class caster, combat type magical, weapon class gun. Set `pending_roster = true` (not in the run yet).

## Animation clips

To be matched at import.

## What our rules can't do yet

| Missing | Simplest stand-in |
|---|---|
| Adding weaknesses | Defense down on the ultimate. |
| Random bouncing hits | All five on the picked enemy. |
| Own counter and follow-ups (queue row H56) | Leave the extra out. |
| "Deals more damage" to marked enemies only | Leave out. |
