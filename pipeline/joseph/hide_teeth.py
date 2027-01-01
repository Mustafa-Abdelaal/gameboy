# python3 pipeline/joseph/hide_teeth.py <model.glb>...
# This mod keeps the two teeth pieces at the model's feet, so they show as a red and white scrap on the floor. Every
# point of them is pulled to one spot inside the mouth, where they cannot be seen. The pieces stay: clips expect them.
import json
import struct
import sys

SPOT = (0.0, 1.765, 0.06)

for path in sys.argv[1:]:
    data = bytearray(open(path, 'rb').read())
    json_length = struct.unpack_from('<I', data, 12)[0]
    gltf = json.loads(data[20:20 + json_length])
    binary = 20 + json_length + 8
    for node in gltf['nodes']:
        if 'mesh' not in node or 'teeth' not in node['name']:
            continue
        for primitive in gltf['meshes'][node['mesh']]['primitives']:
            accessor = gltf['accessors'][primitive['attributes']['POSITION']]
            view = gltf['bufferViews'][accessor['bufferView']]
            start = binary + view.get('byteOffset', 0) + accessor.get('byteOffset', 0)
            for index in range(accessor['count']):
                struct.pack_into('<3f', data, start + index * view.get('byteStride', 12), *SPOT)
            print('HIDDEN', node['name'], accessor['count'], 'points in', path)
    open(path, 'wb').write(data)
