# Motion exam results (slice P02)

**Result 2026-12-18: FAIL. 1 of 6 planted faults found (the pass mark is 5).** Gemini 4 Hydrogen answered
clips 01-07; clip 08 was "busy" three times, so 08-10 were not judged. They are clean clips, so they cannot
change the result. Raw answers: `answer_01.json` to `answer_07.json`.

| Clip | Hero, move | Planted fault | Video seconds | Model's answer | Score |
|---|---|---|---|---|---|
| 01 | Mydei basic | pose snap | 3.6-4.0 | does not return to start (8.7 s) | missed |
| 02 | Mydei light | body glides, feet still | 8.0-11.2 | feet slide (7.0 s), ends off its start spot (7.7 s) | missed: the slide is 0.25 s outside the allowed time |
| 03 | Saber basic | arms inside the body | 3.2-8.0 | does not return to start (8.75 s) | missed |
| 04 | Mydei basic | does not walk home | 8.3-9.3 | does not return to start (8.7 s), plus snaps and a foot slide | found |
| 05 | Archer basic | frozen coat | 2.0-9.3 | arms snap (2.7 s) | missed |
| 06 | Welt light | twisted wrists | 3.2-8.0 | body snap and foot slide (2.4-2.5 s), arm snap (8.1 s) | missed |
| 07 | Mydei basic | none | | nothing | no false alarm |
| 08 | Welt light | none | | not judged (busy) | |
| 09 | Saber basic | none | | not sent | |
| 10 | Archer basic | none | | not sent | |

Pass mark: at least 5 of 6 faults found at the right moment (within 0.75 s of the window) and at most 1 false
alarm on clips 07-10.

## Run it later

    for i in 01 02 03 04 05 06 07 08 09 10; do MOTION_CHECK_RETRIES=1 tools/motion_check.sh tools/motion_test/clip_$i.mp4 > tools/motion_test/answer_$i.json || break; done

## Things to know when reading a score

- **The frozen coat is very hard to see**, even next to the clean clip. Missing it says little about the model.
- The clips use a close camera that follows the hero, not the battle camera (at battle distance a wrist is a few
  pixels). So a pass is a pass for close-up clips like these, made with `render_clip.sh`.
- To render the clips again: `FFMPEG=<an ffmpeg> tools/motion_test/make_exam.sh` (existing clips are skipped;
  delete them first). The PC has no ffmpeg; `pip install imageio-ffmpeg` in a venv carries one.
