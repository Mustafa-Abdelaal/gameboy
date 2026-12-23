# E05 scripts

Scratch scripts behind `../E05-reusing-clips.md`. They only read the repo's files.

- `fk.py`, `gdres.py`, `anims.py`, `glbskel.py`: copies of the A06 research readers (Godot `.res` reader and forward kinematics in Python, no Godot needed).
- `common.py`: shared helpers (hand speed, strike detection).
- `t1_retime.py`, `t1b.py`: T1, what a whole-clip speed change does to the strike and the hold.
- `specs/*.json` + `t2_join.py`: T2, cutting one clip into pieces with `tools/anim/move_clip.gd` (blend 0.15, blend 0, blend 0 with a one-frame step).
- `t3_mirror.py`, `t3b.py`: T3, mirroring and costume bones without a twin.
- `t4_splice.py`, `t4b.py`: T4, splicing the end of one attack onto the start of another.
- `t5_exag.py` (`t5_out.txt`): T5, pose exaggeration.
- `t6_bodies.py`, `dump_pose.gd`, `t6_cmp.py`: T6, body proportions and a port to a different body.
- `t7_example.py` + `specs/heavy2.json`: T7, the worked example.

The Python scripts expect to sit in `/home/user/e05` and the repo at `/home/claude/gameboy` (`GAMEBOY_REPO`); change the `sys.path` line at the top to run them elsewhere. Run them with `python3 -I`. `dump_pose.gd` and the specs ran with Godot 4.8-stable headless on a scratch copy of the project (`--path <copy> --script res://e05/dump_pose.gd -- --model=... --lib=... --clip=... --out=...`).
