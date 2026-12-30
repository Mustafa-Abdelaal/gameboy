---
id: "02"
title: How Godot 4.8 imports a model and plays animations on it
type: research
status: closed
assignee: claude-research (background)
blocked_by: []
---

## Question

How does Godot 4.8 import a 3D character model and play animations on it, and how can one animation set be reused on many different humanoid models (retargeting)? The owner has never done this, so the answer includes the exact clicks and why.

Findings go in `docs/wayfinder/research/02-godot-model-and-animation-import.md`. Decides: the import steps the owner will do by hand the first time (and then unlock for Claude to automate).

## Resolution

Import models as .glb (FBX also works). Give every humanoid a BoneMap built on `SkeletonProfileHumanoid` in the import settings, with the Rest Fixer options on. Import the shared animations once as an AnimationLibrary and play them with a plain `AnimationPlayer`. In code, `await anim.animation_finished` tells you a clip ended; it never fires for looping clips. Verified against the Godot 4.8 docs and the 4.8-stable source. Unverified: Mixamo's download settings (In Place, T-pose, bone names), a few menu labels, and how 4.8's new "Use Retarget Modifier" option behaves. It includes a click-by-click checklist for the owner's first model (section 4), which is a first-time action to do by hand.

Findings: `research/02-godot-model-and-animation-import.md`.
