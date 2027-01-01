# Gouenji Shuuya (`gouenji`): kit plan

The star striker from Inazuma Eleven, a football anime and game series (Axel Blaze in English). His shots are made of fire.

## Words used here

- **Basic attack:** the free front-row move that earns a skill point.
- **Light / heavy:** the two stronger moves you pick instead of the basic; a light is quick with many hits, a heavy is usually one big hit.
- **Ultimate:** the hero's showpiece move (5 to 8 seconds on screen), usable once the energy bar is full.
- **SP (skill points):** a pool the whole squad shares; the basic adds 1, a light or heavy spends 1.
- **Energy:** each hero's own bar; moves fill it and the ultimate spends it.
- **Multiplier (x):** damage as a share of attack, so 1.5x with 150 attack is 225 before defense.
- **Status:** a timed effect on someone; it lasts a number of that unit's own turns.
- **Burn:** a status that hurts the enemy at the start of each of its turns, ignoring defense.
- **Front row / back row:** front-row heroes take turns now; back-row heroes wait behind and can swap in.
- **Hissatsu:** the series' word for a named special move.
- **Clip:** one named animation.

## Role and row

Fire damage against one enemy at a time, with burns that pile up. Front row.

## Real kit from the series

- **Fire Tornado:** he lifts the ball, leaps and spins in the air with flames wrapped around his legs, then fire gathers on his left foot and he volleys the burning ball down. Orange-red, with a trail of fire behind the ball.
- **Bakunetsu Storm** (blazing storm): a whirl of fire forms behind him and turns into a giant demon made of flames (a "majin"). It lifts him up, he spins as in Fire Tornado and kicks much harder.
- **Bakunetsu Screw** (blazing screw): he spins upright in mid-air, throwing off ribbons of fire, and kicks so the ball drills forward in a spiral of flame. It is a later, stronger shot than Storm.

## Our version

| Slot | Name | What it does | SP / energy | Damage |
|---|---|---|---|---|
| Basic | Flame Shot | A quick kick that sends a burning ball at one enemy | +1 / +22 | 0.95x, 1 hit |
| Light | Bakunetsu Screw | The spinning ball drills into one enemy | -1 / +29 | 1.5x, 5 hits (the last twice as big) |
| Heavy | Fire Tornado | One spinning volley on one enemy; it burns for 2 turns (`gouenji_burn`, each turn 0.15x attack) | -1 / +29 | 1.7x, 1 hit |
| Ultimate | Bakunetsu Storm | The fire majin throws him up for one huge shot on one enemy; it burns (`gouenji_burn`) and his attack rises 20% for 3 turns (`gouenji_ace`) | costs 115, +5 back | 3.0x, 1 hit |

`gouenji_burn` and `gouenji_ace` pile up with no limit (set `max_stacks = 99`), so a long fight makes him very hot. "Flame Shot" is our own name for a plain kick.

Screw sits in the light slot even though the series treats it as the stronger shot, because a drilling ball is the one that naturally hits many times. Storm gets the ultimate because the fire majin makes the best scene. The other choice was Screw as the ultimate.

No passive, follow-up, support-place or special back-row move; in the back row he uses a normal move from the table.

## First numbers

Health 880, attack 160, defense 55, speed 107, max energy 120. Element fire, class archer (he attacks from range), combat type physical, weapon class gun (he shoots), tag "footballer" (new: one line in `content/balance/balance.tres`). Set `pending_roster = true` (not in the run yet).

## Clips to borrow

**He has no clips of his own.** The roster says `axel_blaze.glb` is a body with 35 bones and no moves, and 17.4 units tall, so it must be shrunk. I did not open it. It needs a bone map (a table matching its bone names to ours) before borrowed clips fit. Kicks sit in the shared "Stock" clips that Jotaro, Kenshiro and Naruto (The Last) already have. Nobody watched any of them for this plan; they are picked by name.

| Use | Borrow from | Still to make |
|---|---|---|
| Idle, hit, defeat | Mydei's shared clips, as Kenshiro and Jotaro do | A footballer's stance with a foot on the ball |
| Basic | `Stock_Kicking`, or `Stock_Mma_Kick` | Lining the foot up with the ball |
| Light | `Stock_Chapa_Giratoria` or `Stock_Martelo_2` (spinning kicks), or Naruto (The Last)'s own `Light` run of punches and kicks as a guide | The upright mid-air spin |
| Heavy | `Stock_Flip_Kick` or `Stock_Flying_Kick` | The spinning climb and left-foot volley; this is his signature, so hand-made is likely |
| Ultimate | The heavy's clip as the second half | Being lifted by the fire majin, then the big kick |

**Always to make:**

- **The football:** a small ball model that sits at his feet, flies to the enemy and comes back or reappears.
- **The fire:** flames round his legs, the trail behind the ball and the burst on impact. Madara's fire effects may be a starting point.
- **The fire majin:** nothing for it was seen in his folder. A column of flame is the stand-in until a figure is found or built. Endou's majin is a different, golden one, so it should not be passed off as this.

## Needs a new rule

| Missing | Simplest stand-in that works today | What the full version would need |
|---|---|---|
| A shot that runs through a line of enemies | It hits the one picked enemy | A rule for which enemies stand in a line |
| Combined shots with a teammate | None; his four moves are all solo | A two-hero move rule |

## Sources

- Opened: [MyAnimeList feature on Inazuma Eleven characters](https://myanimelist.net/featured/240/A_Look_at_the_Characters_of_Inazuma_Eleven) (Fire Tornado, Bakunetsu Storm, Bakunetsu Screw).
- Seen only as web search summaries: the Inazuma Eleven wiki pages [Fire Tornado](https://inazuma-eleven.fandom.com/wiki/Fire_Tornado), [Bakunetsu Storm](https://inazuma-eleven.fandom.com/wiki/Bakunetsu_Storm), [Bakunetsu Screw](https://inazuma-eleven.fandom.com/wiki/Bakunetsu_Screw) and [Inazuma 1gou](https://inazuma-eleven.fandom.com/wiki/Inazuma_1gou).
- The site of those wiki pages refused the fetch. No anime or game footage was watched. The colour of the flames and the lift by the foot are partly from general knowledge of the series.

## Open points

- **Check the looks against the anime** before anyone animates, above all Fire Tornado's spin and which foot kicks.
- **Screw as light, Storm as ultimate** (my pick), or swap them and give the light a run of juggling kicks instead?
- **Team-up with Endou (idea only):** *Inazuma 1gou*, where the keeper and the striker pool their power into one shot. It needs a rule for a two-hero move, which the game does not have. *Fire Tornado DD*, a double volley with a second fire striker, would need the same rule and another hero.
