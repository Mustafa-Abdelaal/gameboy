# How the work runs

## How a day goes (since 27 December)

You talk during the day, a night shift builds while you're away, and you look at the results in the morning. All work sits in one list,
the queue (`docs/queue.md`).

### 1. Planning (daytime, with you)

Open a session on Opus at high effort (`/model opus`, then `/effort high`). Talk, decide, write specs. It fills the queue and builds
nothing itself; anything that must be built now goes to a helper (an agent it starts).

A **kit** is a hero's set of moves and their numbers. A hero with your own kit is built from it, and your design always wins. A hero without
one needs a written **kit plan** first (the kit on paper; the ones for heroes from outside Star Rail are in
`docs/research/2026-12-31/hero-kits/`). A helper writes a kit into the game only from such a plan, never from its own ideas. Plans follow your
order of 30 December (in the fan's spirit of your Shirou, Madara and Mash designs), and you can change any of it afterwards.

### 2. Night shift (you're away)

Start a **fresh** session and type the two lines:

```
cd /mnt/f/Projects/gameboy && claude --model opus --effort medium -n night
/night
```

`/night 20` lets it use up to 20 points of the weekly limit (default 30). It hands the queue to several helpers at once (how many is in
the night manual, `.claude/skills/night/SKILL.md`, "Lanes"), joins what is good, and runs the full check at the end.

**Easiest start:** double-click `F:\Projects\gameboy\night.cmd`. It does the same, and if Linux goes down it starts a new night session,
which carries on from the queue (at most 6 times).

If the PC crashes, type the same two lines again. It carries on from the queue.

### 3. Morning

1. Open the newest page listed in `docs/morning/README.md`.
2. Watch the clips it names (10 minutes at most). Clips are in `F:\Projects\gameboy\reports\morning\<date>\`.
3. In a planning session, say what you think in plain words. It puts your answers into the queue.

### What you do, and what you don't

- You: specs for kits and moves, a look at the clips, play the game, say what feels off.
- Not you: picking models, starting helpers, joining work, running checks.

---

## By hand: the character and game workflows

The parts below still work for doing one thing yourself. Where they disagree with "How a day goes", that section wins. There are two jobs:
the character workflow turns a model you find into a game-ready character; the game workflow makes battles look and feel finished. Pending:
the pipeline doesn't call the new bone-map matcher by itself yet (see the end).

## The short version (since 2026-12-17)

The `/route` lines are optional: they still work from the old stage and pipeline plans. What gets built is what `docs/queue.md` lists.

| You type | What happens |
|---|---|
| `/route golden` | Builds the next slice of the battle (`docs/plans/golden-stage.md`), commits it, tells you what to look at, stops |
| `/route pipeline` | The same for models and animations (`docs/plans/character-pipeline.md`) |
| `/route golden dry` | Only shows which slice is next and which model would do what |
| `/route golden 3` | Three slices in a row |
| `/route make the crit numbers bigger` | Any other task, split and handed out the same way |

Type `/clear` between slices. `/route` is for one slice while you're there; its session runs on Sonnet at medium effort.
(No longer holds: two terminals with one plan each. For several things at once, use the night shift.)

The steps below explain what happens underneath, and still work when you want to do one by hand.

## How the two connect

A character is ready when `tools/anim/ready_check.sh <id>` says `READY`. That's the handover. The game only reads the character's skin file (`content/skins/<id>_default.tres`: which model, which clip for idle, attacks, hit, defeat, victory) and its hit marks (`content/clip_marks/<id>.tres`: the second each blow lands). It never looks at bones or source files. So new characters never need game code.

## Workflow 1: a new character

Use the **character session** (models, animations, pipeline). You type one prompt per step; Claude runs the commands.

### Step 1. Drop the files (you, 1 minute)
Put the model, and any animation files that came with it, in `inbox/<id>/` (`<id>` = a short lowercase name, like `mira`). For an HSR export, the whole `avatar_00` folder.

### Step 2. Get the model in (Claude, about 10 minutes)
Type:
```
Run the character pipeline on mira (inbox/mira/). Match the bone map with
tools/anim/match_bonemap.py first. Decide facing and junk pieces yourself.
```
What happens: `tools/pipeline.sh init` and `all` check, size, texture and import the model, and give it the stock moves. The bone map (which bone is the knee, the wrist...) is matched against known skeletons (HSR, Genshin, Mixamo and others), so there's no "is this right?" stop for skeletons we've seen before.

**The only stop for you:** a model with **no skeleton at all** needs Mixamo's website (it needs your login). Claude prints the exact clicks; you upload, download, and say "done".

### Step 3. Give it its moves (Claude, 1 to 3 minutes per pack)
Type one of:
```
Port the clips in inbox/mira/anim onto mira, only the ones we need for
idle, basic, light, heavy, ultimate, hit, defeat, victory. Use port_pack.
```
```
Port inbox/packs/sword_pack onto mira with --share.
```
What happens: `tools/anim/port_pack.sh` imports the whole pack in one go, checks every clip, and draws a few overview pictures (one row per clip). Claude only looks closer at clips marked FAIL or WARN. `--share` puts passing clips into the shared catalog, so every other humanoid character gets them for free.

Cheapest source first: the model's own clips (HSR and Genshin exports come with full move sets), then the shared catalog, then packs you found, and only last a clip Claude builds from a description.

### Step 4. Hit marks (Claude, a minute)
Type:
```
Detect and write hit marks for mira's attack clips.
```
What happens: `tools/anim/detect_hits.sh` finds the moment each blow lands and writes `content/clip_marks/mira.tres`.

### Step 5. Stats and moves (you decide, or let Claude pick)
A character needs numbers: hit points, attack, and what each move does. Either tell Claude the stats and which move templates to use, or type "pick sensible templates for mira, you decide". It runs `tools/make_character.sh`, then `tools/pipeline.sh wire mira` so each move gets its animation.

### Step 6. Ready check (Claude, a minute) and your look
Type:
```
Ready check mira and show me the slots picture.
```
`tools/anim/ready_check.sh mira` prints PASS / WARN / FAIL per item and draws one picture with a frame of each slot (idle, attack, hit...). If it says `READY`, the character is done. Look at `reports/ready_check/mira/slots_1.png` yourself, or open `tools/viewer.sh mira` in your own terminal to play the clips (it opens a window, so Claude is refused).

### When something is wrong
Tell the session what looks wrong in plain words ("her left arm twists in the hit clip"). It has 3 fix rounds per clip, then reports what's still off. A clip that won't fix gets replaced from another source; that's usually cheaper than fixing it.

## Make a new move

**Want to work the idea out in a chat first?** Paste [`docs/animation/move-brief.md`](animation/move-brief.md) into any chat with
your idea under it. The chat gives back a filled brief. Save it as `pipeline/<character>/briefs/<Move name>.md` and
start step 1 with that path: `/describe-move pipeline/saber/briefs/Wind_Pillar.md`.

For a basic, light or heavy attack, a follow-up (an extra hit that triggers by itself) or a buff (a move that helps an ally). The character must already be ready. Use a session on Opus or Sonnet (type `/model` to pick).

1. **Describe it in words.** Type:
   ```
   /describe-move Alice's basic: she flicks a spark and it pops
   ```
   You can name a scene or game to copy. Claude asks at most three questions, then writes a move form (a table of what happens at each moment) in `pipeline/<id>/forms/`.
2. **Read the plain summary.** A few sentences: the move, its length, what Claude chose for you and what the game can't do yet. Say what to change.
3. **Say build it:**
   ```
   Build it: use the animate-moves skill on <the form path Claude gave you>, on Haiku.
   ```
   Haiku (the small, cheap model) builds the movement, effects and sound, and reports. A move that must match a reference video or a
   scene now goes to Opus instead: put it in the queue.
4. **Watch it in the game.** You run `tools/godot.sh run` in your own terminal. To see only the movement, run `tools/viewer.sh alice` and open the Animations tab. Say what feels off in plain words.
   (Both open a window, so only you run them: a helper or other Claude session is refused with exit code 2.)

An ultimate (the big 5 to 8 second move) is different: ask Claude to "fill a shot card for Alice's ultimate" on Opus or Sonnet, then "animate this ultimate". It only builds once the pieces it needs in `docs/animation/cinematic-build-list.md` are marked done.

## Workflow 2: the game

Use the **game session** (gameplay, battle, UI). It follows the `production-director` skill.

### Step 1. Say what you want the player to feel (you)
Type the goal in a sentence or two, and which ready characters to use:
```
Golden battle, step 2: Welt's basic attack should feel heavy: a short
step in, the cane slams down, the enemy staggers, the screen shakes.
```

### Step 2. Claude plans, builds, captures, reviews (Claude)
It lists every piece the goal needs (animation, camera move, effects, sound, hit reaction, UI), builds each piece with a cheap agent, records the moment invisibly as a frame strip (`tools/capture_clip.sh`, no window on your screen), and the visual reviewer (`visual-qa`) rates the problems P0 (broken) to P3 (small). It fixes P0 and P1 and repeats, at most 3 rounds.

### Step 3. You play it
At the end you get a short list: what to play, how to get there, what to judge. Run `tools/godot.sh run` yourself, in your own terminal, when you're ready (or `tools/godot.sh run -- --autoplay=6` to watch it play itself). Claude cannot run either: they open a window and refuse without a real terminal. Tell Claude what feels off, in plain words.

### Step 4. Commit
Claude commits its own files after each verified piece.

## What you still do by hand

| When | What |
|---|---|
| Every new character | Drop the files in `inbox/<id>/` |
| A model with no skeleton | The Mixamo upload and download |
| A new character | Its stats and moves, or "you decide" |
| End of each game task | Play it and say what feels off |
| Art direction (once) | Pick the look from a few options |

## Not wired yet
These are still to do:
- `tools/pipeline/pipeline.py`'s bone-map step should call `tools/anim/match_bonemap.py` by itself (today the prompt in step 2 asks for it).
- The `stock` and `shared` steps should also read `content/animation_catalog/shared_clips.json`.
- The `character-pipeline`, `animate-character` and `hsr-character-import` skills should point to `port_pack.sh`, `ready_check.sh` and `docs/pipeline/porting.md`, and stop asking the owner about bone maps and junk pieces.
