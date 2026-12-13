---
id: "01"
title: Find free humanoid 3D models and animations
type: research
status: closed
assignee: claude-research (background)
blocked_by: []
---

## Question

Where can the owner get free humanoid 3D models (6 player characters, 3 or 4 enemies) and animations that are legal to use and share one skeleton, so one animation set fits every model?

Findings go in `docs/wayfinder/research/01-free-models-and-animations.md` (written by a background research agent). The answer should name the pick, the licenses, and the risks. Decides: which assets the demo uses, and what gets a row in `docs/assets.md`.

## Resolution

Use Quaternius packs. Heroes: Universal Base Characters plus Modular Character Outfits - Fantasy (both labelled CC0). Enemies: Bestiary - Dungeon Monsters Kit (labelled with Quaternius's own license, QAL). Animations: Universal Animation Library 1 and 2 (CC0). All say they share one humanoid skeleton. Fill missing clips from Mixamo.

Update from the owner: the repo is private and the game is a local learning project, so the license points below are background only and need no action.

Open facts and risks (details in `research/01-free-models-and-animations.md`):
- Quaternius's license page (QAL v1.0) forbids redistributing the raw files and does not mention CC0, while some pack pages say CC0. Treat the stricter rule as the minimum.
- If the GitHub repo is public, committing raw model files could count as redistribution. Open question for the owner: keep the repo private, or keep the model files out of git.
- The free "Standard" zips may lack a spell cast, a victory pose and a proper hit reaction. Check by opening them in Godot.
- Adobe's Mixamo FAQ could not be fetched, so Mixamo's terms are unverified.

Findings: `research/01-free-models-and-animations.md`.
