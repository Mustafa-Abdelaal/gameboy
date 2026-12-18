# Motion exam results (slice P02)

**Status 2026-12-18: not run. No pass or fail yet.** Gemini 4 Hydrogen never answered: 6 requests with
`clip_01.mp4`, five got `HTTP 503 UNAVAILABLE` ("This model is currently experiencing high demand") and one
timed out after 300 s. The key was accepted by the model list (HTTP 200). No video has been judged.

| Clip | Hero, move | Planted fault | Video seconds | Model's answer |
|---|---|---|---|---|
| 01 | Mydei basic | pose snap | 3.6-4.0 | not judged (model busy) |
| 02 | Mydei light | body glides, feet still | 8.0-11.2 | not sent |
| 03 | Saber basic | arms inside the body | 3.2-8.0 | not sent |
| 04 | Mydei basic | does not walk home | 8.3-9.3 | not sent |
| 05 | Archer basic | frozen coat | 2.0-9.3 | not sent |
| 06 | Welt light | twisted wrists | 3.2-8.0 | not sent |
| 07 | Mydei basic | none | | not sent |
| 08 | Welt light | none | | not sent |
| 09 | Saber basic | none | | not sent |
| 10 | Archer basic | none | | not sent |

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
