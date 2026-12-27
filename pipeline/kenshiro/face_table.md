# Kenshiro's 16 faces: what the reference shows, what ours shows

Reference pictures: `inbox/kenshiro/face_reference/` (addresses in its `SOURCES.md`), mostly stills of the game the model comes from.
In all of them: a hard frown that never quite leaves, a dark line where the lips meet with the corners turned down, a clear
shadow under the lower lip, and lips that stay on the teeth from the side. Offsets live in `face_bones.json`.

| Face | Reference | Ours |
|---|---|---|
| neutral | `stern_front`: frown, shut mouth, corners down | the model's own rest pose |
| blink | same, no still of a blink | only the lids shut |
| eyes_shut | none calm; `hurt_head_back` for the lid line | rest pose, lids shut |
| focused | `stern_threequarter`: brows lower, eyes narrower | brows down, lids a little narrow |
| angry | `angry_teeth_front`: brows down, lips parted, teeth | teeth together, corners sideways, jaw 2 degrees |
| shout | `shout_threequarter_a`, `effort_threequarter`: jaw far down, upper teeth, eyes wide | jaw 27 degrees, lips on the teeth, brows down |
| hurt | `hurt_head_back` brows and lids | lids shut, brows drawn together, clenched teeth |
| hurt_heavy | `hurt_head_back`: eyes shut, mouth wide open | lids shut, jaw well open |
| surprised | `hurt_front_a`: brows a little up, mouth open, still stern | lids wide, brows up a little, jaw open |
| half_smile | none exists; `calm_front` is the nearest | brows eased, corners slightly up |
| sad | `sorrow_front_a`: still stern, brows drawn, corners down | brows drawn and eased, corners down |
| mouth_a | `effort_threequarter` | jaw open, lips relaxed (mouth only) |
| mouth_i | `closeup_threequarter` | teeth nearly shut, corners sideways |
| mouth_u | `sorrow_eyes_down` | small, narrow |
| mouth_e | `speaking_a` | half open, a little wide |
| mouth_o | `speaking_a` | open and narrow |
