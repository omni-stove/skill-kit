# /// script
# requires-python = "==3.11.*"
# dependencies = ["bpy==5.0.1", "bpy-vrm-format==4.10.7"]
# ///
"""Runs a character's avatar.py on its VRM base, exports VRM 1.0 and renders it beside its references.

Usage: render.py <models/name> <name>
Writes <name>.vrm, <name>.blend and compare/*.png into the directory, and prints lines starting
with @ for render.sh to pass on.
"""
import os
import runpy
import sys

import bpy
import numpy as np

sys.dont_write_bytecode = True
here = os.path.dirname(os.path.realpath(__file__))
sys.path[:0] = [here, os.path.join(here, "../../../refs/model")]
from compare import Studio, geometry, pixels, shown  # noqa: E402
from toolkit import Avatar  # noqa: E402

root, name = os.path.abspath(sys.argv[1]), sys.argv[2]
scene = bpy.context.scene
bpy.ops.preferences.addon_enable(module="io_scene_vrm")
for item in list(bpy.data.objects):
    bpy.data.objects.remove(item)
if bpy.ops.import_scene.vrm(filepath=os.path.join(root, "base.vrm")) != {"FINISHED"}:
    raise SystemExit("importing base.vrm failed")
armature = next(o for o in scene.objects if o.type == "ARMATURE")
avatar = Avatar(armature)
avatar.extension.spec_version = "1.0"
avatar.meta.vrm_name = name
runpy.run_path(os.path.join(root, "avatar.py"), init_globals={"avatar": avatar}, run_name="__main__")
avatar.pose({})

# A spring left without a mesh, once the hair it swung is replaced, would still cost the game.
moved = set()
for mesh in avatar.meshes.values():
    groups = {g.index: g.name for g in mesh.vertex_groups}
    moved |= {groups[g.group] for v in mesh.data.vertices for g in v.groups if g.weight > 0}
springs = avatar.extension.spring_bone1.springs
for index in reversed(range(len(springs))):
    names = [j.node.bone_name for j in springs[index].joints]
    reach = {c.name for n in names if n in armature.data.bones for c in armature.data.bones[n].children_recursive}
    if not moved & (reach | set(names)):
        springs.remove(index)

bpy.ops.wm.save_as_mainfile(filepath=os.path.join(root, f"{name}.blend"))
output = os.path.join(root, f"{name}.vrm")
if os.path.exists(output):
    os.remove(output)
bpy.context.view_layer.objects.active = armature
result = bpy.ops.export_scene.vrm(filepath=output)
if result != {"FINISHED"} or not os.path.exists(output):
    raise SystemExit("the VRM export was refused; the reason is above")

meshes = list(avatar.meshes.values())
points, triangles = geometry(meshes)
extent = np.ptp(points, axis=0)
print(f"@height\t{extent[2]:.3f} m")
print(f"@triangles\t{triangles}")
print(f"@materials\t{len({m.name for o in meshes for m in o.data.materials if m})}")
print(f"@bones\t{len(armature.data.bones)}")
print(f"@springs\t{len(springs)}")
print(f"@file\t{os.path.getsize(output) / 1e6:.1f} MB")

studio = Studio(root)
down = {
    "left_upper_arm": [("y", avatar.arms_down)],
    "right_upper_arm": [("y", -avatar.arms_down)],
}
avatar.pose(down)
studio.compare(geometry(meshes)[0])

avatar.pose({})
neck = armature.data.bones[avatar.bones("neck")[0]].head_local.z
points = geometry(meshes)[0]
top = points[:, 2].max()
middle = armature.data.bones[avatar.bones("head")[0]].head_local
half = (top - neck) / 2
corners = np.array([[middle.x + x, y, z] for x in (-half, half) for y in (points[:, 1].min(), points[:, 1].max()) for z in (neck, top)])
expressions = avatar.expressions()
faces = os.path.join(root, "ref", "faces")
pictures = sorted(f[:-4] for f in os.listdir(faces) if f.endswith(".png")) if os.path.isdir(faces) else []
pictures.sort(key=lambda n: n != "neutral")
columns = []
for picture in pictures:
    face = expressions.get(picture.replace("-", "_")) or expressions.get(picture)
    if face:
        face.preview = 1.0
    elif picture != "neutral":
        print(f"@missing\tno expression {picture}")
    shot = studio.shoot(corners, 0, size=(480, 480))
    if face:
        face.preview = 0.0
    columns.append(np.vstack([shown(shot), pixels(os.path.join(faces, f"{picture}.png"), (480, 480))]))
if columns:
    studio.sheet("faces", np.hstack(columns))

hang = {"left_upper_arm": [("y", 75)], "right_upper_arm": [("y", -75)]}
poses = [
    {"left_upper_arm": [("y", -70)], "right_upper_arm": [("y", 70)]},
    {
        "left_upper_arm": [("y", 75), ("x", 30)], "right_upper_arm": [("y", -75), ("x", -30)],
        "left_upper_leg": [("x", -35)], "left_lower_leg": [("x", 15)],
        "right_upper_leg": [("x", 25)], "right_lower_leg": [("x", 35)],
    },
    {**hang, "upper_leg": [("x", -90)], "lower_leg": [("x", 90)]},
    {**hang, "spine": [("x", 25)], "upper_leg": [("x", -100)], "lower_leg": [("x", 130)], "head": [("x", -15)]},
]
rows = []
for degrees in (30, 210):
    row = []
    for turns in poses:
        avatar.pose(turns)
        row.append(shown(studio.shoot(geometry(meshes)[0], degrees, size=(480, 640))))
    rows.append(np.hstack(row))
studio.sheet("poses", np.vstack(rows[::-1]))
studio.list_sheets()
