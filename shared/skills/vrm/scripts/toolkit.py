"""The `avatar` a models/<name>/avatar.py script is given.

Coordinates are in meters at the rest pose, a T-pose: front toward -Y, up +Z, the avatar's left +X.
Bones go by their VRM names in snake case (hips, spine, chest, neck, head, left_upper_arm...);
a name without left_ or right_ means both sides.
"""
import math

import bpy
import numpy as np
from mathutils import Matrix, Vector
from mathutils.kdtree import KDTree


class Avatar:
    """meta        the VRM 1.0 meta: vrm_name, authors.add().value, commercial_usage, modification...
    meshes      the mesh objects by name
    arms_down   degrees the arms hang below the T-pose in the views (default 45)
    """

    def __init__(self, armature):
        self.armature = armature
        self.extension = armature.data.vrm_addon_extension
        self.meta = self.extension.vrm1.meta
        self.arms_down = 45
        # A VRM 0.x base comes in with its meshes turned half round against the rig.
        for item in self.meshes.values():
            _apply_transform(item)

    @property
    def meshes(self):
        return {o.name: o for o in bpy.context.scene.objects if o.type == "MESH"}

    def bones(self, human):
        """The names of the armature's bones for a human bone."""
        table = self.extension.vrm1.humanoid.human_bones
        found = [getattr(table, n).node.bone_name for n in (human, f"left_{human}", f"right_{human}") if hasattr(table, n)]
        if not found:
            raise ValueError(f"no human bone {human}")
        return [n for n in found if n]

    def proportions(self, scales):
        """Resizes parts of the body, everything beyond them following, and puts the feet back on
        the ground. scales: {human bone: (length, thickness)}, 1 being as it is; a single number
        does both, which is what the head and the hands take."""
        wanted = {}
        for human, scale in scales.items():
            for name in self.bones(human):
                wanted[name] = scale if isinstance(scale, tuple) else (scale, scale)
        table = self.extension.vrm1.humanoid.human_bones
        # Eyes, jaw and fingers are left out so that they grow with the head and the hands.
        small = ("eye", "jaw", "thumb", "index", "middle", "ring", "little")
        human = {
            b.node.bone_name
            for n, b in table.human_bone_name_to_human_bone().items()
            if b.node.bone_name and not any(part in str(getattr(n, "value", n)).lower() for part in small)
        }
        bones = self.armature.data.bones
        moves = {}
        for bone in bones:  # parents come before children
            head = np.array(bone.head_local)
            parent = moves.get(bone.parent.name) if bone.parent else None
            if bone.name in wanted:
                length, thickness = wanted[bone.name]
                ends = [c for c in bone.children_recursive if c.name in human]
                axis = (ends[0].head_local if ends else bone.tail_local) - bone.head_local
                axis = np.array(axis.normalized())
                along = np.outer(axis, axis)
                linear = length * along + thickness * (np.eye(3) - along)
            elif parent and bone.name not in human:
                linear = parent[0]
            else:
                linear = np.eye(3)
            start = parent[0] @ head + parent[1] if parent else head
            moves[bone.name] = (linear, start - linear @ head)

        moved = {}
        for item in self.meshes.values():
            names = {g.index: g.name for g in item.vertex_groups}
            linear = np.zeros((len(item.data.vertices), 3, 3))
            offset = np.zeros((len(item.data.vertices), 3))
            total = np.zeros(len(item.data.vertices))
            for vertex in item.data.vertices:
                for group in vertex.groups:
                    move = moves.get(names.get(group.group))
                    if move:
                        linear[vertex.index] += group.weight * move[0]
                        offset[vertex.index] += group.weight * move[1]
                        total[vertex.index] += group.weight
            free = total < 1e-6
            linear[free], total[free] = np.eye(3), 1
            moved[item.name] = (linear / total[:, None, None], offset / total[:, None])
        ground = min(
            float((np.einsum("nij,nj->ni", *(moved[i.name][0], _read(i.data.vertices))) + moved[i.name][1])[:, 2].min())
            for i in self.meshes.values()
        )
        lift = np.array([0, 0, -ground])
        for item in self.meshes.values():
            linear, offset = moved[item.name]
            _each_key(item, lambda co: np.einsum("nij,nj->ni", linear, co) + offset + lift)

        bpy.context.view_layer.objects.active = self.armature
        bpy.ops.object.mode_set(mode="EDIT")
        places = {b.name: (np.array(b.head), np.array(b.tail)) for b in self.armature.data.edit_bones}
        for bone in self.armature.data.edit_bones:
            linear, offset = moves[bone.name]
            bone.head, bone.tail = (Vector(linear @ p + offset + lift) for p in places[bone.name])
        bpy.ops.object.mode_set(mode="OBJECT")

    def shape(self, mesh, move):
        """Reshapes a mesh and carries its expressions along. move takes the vertices as an (n, 3)
        array and returns where they go."""
        item = self.meshes[mesh]
        before = _read(item.data.vertices)
        delta = np.asarray(move(before.copy())) - before
        _each_key(item, lambda co: co + delta)

    def key(self, mesh, name, move):
        """Adds a shape key, move being as in shape."""
        item = self.meshes[mesh]
        if not item.data.shape_keys:
            item.shape_key_add(name="Basis", from_mix=False)
        block = item.shape_key_add(name=name, from_mix=False)
        block.data.foreach_set("co", np.asarray(move(_read(item.data.vertices)), dtype=np.float32).ravel())

    def expression(self, name, mesh, **keys):
        """Sets an expression to a mix of the mesh's shape keys, by the end of their names, as in
        expression("happy", "Face", MTH_Fun=0.6, EYE_Joy=1). name is a VRM preset in snake case
        (happy, blink_left, aa...) or a new one."""
        found = self.expressions().get(name)
        if not found:
            found = self.extension.vrm1.expressions.custom.add()
            found.custom_name = name
        found.morph_target_binds.clear()
        blocks = [b.name for b in self.meshes[mesh].data.shape_keys.key_blocks]
        for end, weight in keys.items():
            match = [b for b in blocks if b == end or b.endswith(f"_{end}")]
            if not match:
                raise ValueError(f"no shape key ending in {end} on {mesh}")
            bind = found.morph_target_binds.add()
            bind.node.mesh_object_name, bind.index, bind.weight = mesh, match[0], weight

    def expressions(self):
        """Every expression by name."""
        table = self.extension.vrm1.expressions
        presets = {
            p.identifier: getattr(table.preset, p.identifier)
            for p in table.preset.bl_rna.properties
            if hasattr(getattr(table.preset, p.identifier), "morph_target_binds")
        }
        return presets | {c.custom_name: c for c in table.custom}

    def wear(self, item, bone=None):
        """Binds a new mesh object to the rig: to one human bone, or without it to the bones that
        move the body nearest each vertex."""
        _apply_transform(item)
        item.vertex_groups.clear()
        if bone:
            group = item.vertex_groups.new(name=self.bones(bone)[0])
            group.add(range(len(item.data.vertices)), 1.0, "REPLACE")
        else:
            weights, spots = [], []
            for other in self.meshes.values():
                if other != item and other.find_armature() == self.armature and not other.get("worn"):
                    groups = {g.index: g.name for g in other.vertex_groups}
                    for vertex in other.data.vertices:
                        weights.append({groups[g.group]: g.weight for g in vertex.groups if g.weight > 0})
                        spots.append(vertex.co.copy())
            tree = KDTree(len(spots))
            for index, spot in enumerate(spots):
                tree.insert(spot, index)
            tree.balance()
            for vertex in item.data.vertices:
                mix = {}
                for _, index, distance in tree.find_n(vertex.co, 4):
                    for name, weight in weights[index].items():
                        mix[name] = mix.get(name, 0) + weight / (distance + 1e-4)
                names = sorted(mix, key=mix.get, reverse=True)[:4]
                total = sum(mix[n] for n in names)
                for name in names:
                    group = item.vertex_groups.get(name) or item.vertex_groups.new(name=name)
                    group.add([vertex.index], mix[name] / total, "REPLACE")
        item["worn"] = True
        item.parent = self.armature
        item.modifiers.new("Armature", "ARMATURE").object = self.armature

    def sway(self, item, points, bone="head", stiffness=1.0, drag=0.4, gravity=0.0, radius=0.02):
        """Makes a new mesh object, such as a lock of hair or a tail, swing: a chain of bones runs
        through the points, from its root to its tip, and hangs from the human bone."""
        _apply_transform(item)
        parent = self.bones(bone)[0]
        bpy.context.view_layer.objects.active = self.armature
        bpy.ops.object.mode_set(mode="EDIT")
        edit = self.armature.data.edit_bones
        chain, last = [], edit[parent]
        for start, end in zip(points, points[1:]):
            new = edit.new(f"{item.name}_{len(chain)}")
            new.head, new.tail, new.parent = start, end, last
            last = new
            chain.append(new.name)
        bpy.ops.object.mode_set(mode="OBJECT")

        item.vertex_groups.clear()
        groups = [item.vertex_groups.new(name=n) for n in chain]
        line = [Vector(p) for p in points]
        for vertex in item.data.vertices:
            best = None
            for index, (start, end) in enumerate(zip(line, line[1:])):
                part = end - start
                t = min(max((vertex.co - start).dot(part) / part.length_squared, 0), 1)
                gap = (vertex.co - start - t * part).length
                if best is None or gap < best[0]:
                    best = (gap, index, t)
            _, index, t = best
            other = index - 1 if t < 0.5 else index + 1
            share = abs(t - 0.5) if 0 <= other < len(groups) else 0
            groups[index].add([vertex.index], 1 - share, "REPLACE")
            if share:
                groups[other].add([vertex.index], share, "REPLACE")
        item["worn"] = True
        item.parent = self.armature
        item.modifiers.new("Armature", "ARMATURE").object = self.armature

        spring = self.extension.spring_bone1.springs.add()
        spring.vrm_name = item.name
        for name in chain:
            joint = spring.joints.add()
            joint.node.bone_name = name
            joint.stiffness, joint.drag_force = stiffness, drag
            joint.gravity_power, joint.hit_radius = gravity, radius

    def toon(self, material, color=None, shade=None):
        """Gives a material VRM's toon shading, in linear RGB; shade defaults to a darker color."""
        mtoon = material.vrm_addon_extension.mtoon1
        mtoon.enabled = True
        if color:
            mtoon.pbr_metallic_roughness.base_color_factor = (*color, 1)
            mtoon.extensions.vrmc_materials_mtoon.shade_color_factor = shade or tuple(c * 0.6 for c in color)

    def recolor(self, material, color):
        """Repaints the textures of one of the base's materials, by its name or its end, in an sRGB
        color, keeping their light and dark."""
        found = [m for m in bpy.data.materials if m.name == material or m.name.endswith(material)]
        if not found:
            raise ValueError(f"no material ending in {material}")
        for item in found:
            mtoon = item.vrm_addon_extension.mtoon1
            slots = (
                mtoon.pbr_metallic_roughness.base_color_texture.index,
                mtoon.extensions.vrmc_materials_mtoon.shade_multiply_texture.index,
            )
            fresh = {}
            for slot in slots:
                source = slot.source
                if not source:
                    continue
                if source.name not in fresh:
                    fresh[source.name] = _painted(source, color)
                slot.source = fresh[source.name]

    def pose(self, turns):
        """Poses the rig for a picture: {human bone: [(axis, degrees)...]}, the axes being the
        avatar's x, y and z. Every other bone goes back to rest."""
        for bone in self.armature.pose.bones:
            bone.matrix_basis = Matrix()
        for human, steps in turns.items():
            for name in self.bones(human):
                turn = Matrix.Identity(3)
                for axis, degrees in steps:
                    turn = Matrix.Rotation(math.radians(degrees), 3, axis.upper()) @ turn
                bone = self.armature.pose.bones[name]
                rest = bone.bone.matrix_local.to_3x3()
                bone.matrix_basis = (rest.inverted() @ turn @ rest).to_4x4()
        bpy.context.view_layer.update()


def _read(data):
    flat = np.empty(len(data) * 3, dtype=np.float32)
    data.foreach_get("co", flat)
    return flat.reshape(-1, 3).astype(np.float64)


def _each_key(item, move):
    # Blender keeps the basis key and the vertices apart, so both are written.
    blocks = item.data.shape_keys.key_blocks if item.data.shape_keys else []
    for data in [item.data.vertices, *(b.data for b in blocks)]:
        data.foreach_set("co", move(_read(data)).astype(np.float32).ravel())
    item.data.update()


def _apply_transform(item):
    item.data.transform(item.matrix_world, shape_keys=True)
    bpy.context.view_layer.update()
    item.matrix_world = Matrix()


def _painted(source, color):
    width, height = source.size
    data = np.empty(width * height * 4, dtype=np.float32)
    source.pixels.foreach_get(data)
    data = data.reshape(-1, 4)
    light = data[:, :3] @ np.array([0.299, 0.587, 0.114], dtype=np.float32)
    seen = data[:, 3] > 0.5
    light = light / max(float(np.median(light[seen])) if seen.any() else 1.0, 1e-3)
    data[:, :3] = np.clip(light[:, None] * np.array(color, dtype=np.float32), 0, 1)
    image = bpy.data.images.new(f"{source.name}_painted", width, height, alpha=True)
    image.pixels.foreach_set(data.ravel())
    image.pack()
    return image
