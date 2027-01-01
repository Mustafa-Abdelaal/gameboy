# tools/storm/blender.sh ../../pipeline/jolyne/restand_both.py <big.glb> <real.glb> [<big.glb> <real.glb>...]
# restand.py for each pair, in one Blender run.
import os
import runpy
import sys

args = sys.argv[sys.argv.index('--') + 1:]
head = sys.argv[:sys.argv.index('--') + 1]
for source, target in zip(args[::2], args[1::2]):
    sys.argv = head + [source, target]
    runpy.run_path(os.path.join(os.path.dirname(os.path.abspath(__file__)), 'restand.py'), run_name='__main__')
