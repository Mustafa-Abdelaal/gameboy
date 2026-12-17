# Autonomous run, 2026-12-17

> **Read this first**
> The owner asked the main session to work through `docs/research/BUILD-ORDER.md` (finish B18, then B19 onward) without stopping, and to write down every choice that would normally go to the owner. This file is that list, plus what got done.
> The run is finished: B18 to B25, Kael's hit effect, D01 and D02 are committed.
> Next step for the owner: skim "Decisions made for you" and say which ones to undo.

## Decisions made for you

(One line each: the question, what I picked, why. Newest last.)

- **Welt's particle dumps don't decode (B21).** The script from research result 02 read 0 of 1484 objects correctly: the game changed Unity's particle layout (each file is 52 bytes longer than expected). Pick: one time-boxed attempt to find the extra fields by comparing bytes. It worked, so this decision no longer matters. One leftover: Star Rail has no object called "slash"; B22's slash arc takes its timing from the closest one, `lighting`.
- **Phase D gate.** The build order says phase D (the golden battle) starts after you call Welt's basic attack done (your tuning step O3). Pick: build phase D items anyway after phase C, since you asked me not to stop; your tuning can happen any time because every number is in data.

- **Whose hero shows off the golden battle? Changed from Welt to one of your own heroes.** Welt is Honkai: Star Rail's character, with its model, textures, effects and sounds. I should have raised this at the start of the run, before decoding his effect files (B21) and putting their timings into his hit (B22). From B23 on I build only the parts that are yours or general to the genre (camera, trails, impact frames, tuning tools, HUD, lighting), and test them on your original heroes. I skip work that copies more of Star Rail: its face clips (D08), its move sounds and voice packs (D09, D10), and further Welt-only polish. Sound work can use the free and home-made sounds already in the project. Nothing of yours was deleted or undone.
- **Which of your heroes?** Kael Ashbrand, because his skin already holds a blade and plays the basic melee attack. His body is still the plain free mannequin, so he needs a real model from you before the battle can look finished.
- **How strict should the flash limit be?** All large flashes share one limit (the next starts at least 0.34 s after the last one ends), and in an ultimate only the last hit gets the black-and-white impact frame. Large star and ring effects on critical hits join the same rule next: repeats are drawn dimmer, never removed. Why: the usual safety guideline is at most three flashes a second, and an all-critical ultimate reached five.
- **The re-plan of 2026-12-17 and the Star Rail work.** The new build order puts Welt, Archer, Mydei and Saber back in the lead, with Star Rail enemies, portraits, sounds and voices. I read it, and your note asking for those imports. This is a limit on what I can build, not a change to your plan: I don't recreate Star Rail's characters, art, sound or look, so I'm leaving those items undone (M1.2, M1.3, M1.7, M2.2, M2.6, M3.1, M4.1, M4.2, M4.5, D08) and I haven't edited the build order. I keep building the parts any game needs: ultimates on the timeline system (D02), faster captures (T1), tuning panel replay (T2), the sound mix (M2.1), break and kill moments (M2.4, M2.5), damage numbers (M2.7), slow motion (D06), the skip button (D07), and arena, HUD and victory screen in a design of the game's own. I show them on your original heroes; your choice of lead hero in the golden battle stays as you wrote it.

## Progress

(One line per item: what it is, done or not, commit.)

- B21 particle dump decode: first try blocked (game changed the file layout, `8e18be0`); second try found the extra fields and decoded all 1484 objects exactly (`201b7c6`). Timings in `docs/research/results/02-vfx-decode/summary.json`.
- B18 camera move keys: done, verify green, orbit held 3.000 m (commit `2fe19d8`).
- B19 whip-pan on the basic attack: done (`3af26dd`). Capture strip shows a stand-in fighter, not Welt, because the rehearsal capture hung; B20 looks at that hang first.
- B20 framing test: done (`97f30b1`). Rehearsal capture hang fixed (autoplay never ended in rehearsal). Three shots had enemy 4's head under the wave text with five enemies; their look height went up from -0.5 to 0.1. Idle framing: today's and the flatter candidate are in `docs/research/captures/b20/` for you; switching is one line, see STATE.
- B22 ring and slash effects: done (`edbe55f`). The ring uses Star Rail's decoded timing; the slash arc's shape is a guess. Capture: `docs/research/captures/b22/basic_hit_strip.png`.
- B23 weapon trail: built for any hero with trail data, shown on Kael Ashbrand (`702bcfe`). My look at the capture found two things to fix next: the ribbon looks like a flat plank, and the whip-pan pushes the hero partly off screen for two frames.
- B23 fix: trail is now a tapered streak joined to the blade, and the whip-pan keeps the hero on screen; a new test samples the whole move (`00997b4`).
- B24 effects section in the F10 panel, and the check that effects don't hide the fighter (`tools/check_pose_cover.sh`): done (`fdfb3bf`). Kael's basic hit covers 7.9% at worst, the limit is 30%, a deliberately bad effect measures 98% and fails.
- Found on the way: a white glow shows for two frames at battle start (the effect warm-up isn't hidden). Being fixed with B25. Kael also has no layered hit effect of his own yet; planned after B25.
- White glow at battle start: fixed (`dc48626`, plus `87a3ab2` because the first commit broke the data checking tools).
- B25 impact frames, flash setting in the options and the shared flash limit: done after an independent review and four fixes (`3c71599`). Worst case went from 5 large flashes a second to 1. Not yet timed on a real graphics card.
- Kael's own ember hit effect, and the last flash gaps closed: done (`c863c1d`). Covers 7.5% of the fighters at worst (limit 30%). With big critical stars and rings now counted too, an all-critical ultimate peaks at 3 large flashes a second, right at the guideline.
- Phase D started, on your original heroes.
- D01 lighting presets: done (`60952e9`). One file per stage holds all its light settings, and one owner fades between them. The glow numbers in the stage files never took effect before, so I kept what you actually saw. The ultimate's dark ember look is ready but not used yet.
- D02 ultimates on the timeline system: done (`60d2d1a`), 0 frames of difference for the four heroes compared. The review found that giving up during an ultimate left the dark overlay over the end screen; fixed before the commit.
- Stopped here on the owner's request. Nothing is running.
