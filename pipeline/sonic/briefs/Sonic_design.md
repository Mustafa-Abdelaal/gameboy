<!-- Written by a helper (Claude) on 30 December 2026, on the owner's order of that day: heroes without a kit get one written
for them. The owner has not read it yet and may change any of it. Where something is a known fact, the game or episode is
named. Everything else is our own idea and says so. -->

# Sonic the Hedgehog: his kit

**Sonic should never look like he is waiting for his turn. The turn should look like it is waiting for him.**

He is a blue hedgehog about as tall as a child, he runs faster than sound, and he is bored the second nothing happens. He
is not angry and not grand. He grins, he goes, he is back before the dust has landed. Every other hero in our game winds up
and strikes with a hand or a weapon. Sonic's weapon is his whole body: he makes himself a ball and throws himself.

So his four moves are four ways of moving, not four ways of hitting:

| | Move | Where it comes from | Shape | Rhythm | Camera |
|---|---|---|---|---|---|
| Basic | **Homing Attack** | *Sonic Adventure* (1998) | one arc through the air, from above | up... stop... bang | low, tips up with him, then drops with him |
| Light | **Light Speed Dash** | *Sonic Adventure* (1998), along rings | a zigzag of gold rings across the whole picture | tick, tick, BANG, with rings ringing in between | stands far back and still: the line draws itself |
| Heavy | **Spin Dash** | *Sonic the Hedgehog 2* (1992) | one straight line on the floor | rev, rev, REV, silence, one blow | on the floor behind him, then swept along |
| Ultimate | **Super Sonic** | *Sonic the Hedgehog 2* (1992) and nearly every last boss since | a gold cross drawn over the whole battlefield | slow and huge, then too fast to follow, then dead still | close-ups, then from far above |

## How speed is shown (the rule for all four)

A thing that crosses the screen in three frames is not fast, it is gone. So Sonic is **never shown fast by being unreadable**:

1. **Still before fast.** Every dash starts from a held pose of at least a third of a second. The eye knows where he is.
2. **The path stays when he has gone.** A blue ribbon, a row of rings, a line of dust: the eye reads the line, not the hedgehog.
3. **The world is late.** He has arrived, and only then do the dust, the leaves and the enemy's reaction arrive.
4. **Still after fast.** He lands in a clear pose. A tenth of a second of freeze on each blow.

## His body, and what it asks for

These numbers are from our model (`content/body_profiles/sonic.tres`). He is 0.93 m tall; a normal hero is about 1.7 m.

- **The head is a third of him** (0.31 m), and the spines make it bigger still. It hides his chest and hands from most
  sides. So: no move depends on what his hands do. The silhouette is ball, legs, or the whole body in one line.
- **Arms of 0.21 m.** They can't reach over his head or across his body. Punches would look like nothing, and human moves put
  his hands inside his head (measured before: `docs/pipeline/shared-moves-faults.md`). None of the four moves is a punch.
- **Only two bones in the back.** He can't arch or twist much, so a wind-up is a crouch or a lean of the whole body.
- **Twelve spine bones that nothing moves yet**, in six pairs, plus ears and a tail. On him they are what a cape is on
  Madara. Swept back at speed, a beat late when he stops, straight up when he is Super. Until they move he looks like a toy.
- **The ball.** The original game doesn't bend him into a ball, it swaps him for a ball model. We have both ball models (blue
  and gold) in `inbox/Sonic/`. Bending 0.93 m of hedgehog into a ball by hand would never look right, so we swap too.
- **He is small next to our enemies.** Cameras go to his height, about half a metre off the floor. From there enemies tower
  over him, which is exactly how his games look, and it makes the win funnier.

## Basic: Homing Attack

**Fans know it as** the move of every 3D Sonic game: jump, the mark snaps onto the enemy, bang, bounce off, done. First in
*Sonic Adventure* (1998). It hits only one target at a time, and he bounces off it and strikes a pose: both true in the
games, both kept here.

A small hop, already grinning. At the top he curls up and **hangs in the air for a moment** while a green ring closes on the
enemy. Then he is a blue line from the sky to the enemy's chest. One hit. He bounces off, turns over once in the air, open
again, and lands where he started, already looking bored.

**The one picture to remember:** the blue ball hanging in the air above, the ring closing on the enemy below.

**His body:** the hop and the landing are legs, the rest is the ball. Almost nothing here can go wrong with his arms.

## Light: Light Speed Dash

**Fans know it as** the reward of Sonic Adventure: see a row of rings floating over nothing, press the button, and he
becomes light and eats the whole row. In *Sonic Adventure 2* the dash also hurts enemies in its way, and that is what we use.

He snaps into a runner's crouch. Lights stream into him on thin blue arcs. A row of **gold rings pops into the air, zigzag, left and
right past the enemy**: the player sees the whole path before he takes it. He turns bright cyan and is gone. Ring, ring,
ring: every ring he takes vanishes with its sound, three times his line crosses the enemy, and the third crossing is the big
one. The last ring lands him at home.

**The one picture to remember:** a still, wide view with a blue zigzag drawn through a row of gold rings, the enemy in the
middle.

**His body:** in the dash he is one stretched line with the head in front and spines flat. The size doesn't matter because
the ribbon behind him is three metres long.

**Not the Phantom Rush** (*Sonic Frontiers*, many Sonics at once round one enemy): it is a good move, but it is a flurry, and
several heroes here have one. The rings belong to nobody but him.

## Heavy: Spin Dash

**Fans know it as** the sound. Crouch, and with every press the ball revs higher. *Sonic the Hedgehog 2* (1992). He said once that he
found it by trying to combine a somersault with running (Sega of America's website, "Sonic Q and A").

He looks at the enemy, drops, and is a ball on the floor that **doesn't move**. It spins. White dust sprays out behind him. It
spins faster: the dust lies flat, a blue glow comes, the note climbs. It climbs once more. Then the sound stops for a blink
and he goes: straight along the floor, a yellow line behind him, straight **through** the enemy, who is thrown up and over.
He comes out of the ball behind the enemy, sliding backwards on both feet, one hand on the floor, grinning.

**The one picture to remember:** a shaking blue ball at the bottom of the picture, a huge enemy above it, and nothing has
happened yet.

**His body:** nearly all of it is the ball. The slide at the end is legs wide, body low: his best pose, because the big
shoes read well.

**Different from the basic:** the basic is in the air, light and over quickly. This one is on the floor, waits, and has
weight. The basic is a flick, the heavy is a cannon.

## Ultimate: Super Sonic

**Fans know it as** the ending. Seven Chaos Emeralds, the music changes, and he turns gold. Since *Sonic the Hedgehog 2*
(1992). As Super Sonic he flies, can hardly be hurt, his eyes are red and his spines stand up. In the old games the gold
eats one ring a second, and when the last ring is gone so is the gold.

1. **"Seven of them."** The field goes dark. One by one seven emeralds light up in a circle round him. He stands in the middle, arms
   down, eyes closed. For the first time in the battle he isn't in a hurry.
2. **White.** They rush into him. A white burst, a shock ring along the floor.
3. **Gold.** He floats. Spines up, gold flames round him. Close-up: the eyes open, red. He grins.
4. **The cross.** From high above: a gold line crosses the whole field, through every enemy. Another one, and another. Nobody can
   see him any more, only lines of light. **First hit** on all of them.
5. **The stop.** Everything holds still. He hangs in the air behind the enemies, his back to them, arms crossed.
6. **The last pass.** He looks over his shoulder, and one wide gold bolt goes through the picture. **Second hit**, the big one.
7. **One ring left.** He lands, and the gold goes out. He is blue. A single ring falls from nowhere, he catches it without
   looking and flicks it away.

**The one picture to remember:** a small gold figure in the middle of seven coloured lights; and the gold cross on black.

**His body:** he floats, so there is no foot work to get wrong. The spines are the whole transformation: without them standing
up it is only a yellow Sonic. That is why the spine job comes before the ultimate.

The falling ring at the end is our idea, made from the ring rule of the old games.

## Waiting, winning, being hit

- **Waiting:** standing still is the one thing he can't do. He bounces a little on his feet. After a few seconds: arms crossed,
  foot tapping, a look over the shoulder (*Sonic Frontiers* has this one). In *Sonic CD* (1993) he jumps out of the game
  if you leave him for three minutes. If he ever waits very long in our battle he could look straight at the player and
  tap harder; he never leaves.
- **Winning:** the wagging finger (we have a clip for it), and he is half out of the picture before the screen is over.
- **Hit:** he is light, so he flies further than others and is up sooner.
- **Down:** on his back, one foot still twitching to tap. (Our idea.)

## With the Shadow skin

The same four moves, the same clips, the same numbers. Shadow the Hedgehog has the same build, matches his speed and fights with the same
ball, so the clips are true for him. What changes is what is **around** the moves:

| | Sonic | Shadow |
|---|---|---|
| Running and landing | dust, big happy steps | small flames under the shoes: his Air Shoes make him glide |
| Colour of the lines | blue, cyan | red and black, torn at the edges (*Sonic X Shadow Generations*) |
| Basic: at the top of the arc | green ring closes on the enemy | the ring is red; the ball is black with red |
| Light: the path | gold rings | no rings. Seven short **Chaos Control** blinks: he appears out of cyan bars, where the rings would be |
| Heavy: the rev | white dust, blue glow | dust and orange sparks from the shoes, red glow |
| Ultimate | seven emeralds, gold | he pulls the **limiter rings** off his wrists: one, two, they fall and ring on the floor. Then Super Shadow, pale gold with red. In *Sonic X* he drops them in the last fight of the Adventure 2 story |
| At the end | catches the ring, flicks it away | the rings close round his wrists again. No smile |
| Waiting | taps his foot | arms crossed, eyes shut, doesn't move at all |
| Voice | Junichi Kanemaru | Koji Yusa |

**Careful: we don't have Shadow.** See "What is wrong with the models" below.

**With the Super Sonic skin** he is gold from the start. The four moves stay, their lines are gold. In the ultimate the change of
colour falls away: the emeralds only make the flames twice as big, and at the end he stays gold and there is no last ring.

## Role and numbers

He strikes often and dies easily: a damage dealer who is always early in the turn order. That is a role we have (Kiana and Tamsin also
have speed 130, the highest). **All numbers are placeholders, copied, not tuned:**

| | Value | Copied from |
|---|---|---|
| Health, defence, speed | 800, 45, 130 | Tamsin |
| Attack, energy for the ultimate | 150, 120 | Gintoki |
| Element, class, damage kind | wind, rider, physical | his theme; nobody is a rider yet |
| Basic | 0.95, 1 hit, one enemy, gives a skill point | Gintoki, Jotaro |
| Light | 1.68, 3 hits (small, small, big), one enemy, costs a skill point | the same |
| Heavy | 1.68, 1 hit, one enemy, costs a skill point | Jotaro |
| Ultimate | 2.11, 2 hits (small, big), all enemies, costs 101 energy | Jotaro |

The Chaos Emeralds and rings are only looks. A real ring rule (rings as a second supply, lost when hit) would be new battle rules, so it is
left out.

## What is wrong with the models

Found while looking at his files. None of it was changed.

1. **The two "Shadow" skins are not Shadow.** `Sonic (Shadow)` and `Sonic (Super Shadow)` come from files called `SonicShadow` and
   `SuperSonicShadow`. In the original game (*Sonic Forces*) those are rough copies of Sonic that only throw his shadow on the
   floor: the same blue and gold pictures on them, about 2,100 triangles in place of 22,000. So choosing them shows a rough Sonic.
   They were left out of his list of skins. **Needed: real models of Shadow and Super Shadow.**
2. **The nose is a long black rod and both mouths are drawn at once.** The model has a left and a right mouth, and the game is meant to
   show only the one facing the camera.
3. **No good waiting pose.** The clip is there, but the tools that build moves don't have one they can start from.
