"""Runs a model's build.py, then exports the model and renders it beside its reference frames.

Usage: blender --background --factory-startup --python render.py -- <models/name> <name>
Writes <name>.blend, .glb, .fbx, compare/{0,30,60}.png and compare/outline.png into the directory,
and prints lines starting with @ for render.sh to pass on.
"""
import os
import runpy
import sys

import bpy
import numpy as np

sys.dont_write_bytecode = True
sys.path.insert(0, os.path.join(os.path.dirname(os.path.realpath(__file__)), "../../../refs/model"))
from compare import Studio, geometry  # noqa: E402

root, name = sys.argv[sys.argv.index("--") + 1:]
root = os.path.abspath(root)
scene = bpy.context.scene

for item in list(bpy.data.objects):
    bpy.data.objects.remove(item)
runpy.run_path(os.path.join(root, "build.py"), run_name="__main__")
bpy.context.view_layer.update()

meshes = [o for o in scene.objects if o.type in {"MESH", "CURVE", "SURFACE", "META", "FONT"} and not o.hide_render]
if not meshes:
    raise SystemExit("build.py left no visible mesh in the scene")
points, triangles = geometry(meshes)
if not len(points):
    raise SystemExit("build.py left no geometry in the scene")

bpy.ops.wm.save_as_mainfile(filepath=os.path.join(root, f"{name}.blend"))
bpy.ops.export_scene.gltf(filepath=os.path.join(root, f"{name}.glb"), export_apply=True)
bpy.ops.export_scene.fbx(filepath=os.path.join(root, f"{name}.fbx"), object_types={"EMPTY", "ARMATURE", "MESH", "OTHER"})

extent = np.ptp(points, axis=0)
print(f"@size\t{extent[0]:.3f} x {extent[1]:.3f} x {extent[2]:.3f} m")
print(f"@triangles\t{triangles}")
print(f"@objects\t{len(meshes)}")
studio = Studio(root)
studio.compare(points)
studio.list_sheets()
