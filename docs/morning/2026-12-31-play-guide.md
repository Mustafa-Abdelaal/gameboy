# Play guide for tonight (31 December 2026)

> **Read this first.** This is how to play a whole run tonight and what to watch out for. A **run** is the main mode: a map with fights, shops and a boss at the end.
> **Do first:** start a **new** run and pick **Short**.
> **Avoid:** pressing **Main menu** on the victory screen after a fight. Press **Continue**, or the win is lost.

Written from the code and today's notes (`F:\Projects\gameboy\docs\morning\2026-12-31-day-shift.md`). Nobody played the game to write it.
Every hero number (health, damage, speed) is a first guess.

## How to start

1. In Windows, open `F:\DevTools\Godot\Godot_v4.8-stable_win64.exe`. Godot is the program the game is made in. (`night.cmd`
   in the game folder is not the game. It starts the night's helpers.)
2. In its list of projects, pick this game. If it is not there, press **Import** and choose `F:\Projects\gameboy\project.godot`.
3. Wait while it **imports** (reads new pictures and models). This can take several minutes after today's changes.
4. Press **F5** to play.
5. In the main menu pick **Run**. Choose **Start now**, or **Choose length and squad** to pick your three heroes.

**Don't press Continue on an old saved run.** It never offers the heroes added today (Himeko, Kafka, Acheron).
The boss re-balance joined at 02:19 on 1 January: a run saved before that is thrown away, so start a new one.

A Short run has 12 stops on the map (a **stop** is one place on it), but you walk only one path, about 5 or 6 of them.
Winning Short opens Normal (20), and winning Normal opens Long (30).

## Controls

**Team screen** (also called the hub: your team, spare seats, map and shop)
- Click a highlighted stop to go there. Drag a hero to move it, or click the hero, then the new place.
- Sell: drag the hero onto **Shop**, or pick it and press **Backspace** or **Sell**.
- **Esc** drops a picked hero. With nothing picked, it saves and quits.

**Starting squad screen:** Space adds or removes, Backspace undoes, Tab shows details, Esc goes back.

| In a fight | What it does |
|---|---|
| Q, E, R | pick basic, light, heavy attack; press again to use it |
| F | signature move (only if the hero holds their own special weapon) |
| 1, 2, 3, 4 | ultimate (big move) of the front-row hero in that place |
| Click, or A, D, W, S, arrows | choose the target |
| Space, Enter, or a second click | use the move |
| Tab | swap the acting hero with a back-row hero |
| Right click / Esc | take back your choice / take back, else pause |

## What is new today, worth trying

- **Levels 1 to 10.** Your team limit starts at 3 and grows to 12, plus 2 extra places you can buy at reward stops.
- **Hero shop.** Buy heroes, buy **XP** (points that raise your level; 4 gold buys 4) or pay 1 gold to **refresh** (get new offers).
- **A bench of 15** (spare seats). Three copies of a hero **merge** into one stronger hero.
- **New heroes:** Acheron, Kafka and Himeko.
- **New moves:** Archer's light attack (two thrown swords, E) and heavy close-up (R). Madara's light attack (hand sign, then fire breath).
- **Screens:** selling pays the full price back and asks first, your last hero can't be sold, an Options button on the
  team screen, the run length you picked is remembered, and many move names and descriptions are fixed.

## Heroes in the run's shop (19)

- **Polished, with their own moves:** Welt, Madara, Archer, Alice.
- **Using Star Rail's animations** (recorded body movements): Saber, Mydei, Phainon, Gilgamesh, Acheron, Kafka, Himeko.
- **Partly or wholly our own moves:** Jotaro, Mash, Shirou, Gintoki, Sonic.
- **Placeholders (stand-in moves):** Kenshiro, Raiden Mei, Kiana.

A hero costs 1 gold (Kiana 9, and she is much stronger). The **front row** takes the hits, the **back row** helps on its own turns.
Everyone heals fully after each fight. One lost fight ends the run.

## Faults to steer around tonight

| What you'd see | What to do instead |
|---|---|
| The hero side panel on the team screen shows wrong Health and Attack (Kiana: 800 and 1100; the fight uses 2000 and 300). Merges and weapons don't show there. | Don't judge heroes or merges by that panel. |
| Pressing **Main menu** on a fight's victory screen loses the win. | Press **Continue**. |
| Pressing **Give up** while the last enemy is falling turns a win into a loss (Golden battle and endless waves). | Let the ending play. |
| **Restart** in the pause menu asks nothing. | Only press it if you mean it. |
| **Continue** on a broken save deletes it without a word: the menu reloads and the button is gone. | Start a new run. |
| **F9** (a builder's key that reloads game data) restarts an endless run at wave 1. | Don't press F9. |
| The boss is not fair yet. In test fights a simple computer player (one that never uses ultimates) won 0 of 20 Short runs against the first one, Flame Reaver. | Expect to lose to it until the re-balance is added. |
| The run-length screen says "nodes" (a node is a stop). "Nodes cleared" never fills up. | Ignore the count. |
| Some placeholder content shows "PLACEHOLDER" text. | Ignore it. |

**Also rough, no need to report**
- Acheron, Kafka and Himeko have no voice or move sounds. Acheron and Kafka have no face or splash (big art) picture and only plain effects.
- Acheron and Kafka nearly leave the picture while stepping back. Some of Himeko's damage numbers are out of time.
- Archer's beam has a hard square back edge. Madara stands very still holding his breath, and his robe may dip into the floor.
- Some non-sword weapons show a sword picture. Gintoki's face is cut off on the victory screen. Two map labels touch their boxes.
- Raiden Mei, Gintoki and Sonic can only stand in the front row. Enemies don't grow as your team grows.
- The weapon shop often never appears in a Short run. "Team full" says to buy XP even at level 10.
- With a full bench you can't buy the third copy that would merge.

## What I'd love you to judge by feel

1. Are fights too long, too short or about right?
2. Does gold feel tight or loose?
3. Does the shop give you real choices?
4. Does levelling up come at the right pace? How high did you get?
5. Which hero feels weakest, and which strongest?
6. Can you follow each move at normal speed, including who got hit?

## How to tell me what you found

Type it in chat in any form; numbers and tuning are quick to change.
