# Battle polish checklist

> **Read this first.** The list of things that make a turn-based battle feel finished, in the order a turn plays. The owner judges these by playing (with slow motion); `visual-qa` only checks for broken things. Numbers marked "start at" are starting points to tune by eye, not rules. Sources: Sakurai on hit-stop, Vlambeer's "Art of Screenshake", Squirrel Eiserloh on camera shake. Work in order: each beat of a turn, then the whole fight.

## Turn start
- [ ] The camera eases to the acting hero (ease-out, start at 0.3 to 0.45 s), never a linear slide.
- [ ] The turn rail slides the new actor forward with a small overshoot, and a short "your turn" sound plays.
- [ ] The hero shifts into a ready pose or idle variant, so the actor is obvious without a ring.

## Choosing a move
- [ ] Every button reacts on hover and press (scale, brightness, click sound) within one frame.
- [ ] The target lock snaps with a sound; switching targets is instant.
- [ ] The action bar previews the skill-point cost and energy gain before you confirm.
- [ ] Confirming has its own heavier sound and a brief UI flourish.

## The attack
- [ ] Anticipation: a wind-up before travel (start at 4 to 8 frames).
- [ ] Travel uses the clip's own motion or an eased dash; feet don't slide.
- [ ] The contact frame is where everything lines up: sound, spark, number, shake, hit-stop.
- [ ] Hit-stop scales with weight (start at 2 to 3 frames light, 5 to 8 heavy, more for a crit or kill). One system only, not two.
- [ ] During hit-stop the target shakes and the shake decays; the attacker can keep moving very slightly.
- [ ] Screen shake by tier, smooth noise rather than random jitter, decaying fast; light hits get almost none.
- [ ] The target reacts in the hit's direction: a flinch clip, a short push back, a white or tinted flash.
- [ ] VFX in layers: contact flash (1 to 2 frames), sparks, a slash arc or trail, then a lingering mark that fades.
- [ ] Sound in layers: whoosh on the swing, impact on contact, a body layer, a short tail. Vary pitch slightly per hit.
- [ ] Multi-hit moves have a rhythm: evenly spaced or accelerating, the last hit the biggest.
- [ ] Damage numbers pop with overshoot, stagger per hit, crits bigger and a different colour, plus a running move total.
- [ ] HP bars drop at once, with a delayed trail behind.

## Kill, ultimate, enemy turn
- [ ] A killing blow gets extra hit-stop or a brief slow motion, and a clear defeat (dissolve, collapse, burst), not just sinking.
- [ ] The ultimate gets a cut-in: dim the background, a camera move, a freeze on the others, a name banner, then a big payoff hit.
- [ ] Enemy attacks get the same treatment from the other side, plus a hit on the hero's card in the HUD.
- [ ] A boss telegraph reads in under a second: colour, sound and a marker on the targeted hero.

## Turn end and pace
- [ ] Beats overlap: the camera starts returning while the last number is still floating.
- [ ] The whole turn stays inside the pace budget in `docs/art/target.md`; add 2x battle speed and a skip for the ultimate cut-in.
- [ ] No dead air: something moves within 0.2 s of every input.

## Whole screen
- [ ] One palette and one lighting mood across stage, VFX and UI.
- [ ] Characters separate from the background (rim light, contrast).
- [ ] VFX never hide the target or the numbers.
- [ ] UI motion uses eased curves; nothing appears or vanishes in a single frame unless it is a flash.
- [ ] Audio mix: music ducks under the ultimate, no clipping, levels match between characters.
- [ ] Victory and the move to the next wave feel like a reward, not a reset.
