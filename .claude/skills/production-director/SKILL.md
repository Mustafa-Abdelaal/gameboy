---
name: production-director
description: How to take a player-facing piece of the game (an attack, a character, an enemy, a battle, a screen) from idea to finished-looking, at the lowest model cost. Use for any substantial game work: polish passes, new characters or enemies, the golden battle, anything the player sees or feels. Not for pure rule changes in game/combat/.
---

# Production director

The question is never "does the feature work?" but "would a player think this is a finished
game?". Tests prove the rules; only captures prove the look.

## The loop

1. **Experience goal.** One or two sentences: what the player should see and feel.
   Example: "Ashbrand's basic attack: a fast step in, a heavy two-hand slash with a fire
   trail, the enemy staggers back, a short freeze on impact, a big crit number."
2. **Shot list of deliverables.** Write down every piece the goal needs, and where each
   comes from (existing, made by a script, imported, still missing):
   model and materials, animation clips, movement and timing, camera move, VFX, sound,
   hit reaction on the target, UI feedback (numbers, bars, notices).
   Anything missing that only the owner can supply (a model, an art-direction choice)
   goes on the question list for the end; build everything else meanwhile.
3. **Check the art direction.** Read `docs/art/art-bible.md` and look at
   `docs/art/reference/` if they exist. Follow them; don't invent a new look each time.
   If they don't exist yet, pick what fits the vision and note it for the art bible.
4. **Build.** Hand each piece to the cheapest agent that will get it right (table below),
   with a full brief. Look and timing numbers go in `content/presentation/`, never in code.
5. **Capture.** Stills for poses, layout and lighting; a frame strip (clip capture) for
   anything that moves. See `docs/testing.md` for the capture commands. Never pop a Godot
   window on the owner's desktop while they work.
6. **Review.** Send the captures to the `visual-qa` agent with the experience goal and the
   shot list. It answers with P0 to P3 findings.
7. **Fix and repeat.** Fix every P0 and P1, then capture and review again. Stop after 3
   rounds: report what is left instead of burning more usage.
8. **Done means:** `tools/verify.sh` passes, the last review has no P0 or P1, the handoff
   lists the P2 and P3 left over, and the owner gets a short "look at this" list
   (what to play, where, what to judge).

## Who does what (cheapest first)

| Job | Agent or tool | Model |
|---|---|---|
| Where is X, what files touch Y | `finder` | Haiku |
| Run verify, tests, capture batches | `test-runner` | Haiku |
| New model through the stock pipeline | `model-onboarder` | as set in the agent |
| One new animation | `animator` | as set in the agent |
| Read and summarise docs or long logs | `offload ask` | free models |
| Build code, scenes, shaders, VFX, data | `implementer` | Sonnet |
| Judge captures | `visual-qa` | Sonnet |
| A fix `implementer` got wrong twice, or tricky engine work where a mistake costs hours | `implementer-hard` | Opus |
| Final review of a large or risky change | `code-reviewer` | Opus, only when the risk justifies it |

Size each agent job at one piece of the shot list (one VFX, one camera move, one clip),
about 40 to 60 turns. Run independent pieces in parallel.

## Decide alone, ask rarely

Decide reversible things yourself and note them in the handoff: timing, colours within the
palette, camera angles, VFX shapes, naming, file layout. Ask the owner only about art
direction, the game's identity, money, deleting their assets, or core combat rules, and
batch those questions at the end.

## Scope guard

While the golden battle is not finished (`docs/roadmap.md`, top section), don't add new
gameplay systems or modes. If a task drifts into one, park it as a note in the handoff.
