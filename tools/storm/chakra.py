# blender.sh chakra.py <textures folder> <body colour texture> <gradient texture> <body hex> <out folder> <name> <hair hex>
# Bakes the glow look of a chakra-mode body (storm-import.md): a golden body texture with dark markings,
# and two shadow ramps tinted by the pack's own orange gradient.
import bpy, sys
import numpy as np
src, body, grad, colour, out, name, hair = sys.argv[sys.argv.index('--') + 1:][:7]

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
rgb = a[..., :3]
pale = np.median(rgb.reshape(-1, 3), 0)              # the flat cream of the body
ink = np.clip((pale[1] - rgb[..., 1]) / (pale[1] - 0.33), 0, 1)
red = np.clip((rgb[..., 0] - rgb[..., 2] - 0.12) / 0.2, 0, 1)[..., None]     # red lines, else grey (black) marks
mark = red * np.array([0.42, 0.02, 0.04]) + (1 - red) * np.array([0.07, 0.02, 0.02])
# widen every line by one pixel so it still shows at battle size
moves = [(y, x) for y in (-1, 0, 1) for x in (-1, 0, 1)]
inks = np.stack([np.roll(ink, m, (0, 1)) for m in moves])
marks = np.stack([np.roll(mark, m, (0, 1)) for m in moves])
pick = inks.argmax(0)[None, ..., None]
mark = np.take_along_axis(marks, pick, 0)[0]
ink = inks.max(0)[..., None]
for part, hexa in (('base', colour), ('hair', hair)):
    fill = np.array([int(hexa[i:i + 2], 16) / 255 for i in (0, 2, 4)], np.float32)
    baked = np.ones_like(a)
    baked[..., :3] = fill * (1 - ink) + mark * ink
    save(baked, '%s/%s_chakra_%s.png' % (out, name, part))
for tone, mix in (('warm', 0.6), ('cool', 0.75)):    # shadow = white pulled toward the pack's orange
    ramp = np.ones((16, 256, 4), np.float32)
    lit = np.clip((np.linspace(0, 1, 256) - 0.5) / 0.3, 0, 1)[:, None]
    shadow = 1 - mix * (1 - orange)
    ramp[:, :, :3] = (shadow * (1 - lit) + lit) * 0.86      # under 1, or the stage light washes the gold to peach
    save(ramp, '%s/%s_chakra_%s.png' % (out, name, tone))
print('CHAKRA pale', pale, 'orange', orange)
