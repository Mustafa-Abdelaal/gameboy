# Can the battle screen freeze, crash or show the wrong thing?

Written 31 December 2026 from reading the code only. Nothing was run and nothing was changed.

> **Read this first**
> I found no freeze that happens in normal play. But the battle screen has no time limit anywhere, so any small mistake in a hero's files could freeze a fight for good.
> The best thing to add before more heroes join is one safety time limit.
> Acheron and Kafka have everything a fight needs, but their hits are drawn as pistol shots.

## How the battle screen works, in short

The rules part of the game works out a whole turn at once and hands the screen a list of things to show: "Kafka uses her light attack", "the enemy loses 120 health", "the enemy falls". The screen shows them one by one and **waits** for each to finish. Only then does the next turn start.

So a freeze means that the screen waits for something that never comes. That is what I looked for most.

"Proved" below means that I followed the code from start to end. "Possible" means that nothing prevents it, but I found no case in today's files. Line numbers are from the evening of 31 December.

## Freezes: none proved, four possible

### 1. No wait has a time limit (possible, the most important one)

**What you would see:** the move ends, everyone stands and breathes, and no buttons come back. Only the pause menu helps.

The screen counts the hits, sounds and effects that are still playing, and waits until the count is back at zero. If one of them stops halfway because of a script error (a mistake that makes the code give up at that line), its count never comes off. The screen then waits forever. A hero with a faulty file is the most likely cause.

- **Where:** the main wait is `_drain_hits()` in `game/battle/battle.gd:2525`. The same pattern without a limit is in `_wait_for_mark` (2505), `_finish_ultimate` (1738), `_play_together` (1764), `_start_after_arrival` (1247, the wait before the first turn) and the end of the fight (2115). In `game/battle/cue_player.gd` it is in `_until` (338), `let_body_finish` (412), `hit` (475) and `_wait_for` (582).
- **Fix:** give these waits one shared, generous limit, stored in `content/presentation/battle_presentation.tres`. When it runs out, print a warning that names the move, set the count to zero and go on. The limit must be longer than the longest ultimate, and must not count time spent in the pause menu.

### 2. An attack animation that repeats itself (possible)

**What you would see:** the hero does the attack again and again, and the hit never lands.

Some animations are saved as "looping", which means that they start again when they end. The code switches looping off for some animations, but not for attacks. If an attack were saved as looping and its last hit came right at its end, the screen could miss that moment every time round.

- **Where:** `_play_attack_clip` (1154) and `_play_clip` (980) in `game/battle/combatant_view.gd`. Two similar functions, at 1075 and 1092, already do it right.
- **What I checked:** no animation with hit times is recorded as looping in the 35 `pipeline/*/clips.json` files. Some animations are not in those files, so I can't tell for them: Acheron's heavy attack, Alice's four casting moves, two of Madara's, one of Mydei's, Welt's ultimate, and those of Ashbrand, Brann, Liora and Tamsin.
- **Fix:** switch looping off when an attack animation starts. Idle must keep looping.

### 3. A chosen move that gives back nothing (possible)

**What you would see:** you press a move, the buttons go away and nothing else happens.

If the rules refuse a move, they return an empty list. The screen then stops without bringing the buttons back. I found no way to cause it today, because the screen checks the move first.

- **Where:** `_play()` in `game/battle/battle.gd:1713`, called from `_confirm_selected` (3249).
- **Fix:** if the list is empty and a hero is choosing, show that hero's buttons again and print a warning.

### 4. An error while the end panel opens (possible)

**What you would see:** the fight is won, but no panel with "Continue" appears.

- **Where:** `_show_end` (3292) and `_show_run_end` (3398) in `game/battle/battle.gd`. I found no actual error in them. A time limit does not help here.
- **Fix:** none needed now. Remember this place if it ever happens.

## Crashes: none proved, one weak spot

### 5. Some lookups don't check that the fighter is on the stage (possible)

**What you would see:** in the normal game, one health bar or effect fails to update and the fight goes on. If the game was started from the Godot editor, it stops at the error, which looks like a freeze.

Each fighter on the stage has a body and a health bar. Support heroes, who help from the side, have neither. Most of the code checks for that first, but some lines don't.

- **Where:** health bars in `game/battle/battle.gd` at 1959, 1989, 2068, 2143, 2145, 2426 and 2632. Bodies at 1992, 2090 to 2092, 2139, 2149, 2351, 2358, 2665 and 2708.
- **Why it is safe today:** nothing targets a support hero. The one route I found is energy: a support move that gives its own hero energy would reach line 2068. I checked all 20 support moves and none does.
- **Fix:** add the same check that the other lines have, at 2068 first.

## Wrong-looking or unfair: six

### 6. You can lose a won fight by giving up at the wrong moment (proved)

**What happens:** in a run (the map mode with the shop), the last enemy has fallen and the winning moment plays. If you open the pause menu then and press "Give up", you go to the menu before the win is recorded. The gold is not paid.

- **Where:** the give-up path at `game/battle/battle.gd:3368` leaves at once. The win is only recorded in `_show_run_end` (3398), after the winning moment.
- **Fix:** record the win as soon as the rules say the fight is over, or don't let the pause menu open between the last blow and the end panel.

### 7. F9 restarts the fight for any player, without asking (proved)

F9 is a developer key that reloads the game's data. It works for everyone and nearly any time.

- In endless mode it throws away your progress and starts again at wave 1.
- On the end screen of a won run fight, it starts that fight again. The gold is not paid twice, but the panel then says "Gold won: 0".
- In a run, your heroes keep their old numbers, so a balance change does not reach them.
- I found no freeze or crash from it. Old moves notice the restart and stop.
- **Where:** `_unhandled_input` (596) and `reload_content` (1380) in `game/battle/battle.gd`.
- **Fix:** accept F9 only in a developer version of the game, and not while the end panel is open. **Tonight: don't press F9 during a run you care about.**

### 8. Acheron and Kafka hit with a pistol effect (proved in the code, not seen on screen)

**What you would see:** a muzzle flash and a bullet line, in amber, when Acheron swings her sword.

A hero can name an "effect style", which says how a hit is drawn: gun, sword cut, slam and so on. A hero without one gets the shared default, and that is an amber gun.

- **Where:** `_style_for` (2325) in `game/battle/battle.gd`. The default is `content/presentation/styles/gun_amber.tres`.
- **Who:** Acheron, Kafka, Madara, Gilgamesh, Gintoki, Jotaro, Kenshiro, Naruto (Last), Phainon, Vexa and Orrin have no style in their default look. Several enemies have none either and get the enemy default.
- **Fix:** give each hero a style in the skin file. No code is needed. For Kafka a gun may be right, but in her own colour. Look at each hero first, because some moves may hide it behind their own effects.

### 9. The "has fallen" message can name the wrong hero (proved)

When a hero falls and someone from the back row can step in, a message says who fell. With two fallen heroes it names the last one in the row, while the new hero takes the place of the first.

- **Where:** `_show_replacement_prompt` in `game/battle/battle.gd:3258`.
- **Fix:** stop at the first fallen hero (one `break`).

### 10. More bright flashes than the limit of three a second (proved)

The game has a "flash limiter": one shared part that allows one big flash at a time, with at least 0.34 seconds between two. An effect has to ask it. When it says no, the effect is drawn dim. This protects players who are sensitive to flashing light.

**`_slash()`, the sword crescent, does not ask. Confirmed.** It also ignores the player's own "flashes off" setting. It is drawn on each sword or bite hit, and a second time on each heavy or critical one. The work list already has a row for the limiter half ("The sword crescent effect asks the flash limiter").

These also skip the limiter. All are in `game/battle/effects_player.gd` unless another file is named:

| Effect | Line | Obeys "flashes off"? |
|---|---|---|
| Sword trail and bullet line, `_ribbon()` | 457 | No |
| Glow and light on each hit, `_flash()` | 362 | Yes |
| Star, glow and rings of a heavy or ultimate hit that is not critical, `_anime_hit()` | 668 | Yes |
| Flash at the gun, `_muzzle_flare()` | 446 | Yes |
| Speed lines around a hit, `_lines_pulse()` | 785 | Yes |
| White flash, star and ring when someone falls, `defeat()` | 1236 | Yes |
| White flash when a status lands, `status_applied()` | 1359 | Yes |
| Bleed star, `bleed_tick()` | 1497 | Yes |
| Light changes written in a move's timeline | `cue_player.gd:947` | Yes |
| Effects from another game's timing sheet | `cue_player.gd:1222` | Yes |
| Effect scenes whose `flash_gated` switch is off | `scene_fx.gd:50` | See the scene |

These already ask: the full-screen flash, the finishing flash, the star of a critical hit, the ultimate's burst, the boss break, the ink-style impact picture, the screen effects and the flash on a body.

It matters for the new heroes: two hits of Acheron's light attack are 0.15 seconds apart, and two of Kafka's are 0.22 seconds apart. Each hit draws a new glow and star.

- **Fix:** work out the "draw it dim" answer for all big hits in `_anime_hit`, not only critical ones, and pass it to `_slash`, `_ribbon` and `_flash`. Small everyday glows can stay as they are if they are small on screen. That needs a look at a film.

### 11. Hits land all at once if an animation is too short (proved, no case found)

If an animation ends before its last hit time, all hits that are left land together. This is on purpose, so that the fight goes on. Acheron's and Kafka's hit times all fit.

## What a new hero can leave out

I followed Acheron and Kafka through the code. Nothing they miss stops a fight.

| Missing thing | What the game does | Acheron and Kafka |
|---|---|---|
| Animation | Warns once, then lands the hits | All there |
| Hit times | Lands the hits without waiting | All there, and the counts match |
| Camera move with an unknown name | Warns once from a move's timeline, **says nothing** from the battle itself | Both ultimates have theirs |
| Camera recorded with the animation | Uses the shared shots | Not connected, though the files exist |
| Prop, scenery, face or effect | Warns once and skips it | Nothing missing |
| Voice | Silence, no warning. The fight never waits for a voice | None |
| Own swing and hit sounds | Uses the shared sounds | None |
| Portrait | A coloured tile with the first letter | None in the hero portrait folder |
| Effect style | The amber gun | None, see finding 8 |

## The end of a fight

- **Leaving, restarting and the next wave are safe.** The battle keeps a number that goes up each time. After each wait, the old move compares the number and stops if it changed. I found no wait in `battle.gd` that forgets this.
- Leaving also sets the music, the pause and the game speed back to normal, and frees the flash limiter.
- The one gap is giving up during the winning moment (finding 6).

## Checked and safe

I suspected each of these and then ruled it out:

- **A kill while Jotaro stops time.** Deaths wait until his ultimate is over, and everyone is set moving again first.
- **Pressing the ultimate in an enemy's turn.** It waits in line and fires at the next turn. Each hero can have only one in line.
- **A hero who dies with an ultimate in line.** It is taken out of the line.
- **A second click on a target, or two moves at once.** The first click closes the choice.
- **A target that dies while you choose.** A new one is picked.
- **A defeated body.** It stays on the stage until its fall has played.
- **Old hits that look at the next move's hit times.** All hits finish before a new move starts.
- **The other files in `game/battle/`.** I searched all of them for waits. Those outside the main files are short timers or a fixed number of frames, so they always end. The developer tools were left out.

## Where each hero's own camera and sound choices are read today

This is for the next step, which moves these choices into one list per hero (`docs/research/2026-12-31/hero-camera-and-sound-lists-plan.md`).

**Camera**

| When | Where |
|---|---|
| During a move, from its timeline | `game/battle/cue_player.gd`: `_fire` (669 to 672), `_camera_move` (1423) |
| Camera recorded with the animation | `game/battle/cue_player.gd`: `_clip_cue` (1399), reads `clip_camera` in the hero's skin |
| Hero picks a move or target | `game/battle/battle.gd`: `show_pick` at 991, 3121, 3160 and 3223 |
| Whose turn it is | `game/battle/battle.gd`: `show_turn` at 864, 1227, 1853 and 2814 |
| Close shot of one fighter | `game/battle/battle.gd`: `show_actor` at 3730 and 3737 |
| Last kill, victory, stagger, boss, new wave | `game/battle/battle.gd`: `play_named` at 3599, 3676, 2042, 1369 and 2246, 1299. Also `game/battle/battle_entry.gd:82` |
| Where a name becomes a real shot | `game/battle/camera_director.gd`: `show_actor` (630), `play_named` (841) |

**Sound**, in `game/battle/battle.gd` unless another file is named

| When | Where |
|---|---|
| Hero's own swing or hit sound | `_own_sound` (2591) |
| Swing, with the move's voice | `_sfx_swing` (2599) |
| Hit: own sound, else a shared one by weight | `_sfx_hit` (2610) |
| Getting hurt | `_sfx_hurt` (2474) |
| Falling | `_present_fall` (2131) |
| Turn start and pistol reload | 1840 to 1848 |
| Ultimate blast | 1874 |
| Entrance | `_enter` (1307), `_foe_line` (1327) |
| Sound written in a move's timeline | `game/battle/cue_player.gd` at 657 and 1391 |
| Voice lines | `game/battle/voice_director.gd`: `_line` (144), `_team_line` (157) |

**What to fix before or with that step**

- **Before:** the safety time limit (finding 1). A wrong name in a new list should cost one effect, not the fight.
- **With it:** make `show_actor` and `play_named` warn once about an unknown camera name. Today they say nothing, so a typing mistake in a list would go unseen.
- **Any time:** all other findings. They don't touch the lists.

## Ready rows for the work list

These change shared battle code, so only one helper at a time should work in `game/battle/`.

| Item | State | Who | Notes |
|---|---|---|---|
| BH1 Safety time limit on the battle screen's waits | READY | Opus | Before the per-hero camera and sound lists. In `_drain_hits` and the other unlimited waits of `battle.gd` and `cue_player.gd`. The limit lives in `battle_presentation.tres`, is longer than the longest ultimate and ignores paused time. Done when a test with a hit that never finishes gets its next turn and one warning |
| BH2 A won run fight can't be lost by giving up during the winning moment | READY | Opus | `battle.gd` 3368 and 3398. Done when a test gives up after the last blow and the gold and the cleared map node are kept, and paid only once |
| BH3 Attack animations never loop | READY | Opus | `_play_attack_clip` in `combatant_view.gd:1154`. Done when an attack saved as looping still ends in a test, and idle still loops |
| BH4 The other bright effects ask the flash limiter and obey "flashes off" | READY | Opus | Do it together with the existing row about the sword crescent. Start with `_ribbon`, `_flash` and heavy hits in `_anime_hit` (`effects_player.gd` 457, 362, 668). Done when `test_impact_frame.gd` passes with Acheron and Kafka added |
| BH5 F9 works only in a developer version | READY | Opus | `battle.gd:596`. Not while the end panel is open. Done when a normal build ignores the key |
| BH6 The "has fallen" message names the right hero | READY | Opus | `battle.gd:3258`, one `break`. Done when a test with two fallen heroes names the first |
| BH7 Hit effect styles for heroes that fall back to the amber gun | READY | Opus | Skin files only, no code. Acheron and Kafka first, then the others in finding 8. Take a picture of a hit before and after |
| BH8 Small guards: empty move list, fighters without a body, unknown camera names | READY | Opus | `battle.gd` 1713 and 2068 plus the lines in finding 5, `camera_director.gd` 630 and 841. Done when each one warns once and the fight goes on |

## What I could not check

- **I did not run the game.** What happens after a script error, or when an animation loops, comes from how Godot normally behaves. I did not test it here.
- **Whether the unlisted animations are looping** (finding 2). That is stored inside large animation files. A short check in Godot would tell.
- **How the flashes really look.** I only know which effects skip the limiter, not how bright or large each one is on screen.
- **Files I searched but did not read in full.** In `game/battle/`: the smaller display parts (hero cards, buttons, boss bar, turn list), props, scenery, faces, companions, weapon trails and the hero-specific effects. I searched them for waits only, so an unchecked lookup could still hide there.
- **The shared sound player** (`game/audio/audio_hub.gd`), which I only searched in part.
- **All other heroes.** I followed only Acheron and Kafka through the code. For the rest I checked the looping record, the support moves and the effect style.
