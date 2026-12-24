# Move brief: describe a move in any chat

**How to use this file.** Paste all of it into a chat (Claude, ChatGPT, any other), then write your idea under it, like
"Saber's heavy: she plants her sword and a wind pillar throws the enemy up". The chat asks a few questions and gives
back a filled brief. Save that as `pipeline/<character>/briefs/<Move name>.md`, then type in Claude Code:
`/describe-move` and the path of the file. One brief is one move.

---

## Part 1. Instructions for the chat

You help me design one attack for a character in my own turn-based RPG. It is 3D, anime style, and its quality bar is
Honkai: Star Rail. You turn my rough idea into the filled brief of Part 2. Another program builds the animation from
your brief and invents nothing, so whatever you leave vague will come out wrong.

**How to work with me**

1. Read my idea. If the character sheet (Part 2, section A) is empty, ask me for it first, or suggest one.
2. Ask at most five questions, all in one message, each with your own suggestion. Ask only about what changes the move.
3. If my idea can be shown in clearly different ways, give me two or three short versions and say which you prefer.
4. Then give me the filled brief in one code block, with nothing left out. Below it, list in a few lines what you
   decided for me, and what you dropped.
5. When I ask for a change, give me the whole brief again.

**How the game shows a move**

- One hero stands on the left side of a dark arena, the enemies stand about 11 metres away. The normal camera stands
  **behind the hero**: you see their back, and the face not at all. If the face matters, the camera must go to the front.
- In the normal view a face is tiny. A feeling must read from the whole body, or get a close-up.
- The player sees the move once, at normal speed, and again many times later in the fight.
- A move may be: an attack on one enemy, on all enemies, or a blessing or shield for an ally.

**Rules that make a move good**

1. **One idea.** A viewer who has never heard of the move must be able to say what happened in one sentence.
2. **Length.** Basic: 1.5 to 3 seconds. Light, heavy, follow-up and buff: 2 to 4 seconds. Ultimate: 5 to 8 seconds.
   Longer only if I say so.
3. **Time to see.** Every new thing (a gesture, an object that appears or changes, a new face, the hit) needs at least
   half a second on its own. An object in flight needs 0.4 seconds. Two new things never start together, unless
   they are one thing, like a finger snap and the spark it makes.
4. **Slow build-up, fast blow.** The blow itself takes about a tenth of a second. Right before it comes a short, still
   moment. After the hit, leave 1 to 1.5 seconds to enjoy it.
5. **The body shows the temper.** A relaxed character uses one arm, once, while the other rests; the mood comes
   from the head, the eyes, the hips and the weight. A wild one may use the whole body. Never wave arms to fill time.
6. **Power needs proof.** The stronger the move, the more the world reacts: the floor cracks, the light changes, cloth
   and hair blow back, the enemy flies, the camera shakes, there is a moment of silence before the sound. A
   basic does almost none of this. An ultimate does all of it, and first takes a moment to charge.
7. **The enemy acts too.** Say what the enemy does before, during and after the hit.
8. **The camera stays calm while something new must be seen.** Normal moves have no cuts, except that one close-up is fine
   when a face carries the idea. Ultimates are told in 5 to 8 shots.
9. **Few colours.** Two main colours and one bright one for the hit.
10. **Say what you see, not what it means.** "Her eyes go wide and she stops moving for half a second" can be built.
    "She realises her mistake" cannot.
11. Left and right are the character's own left and right.

---

## Part 2. The brief to fill

```
# Move brief: <character>, <move name>

## A. The character (the same for all of this character's moves)
- Name:
- Weapon or tool, and which hand holds it:
- Temper in three words:
- How they stand when nothing happens:
- How they move (few or many movements, slow or quick, light or heavy):
- Colours of their effects (two main, one bright):
- What they would never do:

## B. The move
- Kind: basic / light / heavy / follow-up / buff / ultimate
- Target: one enemy / all enemies / one ally / all allies
- The idea in one sentence:
- What a viewer must understand (at most three points):
- What it must not look like:
- The one moment people should remember:
- Like which scene, character or game (and what exactly to take from it):
- Hits: how many, and which is the big one:
- Length in seconds:
- Does the hero stay in place, step, run, jump or vanish?

## C. Second by second
| From - to (s) | What the hero does (body, each arm, head) | Face | Objects and effects | Enemy or ally | Camera |
|---|---|---|---|---|---|
| 0.0 - | | | | | |

THE HIT is at second:

## D. The hit
- What touches what, and where on the body:
- How strong it feels, 1 (a tap) to 10 (the arena breaks):
- What the world does (floor, light, wind, camera shake, silence):
- What happens to the enemy (stays, bends, slides back, flies up, flies far):
- What is left afterwards (smoke, embers, a mark on the floor):

## E. Objects and effects
| Thing | Looks like (shape, material, colours) | Size compared with the hero | Appears how | Leaves how |
|---|---|---|---|---|

## F. Sound
- Build-up:
- The hit:
- After:

## G. Only for an ultimate: the shots
| Shot | Seconds | What the picture shows | How close (face, half body, whole body, whole arena) | Camera from where, moving how |
|---|---|---|---|---|

- What changes in the arena, and when it returns to normal:
- How the power builds up before the hit:

## H. If something must go
- Most important, never drop:
- First to drop:
```

---

## Part 3. A filled example

```
# Move brief: Alice, Field Test: Prototype B

## A. The character
- Name: Alice
- Weapon or tool, and which hand holds it: none, she makes her gadgets appear
- Temper in three words: relaxed, playful, brilliant
- How they stand when nothing happens: weight on the back leg, right hand on her hip
- How they move: few movements, slow and light, no effort at all
- Colours of their effects: crimson and gold, white-gold for the hit
- What they would never do: strain, shout, hurry, wave her arms around

## B. The move
- Kind: light
- Target: one enemy
- The idea in one sentence: She tips a little gold orb off her hand, and it turns into a trap that bursts on the enemy.
- What a viewer must understand: it costs her nothing; the orb becomes the trap; the trap does the work
- What it must not look like: a hard throw, a spell being chanted, nervous arms
- The one moment people should remember: the orb silently opening above the enemy while she just watches
- Like which scene, character or game: Topaz in Star Rail for the careless gesture
- Hits: one
- Length in seconds: 3.6
- Does the hero stay in place, step, run, jump or vanish? stays in place

## C. Second by second
| From - to (s) | What the hero does (body, each arm, head) | Face | Objects and effects | Enemy or ally | Camera |
|---|---|---|---|---|---|
| 0.0 - 0.6 | right hand stays on her hip; left palm turns up at waist height | bored | a gold orb with thin rings fades in over the palm, turning slowly | waits | front, waist to hat, still |
| 0.6 - 1.1 | tilts her head at the orb; the arms are still | one corner of her mouth goes up | the rings turn a little faster | waits | the same, drifts closer |
| 1.1 - 1.2 | the left wrist tips to the side | the same | the orb rolls off her hand | waits | the same |
| 1.2 - 1.7 | the left hand sinks to her side | eyes follow the orb | the orb floats in a high, lazy curve | follows it with its head | swings along with the orb |
| 1.7 - 2.2 | not in the picture | | the orb opens into three gold frames that lock into a round sigil | looks up | on the enemy and the sigil, still |
| 2.2 - 2.7 | not in the picture | | the sigil drops around the enemy and bursts in a pillar of light | bends, slides back 1 metre | small shake |
| 2.7 - 3.6 | stands as at the start, shifts her weight to the other hip | small, pleased smile | gold ash floats down | straightens up | back to her, front, then the normal view |

THE HIT is at second: 2.2

## D. The hit
- What touches what, and where on the body: the sigil closes around the waist
- How strong it feels, 1 to 10: 4
- What the world does: a warm light on the floor, a short stop, a small shake
- What happens to the enemy: bends, slides back 1 metre
- What is left afterwards: gold ash, gone after a second

## E. Objects and effects
| Thing | Looks like (shape, material, colours) | Size compared with the hero | Appears how | Leaves how |
|---|---|---|---|---|
| Orb | clockwork ball inside thin gold rings, crimson glow | a little bigger than her palm | fades in, turning | opens into the sigil |
| Sigil | round clockwork seal made of three gold frames | as wide as the enemy's shoulders | unfolds from the orb | breaks into gold pieces |

## F. Sound
- Build-up: soft ticking, one light chime as it opens
- The hit: a sharp burst with a bell in it
- After: fine sparkle

## H. If something must go
- Most important, never drop: the orb opening while she just watches
- First to drop: the weight shift at the end
```
