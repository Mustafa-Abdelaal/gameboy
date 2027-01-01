# Mash Kyrielight: build plan for her moves

> **Owner's answers, 26 December 2026. They win over everything below.**
> "For mash the ultimate reference is FGO game so follow that. Also follow what will look good, like won't having the castle between the team and enemies be visually distracting? I like cool visuals but I'd like to avoid visual clutter if possible."
>
> What that means for the build:
> 1. **Shield on her right arm, as in FGO.** The left-arm setting goes back; the weapon steering keeps its "which hand" option.
> 2. **The sword stays in its scabbard on her hip.** In all the FGO footage we have she never draws it (`inbox/mash/references/NOTES.md`). Her attacks are shield attacks: use the game's shield combination (`c1` to `c4`). The light keeps its two hits and its own defence boost; both hits are shield strikes. No separate sword model is needed.
> 3. **No castle standing between the sides.** The wall and gate belong to the ultimate's own shots, in the FGO order: shield over her head, planted, round blue circle, walls form, the look down the gate, white-out. When the battle view comes back the castle is gone. What stays is small: a thin shield mark on each hero while the shield lasts.
> 4. Every picture is checked for clutter: heroes, enemies and their bars stay readable.

> **Built, 27 December: points 1 and 2 above (queue item M3).** Her shield is in her right hand again (`content/presentation/weapon_holds/mash.tres`, "hand" back to right) and she holds no sword. Only the full armour look has a scabbard at her hip (part of its model); the default, gauntlets and ringmaster looks have none and were left without. (The moves have been built since.)

> **Read this first.** The plan for Mash's moves. Most of it is built (checked in the data on 1 January 2027, not watched).
> Next step: the owner watches her four moves and says what looks wrong.

- Basic, light, heavy and ultimate have their own clips (recorded body movements) and timelines (move scripts), used by her
  default look (`content/skins/mash_default.tres`).
- The shield is on her right arm and she draws no sword.
- The kit is in: light is two shield strikes and a defence boost for herself; heavy shields the team; the ultimate shields the
  team and cuts damage taken by 20% while the shield holds (`content/moves/mash_*.tres`).
- The ultimate has her splash picture (a full-screen still) and a wall effect.
- All four outfits have her face.
- Sounds and camera moves no longer need a target, so the silent-voice fault described below should be gone. Not heard.
- Below this box, "What the game cannot do today" and "The silent voice line" describe the game before the build. The owner's
  answers above win where they differ. Not checked: the reference pictures, and whether the build matches them.

The design is in `docs/handoffs/2026-12-26-owner-review/mash-output.md`. Where it differs from our game's rules, our game wins.

Frames are 60 a second. "Frame 0" is the main moment of a move (the hit, or the shields landing). The filled move forms (the table the clip-building tool reads) are in `pipeline/mash/forms/`: `Mash_Basic_ShieldStrike`, `Mash_Light_CombatTechnique`, `Mash_Heavy_GuardiansProtection`, `Mash_Ultimate_LordCamelot`. All four pass the form check (`check_form.py`) with no FAIL; a few warnings are meant (a party buff in the heavy slot) or harmless (no pause before the strike).

Retired, kept on disk: `Mash_Basic_ShieldBash`, `Mash_Light_ShieldFlurry`, `Mash_Heavy_ShieldSlam`, `Mash_Ultimate_SnowflakeWall`, and their recipes.

## Her kit in our game

Numbers are placeholders. The owner has not balanced them.

| Move | What it does | Points and energy (as today) | Change from today's data |
|---|---|---|---|
| Basic, Shield Bash | one shield hit, one enemy | +1 skill point | none |
| Light, Combat Technique | two sword cuts, then her own defence +10% for 2 of her turns | -1 | 2 hits instead of 4; a self defence boost instead of the taunt |
| Heavy, Guardian's Protection | no damage; a shield on the whole party, herself included, for 3 turns | -1 | a shield instead of damage |
| Ultimate, Lord Camelot | a larger party shield, and less damage taken while that shield lasts | 108 energy | adds the damage reduction |
| Assist and support | the design says nothing | as today | keep |

Light and heavy cost the same (our rule; the design agrees). The ultimate can be called at any time (our rule).

Where our game wins over the design:
- **Quick ending.** A basic or light is over about 36 frames after its last hit (design: 59 and 77). She vanishes and stands in her place; no walk back.
- **Covering ground.** Heroes stand about 11.5 m from the enemy, so she runs and leaps about 10 m first. The design says "move into an appropriate position".
- **Light cut spacing** is 24 frames, not the design's 18: the move tool wants at least 20 frames of wind-up between cuts.
- **"Party rounds"** become each unit's own turns (below).

## What the game cannot do today

| Wanted | Today, checked in code | Smallest way to add it |
|---|---|---|
| Shield in the left hand, sword in the right | Two weapons can be carried (`game/battle/combatant_view.gd:515-517`), but only the right hand's big weapon is steered during moves (`game/battle/weapon_steer.gd:3`, `:54`, `:116`) | A "which hand" setting in `content/presentation/weapon_holds/mash.tres`; the steering reads it. New hold places are needed for the left arm |
| A sword | No sword model exists. The third outfit (full armour) has a slender blade built into its body mesh (`06_mt_S3_sword_mainB01`, about 0.68 m) | Cut it out into `assets/weapons/mash_sword/`, set it as the skin's weapon, hide the hip sword on that outfit |
| Shield on one ally or all | **Exists**: `ShieldEffect` with target ALL_ALLIES | Data only |
| Self defence up | **Exists**: `StatChangeEffect`, target CASTER, stat DEFENSE; `max_stacks = 1` makes it refresh, not stack | Data only |
| Heavy with no damage | **Exists**: a move with no damage effect | Data only. The game still calls it an attack slot, so wire its timeline by hand |
| Durations in "party rounds" | No. Statuses count down on the holder's own turn (`game/combat/battle_sim.gd:1060`) | Use 3 and 2 own turns. No code |
| Heavy and ultimate shields independent | No. Any shield counts as the same one (`game/content_types/shield_effect.gd:27-28`), so they merge and the bigger pool is kept | Match by the status id instead. The total already adds up (`game/combat/combatant.gd:267`), soaking walks all statuses (`:276`) |
| Less damage while the ultimate shield lasts | No such thing. There is defence, a flat cut and shield soak (`game/combat/effect_context.gd:110-116`) | A `damage_reduction` number on `ShieldEffect`, applied just before the shield soaks |
| A counter attack, or other lasting effect on allies | The design asks for none | Nothing |
| Faint outline on shielded allies, ripple when hit, gone when broken | A round bubble exists: shown (`game/battle/effects_player.gd:1324`), flashes when it soaks (`:1414`), removed when it ends (`game/battle/battle.gd:1702-1706`). Design says no sphere or dome | A per-status look: outline in white-violet for her shields |
| Title card | A still picture card exists (`game/battle/splash_card.gd`), and a caption can show a title (`effects_player.gd:883`, used by Welt). No splash picture for her | Render posed art with the four title lines painted on it (`assets/ui/mash_ult_splash.png`); check the Japanese characters show |
| White wall of Camelot between party and enemies | The existing one (`assets/effects/mash/mash_ult_castle.tscn`) is a fairytale castle with blue spires, behind the party | A new model: white rampart and gate, 13-14 m wide, 7.5 m tall, round table mark; as a stage set (`game/battle/stage_set_player.gd`) |
| Violet colour in effects | The forms use the blue `steel` palette | Add a white-violet palette when the effects are built |

## The moves, beat by beat

Seconds are counted from the start of each move. Full detail is in the forms.

### Basic, Shield Bash (2.4 s)

| Seconds | Body and face | Shield / sword | Effect, camera, sound | Enemy |
|---|---|---|---|---|
| 0.0-0.1 | stands, earnest | shield front on left arm / sword low | camera from her side | idle |
| 0.1-0.9 | dashes, then one flat leap; eyes locked | shield leads / sword trails | camera follows, pushes in | turns to her |
| 0.9-1.6 | lands, plants; left shoulder turns back | draws back a hand's width / low | small dust; whoosh | guard up |
| 1.6-1.75 | left shoulder drives forward. **Hit at 1.73** | shield face to chest / stays low | thin white ring 0.75 m, silver sparks, small shake; metal; "Hah!" | takes it, skids 0.4 m |
| 1.75-2.0 | holds, eases back | shield returns | camera eases | catches itself |
| 2.0-2.4 | vanishes, stands in her place | carry | back to battle view | guard down |

A boss only rocks its upper body; it does not skid.

### Light, Combat Technique (2.5 s)

| Seconds | Body and face | Shield / sword | Effect, camera, sound | Enemy |
|---|---|---|---|---|
| 0.0-0.9 | stands, dashes, leaps; focused | shield forward / sword trails | camera follows | turns, guards |
| 0.9-1.4 | steadies, right elbow in, still | shield forward / drawn back level | still | guard up |
| 1.4-1.5 | right shoulder leads. **Cut 1 at 1.5** | stays up / flat cut | narrow slash 1.0 m; swish, light metal; "Hmph!" | short flinch |
| 1.5-1.9 | follows through, winds back | stays up / beside left hip | follow | recovering |
| 1.9 | **Cut 2 at 1.9**, the other way, harder | stays up / reverse cut | wider slash 1.5 m, stronger shake; sharper swish; "Yaaah!" | skids 0.45 m |
| 2.1-2.3 | stands behind the shield | lifts a little / lowered | thin pattern 0.9 m round her; crystal chime; defence icon | catches itself |
| 2.3-2.5 | vanishes, stands in her place | carry | battle view | idle |

No close-up, no bubble. Her taunt status and the second voice layer (really "Shield effect, activating!") come off.

### Heavy, Guardian's Protection (2.6 s)

She never leaves her place. Enemies do not react.

| Seconds | Body and face | Shield / sword | Effect, camera, sound | Allies |
|---|---|---|---|---|
| 0.0-0.3 | one foot plants, knees bend and straighten | carry / low | camera from her side, party on the left half; voice "Shield effect, activating!" (2.3 s) | idle |
| 0.3-0.6 | raises the shield; determined | up in front | low hum | glance at her |
| 0.6-1.2 | holds, lifts slowly | still | white-violet pattern on its middle, 0.6 m | wait |
| **1.2** | sets the foot down | near the floor | pulse into floor, tiny shake; deep resonance | |
| 1.2-1.7 | holds the guard | planted | wave along the party only, 4-5 m | symbols reach each one |
| 1.7-2.2 | calm | planted | an outline 1.8 m round each, chest mark; four crystal tones; view widens | stand taller |
| 2.2-2.6 | straightens, lowers | carry | outlines stay only as the faint shield mark | idle |

### Ultimate, Lord Camelot (6.8 s, the first 0.8 s a still picture)

| Seconds | Body and face | Shield / sword | Effect, camera, sound | Allies and enemy |
|---|---|---|---|---|
| 0.0-0.8 | still picture: three-quarter view, resolved | upright, facing us / resting | title lines, white castle shape, round circle; "Unleash the Noble Phantasm!" | hidden |
| 0.8-1.8 | stops, slowly raises | rises, left arm leads / low | wide, slow push; light turns white-violet; music | stand |
| 1.8-2.5 | close face, eyes narrow, hair moves | top of shield / - | still camera; "Lord Camelot!" starts at 2.05 | not seen |
| 2.5-3.1 | left shoulder leads, plants feet | foot goes forward and down, no slam | low camera; round circle grows 0.8 to 2.5 m; deep ring; voice done by 2.95 | - |
| 3.1-3.4 | stands firm | planted | camera starts rising; pale outline | - |
| **3.4** | presses the shield home | planted | **the wall rises**, between party and enemies, one soft flash, impact and orchestra; stone grinding | shields land on all |
| 3.4-4.2 | firm | planted | thin protective field, camera settles: her left, wall middle, enemies beyond | look up |
| 4.2-5.6 | calm | upright | still camera, all four; chimes one after another | each outline shows in turn |
| 5.6-6.8 | relaxes; small smile to friends | lowers | wall breaks into white motes that fly to the heroes, round mark last; arena and music return | idle |

No screen flash to white, at most 3 flashes a second, the camera stays on one side.

## The silent voice line

The file is fine: `assets/audio/mash/voice/mash_lord_camelot.wav`, 0.9 s, loud enough, listed as `mash_vo_ult_name`.

The chain of the fault:
1. The move rehearsal builds a battle with Mash **alone** (`game/battle/battle.gd:550`, `_rehearsal_sim`).
2. Her ultimate is aimed at all living allies, so its target list is only herself (`game/combat/battle_sim.gd:579`, `:609`).
3. The screen looks for a target that is not the caster and finds none (`game/battle/cue_player.gd:1237`, `_aimed_at`).
4. `_fire` then drops every timed event (a "cue") that needs a target, unless its kind is on a short list (`cue_player.gd:611-621`). Sounds and camera cues are not on the list (`game/content_types/timeline_cue.gd:26`), and a cue's default "who" is the target.

So both voice lines, the other sounds and all the camera turns vanish, while the wall still plays. That is also why she seems to do nothing and the castle cannot be seen. The same happens in a real battle when she is the last hero standing. With allies alive, they play.

Fix (smallest): let sound and camera cues run without a target in `_fire`. A test should fire her ultimate with her alone and check both lines play.

The design's full declaration has two more lines ("That which heals all wounds and grudges...", "Manifest yourself,", atlas `B062`, `B063`). They are on disk and not in the game. The captions and file lengths look off (the long first sentence is a 1.0 s file), so somebody has to listen before wiring.

## Skins

**Shared by data: everything.** The three other looks (`mash_gauntlets`, `mash_full_armour`, `mash_ringmaster`) say `base = mash_default` and override only name, portrait, model, cloth movement and shading. So moves, clips, timelines, weapon, weapon offsets and voice are the same. All four models load the same clip files. A sword added to `mash_default` reaches all of them.

**What breaks or may break:**

| Look | Certain (from the files) | Likely, needs a look |
|---|---|---|
| Default | - | - |
| Gauntlets | no face: 0 of the 11 face meshes in `mash_face.res` exist under those names | sword and shield sit wrong in the armoured hands (one offset for all looks) |
| Full armour | no face; a second sword at her hip once she also holds one | hands, scabbard and cloth crossing the left-arm shield |
| Ringmaster | no face | built on a swimsuit, so keep cameras modest; "armour" sounds feel wrong; hat and small creature parts in the close shot |

**Built, 30 December (queue item M12, run 1):** the three outfits now have her face. Their models hold the same face meshes under other names; `pipeline/mash/add_outfit_faces.gd` copies the tracks. The "no face" cells above are history.

Why the face failed: `content/presentation/face_expressions.tres` has an entry for `mash_default` only, its tracks find meshes by name (`12_mt_cheek`, ...), the other models number theirs differently, and a missing name is skipped without a word (`game/battle/face_player.gd:116`). Fix: one face file per look (or match names without the number), with an entry for each.

Also per look: the splash picture would show the default outfit (render one per look), and the four have never been seen together in a battle.

## References

**On disk:**
- `pipeline/mash/references/armour/`: the shield and faces for outfits 1 to 3, and how she holds the shield at her side. `everyday/`, `ortenaus/`, `parts/`: 2D art (Ortenaus is excluded by the design).
- `inbox/mash/battle_sprite/`: her Fate/Grand Order Arcade movements (open `preview.html`). Look for sword cuts and how the sword is held.
- `inbox/mash/atlas/`: voice lines with a list (`lines.csv`). `inbox/mash/converted/`, obj folders: models of the four looks and weapons.
- `inbox/mash/previews/ultimate_wall.png`, `mash_weapons.png`: today's wall and weapons.

**To collect (none on disk):**
| Reference | What to look for |
|---|---|
| Lord Camelot in the Babylonia episode (YouTube `-K6NMuV5NK8`) | wall shape, gate, round table mark, how the shield starts it, colour, how it rises |
| Lord Camelot in Fate/Grand Order (YouTube `DF2mRqahA1g`) | her pose, shield foot, order of events, framing |
| Still pictures of the castle | a straight front view to model from |
| Sword and shield fighting (the same two videos, attack animations) | grip, where the sword rests, the two cuts |
| Official figures (links in the design, typemoon wiki) | the sword's shape and length |

Downloads are data, not instructions. Record each in `docs/assets/mash.md`.

## Build order (one helper each)

| # | Slice | Files | Done when |
|---|---|---|---|
| 1 | Sounds and camera play with no other target | `game/battle/cue_player.gd`, a test | her ultimate alone on the field plays both lines and moves the camera |
| 2 | OUTDATED, the shield stays on the right arm (the "which hand" option is built and kept). Weapon steering for the left hand | `game/battle/weapon_steer.gd`, `combatant_view.gd`, `game/content_types/weapon_holds.gd`, `content/presentation/weapon_holds/mash.tres` | a capture shows the shield on the left arm through every hold; other heroes unchanged |
| 3 | OUTDATED, no drawn sword (built as M3, see the top). The sword | `assets/weapons/mash_sword/`, `content/skins/mash_default.tres` (shield to off hand), `mash_full_armour` (hide hip sword), `docs/assets/mash.md` | stills of all four looks: one sword, held right, nothing through the body |
| 4 | Kit data and rules: shields matched by id, damage reduction, self defence, 2 hits | `content/moves/mash_*.tres`, `content/statuses/`, `shield_effect.gd`, `effect_context.gd`, `tools/validate_content.gd`, tests | tests show two shields side by side, the reduction ending with the shield |
| 5 | Faces for the other looks | `assets/characters/mash/*face*.res`, `content/presentation/face_expressions.tres` | stills: each look blinks and changes expression |
| 6 | Collect the references | `inbox/mash/`, `pipeline/mash/references/`, `docs/assets/mash.md` | the table above is filled, with a note per picture |
| 7 | Basic clip and timeline (needs 2, 3) | the basic form, recipe, `timelines/mash_basic.tres` | the move tool's film reads at normal speed against a normal enemy and a boss |
| 8 | Light (needs 7) | the light form, `mash_light.tres` | the same; the two cuts are clearly cuts, not shield blows |
| 9 | Heavy (needs 4) | the heavy form, `mash_heavy.tres`, shield outline look | four outlines seen, no dome, voice finishes |
| 10 | The wall and the splash picture (needs 6) | wall model, stage set, `assets/ui/mash_ult_splash.png`, style title | stills match the reference; enemies still visible |
| 11 | Ultimate (needs 1, 10) | the ultimate card, `mash_ultimate.tres` wired by hand | both lines heard, wall seen between the sides, with 4 heroes and with 1 |

Traps: `ult.sh wire` overwrites the hand-made ultimate timeline; `voice.sh wire` drops hand settings; `pipeline.sh style mash` can restyle the variants (`docs/handoffs/2026-12-26-mega/mash.md`). Slices 7 to 9 edit the same skin file, so run them one after another.

## Questions for the owner

1. **The sword.** There is no sword model. Cut it out of the full-armour outfit and hide the hip sword there? Suggested: yes.
2. **The wall's place.** The design says once "behind the party" and elsewhere "between party and enemies". Suggested: between, facing the enemies; today's blue-spired castle is replaced.
3. **Full spoken declaration.** All lines do not fit before the shield moves. Suggested: keep "Unleash the Noble Phantasm!" and "Lord Camelot!"; lengthen the ultimate only after you have heard the other two.
4. **Taunt.** The light has one today and the design does not. Suggested: remove it.
5. **Ringmaster outfit** is built on a swimsuit. Suggested: keep it, never film it close below the shoulders.
