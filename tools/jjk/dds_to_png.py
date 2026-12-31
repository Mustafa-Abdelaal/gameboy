"""Blender: blender -b --python tools/jjk/dds_to_png.py -- <in.dds> <out.png> <side>"""
import sys
import bpy

source, out, side = sys.argv[sys.argv.index('--') + 1:]
image = bpy.data.images.load(source)
if not image.size[0]:
    sys.exit('Blender could not read ' + source)
image.scale(int(side), int(side))
image.filepath_raw = out
image.file_format = 'PNG'
image.save()
