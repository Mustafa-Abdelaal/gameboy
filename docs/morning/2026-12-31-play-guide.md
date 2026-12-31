# Play guide for tonight (31 December 2026)

> **Read this first.** Play one **Short** run. Judge how it feels, not the faults listed near the bottom.
> Every kit number (health, damage, speed) is a first guess. "(may change today)" marks things still being worked on.

A **run** is the roguelike mode: a map of stops with fights, rewards and a boss at the end. A **stop** is one place on that map.
The text in `this style` is the file a fact came from. Written from the code; nobody played the game to write it.

## How to start

1. In Windows, open `F:\DevTools\Godot\Godot_v4.8-stable_win64.exe`. Godot is the program the game is made in. (`night.cmd`
   in the game folder is not the game. It starts the night's helpers.)
2. In its list of projects, pick this game. If it is not there, press **Import** and choose `F:\Projects\gameboy\project.godot`.
3. Wait while it **imports** (reads new pictures and models). This can take several minutes after today's changes.
4. Press **F5** to play. (`docs/handoffs/START-HERE.md`)
5. In the main menu pick **Run**. Choose **Start now**, or **Choose length and squad** to pick your three heroes.
   If you have a saved run, **Continue** resumes it. (`game/main/main_menu.gd`)

Run lengths (`content/run/run.tres`):

| Length | Places on the map | How you get it |
|---|---|---|
| Short | 12 | open from the start |
| Normal | 20 | win a Short run |
| Long | 30 | win a Normal run |

You walk only one path, so a Short run is about 5 or 6 stops. (`docs/research/2026-12-31/run-gap-audit.md`)
There is no separate difficulty setting.

## Controls

**Team screen** (called the hub: your board, your bench, the map and the shop) (`game/run_ui/team_hub.gd`)
- Click a highlighted stop on the map to go there.
- Drag a hero to move it, or click the hero and then click the new place.
- Sell: drag the hero onto the **Shop** button, or pick it and press **Backspace** or **Sell**.
- **Shop** button: heroes and XP. **Weapons** button: your weapons.
- **Esc** cancels a picked hero. With nothing picked, it saves and quits. (`game/run_ui/run_screen.gd`)

**Starting squad screen:** Space adds or removes, Backspace undoes, Tab shows details, Esc goes back.
(`game/run_ui/run_squad_pick.gd`)

**Battle** (`game/battle/battle.gd`, `content/presentation/battle_hud.tres`)

| Key or mouse | What it does |
|---|---|
| Q, E, R | pick basic, light, heavy attack; press again to use it |
| F | signature move (only if the hero holds their own special weapon) |
| 1, 2, 3, 4 | ultimate (big move) of the front-row hero in that place |
| Click, or A, D, W, S, arrows | choose the target |
| Space, Enter, or a second click | use the move |
| Tab | swap the acting hero with a back-row hero |
| Right click | take back your choice |
| Esc | take back, else pause |
| F9 | reload all game data and restart this fight (a builder's tool) |

## Rules as they are today

All numbers from `content/run/run.tres` unless marked.

- **Squad:** you start with 3 heroes, player level 1 and no gold.
- **Team limit:** 3 heroes on the board at level 1, one more per level, 12 at level 10.
- **XP** is the points that raise your level. 4 gold buys 4 XP in the shop. A won fight gives 2 XP free.
  Levels need 4, 8, 12, then 4 more each time, up to 36.
- **Gold:** easy fight 10, hard fight 20, boss 50, reward stop 15.
- **Hero shop:** 5 offers. A hero costs 1 gold (Kiana costs 3 and is much stronger). A refresh (new offers) costs 1.
  Selling pays the full price back. Your last hero cannot be sold.
- **Places:** 4 front, 10 back, 1 support, and a bench (spare seats) of 15.
  - Front heroes fight and take the hits. You need at least one to start a fight.
  - Back-row heroes take their own turns with a helping move (the "assist").
  - The support hero adds a support skill.
- **Merging:** 3 copies of a hero at the same rank become one of the next rank. 4 is the top rank.
  Each rank adds 30% strength in fights.
- **Health:** everyone is back to full after each fight. A lost fight ends the run. (`game/run/run_state.gd`)
- **Reward stops:** gold, and half the time a weapon shop. It has 5 weapons (4, 8 or 15 gold), and sells up to
  2 extra team places at 20 gold each. It is gone when you leave.
- **Weapons:** fights drop them. 3 copies merge into a stronger one. The bag holds 20.
- **Boss:** one of Flame Reaver, Cocolia or Voidranger: Overlord. (`content/enemies/`)

## Heroes you can buy

All 18 are in the run's shop. (`content/run/run.tres`, `content/characters/`, `content/skins/`)

**The four polished ones, with their own moves**

| Hero | What is special |
|---|---|
| Welt | gravity cane; slows enemies, ends with a black hole |
| Madara | war fan; fire over every enemy, a fire giant and meteors |
| Archer | bow and twin blades; ends with a rain of swords |
| Alice | playful witch; golden stamps, a bomb and a storybook |

**Star Rail heroes, using that game's animations** (animation: the recorded body movement)

| Hero | What is special |
|---|---|
| Saber | great sword, heavy single hits |
| Mydei | bare fists, hits every enemy with the ultimate |
| Phainon | sword fighter; some move names are stand-ins |
| Gilgamesh | move names are stand-ins |
| Acheron | lightning sword; lowers enemy defence |
| Kafka | lightning gun; "Shock" hurts enemies at the start of their turn |

**Moves partly or wholly our own, at different levels of finish**

| Hero | What is special |
|---|---|
| Jotaro | his stand, Star Platinum, does the fighting |
| Mash | shield bearer, takes the hits |
| Shirou | school uniform; some moves still borrowed |
| Gintoki | wooden sword, some moves borrowed; front row only |
| Sonic | very fast; weak ultimate; front row only |

**Still placeholders (stand-ins) (may change today)**

| Hero | What is wrong |
|---|---|
| Kenshiro | moves borrowed from other heroes |
| Raiden Mei | stock moves; front row only |
| Kiana | moves and numbers not designed yet |

## Things to try

1. **Madara's light attack (E).** It now uses Naruto Storm's hand seal and fire breath. Does the fire leave his mouth
   properly? Not yet seen in a real fight. (may change today)
2. **Archer's heavy attack (R).** Watch the new close-up.
3. **Acheron's ultimate.** New timing: it cuts before her big jump and ends on a front view.
4. **Kafka's ultimate.** Do the damage numbers land with her two big poses?
5. **Buy XP** twice after your first fight and see your team limit go up.
6. **Sell a hero.** It should ask first, with "Keep" already chosen, and pay the full price.
7. **Get three copies of one hero** and watch them merge.
8. **Put a hero in the back row**, then press Tab in a fight to swap them in.
9. **Visit a weapon shop** if you find one. Buy a hero's own weapon and try F.
10. **Fight the boss.** Say if it feels hopeless, hard or fine. (may change today)

## Known faults, no need to report them

(From `docs/morning/2026-12-31-day-shift.md` and `docs/queue.md`. Much of this is being fixed, so it may change today.)

- The boss is much harder since levels came in, and not yet re-balanced. (may change today)
- Enemies do not grow as your team grows.
- A merged hero shows the old health and attack on the team screen. Fights are correct. (may change today)
- "Nodes cleared" counts every place on the map, so it never fills. (may change today)
- Some weapons that are not swords show a sword picture. (may change today)
- Gilgamesh has stand-in move names, and some of Phainon's match them. (may change today)
- Gintoki's face is cut off on the victory screen. (may change today)
- Two map labels touch their box edges, and Madara's shop face is hard to see. (may change today)
- Raiden Mei, Gintoki and Sonic cannot stand in the back row or support place.
- Acheron and Kafka have no voice, move sounds, face icon or splash picture, and only plain effects.
- Acheron and Kafka nearly leave the picture for a moment while stepping back.
- Archer's heavy: the beam has a hard square back edge, and his face looks a bit pale.
- Madara stands very still while holding his breath; his robe may dip into the floor.
- Himeko and Jingliu are not in the game yet. (may change today)
- The weapon shop often never appears in a Short run.
- "Team full" tells you to buy XP even at level 10.
- With a full bench you cannot buy the third copy that would merge.
- Jotaro's stand can cover the small dots under Welt's name.

## What I'd like you to judge

Only you can answer these. One line each is enough.

1. Is a Short run too long, too short or about right?
2. Is gold too tight? Did you have real choices in the shop?
3. Do levels come too slowly? How high did you get?
4. Can you follow each move at normal speed, including who got hit?
5. Is it easy to find your way around the team screen?
6. Did your team choices matter, and do you want to play another run?
