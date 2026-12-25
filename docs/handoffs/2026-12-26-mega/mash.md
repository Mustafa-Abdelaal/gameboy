# Mash Kyrielight (Shielder): handoff, 2026-12-26

## Done
- Kit: a support shielder. Basic "Shield Bash", light "Shield Flurry" (4 hits, then she draws attacks), heavy
  "Shield Slam", assist "Covering Bash", support "Stand Behind Me", ultimate "Snowflake Wall" (shields everyone).
- Star Rail-style look, shield in her right hand, facial expressions, Japanese voice lines that move her mouth.
- Ultimate: snowflake seal and white castle, blue-white card and effects, camera returns to normal.
- Four outfits as skins: default, gauntlets, full armour, ringmaster.
- Her four move forms (written move descriptions, not yet built): `pipeline/mash/forms/`.

## Left, in this order (each with its done-check)
1. See all four outfits in a battle. Never seen together; only the default was pictured.
   Done: one picture shows all four, textured, shield in the right hand.
2. See the blue-white ultimate in a battle. Done: card and effects are blue-white, not orange.
3. Black mark on the back of her hair (`reports/faces/flaw_behind_mash_not_fixed.png`). Unproven guess: the black
   outline of the inner head pieces shows through. Done: a close picture from behind has no mark.
4. Her own four attacks. They still borrow Mydei's movements. Use the `animate-moves` skill on the three attack
   forms and `animate-ultimate` on the ultimate form. Done: her move files use her own clips; in the ultimate she
   stays on screen and the shield does not float above her head.
5. Shield grip: the open hand touches the rim, not the grip in the middle. Done: close picture shows the hand
   closed on the grip.
6. The shield bubbles are big and nearly hide the heroes. Shared by all heroes (`shield_radius`, `shield_alpha`
   in `content/presentation/vfx.tres`). Done: heroes readable inside a bubble.
7. Splash screen (full-screen picture at the start of the ultimate), like Welt's: `tools/anim/render_splash.sh mash
   tools/splash/mash.json`. Done: `assets/ui/mash_ult_splash.png` shows when the ultimate opens.

## Files and commands
- Data: `content/characters/mash.tres`, `content/moves/mash_*.tres`, `content/skins/mash_*.tres`.
- Ultimate: `content/presentation/timelines/mash_ultimate.tres` (hand-made), `mash_ultimate_takeover.tres`,
  `fx_schedules/mash_ultimate_wall.tres`. Bench: `game/dev/mash_wall_bench.tscn`.
- Voice: `pipeline/mash/voice/lines.md`. Art notes: `pipeline/mash/manifest.json`, `references/`.
- Scratch scene for a four-outfit picture: `trash/mash_skins_stills/mash_battle.tscn` (copy back to `tools/_scratch/`).
- Heavy commands go through `tools/heavy.sh`.

## Traps and fixes
- `ult.sh wire` overwrites her hand-made ultimate timeline. Copy it first; it also adds a damage number to remove.
- `tools/voice/voice.sh mash wire` drops two hand settings in `audio.tres` (see `lines.md`).
- `pipeline.sh style mash` will likely stop with "already has another toon preset": `style_fit.skins_of` in
  `tools/pipeline/style_fit.py` should skip `assets/characters/mash/skins/`. Not fixed.
- Adding a skin copies the default's look settings, so the content check fails until the skin is styled. Adding
  it again overwrites a styled model.
- Battle pictures: `only_actor_visible` hides other heroes (set it false at runtime); take frame 240, 60 is black.
- A film of the wall needs 4 to 5 GB. Do not set `HEAVY_MB` for films.
- All sessions share one staging list in git. Committing around it (a private list) while another git command
  holds `.git/index.lock` left it stale, and the next commit (`8927edbc`) undid all of her files. Put back in
  `7d31ef5e`. Commit with `git commit -- <paths>`, one session at a time.
- `hero.json` still says `run_clips` male and `face_can_show` null. Suggested: female, true.

## Open questions for the owner
1. Should the big slam stun only some of the time, like Gepard? Pick: yes, without his get-back-up after a
   knockout. Today it never stuns.
2. Keep the "Lord Camelot" shout (the name of her later form's big move)? Pick: keep. It stays unless told otherwise.

## In inbox/mash (git-ignored)
- `converted/`: the four outfit models, her shield, and a hooked staff (unused).
- `atlas/`: every voice recording with `index.html` to listen. No battle-start or victory lines: the game has no hook.
- `battle_sprite/preview.html`: her movements from the arcade game, as reference. `Mash*.png`: pictures of her.
- `previews/`: shield and ultimate pictures.
