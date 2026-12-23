# Is Alice's model ready to animate? (2026-12-23)

**Verdict: not yet.** The body plays real clips well, but her fingers and toes are not connected, her face is two colours, and she has no standing pose of her own.

Words: a **bone** is one joint of the model's skeleton. The **bone map** (`pipeline/alice/bonemap.json`) says which of her bones is which standard human joint; only mapped bones get moved by clips. A **blend shape** is a stored face change (eyes shut, mouth open) that can be faded in. A **clip** is one saved movement.

## Problems

| What is seen | Cause | Fix | Size | Before animating? |
|---|---|---|---|---|
| Hands stay flat, stiff paddles in every clip | She has 5 fingers x 3 joints a hand, all skinned, but the map lists only one: `IndexProximal` = `Finger11`, which is the **middle** index joint | Map `Finger0/01/02` thumb, `1/11/12` index, `2x` middle, `3x` ring, `4x` little; re-import; rebuild her clips (finger naming order is assumed: check on a picture) | medium | **yes** |
| Toes never bend; no foot roll | `Bip001 L/R Toe0` exist (236 skin points each) but are unmapped. The earlier digest's "no toe bone" is wrong | Map `LeftToes`, `RightToes` in the same pass | small | **yes** |
| Upper back bends less than in the source clip (inferred) | `Bip001 Spine2` unmapped, so `UpperChest` is missing | Map it in the same pass | small | **yes** |
| White "mask" over eyes and forehead, darker chin, hard edge | The upper face is in the `Face_Eye` mesh, drawn with a plain bright material (`alice_eye_mat.tres`); the mouth area uses the cartoon shader (`alice_face_mat.tres`) | Give the upper face the same shader and shading picture, keep the eye holes | small-medium | **yes** |
| Stands stiffly, one forearm held out, as Welt does with his cane | Idle, hits, stun, death are Welt's (male) clips | Female idle first (every attack starts and ends on it); the rest is task G82 | medium | **yes** (idle) |
| Back train and sleeves move as stiff boards (sleeves: from setup, not seen) | No springs on `SkirtC`, sleeves, hat ornaments, hair `A B C E J01 K M` | Add chains in `pipeline/alice/cloth.json` | medium | no (tune with the first strike) |
| Dress may cut through calves or the floor (not proven) | No lower-leg or floor blocker; lowest body point is 3 cm under the floor at rest | Add lower-leg blockers, check in a strike | small | no |
| From the battle camera hair hides torso and arms | Waist-length hair, camera behind her | Choose poses that reach out to the side | none (design) | no |
| Upper-arm twist could pinch (not seen) | `+UpperArmTwist`, `ForearmTwist` bones are skinned but nothing turns them | Watch wrists and shoulders; act only if seen | small | no |
| The animation skill cannot read her moves yet | `pipeline/alice/moves-owner.md` (your own words) exists, but the `animate-moves` skill reads `pipeline/alice/moves.md`, one line per move; neither that nor a recipes folder exists | Turn the owner text into the moves sheet | small | **yes** |

## 1. Skeleton

- 172 bones. Height about 2.09 m to the top of the ornaments (1.96 m in `content/body_profiles/alice.tres`), head joint 1.54 m, hips 1.02 m, knee 0.58 m, ankle 0.11 m.
- Present: hips, spine, chest, neck, head, shoulders, arms, hands, legs, feet, one index joint a hand.
- Missing from the map: toes, upper chest, all other finger joints, jaw, eyes, root. Jaw and eyes are not needed.
- Rest pose: arms angled down (A shape), legs straight down, feet forward. The arm bones' own axis is sideways, not along the arm; the importer corrects imported clips.
- Extra: twist bones, sleeve, skirt, ribbon, hair, hat, ear and knee-ornament bones.

## 2. Real clips on her

Shown: Welt idle (`Shared_welt_idle`), Welt skill cast (`Shared_welt_light`), Saber's skill lunge (`saber__Ani_Skill01.glb`). The lunge was imported only into a throwaway copy of the project in `/tmp` (`import_clip.sh` options `--out-lib --no-attach --no-record --fit-body --fingers`); her libraries are unchanged.

- Arms, shoulders, knees: no breaks seen. Feet stay on the floor in idle and cast.
- Lunge: the importer had to push arms out of the body on 22 of 83 frames (up to 9.5 cm, one arm turned 53 degrees). It is a two-handed sword clip, so her empty hands clasp oddly.
- Fingers: no finger movement came across (the lunge clip has 0 finger tracks, Welt's library clips too).
- Hair and dress: the contact sheets have no cloth springs. One in-game still of the lunge showed nothing clearly through the body, but hair hid much of it. **Cloth in a strike is only partly checked.**

## 3. Clips and moves today

- `alice_anims.res` (`custom/`, 20 hand-written): AliceCastSpark 1.15 s, Twin 1.8, Sigil 2.55, Grand 3.4, GrandPulse 1.5, plus 15 generic (Idle, Slash, Hit, Defeat, Victory, runs...).
- `alice_imported.res` (14): Welt idle, basic, light, ultimate, hits, stun, defeat; stock spell cast and victory; 2 dances.
- `alice_stock.res` (38 free Mixamo clips): idles incl. `Stock_Female_Idle`, kicks, punches, sword swings, casts, hits, deaths.
- The skin plays the `AliceCast*` clips for her four attacks; Welt's for idle and reactions. Timing files exist for basic, light, heavy, not ultimate.

| Move (`content/moves/alice_*.tres`) | Damage x attack | Skill points | Energy |
|---|---|---|---|
| Basic "Spark Hex" | 0.95, 1 hit | +1 | +24 |
| Light "Twin Comets" | 1.68, 2 hits (2:3) | -1 | +29 |
| Heavy "Crimson Sigil" | 1.68, 3 hits | -1 | +29 |
| Ultimate "Grimoire of Falling Stars" | 2.11 all enemies, 2 hits | 0 | costs 101, gains 5 |
| Assist "Chip Shot" / Support "Battle Aura" | 0.42 / +10% squad attack | 0 | +15 / 0 |

## 4. Face

49 blend shapes, no face bones for expressions (setting them on the model works; eyes shut and brows move well, `Mouth_Open01` opens only a little):

- `Brow` (15): Default; Trouble, Smily, Angry, Shy, Up, Down, Squeeze (each _L and _R).
- `Face`, the mouth (19): A01, Open01, Smile01-02, Angry01-04, Fury01, Doya01-02 (smug), Neko01 (cat), Pero01-02 (tongue), Line01-02, BigTongue01, Wave, Default.
- `Face_Eye` (15): Default; WinkA, WinkB, WinkC (_L, _R); Ha, Jito (half-lidded), Wail, Hostility, Tired, WUp, WDown, Lowereyelid.

To play them (**small**, not yet tried in game): `game/battle/face_player.gd` (`FacePlayer`) plays any animation library, and Godot animations can drive blend shapes, so it and `combatant_view.gd` should need no change. Needed: a small tool that writes her face library (today's `tools/anim/face_import.gd` only converts bone clips), each expression keying every shape it might reset, plus a `blink` clip; and an entry for `alice_default` in `content/presentation/face_expressions.tres`.

## 5. Cloth and hair

`content/presentation/alice_cloth.tres`, made by name guessing: springs on skirt pieces `SkirtA`, `SkirtB`, `SkirtD`, `RibbonB`; ribbons `RibbonA`; 6 hair strands. Blockers: hips, spine, upper legs, upper arms, head. Gaps are in the table.

## 6. Weapon or prop

None. `pipeline/alice/manifest.json` has both weapon slots empty and no mesh is a book or sigil. "Grimoire" is only the ultimate's name; a book or circle would be an effect or a new prop attached to `LeftHand`/`RightHand`. The long pointed shapes by her hips are part of her outfit.

Pictures: `docs/research/captures/alice-ready/` (`face-and-hand.png`, `saber-lunge.png`, `idle-welt.png`).
