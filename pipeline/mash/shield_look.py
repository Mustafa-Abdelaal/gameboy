"""Mash's shield in the game's toon look, like the drawings of it in Fate/Grand Order: dark grey-violet metal with a soft shine, silver on the
cut edges, a pale silver disc, silver ornaments with blue gems. Writes the pictures and the preset; only her weapon wears them.
  uv run --no-project --with pillow --with numpy python pipeline/mash/shield_look.py    then import once
Look, not gameplay."""
from pathlib import Path

import numpy as np
from PIL import Image, ImageFilter

ROOT = Path(__file__).resolve().parents[2]
WEAPON = ROOT / "assets/weapons/mash_weapon"
OUT = WEAPON / "toon"
SOURCE = "mash_weapon_wp_0011_t01_WP_0011_T01_%s.png"

EDGE = 9            # width of the silver edge on the cross, in pixels of its 1024 picture
SILVER = (176, 182, 200)
# How each picture is changed: contrast round its own middle, brightness, and how much of its blue goes
LOOKS = {"shieldA": (1.35, 0.98, 0.35), "shieldB": (1.1, 1.06, 0.4), "decoration": (1.1, 1.1, 0.5), "jewelry": (1.0, 1.5, 0.0)}
# The colour of the light in full shadow and at the edge of the light. Grey-violet, never blue.
SHADOW, HALF = (150, 146, 166), (196, 193, 206)

# mesh, picture, cut out by its alpha, line round it, shine (strength), light on its rim
MESHES = [
    ("00_mt_shield_indigo", "shieldA", True, 0.8, 1.5, 0.2), ("01_mt_shield_gray", "shieldB", False, 0, 0.6, 0.0),
    ("02_mt_shield_indigo", "shieldA", True, 0, 0.6, 0.1), ("03_mt_shield_gray", "shieldB", False, 0.6, 0.35, 0.1),
    ("04_mt_shield_Brown", "shieldB", False, 0.6, 0.3, 0.1), ("05_mt_shield_indigo", "shieldA", True, 0, 1.5, 0.2),
    ("06_mt_shield_gray", "shieldB", False, 0.8, 1.0, 0.2), ("07_mt_shield_indigo", "shieldA", True, 0, 0.6, 0.0),
    ("08_mt_shield_silver", "decoration", True, 0, 1.0, 0.3), ("09_mt_shield_silver", "decoration", True, 0, 1.0, 0.3),
    ("10_mt_shield_silver", "decoration", True, 0, 1.0, 0.3), ("11_mt_shield_silver", "decoration", True, 0, 1.0, 0.3),
    ("12_mt_shield_silver", "decoration", True, 0, 1.0, 0.3), ("13_mt_shield_silver", "decoration", True, 0, 1.0, 0.3),
    ("14_mt_shield_gray", "shieldB", False, 0, 0.0, 0.0), ("15_mt_sword_blue", "jewelry", False, 0, 2.0, 0.0), ("16_mt_sword_blue", "jewelry", False, 0, 2.0, 0.0),
]


def picture(name, contrast, bright, less_blue):
    image = Image.open(WEAPON / (SOURCE % name)).convert("RGBA")
    pixels = np.asarray(image).astype(float)
    rgb, alpha = pixels[..., :3], pixels[..., 3]
    grey = rgb.mean(axis=2, keepdims=True)
    rgb = rgb + (grey - rgb) * less_blue
    middle = np.median(rgb[alpha > 128].mean(axis=1))
    rgb = np.clip((rgb - middle) * contrast + middle, 0, 255) * bright
    if name == "shieldA":  # the cross: silver where its outline is cut
        inside = Image.fromarray(np.where(alpha > 128, 255, 0).astype("uint8"))
        core = np.asarray(inside.filter(ImageFilter.MinFilter(EDGE * 2 + 1)).filter(ImageFilter.GaussianBlur(1.2))).astype(float) / 255
        rows = np.arange(image.height)[:, None] > 175  # not the torn fringe at the top of the picture
        share = ((1 - core) * rows)[..., None]
        rgb = rgb * (1 - share) + np.array(SILVER) * share
    save(name, np.dstack([np.clip(rgb, 0, 255), alpha]))


def save(name, pixels):
    Image.fromarray(pixels.astype("uint8"), "RGBA").save(OUT / ("shield_%s.png" % name))
    print("wrote", "shield_%s.png" % name)


def ramp():
    """Read from the left (shadow) to the right (light): a wide soft step, as on metal."""
    x = np.linspace(0, 1, 256)
    row = np.empty((256, 3))
    for c in range(3):
        row[:, c] = np.interp(x, [0, 0.45, 0.8, 1], [SHADOW[c], SHADOW[c], HALF[c], 255])
    save("ramp", np.dstack([np.tile(row, (16, 1, 1)), np.full((16, 256), 255)]))
    save("light", np.tile(np.array([255, 128, 90, 0]), (4, 4, 1)))


def preset():
    names = ["shieldA", "shieldB", "decoration", "jewelry", "light", "ramp"]
    out = ['[gd_resource type="Resource" script_class="ToonPreset" format=3]\n', '[ext_resource type="Script" path="res://game/content_types/toon_preset.gd" id="s_preset"]',
           '[ext_resource type="Script" path="res://game/content_types/toon_surface.gd" id="s_surface"]']
    out += ['[ext_resource type="Texture2D" path="res://assets/weapons/mash_weapon/toon/shield_%s.png" id="%s"]' % (n, n) for n in names] + [""]
    eight = lambda v: "PackedFloat32Array(%s)" % ", ".join([str(v)] * 8)
    for mesh, base, cut, line, shine, rim in MESHES:
        out.append('[sub_resource type="Resource" id="m%s"]\nscript = ExtResource("s_surface")\nmesh_name = "%s"\nbase = ExtResource("%s")\nlight_map = ExtResource("light")\nramp_warm = ExtResource("ramp")\nramp_cool = ExtResource("ramp")\n'
                   'alpha_cut = %s\nspec_shininess = %s\nspec_roughness = %s\nspec_strength = %s\nrim_strength = %s\noutline_width = %s\noutline_color = Color(0.07, 0.06, 0.09, 1)\n'
                   % (mesh[:2], mesh, base, 0.5 if cut else 0.0, eight(14), eight(0.35), eight(shine), rim, line))
    out.append('[resource]\nscript = ExtResource("s_preset")\nid = &"mash_shield_toon"\noutline_enabled = true\noutline_width_px = 2.0\noutline_z_push = 0.004\nrim_width = 0.25\nshadow_receive = 0.5\nsurfaces = Array[ExtResource("s_surface")]([%s])\n'
               % ", ".join('SubResource("m%s")' % m[0][:2] for m in MESHES))
    (ROOT / "content/presentation/toon/mash_shield_toon.tres").write_text("\n".join(out))


OUT.mkdir(exist_ok=True)
for each, numbers in LOOKS.items():
    picture(each, *numbers)
ramp()
preset()
