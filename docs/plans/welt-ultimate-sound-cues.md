# Welt ultimate: sound cue lines to add to the timeline

What the demo's sound is: one continuous stereo mix (mean -16 dB, loud from 0.3 s to the end) with
battle music (constant bass under everything), effects and hits all baked together. Separate
effects cannot be cut out cleanly, so the whole mix is one sound, `welt_ult_demo`
(`assets/audio/welt/sfx/Ev_sfx_welt_ult_demo_mix.wav`, 10.61 s, registered in `content/audio/audio.tres`,
volume -3 dB, `duck_seconds` 11.6 so the game's music goes down for the whole move).

## The cue to add

| kind | name | scope | game-clock second | frame |
|---|---|---|---|---|
| `sfx` | `welt_ult_demo` | 0 | 0.85 | `round((0.85 - contact_game) * 60)` |

`contact_game` is the game second of the contact frame in the new timeline (old timeline: 5.15 s, `contact_frame` 309, so frame -258). The file's own time 0 is video time 0, so it must start at game 0.85 s (game = video + 0.85). If the retime moves the card away from game 1.0 s, start the sound at (card second - 0.15).

Video-time landmarks inside the file (game second = these + 0.85, frame = same formula): quiet dip at the hard cut 2.48-2.7 s; swell into the black hole 3.45; dive 4.9-5.8; whiteout 5.8-6.25; near silence at 6.25-6.42; slash 6.42-7.25 (dip at about 6.7); final burst 9.5. If the new shots drift from these, nudge the single start second, not the file.

## Cues to remove from the timeline (they would double up with the demo mix)

- `sfx welt_lattice_gather` (frame -309), `welt_lattice_rise` (-93), `welt_lattice_collapse` (-21), `welt_lattice_break` (0).
- The scope-1 `sfx` cue at frame 0 (hit sound, plays `welt_ult_hit`): remove or set to a low volume, since the demo mix already carries both hits. Keep `welt_vo_ult` voice (if the demo has no clean voice you can hear; the mix has no isolated voice line).
- `welt_ult_cast` if any cue triggers it (grep before removing).

Existing `duck` cues in the timeline may stay; the entry already ducks music for 11.6 s.
