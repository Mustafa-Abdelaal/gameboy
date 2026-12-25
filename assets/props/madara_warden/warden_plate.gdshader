// The Ashen Warden's armour: dark bronze that is nearly solid, lit from one fixed side so the layered plates read,
// with an ember glow round the edges. `dissolve_*` burns the hanging slabs away towards the floor.
// `fade` is what PropPlayer sets while a thing vanishes.
shader_type spatial;
render_mode blend_mix, unshaded, cull_back, depth_draw_always, shadows_disabled;

#include "res://assets/props/madara_warden/warden_common.gdshaderinc"
