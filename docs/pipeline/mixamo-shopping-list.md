# Mixamo shopping list (stock fighting animations)

Goal: a pile of good fighting-game animations the game can hand out as stock "sets" until you customise a character.
Mixamo is free but you must sign in (Adobe account) at https://www.mixamo.com. I cannot do this part for you.

## How to download each clip
1. Sign in. On the right side, "Upload Character" is optional; the default Mixamo character is fine (we only want the movement).
2. Search the exact words below, click the clip.
3. Pick the options on the right if the clip has them (for example "In Place" tick it for anything that walks or steps away).
4. Download with: **Format: FBX Binary (.fbx)**, **Skin: Without Skin** (smaller; fine, we only want the movement), Frames per second 30, Keyframe Reduction: none.
5. Save into `assets/animations/stock/` (neutral or masculine) or `assets/animations/stock/female/` (feminine). Keep the file name Mixamo gives.

## Feminine style (about 10)
Search words, then the slot it fits best:
1. "Breathing Idle" (idle, calm)
2. "Standing Idle" or "Happy Idle" (idle, lighter)
3. "Hit Reaction" or "Standing React Small From Front" (hit)
4. "Dying" or "Standing React Death Forward" (defeat)
5. "Sword And Shield Slash" (attack)
6. "Standing Melee Attack Horizontal" (light attack)
7. "Roundhouse Kick" or "Mma Kick" (heavy)
8. "Standing Block" or "Sword And Shield Block" (block)
9. "Victory Idle" or "Happy Idle" (victory)
10. "Magic Spell Cast" or "Standing 2H Magic Attack 01" (cast)
Also nice for a graceful feel: "Twirl", "Hip Hop Dancing" (victory).

## Masculine style (about 10)
1. "Fighting Idle" or "Boxing Idle" (idle)
2. "Hit Reaction" or "Head Hit" (hit)
3. "Dying" or "Falling Back Death" (defeat)
4. "Standing Melee Attack Downward" (attack)
5. "Standing Melee Attack 360 High" (light)
6. "Standing Melee Run Jump Attack" or "Great Sword Slash" (heavy)
7. "Great Sword Blocking" or "Standing Block" (block)
8. "Standing Taunt Battlecry" or "Victory" (victory)
9. "Punch Combo" or "Cross Punch" (extra)
10. "Standing 2H Cast Spell 01" (cast)

## After you save files
1. `tools/anim/import_stock_folder.sh` lists the files and says which are not in the catalog yet.
2. Add a row for each new file to `content/animation_catalog/stock_clips.json` (id `Stock_<File_Name>`, file, gender, category, loop, weapon, use_when, trigger; copy a similar row). If unsure about the situation it fits, set `"trigger": "unknown"` and `"needs_owner_review": true`.
3. Run `tools/pipeline.sh stock all`. Every character gets the new clips in its `stock` library; look at them with `tools/viewer.sh <id>`.
   See `docs/pipeline/README.md`, section "Stock animations: every character gets all".
4. The older 9-slot sets (`tools/anim/apply_set.sh`) still work and may reference a catalog id.
- Mixamo files are downloads from the internet: they are only read as data, never run. Source: mixamo.com (Adobe terms), noted in `docs/assets/shared-animations.md`.
