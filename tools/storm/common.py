# Shared by look.py and export.py: loads the XFBIN add-on (patched here, not on disk) and imports files.
import bpy, sys, os, importlib, traceback
ADDONS = os.environ.get('XFBIN_ADDONS',
    '/mnt/c/Users/Mustafa/AppData/Roaming/Blender Foundation/Blender/5.3/scripts/addons')

_loaded = None

def load_addon():
    global _loaded
    if _loaded:   # a second script in the same Blender (batch.py): the add-on can only be switched on once
        _loaded[1].clear()
        return _loaded
    sys.path.append(ADDONS)
    mod = importlib.import_module('Blender-XFBIN-Importer-main')
    mod.register()
    imp = importlib.import_module(mod.__name__ + '.blender.importer')
    anim = importlib.import_module(mod.__name__ + '.blender.animation_import')
    panel = importlib.import_module(mod.__name__ + '.blender.panels.anm_chunks_panel')
    add = anim.add_curve
    def add_curve(action, path, index, *a, **k):
        if not anim.action_curves(action).find(path, index=index):   # skip the add-on's doubled-curve crash
            add(action, path, index, *a, **k)
    anim.add_curve = add_curve
    failed = []
    def safe(fn):
        def run(*a, **k):
            try: return fn(*a, **k)
            except Exception as e:
                failed.append('%s: %s' % (getattr(a[0], 'name', '?'), e)); return []
        return run
    panel.make_actions = safe(panel.make_actions)
    if hasattr(panel, 'make_camera_actions'): panel.make_camera_actions = safe(panel.make_camera_actions)
    _loaded = (imp, failed)
    return _loaded

class _Op:
    def report(self, *a): pass

def read(imp, failed, path, anim_only):
    settings = dict(use_full_material_names=False, import_textures=True, clear_textures=False,
                    skip_lod_tex=False, import_modelhit=False, animations_only=anim_only)
    try: imp.XfbinImporter(_Op(), path, settings).read(bpy.context)
    except Exception as e:
        failed.append('file %s: %s' % (os.path.basename(path), e)); traceback.print_exc()
    if bpy.context.object and bpy.context.object.mode != 'OBJECT': bpy.ops.object.mode_set(mode='OBJECT')

def root_of(o):
    while o.parent: o = o.parent
    return o

def body_meshes(arm):
    return [o for o in bpy.data.objects if o.type == 'MESH' and root_of(o) == arm
            and not any(k in o.name for k in ('lod1', 'asianim', 'udeanm'))]
