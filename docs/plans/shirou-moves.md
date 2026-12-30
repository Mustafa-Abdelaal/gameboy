# Shirou Emiya: the build plan

> **Owner's answer, 26 December 2026. It wins over everything below:** "use Shirou UBW anime (from ufotable) as the correct reference when anything disagrees".
> So: teal arm lines, golden cloudy sky, no gears, tan jacket (`inbox/shirou/references/NOTES.md`). The actions come from the owner's design.

> **Read this first.**
> - **Source:** your design, `docs/handoffs/2026-12-26-owner-review/shirou-output-2.md` (the later, fuller one), with
>   `shirou-output-1.md` only where 2 is silent. The older brief `pipeline/shirou/briefs/Shirou_moves.md` was not used.
> - **Built so far:** the change of state (slice 2) and the look before and after it (slice 3: pipe, lines of light on the
>   right arm, lower waiting pose, pipe and swords changing places). His new moves are not. This is a plan, five move forms and one shot card (the ultimate's shot-by-shot list). A
>   "form" is the text file that says frame by frame what a move does.
> - **The five move forms pass the form checker.** The light keeps one warning: it runs 4.7 s and the usual limit is 4 s.
> - **The ultimate's card fails only because two sword models do not exist yet** (5 lines, all "there is no prop scene").
>   A prop scene is the file that puts an object on screen.
> - **He is in the UBW version:** school uniform, red jacket. The downloaded pack's undressed body is never opened.

Times below are seconds from the main hit (0.00). Frame numbers are in the forms (60 frames a second).

## The kit in our game

| Button | Before "Trace On" | After "Trace On" |
|---|---|---|
| Basic (gains 1 skill point) | hits with a plain pipe | same swing, reinforced pipe: stronger, glowing |
| Light (costs 1) | locked | Kanshou and Bakuya (black and white short swords), 3 hits |
| Heavy (costs 1) | Trace On: the change itself, no damage | Rho Aias: seven-petal shield on the whole party |
| Ultimate | locked | Unlimited Blade Works |

- Trace On is used once, lasts to the end of the battle (through swapping out, knockout and revive), and never wears off.
- From then on: visible circuits (the glowing lines of magic on his arm), a wider, lower idle (his waiting pose), and
  the music changes to EMIYA while he is on the field.
- Numbers (damage, energy, shield size) are placeholders: keep what `content/moves/shirou_*.tres` has now.
- Your design never mentions skill point costs, so ours apply.

## Where the two versions disagree, and what was taken

| Point | Version 1 | Version 2 | Taken |
|---|---|---|---|
| Pipe wind-up | weight on the back foot, level swing | lead foot forward, draw back, push off the rear foot | 2 |
| Pipe length | 1.3 to 1.7 s | 1.5 to 1.7 s, but its table adds to 2.25 s | table order, 2.8 s (the run in needs time) |
| Trace On hand | palm outward | a simple open hand | 2 |
| Trace On length | 3.5 to 4.5 s | about 4 s, table adds to 5 s | 4 s |
| Light voice | a short projection line | no line | 2 |
| Light length | 2.0 to 2.5 s | 2.2 to 2.5 s, table adds to 3.05 s | hits at 0, 0.45, 0.90 s; 4.7 s with run and freezes |
| Rho Aias length | 3.5 to 4.5 s | about 4 s, table adds to 5 s | 4 s |
| Ultimate length | 10 to 13 s, 12 shots | 10 to 11 s, 8 shots | 2, 10.9 s |
| Splash card (title picture) | none | 0.6 to 0.8 s | 2, using the picture already in the game |
| Ultimate frame table | | shots 3 and 4 are twice their stated length and some rows overlap | the stated lengths |
| Ultimate targets | "targets" | "target selection" | all enemies, as our game does now (question 3) |
| Japanese lines | only "Trace On" | chant lines given | 2 |

Changes forced by our rules (not in either version):
- **Basic and light go home with our instant return** 0.2 to 0.3 s after the hit, so the long walk back is gone.
- **Run in.** Neither version says how he crosses the 11.5 m to the enemy. He runs (question 1).
- **The slash in the ultimate is a light flinch**, not a damage number. The card allows one real hit, the sword shower.
- **The heavies end on a small "give" moment** (the frame where the shield or power arrives).
- His jacket and hair will not move: the model has no bones for cloth or hair.

## What the game cannot do today

| Missing | Where in the code | Smallest way to add it |
|---|---|---|
| Moves that change after Trace On | `game/combat/combatant.gd:99` sets the move list once; `battle.gd` (`_show_buttons_for`, about line 2540) picks a button by move kind | a second move list on the character, plus a "transformed" flag on the unit. Not a status: statuses are cleared at defeat and wave end |
| Keeping that state across swaps, waves, revive | `game/combat/battle_sim.gd:130` (`adopt_party`) | the flag lives on the unit and is never cleared |
| A heavy that only transforms him | `game/content_types/effect_data.gd` (effects with target "caster" exist) | one new effect, "transform", on Trace On |
| Locked buttons | `game/battle/action_button.gd:78` only greys a button out | a "Locked" label when the slot has no move yet |
| A different idle afterwards | `game/battle/combatant_view.gd:682` (`set_pair_idle`) already swaps an idle mid-battle | the same trick, with a "traced idle" name in his skin |
| Pipe, then swords, then a field sword in his hand | `combatant_view.gd:508-534` shows one weapon; `game/battle/traced_weapons.gd` handles the traced pair | pipe as his normal weapon, hidden during the light; pair from the existing traced system; field sword as a card prop |
| Circuits glowing | `game/battle/toon_body.gdshader` already has a glow setting driven by a mask in the skin picture | paint a circuit mask on the arms; the state turns the glow up |
| EMIYA that keeps playing and stops when he leaves | `game/audio/audio_hub.gd:413` (`set_music_override`) replaces the track from its start; `play_music` at 337 crossfades | a "hero theme" layer: fade in 1 s, remember the position, follow "is he on the field" |
| Choosing the ultimate's targets while the chant starts, with cancel | `game/battle/battle.gd:2596-2605` fires the ultimate at once with a default target | an aim step: chant intro, confirm or cancel; energy is spent only at confirm. Share it with the choose-move-then-target work |
| Seven-petal shield picture | the shield rule exists (`game/content_types/shield_effect.gd`, target "all allies"); only a ring and bubble are drawn (`effects_player.gd`, about line 1334) | one flower mesh scaled open; small shield marks stay |
| UBW in pale daylight | `content/presentation/stage_sets/shirou_unlimited_blade_works.tscn` is dawn orange and violet, and it opens with a ring of fire | change the colour values in that file; question 2 about the fire |
| Voices | no Shirou lines in `content/audio/audio.tres` or `subtitles.tres`, no rule in `voice_rules.tres` | record or collect Japanese lines, add subtitles |

## Move by move

### Pipe (basic), 2.8 s. Forms: `Shirou_Basic_PipeStrike`, `Shirou_Basic_ReinforcedPipe`

| Seconds | Body and weapon | Face, effect, camera, sound, enemy |
|---|---|---|
| -2.10 to -1.03 | runs in, pipe close to his body | focused; camera follows, hero left, enemy right |
| -1.03 to -0.40 | lead foot forward, turns, draws the pipe back, elbow close | eyes on the target; enemy raises its guard |
| -0.40 to -0.10 | holds, rear foot braced | slight push in |
| -0.10 to 0.00 | pushes off, one blunt swing | swing sound; thin trail |
| 0.00 to 0.30 | follow through | short freeze, small spark, metal impact, flinch |
| 0.30 to 0.60 | back in place, pipe ready | camera returns |

Reinforced differs only in: a restrained warm glow on pipe and arm before the swing, a warm pulse on the hit, a low
magic layer in the sound, and it ends in the traced idle. No voice line, a short effort sound.

### Trace On (heavy, first use), 4.0 s. Form: `Shirou_Heavy_TraceOn`

| Seconds | Body | Face, effect, camera, sound |
|---|---|---|
| -3.00 to -2.50 | stops, stable stance | gaze drops and returns |
| -2.50 to -1.20 | raises one open hand and holds it | camera moves to frontal three-quarter; faint circuits, low hum |
| -1.20 to -0.57 | holds still | 「トレース・オン。」 "Trace On."; circuits brighten up the arm; EMIYA fades in over 1 s |
| -0.57 to 0.00 | lowers the hand into the wider, lower stance | determined, eyes on the enemy |
| 0.00 to 1.00 | settles into the traced idle | low steady glow, camera returns. No blast, no magic circle |

### Kanshou and Bakuya (light), 4.7 s. Form: `Shirou_Light_KanshouBakuya`

| Seconds | Body and weapons | Face, effect, camera, sound, enemy |
|---|---|---|
| -2.70 to -1.80 | drops low; both swords draw themselves in his empty hands | two chimes; swords readable before he moves |
| -1.80 to -0.68 | rushes in | camera tracks; enemy notices and guards |
| -0.68 to -0.10 | plants, right blade back | |
| 0.00 | cut with one sword | thin line, sparks, flinch |
| 0.45 | cut with the other, the other way | second flinch |
| 0.63 to 0.90 | raises and crosses both | |
| 0.90 | both cut outward | crossed slash, longest freeze, pushed back |
| 1.20 to 1.50 | home, swords gone, traced idle | camera returns. EMIYA carries on; effort sounds only |

### Rho Aias (heavy, after Trace On), 4.0 s. Form: `Shirou_Heavy_RhoAias`

| Seconds | Body | Effect, camera, sound, party |
|---|---|---|
| -3.00 to -2.50 | plants feet, turns a little to the enemy | |
| -2.50 to -1.97 | raises one arm forward | camera closer on the arm |
| -1.97 to -1.40 | holds | small core appears, hum |
| -1.40 to -0.50 | braces | seven petals open together; camera widens; 「守る……！」 "I'll protect them!" (optional) |
| 0.00 | holds | shield marks on every ally, low pulse |
| 0.50 to 1.00 | lowers the arm | the big flower goes; the shield stays as a mark |

### Unlimited Blade Works (ultimate), 10.9 s. Card: `Shirou_Ultimate_BladeWorks`

Before it: press the ultimate, choose targets while the chant starts (circuits brighten, slight push in), confirm.
Cancel returns to the traced idle and costs nothing.

| Seconds | He does | Camera | World, sound, enemy |
|---|---|---|---|
| -9.30 to -8.60 | arm raised | splash card | title UNLIMITED BLADE WORKS |
| -8.60 to -7.60 | stands firm, hand out | frontal | chant goes on; 「無限の剣製。」 at -7.83; field of swords appears |
| -7.60 to -6.80 | hand lowers | high wide, still | pale sky, far gears, swords to the horizon |
| -6.80 to -5.20 | takes a random sword, sets, charges | side, moves with him | metal pull, footsteps; enemy guards |
| -5.20 to -3.80 | leaps, one slash at -4.60, springs back | full, from the side | short freeze, simple flinch |
| -3.80 to -2.20 | still travelling back, lands about -2.4 | far behind | swords appear one by one round the target, each with a sound |
| -2.20 to -1.20 | straightens, raises his hand | low behind | the whole formation hangs, clear |
| -1.20 to 0.80 | holds the hand out | over his shoulder, no cut | waves: small, larger, dense, final at 0.00; biggest shake, stagger |
| 0.80 to 1.60 | lowers the hand | battle view | world fades, traced idle, EMIYA loop. No victory pose |

## References

**Already here**
- `inbox/shirou/`: school uniform stills (folders `Shiro Uniform` and `Shirou Emiya`), sword pictures including
  `72干将・莫耶.png` (Kanshou and Bakuya) and `75時計配置e.png` (gear layout), and `converted/` models.
- `pipeline/shirou/references/lore.md`: sword patterns, the seven petals, the chant in both languages. Its UBW is a
  twilight sky; your design says daylight, so the design wins.
- `assets/weapons/twin_blades/` (both short swords), and `caliburn`, `gram`, `caladbolg`, `excalibur` (usable as field
  swords).
- The UBW world (`content/presentation/stage_sets/unlimited_blade_works.tscn` and Shirou's version of it).
- `assets/ui/shirou_ult_splash.png` and the effect already wired to it (`shirou_ult_splash`).
- `inbox/archer/references/`: Star Rail Archer videos, for the choose-then-confirm ultimate and the camera.

**To collect before building (stills or short clips in `pipeline/shirou/references/`)**
- Shirou swinging an ordinary object: grip, how untrained the swing looks.
- "Trace On": hand position, the circuit line shape and colour on the arm.
- His two-sword cuts in Unlimited Blade Works: how low he gets.
- Rho Aias opening: petal shape, how they unfold, colour.
- His UBW sword rain and the pale sky version of the world.
- The EMIYA track, and Japanese voice lines for him.

## Build order (one helper each)

| Slice | What | Main files | Done when |
|---|---|---|---|
| 1. References | the list above | `pipeline/shirou/references/` | each item has a picture or clip and its source |
| 2. The change of state | two move lists, flag, transform effect, locked buttons | `game/combat/`, `game/content_types/`, `content/moves/`, `content/characters/shirou.tres` | tests: locked before, open after, kept through swap, wave, revive |
| 3. Look of the state (**built 28 December**: `content/presentation/changed/shirou_trace.tres`, `game/battle/changed_body.gd`) | pipe model, circuit glow, traced idle, weapon swaps | `assets/weapons/`, `content/skins/shirou_default.tres`, `combatant_view.gd` | captured stills before and after |
| 4. Pipe and reinforced pipe | build the two basic forms | `pipeline/shirou/recipes/`, his skin | film passes the checks, you have watched it |
| 5. Trace On and the light | build both forms, circuit sounds | as above | same |
| 6. Rho Aias | flower mesh, form, team shield | `content/presentation/props/`, `content/moves/` | all four allies show the shield; same |
| 7. Music (**built 29 December**, not listened to) | hero theme layer, EMIYA | `game/audio/audio_hub.gd`, `content/audio/` | starts on Trace On, stops on swap or knockout, resumes; no replay of Trace On |
| 8. UBW daylight and swords | colours, two sword prop scenes | `content/presentation/stage_sets/`, `props/` | stills from the card's camera angles |
| 9. Ultimate | card to film, aim step with cancel | card, `battle.gd` | cancel keeps energy; works on small, large and flying enemies |

Slice 9's aim step is shared work with anyone building choose-move-then-target.

**Retired forms** (left in place, replaced): `Shirou_Basic_TraceOn`, `Shirou_Heavy_UnbendingStrike`,
`Shirou_Light_TraceAgain`, `Shirou_Ultimate_UnlimitedBladeWorks`. Because the folder now holds two cards, run the card
tools with the file path (or `--card`).

## Decided by the coordinator, 26 December (the owner may change any of it)

1. **Reaching the enemy:** he runs or dashes in and snaps back home, as the forms do.
2. **Opening of the sword world:** a clear fade into pale daylight, no ring of fire. The design says so ("no sunset or dark storm sky").
3. **Ultimate:** hits all enemies, with the confirm and cancel step.
4. **The light must be shorter than 4.7 s.** The design wants 2.2 to 2.5 s and the owner's rule is that a light ends quickly.
   Use a quick dash in place of the run and a shorter draw of the swords: 3.5 s at most in total. The three hits keep their
   spacing (0, 0.45 and 0.90 s) so they stay readable. Whoever builds slice 5 changes the form first.

## Where the anime and the design disagree (asked on 26 December, no answer yet)

References: `inbox/shirou/references/` (start with `NOTES.md`; `b3_circuits_open_hand.jpg` and `e2_ubw_field_large.jpg` show it best).

| Point | Owner's design | The Unlimited Blade Works anime | Built if the owner doesn't answer |
|---|---|---|---|
| Circuit lines on his arm | warm red-orange | teal | anime |
| Sky of his sword world | cool blue-white daylight | golden light behind torn clouds | anime |
| Gears in his sword world | far away, not dominant | none seen, they belong to Archer | none |
| How the world opens | clear fade | a line of fire over the ground, then white | short line of fire, then white |
| Jacket | red | tan school jacket, as on our model | the model's |
| Swords | a rain of swords on the enemies | pulled from the ground, or clashing in mid-air | the design's rain |

Reason: the owner's rule that existing looks must match. What he does, shot by shot, follows the design. These rows replace
decision 2 above. Slices 3 and 8 (his glow, his sword world) start only after an answer or when nothing else is left.
The voice files and the EMIYA versions in that folder have not been listened to by anyone.

## Voice files (added 2026-12-30, nobody has listened to them)

Files in `assets/audio/shirou/voice/`, record in `pipeline/shirou/voice/lines.md`. Ultimate timeline not changed.

| Ultimate moment | File | Seconds |
|---|---|---|
| anchor: 「体は剣で出来ている」 (plays when the ultimate starts) | shirou_chant_1 | 1.77 |
| chant, in order | shirou_chant_2, _3, _4, _5, _6 | 2.79, 2.06, 3.86, 4.97, 3.30 |
| the world appears: no recording of 「無限の剣製」 found; closest is 「この体は、無限の剣で出来ていた」 | shirou_chant_7 | 3.59 |
