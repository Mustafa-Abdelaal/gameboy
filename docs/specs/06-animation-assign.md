# Spec 06: the animation assign screen and the animation map

> **Read this first.** The owner's idea (2026-12-12): an in-game screen where you pick a character, see their 3D model like the Mixamo preview, and assign animations to moments (idle, attacks, hit, death...) with optional conditions. It writes a per-character animation map that the battle reads. The owner answered the four questions (see "Decided"). Next step: build part A (data and battle), then part B (the screen).

## The idea in one paragraph

Today each character plays one clip per situation (idle, attack, hit, defeat, ultimate), looked up by name in the skin file. The owner wants to choose clips by hand, and to let the choice depend on the situation: a death by a gun plays a headshot death, a heavy cannon hit plays a fall-back reaction, two friends share a dancing idle, a signature weapon changes the ultimate. So the choice moves out of the code into a **map** that one screen edits.

## Words used here

| Word | Meaning |
|---|---|
| Slot | A moment that needs an animation: idle, basic, light, heavy, ultimate, signature, support, assist, hit, death, victory, block. |
| Rule | One line of the map: "in this slot, if these conditions hold, play this clip". A slot has an ordered list of rules. The first rule whose conditions all hold wins. A rule with no conditions is the default for the slot. |
| Condition | A test on the situation: for example "the attack was a projectile". |
| Clip | One animation, named like `stock/Stock_Block` or `custom/Slash` (library name, then clip name). |
| Stock clip | A clip from the owner's Mixamo folder `assets/animations/stock/`, imported onto every humanoid. The catalog `content/animation_catalog/stock_clips.json` (written by the model session) lists them with category, gender, weapon and a trigger hint. |
| Hit weight | How hard one hit lands, as a number. New in this spec, see below. |
| Poise | How much hit weight a character shrugs off. Like Genshin's poise: a heavy unit barely flinches from a punch. |

## Where the map lives

- One file per character: `content/animation_map/<character_id>.tres` (a typed Resource, readable in git, editable by hand). It holds the list of rules.
- Shared rules that involve two characters (pair idles, kill callbacks) go in `content/animation_map/interactions.tres`. Version 1 only creates the file.
- The existing skin fields (`anim_idle`, `anim_attack`, `move_anims`...) stay as the fallback when the map has no matching rule, so nothing breaks while the map fills up.
- **Two save targets (owner decided 2026-12-12).** While developing (running from the project folder) the screen saves straight into the files above, so the work is part of the project. In the finished game the screen still works, but it saves the player's changes to their own save file (`user://`), as an overlay on top of the shipped map. The resolver reads the player overlay first, then the shipped map, then the skin fields. A setting (developer mode) decides which target is used.

## Conditions in version 1

| Condition | Meaning | Example |
|---|---|---|
| Attack delivery | How the incoming or outgoing attack travels: melee, projectile, area, magic. Set per move in content. | Headshot death only for projectile. |
| Hit tier | A band of hit weight: flinch, light, medium, heavy, launch. | Cannon hit plays the fall-back reaction. |
| Attacker size | Normal or huge (a boss). | Smashed-flat death only against huge attackers. |
| Move | One exact move id. | A special clip for one skill. |

Version 2 adds: killed by character X (kill callbacks), partner present (pair idle), holder's weapon class or exact weapon (an ultimate that changes with the signature weapon, or a character that wields a bow or a sword with different clips), and anything else the owner thinks of. The condition list is a typed list so new kinds are added without touching old files.

## Hit weight and poise (new attribute)

1. Every move gets an **impact** number per hit (content, in the move file). A punch is low, a cannon is high.
2. Every character and enemy gets a **poise** number (content).
3. The **hit tier** of a hit comes from impact minus poise, cut into bands by thresholds in `content/` (one small file for the band limits and their names).
4. The battle event for a hit carries the tier and the move's delivery, so the animation resolver can read them.
5. Version 1 uses hit weight only for animation. Whether a heavy hit should also interrupt a turn or push the turn order is a gameplay decision for the owner (see question 2).

## The resolver (the plain class that chooses a clip)

`AnimationResolver` takes the character, the slot and a small context (move, delivery, hit tier, attacker size...) and returns a clip name. It checks the rules in order, falls back to the skin fields, then to the generic names the code uses today. It is plain GDScript with no nodes, so it is easy to test. The battle view asks it instead of the hard-coded five lookups.

## The screen

1. Main menu gets an **Animations** button (developer menu). It opens the characters grid (the gallery grid, reused).
2. Picking a character opens the assign screen:
   - **Left:** the character's 3D model in the preview, with mouse drag to turn it, scroll to zoom, a play and pause button, a speed slider, and a loop switch. Same feel as the Mixamo preview.
   - **Middle:** the list of slots. Selecting a slot shows its rules in order, each with its clip, its conditions as small tags, and buttons to move it up or down, edit its conditions and delete it. "Add rule" creates one.
   - **Right:** the clip browser: every clip this character can play (stock clips from the catalog, the character's own custom clips, imported shared ones), with a search box and filters for category, gender and weapon. Clicking a clip previews it on the model. "Assign to rule" sets the selected rule's clip. Clips the catalog marks `needs_owner_review` show a warning tag.
3. **Save** writes the map file. **Revert** reloads it. A small line says what changed and where it was saved.
4. A **Test** button plays the resolved clip for a chosen situation (pick delivery, hit tier, attacker size in drop-downs) so conditions can be checked without a fight.

## What this does not do (yet)

- It does not create clips or change the model-session's catalog. The screen only reads the catalog.
- No gameplay effect from hit weight (question 2).
- No pair or kill rules in the screen (version 2), but the file is ready for them.

## Decided (owner, 2026-12-12)

1. Save target: the project's `content/animation_map/` folder while developing, the player's save file in the finished game (see "Where the map lives").
2. Hit weight is **visual only**: no interrupt, no change to turn order.
3. Delivery (melee, projectile, area, magic) is set **per move**, because one character such as Kiana can use both a gun and a sword.
4. The screen shows every catalog clip for every character and marks the ones not yet imported for that character.

## Build order

**Part A: data and battle (no screen yet). DONE 2026-12-12 (all four items below, plus the player/shipped save store; unit-tested headless, not yet seen on screen).**
1. (done) Resource types for rules, conditions, the map, the hit-tier bands, and the new move (impact, delivery) and character (poise) fields; content for the band limits; the validator checks.
2. `AnimationResolver` and its tests. (done)
3. (done; support, assist, victory and block have no battle hook yet) The battle event carries tier and delivery; the combatant view asks the resolver for idle, attack by move kind, hit, death, ultimate and signature; add block, assist and support slots that nothing plays yet if the battle has no hook.
4. (done: Kiana has two example rules, the rest are empty) Starter maps for the characters that reproduce today's behaviour, and a few example conditional rules (headshot death for projectile).

**Part B: the screen**
5. Characters grid and the assign screen (preview, slots and rules, clip browser, save and revert).
6. (done 2026-12-12, unit-tested headless, not yet seen on screen) The Test panel under the columns (slot, delivery, hit tier, attacker size, optional move id, Test button) asks the resolver using the unsaved rules, shows "Plays: clip (rule N)" or that no rule matched (skin or generic default plays), and previews the clip. Clips the catalog marks `needs_owner_review` show a "⚠ review" tag in the clip list and a warning when assigned. Not built: catalog clips a character lacks cannot be previewed (the result says so).

**How to use:** open a character, pick the situation in the Test row under the columns, press Test; it uses your edits even before you save.

**Part C (later, version 2)**
7. Kill callbacks, pair idles, weapon-dependent clips, wielding two weapon types.
   Piece 1 done: weapon-dependent clips (conditions `weapon_class` and `weapon`).
   Piece 3 (pair idles) done: hand-written list in `content/animation_map/interactions.tres`, format in docs/architecture.md (Animation map section). No real pair yet.
   Piece 4 (kill callbacks) done: `kill_callbacks` list in the same file, format in docs/architecture.md. No real callback yet.
