# Play guide for a run (brought up to date 1 January 2027)

> **Read this first.** How to play a whole run, the main mode: a map with fights, shops and a boss at the end.
> It was checked against the code and data. Nobody played the game to write it.
> **Next step:** start a run, pick **Short**, and note what feels wrong.

Every number (price, health, damage, speed) is a first guess.

## How to start

1. In Windows, open `F:\DevTools\Godot\Godot_v4.8-stable_win64.exe`. Godot is the program the game is made in.
2. Pick this game in its list of projects. If it is not there, press **Import** and choose `F:\Projects\gameboy\project.godot`.
3. Wait while it **imports** (reads new pictures and models). This can take several minutes.
4. Press **F5** to play.
5. In the main menu pick **Run**. Then pick one of:
   - **Start now**: your last length and last three heroes (random heroes if you have none yet).
   - **Choose length and squad**: pick the length, then your three heroes.

**Continue** in the main menu goes back to a saved run. Starting a new one instead asks first, and **Abandon** deletes the old
save at once, even if you then back out.

## Run lengths

| Length | Stops on the map | Stops you walk (what the screen says) | Opens when |
|---|---|---|---|
| Short | 12 | about 5 | from the start |
| Normal | 20 | about 9 | you have won Short |
| Long | 30 | about 13 | you have won Normal |

A **stop** is one place on the map. The map branches, so you walk only one path. The last stop is the boss.

## The team screen (the hub)

This is where you are between stops: the map on top, your team in the middle, spare seats below.

- **Front row** (4 places): these heroes take turns as you command them, and they are the ones enemies hit. A fight needs at least one.
- **Back row** (10 places): the computer plays these for you, with light or heavy attacks. They have their own energy (the charge
  that pays for an ultimate, a hero's big move) and fire their ultimate by themselves. Enemies don't target them.
- **Support** (1 place): gives the whole team a bonus. Gintoki, Kiana, Raiden Mei and Sonic can't stand there.
- **Bench** (15 spare seats): these heroes don't fight.
- **Team limit:** how many heroes may stand in front, back and support together. It starts at 3.

Everyone heals fully after each fight. One lost fight ends the run.

## The hero shop (the Shop button)

- **Buy a hero.** 1 gold each; Kiana costs 9 and is much stronger. Five offers at a time.
- **Merge.** Own three copies of a hero and they join into one stronger hero (up to rank 4).
- **Buy XP** (points that raise your run level): 4 gold buys 8 XP. A won fight also gives 4 XP. Levels go from 1 to 10, and each
  level adds one to your team limit (12 at level 10).
- **Refresh:** 1 gold for five new offers. New offers are free after every stop, and when you have bought all five.
- **Sell:** drop a hero on the **Shop** button, or pick it and press **Backspace** or **Sell**. You get the full price back. You
  can't sell your last hero.

Gold: an easy fight pays 10, a hard one 20, the boss 50, a reward stop 25. You start with none.

## Weapons

- Each won fight drops one weapon into your bag (20 places; a full bag loses the drop).
- Press **Weapons** on the team screen. Pick a weapon, then a hero, or drag it on. Pick a hero first to take theirs off.
- Any hero can hold any weapon. A weapon of the hero's own type also gives its special effect. A hero's own special weapon also
  gives a **signature move** (key **F**).
- Three of the same weapon merge into a stronger one. You can sell weapons in the same window.
- **Reward stops** marked "+ Item shop" also sell weapons (4, 8 or 15 gold; 2 gold to refresh) and extra team places (20 gold
  each, 2 at most).

## Saving

- A run saves by itself. A run fight is saved the moment it is decided, so you don't have to press anything in particular.
- Leaving a fight that isn't over (pause, **Leave (run is saved)**) brings you back to the team screen; that fight starts over.
- A save from an older version of the game can't be loaded. The game says so and removes it; start a new run.

## Controls

**Team screen:** click a lit stop to go there. Drag a hero to move it, or click the hero, then the new place. **Esc** drops a
picked hero; with nothing picked it asks whether to save and quit.

**Starting squad screen:** Space adds or removes, Backspace undoes, Tab shows details, Esc goes back.

| In a fight | What it does |
|---|---|
| Q, E, R | pick basic, light, heavy attack; press again to use it |
| F | signature move (only with the hero's own special weapon) |
| 1, 2, 3, 4, or click a hero card | ultimate of the front-row hero in that place |
| Click, or A, D, W, S, arrows | choose the target |
| Space, Enter, or a second click | use the move |
| Tab | swap the acting hero with a back-row hero |
| Right click / Esc | take back your choice / take back, else pause |

**Gamepad:** stick or d-pad to move, A to confirm, B to go back, Menu to pause. Hold the left trigger and press X, Y, A or B for
ultimates 1 to 4. On the team screen X sells.

F9 reloads game data and is for developers only.

## Heroes in the run's shop (23)

Welt, Madara, Archer, Alice (the most finished), Saber, Mydei, Phainon, Gilgamesh, Acheron, Kafka, Himeko, Jingliu, Jotaro,
Mash, Shirou, Gintoki, Sonic, Kenshiro, Raiden Mei, Kiana, Shisui, Minato Namikaze and Hashirama Senju.

## Known rough spots

- Buying all five shop offers gives a free new set only once per stop. After that the cards stay empty until you pay for a refresh or finish a fight.
- Several newer heroes have no moving face and no full-screen picture when they use an ultimate.

Not checked here: sound, how anything looks on screen, and the older notes about single effects and pictures.

## What to judge by feel

1. Are fights too long, too short or about right?
2. Does gold feel tight or loose?
3. Does the shop give you real choices?
4. Does levelling up come at the right pace? How high did you get?
5. Which hero feels weakest, and which strongest?
6. Can you follow each move at normal speed, including who got hit?

## How to tell me what you found

Type it in chat in any form. Numbers and tuning are quick to change.
