# Menus and navigation outside the battle screen (31 December 2026)

> **Read this first.** No dead end or crash found. Worst trap: on a reward stop, pressing confirm twice throws away the weapon shop.
> Next: Escape on the team screen leaves the run for the main menu without asking, and a weapon sells with no question.

Found by reading the code. Nothing was run. Line numbers are from main as read this evening; a helper (`helper-16`, queue rows R13 and
R20) is changing some of these screens, so lines may move. What those rows and `menu-and-display-audit.md` already list is not repeated.

**Words used here**

- **Focus** is which button the keyboard or gamepad is on; pressing confirm (Enter, Space, gamepad A) presses that button.
- A **pop-up** is a window drawn over the screen, such as the hero shop.
- The **hub** is the team screen with the map that you stand on between fights.

## Findings, worst first

### 1. One confirm press too many loses the weapon shop
- **You do:** open a reward stop that has a weapon shop, and press Enter or gamepad A again.
- **Happens:** the focus starts on **Continue**, not on the shop, and Continue leaves at once. The shop is gone for good, and with it
  the only place that sells extra team slots. Escape on the same screen does ask "Leave the item shop behind?"; the button does not.
- **Should:** focus starts on the shop, and Continue asks the same question while the shop has not been visited.
- **Where:** `game/run_ui/run_reward.gd:25` and `:27`; the question is only in `_on_back`, `:38`. Size: small.

### 2. Escape on the hub leaves the run without asking
- **You do:** press Escape or gamepad B on the hub with no hero picked up, for example once more after closing the shop.
- **Happens:** the game saves and jumps to the main menu. Nothing is lost (Continue brings you back), but it feels like being thrown out.
- **Should:** ask "Save and quit?" first. The play guide describes today's behaviour, so change it too.
- **Where:** `game/run_ui/run_screen.gd:72-79` presses the button made at `game/run_ui/team_hub.gd:139-145`. Size: small.

### 3. A weapon sells on one press, with no question
- **You do:** pick a weapon in the Weapons window and press **Sell weapon for N gold**.
- **Happens:** it is sold at once, with no way back, even a merged one or a hero's own weapon. Selling a hero does ask first.
- **Should:** ask the same way for a weapon.
- **Where:** `game/run_ui/weapon_modal.gd:166` and `:365`. Size: small.

### 4. No settings or controls list during a run, except by leaving it
- **You do:** want to turn the sound down or look up the keys while on the hub, reward or weapon shop screen.
- **Happens:** the hub has Shop, Weapons and Save and quit only. The gamepad's Start button (pause in a fight) does nothing.
- **Should:** an Options button on the hub that opens the same window as the main menu.
- **Where:** `game/run_ui/team_hub.gd:131-145`. Size: small.

### 5. A merge made in the shop is announced behind the shop
- **You do:** buy the third copy of a hero in the shop.
- **Happens:** you hear the merge sound, but "Merged! ..." and the flash are drawn on the hub, which the shop pop-up covers. The message
  lasts 1.8 seconds and is not shown again after closing. Not confirmed by a picture: read from the order the parts are drawn in.
- **Should:** show the message inside the shop, or hold it until the shop closes.
- **Where:** `game/run_ui/shop_modal.gd:214`, `game/run_ui/team_hub.gd:316-333`. Size: small.

### 6. A dimmed button does nothing and often does not say why
- **You do:** click **Buy XP**, **Extra team slot**, **Unequip** or an item shop **Refresh** when you cannot use it.
- **Happens:** nothing, not even the "no" sound. Hero and weapon cards say why ("Not enough gold", "Bench full", "Bag full");
  Buy XP, Extra team slot and Unequip say nothing. The weapon shop's "Refresh needs N gold" can never appear, because the button is
  switched off before it can be pressed. The hero shop does show it.
- **Should:** a short reason next to each switched-off button.
- **Where:** `game/run_ui/shop_modal.gd:136`; `game/run_ui/item_shop_screen.gd:74`, `:82`, `:148`;
  `game/run_ui/weapon_modal.gd:170` and `:360`. Size: small.

### 7. Settings are lost if the game window is closed while Options is open
- **You do:** change volume, full screen or window size, then close the game with the window's X or Alt+F4.
- **Happens:** those three are written to disk only when the Options window is closed, so the change is forgotten.
  (Flashes, subtitles and sharp picture are written at once.)
- **Should:** write each change as it is made.
- **Where:** `game/main/options.gd:425-429`. Size: small.

### 8. "Start now" forgets your run length after a restart
- **You do:** play a Normal or Long run, close the game, open it again and press **Run**.
- **Happens:** the answer reads "Start now (Short)". The squad is remembered in the saved profile; the length is held in memory only.
- **Should:** save the last length with the squad.
- **Where:** `game/run_ui/run_session.gd:22`, `game/run_ui/run_difficulty.gd:165`, `game/main/main_menu.gd:382-383`. Size: small.

### 9. Developer words on screen
- Kiana can be bought in a run, and the shop lists her moves as "Basic (placeholder)", "Light (placeholder)" and so on
  (`content/moves/kiana_basic.tres:14` and her other move files; shown by `game/run_ui/shop_modal.gd:188-192`). The play guide
  already says her moves are not designed yet.
- "Sold out in the pool" (`game/run_ui/shop_modal.gd:202`); the pool is the hidden stock of hero copies. Say "Sold out".
- "This shop is only here at this reward node" (`game/run_ui/item_shop_screen.gd:90`) and "A longer run has more nodes before the
  boss" (`game/run_ui/run_difficulty.gd:42`). Say "stop". Size: small.

## Looked at and fine

In the screens read: main menu, team select, the hero collection and the run screens set focus when they open; the hero shop, weapon,
sell and question pop-ups close with Escape; no crash on an empty weapon bag or an empty shop slot; no gameplay number that belongs in
`content/` was noticed.

Not read: the pause menu's squad page, the controls table, the hero detail text panels and look picker, parts of the hero collection
page, and the victory screen's button handling.

## Work rows

| ID | Work | State | Size | Done when |
|---|---|---|---|---|
| NV1 | Reward stop: focus the weapon shop, and Continue asks before losing an unvisited shop | READY | small | a test shows two confirm presses do not lose the shop |
| NV2 | Hub: Escape or B asks before save and quit | FOR OWNER (ask, or keep it instant) | small | the question shows; "Save and quit" button still works |
| NV3 | Ask before selling a weapon | READY | small | one press never sells |
| NV4 | Options button on the hub | READY | small | volume can be changed mid-run; keys reach the button |
| NV5 | Show the merge message where the shop does not cover it | READY, after R13 | small | a picture after buying a third copy shows it |
| NV6 | A reason beside every switched-off button | READY, after R13 | small | each of the four buttons says why |
| NV7 | Write volume, full screen and window size as they change | READY | small | a test changes the volume, never closes Options, and it is saved |
| NV8 | Remember the last run length | READY | small | after a reload, "Start now" names the last length |
| NV9 | Replace developer words; give Kiana's moves plain names | READY | small | no "(placeholder)", "pool" or "node" on these screens |
