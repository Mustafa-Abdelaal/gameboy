# Demo guide for tonight (read five minutes before)

> **Read this first.** Show the **Golden battle** first (your four best heroes), then a **Short run** from a **new** save.
> This page was written from the code and notes. Nobody played the game to write it.

## How to start the game

Do this 10 minutes early. The first opening makes Godot (the program the game is made in) read every new file, which can take several minutes.

1. In Windows, open `F:\DevTools\Godot\Godot_v4.8-stable_win64.exe`.
2. Pick this game in the list. If it is missing, press **Import** and choose `F:\Projects\gameboy\project.godot`.
3. Wait until it stops loading, then press **F5** to play.

- Ask Claude to stop its helpers before you show the game. They share your one hard disk, and it gets slow.
- A full check of tonight's game was started, and this page has not seen its result.

## The 10-minute route

### First: one fight with your best four (about 3 to 4 minutes, not timed)

Main menu, **Battle**, then **Golden battle**. It is two waves (groups of enemies), the second with a boss, the Flame Reaver.

- **Front row** (the heroes you command): Welt, Madara, Archer, Alice. They have had the most work. If the screen shows other heroes, swap these in.
- **Back row** (2 places, played by the computer): Mydei and Saber. Both talk, and both have real pictures on their move buttons. Saber also has a full-screen picture for her ultimate (her big move).
- Want a third extra hero? Gilgamesh: voice, full-screen picture, and sounds added today. Nobody has listened to them.
- The heroes start with their ultimate charge 70% full, so big moves come early.

Moves to show:

| Hero | Show this | Why |
|---|---|---|
| Archer | heavy (**Caladbolg II**), then light (two thrown swords) | newest work: one big hit with a close-up |
| Madara | light (**Great Fire Annihilation**), ultimate (**Tengai Shinsei**) | new fire-breath movement and his own sounds (not listened to) |
| Welt | ultimate (**Synthetic Black Hole**) | slows every enemy |
| Alice | heavy (**Oops, Too Much Powder**), ultimate | her comedy moves |

Keys: **Q, E, R** pick basic, light or heavy (press again to use it). **1 to 4** fire the ultimate of that front-row hero. Click an enemy to aim. **Esc** pauses.

### Then: a Short run (the map with fights, shops and a boss)

1. Main menu, **Run**, **Choose length and squad**, **Short**. Pick Welt, Madara and Archer (you start with 3 heroes and 0 gold).
2. Take one fight. An easy fight pays 10 gold, a hard one 20.
3. **Buy** in the **Shop**. Most heroes cost 1 gold. **Refresh** (1 gold) shows five new ones. If Alice is offered, buy her.
4. **Merge:** get three copies of one hero and they join into a stronger one. Buy two more of a hero you already own. The offers are random, so it may not happen.
5. **Weapon:** each won fight drops one. Press **Weapons** and drag it onto a hero.
6. Walk to the **boss** (the last stop). A Short run is about 5 stops. It may not fit your time: stopping after any fight is fine.

## Steer around these tonight

| Avoid | If you do it anyway |
|---|---|
| Continuing an old run | a run saved before 02:19 on 1 January is refused on the menu. Press **Run**, then **Abandon and choose** |
| Unfinished heroes on the **Battle** team screen: DIO, Giorno, Jiraiya, Jolyne, Joseph, Josuke, Kurama, Mecha-Naruto, Silver Wolf, Train, Lancer | they may still be offered there until tonight's fix joins. Expect missing sounds, poses or pieces |
| Shisui, Minato and Hashirama | they have no sounds of their own (sounds were being added tonight) |
| Acheron and Kafka close-up | the hero can slip almost out of view for a moment while stepping back |
| The **Long** run | it is the hardest and least tried. Stay on Short |
| A full back row (10 heroes) in a run | enemies cannot hit it, and in tests it won every time. The run looks far too easy |
| Showing a lost fight | pause, **Leave**, then **Continue** restarts that fight for free |
| **F9** and the other **F6 to F10** keys | these are developer tools. F9 reloads the game data and restarts the fight |
| Menu entries **Animations** and **Rehearsal** | tools for building the game, not for showing |

Three spots where a reviewer found nothing wrong by reading the code, but only a real try can prove it (not checked tonight):

- A move whose animation (the body movement) repeats: **Sonic Rush**. Sonic may keep running afterwards.
- Two of your heroes falling in the same enemy turn.
- Opening the pause box right after the last enemy falls.

Also not checked on a real screen tonight: the main menu, the boss fight, real button clicks on save and continue, and most new sounds.

## If something goes wrong

- **A fight looks stuck or broken, in Golden battle:** press **Esc**, then **Restart battle**.
- **The same, in a run:** press **Esc**, then **Leave (run is saved)**, then **Continue**. There is no Restart in a run.
- **A run is broken:** main menu, **Run**, then **Abandon and choose**, and pick **Short** again.
- **The game freezes or closes:** go back to Godot and press **F5**.

## Bottom line

Show Welt, Madara, Archer and Alice in the Golden battle, then a new Short run, and don't pick heroes outside your list.
