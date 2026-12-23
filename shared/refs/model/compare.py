"""Renders a model in Blender beside its reference images and measures its outline against them.

Imported by the skills' render.py. A Studio takes the model's directory; compare() writes
compare/{0,30,60}.png, as far as the frames for them exist, and compare/outline.png, and prints
the overlap, off and compare lines, each starting with @.
"""
import math
import os
import tempfile

import bpy
import numpy as np
from mathutils import Vector

VIEWS = {0: "front", 90: "left", 180: "back", 270: "right"}


def pixels(path, size=None):
    image = bpy.data.images.load(path)
    if size:
        image.scale(*size)
    width, height = image.size
    data = np.empty(width * height * 4, dtype=np.float32)
    image.pixels.foreach_get(data)
    bpy.data.images.remove(image)
    return data.reshape(height, width, 4)


def save(data, path):
    height, width = data.shape[:2]
    image = bpy.data.images.new("sheet", width, height)
    image.pixels.foreach_set(data.astype(np.float32).ravel())
    image.filepath_raw = path
    image.file_format = "PNG"
    image.save()
    bpy.data.images.remove(image)


def reference(root, degrees, size=None):
    view = VIEWS.get(degrees)
    path = os.path.join(root, "ref", f"{view}.png")
    if not view or not os.path.exists(path):
        path = os.path.join(root, "ref", "frames", f"{degrees:03d}.png")
    return pixels(path, size)


def subject(data):
    corners = np.stack([data[y, x, :3] for y in (4, -5) for x in (4, -5)])
    return np.abs(data[..., :3] - np.median(corners, axis=0)).max(axis=2) > 0.12


def box(mask):
    spans = []
    for axis in (0, 1):
        used = np.flatnonzero(mask.mean(axis=axis) > 0.005)
        size = mask.shape[1 - axis]
        if len(used) == 0 or used[-1] - used[0] < 0.02 * size:
            return 0.1, 0.9, 0.1, 0.9
        spans += [used[0] / size, (used[-1] + 1) / size]
    return tuple(spans)


def outline_errors(view, wanted, made):
    left, right, bottom, top = box(wanted)
    height, width = wanted.shape
    unit = (right - left) * width if view == "top" else (top - bottom) * height
    edges = np.linspace(bottom * height, top * height, 11).round().astype(int)
    errors = []
    for band in range(10):
        gaps = []
        for y in range(edges[band], edges[band + 1]):
            a, b = np.flatnonzero(wanted[y]), np.flatnonzero(made[y])
            if len(a) and len(b):
                gaps.append((a[0] - b[0], b[-1] - a[-1]))
        if gaps:
            for side, gap in zip(("left", "right"), np.mean(gaps, axis=0)):
                errors.append((100 * gap / unit, view, band, side))
        elif wanted[edges[band]:edges[band + 1]].any():
            errors.append((-100.0, view, band, "whole"))
    return errors


def geometry(objects):
    graph = bpy.context.evaluated_depsgraph_get()
    points, triangles = [np.empty((0, 3))], 0
    for item in objects:
        evaluated = item.evaluated_get(graph)
        mesh = evaluated.to_mesh()
        if mesh is None:
            continue
        mesh.calc_loop_triangles()
        triangles += len(mesh.loop_triangles)
        local = np.empty(len(mesh.vertices) * 3, dtype=np.float32)
        mesh.vertices.foreach_get("co", local)
        matrix = np.array(evaluated.matrix_world)
        points.append(local.reshape(-1, 3) @ matrix[:3, :3].T + matrix[:3, 3])
        evaluated.to_mesh_clear()
    return np.concatenate(points), triangles


def shown(shot):
    alpha = shot[..., 3:]
    return np.concatenate([shot[..., :3] * alpha + 0.9 * (1 - alpha), np.ones_like(alpha)], axis=2)


class Studio:
    def __init__(self, root):
        self.root = root
        self.folder = os.path.join(root, "compare")
        os.makedirs(self.folder, exist_ok=True)
        height, width = reference(root, 0).shape[:2]
        self.cell = (640, 360) if width > height else (360, 640)
        self.errors, self.overlays, self.sheets = [], [], []
        self.scene = scene = bpy.context.scene
        for item in [o for o in scene.objects if o.type in {"LIGHT", "CAMERA"}]:
            bpy.data.objects.remove(item)
        # Cycles on the CPU, since the faster engines need a GPU context a headless machine may lack.
        scene.render.engine = "CYCLES"
        scene.cycles.device = "CPU"
        scene.cycles.samples = 16
        scene.cycles.use_denoising = False
        scene.render.resolution_percentage = 100
        scene.render.image_settings.file_format = "PNG"
        scene.render.image_settings.color_mode = "RGBA"
        scene.render.film_transparent = True
        # The default AgX transform would shift the colors away from the reference's.
        scene.view_settings.view_transform = "Standard"
        world = bpy.data.worlds.new("compare")
        world.use_nodes = True
        world.node_tree.nodes["Background"].inputs["Color"].default_value = (0.8, 0.8, 0.8, 1)
        scene.world = world
        self.sun = bpy.data.objects.new("sun", bpy.data.lights.new("sun", "SUN"))
        self.sun.data.energy = 1.0
        scene.collection.objects.link(self.sun)
        self.camera = bpy.data.objects.new("camera", bpy.data.cameras.new("camera"))
        self.camera.data.type = "ORTHO"
        self.camera.data.sensor_fit = "VERTICAL"
        scene.collection.objects.link(self.camera)
        scene.camera = self.camera

    def shoot(self, points, degrees=None, frame=None, size=None):
        # Scaled to the subject's size in each frame, since the views differ slightly in size.
        width, height = size or self.cell
        if degrees is None:
            turn = (0.0, 0.0, 0.0)
            right, up, back = Vector((1, 0, 0)), Vector((0, 1, 0)), Vector((0, 0, 1))
        else:
            angle = math.radians(degrees)
            turn = (math.pi / 2, 0.0, angle)
            right, up = Vector((math.cos(angle), math.sin(angle), 0)), Vector((0, 0, 1))
            back = Vector((math.sin(angle), -math.cos(angle), 0))
        across, along, deep = (points @ np.array(axis) for axis in (right, up, back))
        wide, tall = max(float(np.ptp(across)), 1e-6), max(float(np.ptp(along)), 1e-6)
        x0, x1, y0, y1 = (0.05, 0.95, 0.05, 0.95) if frame is None else box(subject(frame))
        by_width = wide / (x1 - x0) * height / width
        by_height = tall / (y1 - y0)
        if frame is None:
            view_height = max(by_width, by_height)
        else:
            view_height = by_width if degrees is None else by_height
        view_width = view_height * width / height
        reach = 2 * float(np.linalg.norm(np.ptp(points, axis=0))) + 1
        self.camera.data.clip_end = 2 * reach
        self.camera.data.ortho_scale = view_height
        self.camera.location = (
            right * (float(across.min() + across.max()) / 2 + (0.5 - (x0 + x1) / 2) * view_width)
            + up * (float(along.min() + along.max()) / 2 + (0.5 - (y0 + y1) / 2) * view_height)
            + back * (float(deep.max()) + reach / 2)
        )
        self.camera.rotation_euler = turn
        self.sun.rotation_euler = (max(turn[0] - math.radians(40), 0), 0, turn[2])
        self.scene.render.resolution_x, self.scene.render.resolution_y = width, height
        with tempfile.TemporaryDirectory() as tmp:
            self.scene.render.filepath = os.path.join(tmp, "view.png")
            bpy.ops.render.render(write_still=True)
            return pixels(self.scene.render.filepath)

    def measure(self, view, frame, shot):
        wanted, made = subject(frame), shot[..., 3] > 0.5
        self.errors.extend(outline_errors(view, wanted, made))
        overlay = np.ones((*wanted.shape, 4), dtype=np.float32)
        overlay[wanted & made] = (0.75, 0.75, 0.75, 1)
        overlay[made & ~wanted] = (1, 0, 0, 1)
        overlay[wanted & ~made] = (0, 0.2, 1, 1)
        self.overlays.append(overlay)
        overlap = (wanted & made).sum() / max((wanted | made).sum(), 1)
        print(f"@overlap\t{view}\t{100 * overlap:.0f}%")

    def sheet(self, name, picture):
        save(picture, os.path.join(self.folder, f"{name}.png"))
        self.sheets.append(name)

    def compare(self, points):
        for start in (0, 30, 60):
            if start and not os.path.isdir(os.path.join(self.root, "ref", "frames")):
                continue
            columns = []
            for degrees in range(start, 360, 90):
                frame = reference(self.root, degrees, self.cell)
                shot = self.shoot(points, degrees, frame)
                if degrees in VIEWS:
                    self.measure(VIEWS[degrees], frame, shot)
                columns.append(np.vstack([shown(shot), frame]))
            self.sheet(start, np.hstack(columns))
        above = os.path.join(self.root, "ref", "top.png")
        if os.path.exists(above):
            frame = pixels(above, self.cell)
            self.measure("top", frame, self.shoot(points, None, frame))
        self.sheet("outline", np.hstack(self.overlays))
        for error, view, band, side in sorted(self.errors, key=lambda e: -abs(e[0]))[:12]:
            if abs(error) >= 2:
                up_from = "back" if view == "top" else "bottom"
                low = 90 - 10 * band if view == "top" else 10 * band
                if side == "whole":
                    gap = "the model has nothing here"
                else:
                    gap = f"{side} edge\t{'sticks out' if error > 0 else 'falls short'} {abs(error):.1f}% of the {'width' if view == 'top' else 'height'}"
                print(f"@off\t{view}\t{low}-{low + 10}% from the {up_from}\t{gap}")

    def list_sheets(self):
        for name in self.sheets:
            print(f"@compare\t{os.path.relpath(os.path.join(self.folder, f'{name}.png'))}")
