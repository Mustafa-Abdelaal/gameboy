# blender.sh chakra.py <textures folder> <body colour texture> <gradient texture> <body hex> <out folder> <name>
# Bakes the glow look of a chakra-mode body (storm-import.md): a golden body texture with dark markings,
# and two shadow ramps tinted by the pack's own orange gradient.
import bpy, sys
import numpy as np
src, body, grad, colour, out, name = sys.argv[sys.argv.index('--') + 1:][:6]

def load(f):
    i = bpy.data.images.load(src + '/' + f)
    a = np.array(i.pixels[:], dtype=np.float32).reshape(i.size[1], i.size[0], 4)
    return a

def save(a, path):
    h, w = a.shape[:2]
    i = bpy.data.images.new(path, w, h, alpha=True)
    i.pixels = a.astype(np.float32).ravel()
    i.filepath_raw, i.file_format = path, 'PNG'
    i.save()

a = load(body)
g = load(grad)
orange = g[g[..., 3] > 0.5][:, :3]
orange = orange[orange[:, 2] < 0.5].mean(0)          # the gradient's orange half
orange /= orange.max()
gold = np.array([int(colour[i:i + 2], 16) / 255 for i in (0, 2, 4)], np.float32)
rgb = a[..., :3]
pale = np.median(rgb.reshape(-1, 3), 0)              # the flat cream of the body
ink = np.clip((pale[1] - rgb[..., 1]) / (pale[1] - 0.33), 0, 1)[..., None]   # 0 body .. 1 any marking
red = np.clip((rgb[..., 0] - rgb[..., 2] - 0.12) / 0.2, 0, 1)[..., None]     # red lines, else grey (black) marks
mark = red * np.array([0.42, 0.02, 0.04]) + (1 - red) * np.array([0.07, 0.02, 0.02])
base = np.ones_like(a)
base[..., :3] = gold * (1 - ink) + mark * ink
save(base, '%s/%s_chakra_base.png' % (out, name))
for tone, mix in (('warm', 0.6), ('cool', 0.75)):    # shadow = white pulled toward the pack's orange
    ramp = np.ones((16, 256, 4), np.float32)
    lit = np.clip((np.linspace(0, 1, 256) - 0.5) / 0.3, 0, 1)[:, None]
    shadow = 1 - mix * (1 - orange)
    ramp[:, :, :3] = shadow * (1 - lit) + lit
    save(ramp, '%s/%s_chakra_%s.png' % (out, name, tone))
print('CHAKRA pale', pale, 'orange', orange)
