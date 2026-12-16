# Welt's particle effects, decoded (build item B21)

`summary.json` holds the timings of every particle system in Welt's 12 `skill01` effect
prefabs (the four base ones plus their `_lod0` / `_lod1` copies): duration, loop, start
delay, start lifetime, start speed, start size, max particles, emission rate and bursts
(time, count), size over lifetime (curve keys as [time, value]), colour over lifetime
(colour keys [time, r, g, b], alpha keys [time, a]) and which modules are on. Each
renderer entry has its render mode (4 = mesh), material path ids, mesh path id and
vertex streams. `name` is the GameObject name, taken from the dump's Transform JSONs.
All 136 objects (and all 1484 in the whole dump) decode exactly: every file is read to
its last byte with nothing over or left over.

## How to rerun

From any folder, with a Python that has UnityPy 1.25 installed (a venv is fine):

    python -I tools/hsr/decode_particles.py <effects_dump_dir> <out_dir> '*skill01*'

The third argument is a glob of prefab folder names (default: all). It writes
`<out_dir>/summary.json` plus one JSON per decoded object under `<out_dir>/objects/`;
copy only `summary.json` here. The dump is untrusted data: keep `-I`, never run from
inside the dump folder.

## Why the plain Unity layout failed

Honkai: Star Rail's Unity 2019.4 adds fields. The script starts from Unity's 2019.4
type tree and patches them in (`HSR_PS_FIELDS`, `HSR_RENDERER_FIELDS` in the script,
with comments). Meanings are unknown except as noted there: 8 bytes before
InitialModule, the shape texture clip threshold stored as a curve plus one extra curve,
36 bytes at the end of EmissionModule, 12 bytes in TrailModule, 16 bytes and two extra
custom data slots in CustomDataModule; in the renderer, 8 bytes after the sort mode and
140 bytes before the vertex streams.

Not resolved: material names (only path ids; the materials folder is not keyed by id).
