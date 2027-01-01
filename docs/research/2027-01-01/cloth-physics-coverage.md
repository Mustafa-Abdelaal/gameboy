# Which heroes have moving cloth (1 January 2027)

**In short:** every hero whose model has bones for hanging cloth, hair or straps now has physics on them, except Shirou (left alone on
purpose). Raiden Mei and Sonic have no such bones in the model we use, so nothing can swing there.

- A *bone chain* is a row of bones, one hanging on the other, like the links of a scarf. *Cloth physics* (spring bones) lets those
  bones hang and swing by themselves, after the animation has played, so the physics always has the last word.
- "Sticks out" means the model holds the part up or sideways. Without physics it looks frozen in the air, like Joseph's scarf did.
- A hero's settings: `pipeline/<hero>/cloth.json`, turned into `content/presentation/<hero>_cloth.tres` by
  `tools/pipeline/cloth_setup.py`. A weak pull back to the modelled pose (`stiffness` 0.05 to 0.1) with full gravity (about 1) makes a
  part that was modelled sticking out hang down.
- Refresh this table: `python3 -I tools/cloth_coverage.py --md docs/research/2027-01-01/cloth-physics-coverage.md`

Added on this day: Joseph (scarf, headband), Jotaro part 3 (coat, collar chain), Jiraiya (vest panels), Shisui (vest panels),
Hashirama (side plates), Gintoki (kimono, belt end), Mydei (back belt), Jingliu (back strap).

Still open: Jiraiya's ponytail (tried: it hung through his chest and leg; his clips have no ponytail movement either, so it stays stiff) and
Himeko's long dress (tried: nothing keeps it off her shins yet, so her clips move it as before; her hair and coat keep their physics).
Still without, on purpose: Shisui's collar and Shirou's collar are stiff; Jiraiya's `rope` carries the scroll on his back;
Enemies and the other skins are not in the table.

<!-- table: tools/cloth_coverage.py -->
| Hero | Chains with physics | Chains without (bones, length) |
|---|---|---|
| acheron | 36 | nothing found |
| alice | 28 | nothing found |
| archer | 22 | nothing found |
| dio | 25 | nothing found |
| gilgamesh | 14 | nothing found |
| gintoki | 7 | nothing found |
| giorno | 13 | nothing found |
| hashirama | 7 | nothing found |
| himeko | 22 | `dressOutA1_JNT` (3, 0.27 m); `dressOutB1_JNT` (4, 0.44 m); `dressOutC1_JNT` (4, 0.45 m); `dressOutD1_JNT` (6, 0.77 m); `dressOutE1_JNT` (2, 0.14 m); `dressOutF1_JNT` (6, 0.76 m); `dressSideG1_JNT` (2, 0.14 m) |
| jingliu | 34 | nothing found |
| jiraiya_sage | 8 | `rope` (2, 0.41 m); `pony01` (6, 1.37 m) |
| jolyne | 5 | nothing found |
| joseph | 3 | nothing found |
| josuke | 9 | nothing found |
| jotaro | 5 | nothing found |
| kafka | 31 | nothing found |
| kenshiro | 20 | nothing found |
| kiana | 3 | nothing found |
| kurama | 9 | nothing found |
| lancer | 25 | nothing found |
| madara | 27 | nothing found |
| mash | 25 | nothing found |
| minato_edo | 10 | nothing found |
| mydei | 35 | nothing found |
| naruto_last | 2 | nothing found |
| phainon | 32 | nothing found |
| raiden_mei | none | nothing found |
| saber | 24 | nothing found |
| shirou | none | `bip_collar_L` (2, 0.11 m, sticks out); `bip_collar_R` (2, 0.11 m, sticks out) |
| shisui | 4 | `left collar` (2, 0.10 m, sticks out); `right collar` (2, 0.10 m, sticks out) |
| silwolf | 21 | nothing found |
| sonic | none | nothing found |
| train | 21 | nothing found |
| welt | 17 | nothing found |
<!-- end of table -->
