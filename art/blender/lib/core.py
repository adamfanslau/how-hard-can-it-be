"""Scene, material, primitive and export helpers shared by every generator.

Conventions: metres, Z up, characters face -Y (Blender's front view). The glTF
exporter turns that into Y up, facing +Z.
"""

from __future__ import annotations

import argparse
import math
import sys
from pathlib import Path

import bmesh
import bpy
from mathutils import Matrix, Vector

from .palette import rgba


def parse_args() -> argparse.Namespace:
    """Arguments after the `--` on the Blender command line."""
    argv = sys.argv[sys.argv.index("--") + 1 :] if "--" in sys.argv else []
    parser = argparse.ArgumentParser()
    parser.add_argument("--out", required=True, help="path of the .glb to write")
    return parser.parse_args(argv)


def reset_scene(fps: int = 30) -> None:
    bpy.ops.wm.read_factory_settings(use_empty=True)
    bpy.context.scene.render.fps = fps
    bpy.context.scene.unit_settings.system = "METRIC"


# What a thing can be made of. Each has a tile in game/assets/textures/, made
# by tools/build_textures.py, and an entry in ToonLook.SURFACES in the game.
SURFACES = {"wood", "fabric", "carpet", "plaster", "terrazzo", "cardboard", "brushed"}


def material(colour: str, roughness: float = 0.75) -> bpy.types.Material:
    """One flat-colour material per palette colour, created on first use.

    A colour may carry flags after a bar: "rack_dark|metal", "led_green|emit",
    "screen_blue|lit". The flags end up in the material name (mat_led_green_emit),
    which is how the game recognises screens, lights and metal.

    One flag may say what the thing is made of, one of SURFACES:
    "wood_light|wood", "rack_dark|metal+brushed". It changes nothing here; it
    ends the material's name (mat_wood_light-of-wood), and the game lays the
    surface tile of that kind over the colour (game/look/toon_look.gd).
    """
    colour, _, flag_text = colour.partition("|")
    flags = set(flag_text.split("+")) if flag_text else set()
    made_of = sorted(flags & SURFACES)
    assert len(made_of) <= 1, f"{colour}: one surface at most, not {made_of}"
    flags -= SURFACES
    name = "_".join([f"mat_{colour.lstrip('#')}", *sorted(flags)])
    if made_of:
        name += f"-of-{made_of[0]}"
    mat = bpy.data.materials.get(name)
    if mat:
        return mat
    mat = bpy.data.materials.new(name)
    if not mat.node_tree:
        mat.use_nodes = True
    nodes = mat.node_tree.nodes
    bsdf = next((n for n in nodes if n.type == "BSDF_PRINCIPLED"), None)
    if bsdf is None:
        bsdf = nodes.new("ShaderNodeBsdfPrincipled")
        output = next((n for n in nodes if n.type == "OUTPUT_MATERIAL"), None)
        if output is None:
            output = nodes.new("ShaderNodeOutputMaterial")
        mat.node_tree.links.new(bsdf.outputs["BSDF"], output.inputs["Surface"])
    bsdf.inputs["Base Color"].default_value = rgba(colour)
    bsdf.inputs["Roughness"].default_value = 0.25 if "gloss" in flags else roughness
    bsdf.inputs["Metallic"].default_value = 0.0
    if "metal" in flags:
        bsdf.inputs["Metallic"].default_value = 0.85
        bsdf.inputs["Roughness"].default_value = 0.4
    if "emit" in flags:
        bsdf.inputs["Emission Color"].default_value = rgba(colour)
        bsdf.inputs["Emission Strength"].default_value = 2.0
    if "lit" in flags:  # screens and windows: bright, but keep their colour
        bsdf.inputs["Emission Color"].default_value = rgba(colour)
        bsdf.inputs["Emission Strength"].default_value = 0.55
    return mat


# ---------------------------------------------------------------- primitives


def _finish(bm: bmesh.types.BMesh, name: str, colour: str, bone: str | None,
            transform: Matrix | None, smooth: bool = True,
            recalc: bool = True) -> bpy.types.Object:
    """Turn a bmesh into a scene object with one material and, optionally, a
    vertex group that binds every vertex rigidly to one bone."""
    if transform is not None:
        bmesh.ops.transform(bm, matrix=transform, verts=bm.verts)
    if recalc:
        bmesh.ops.recalc_face_normals(bm, faces=bm.faces)
    mesh = bpy.data.meshes.new(name)
    bm.to_mesh(mesh)
    bm.free()
    for poly in mesh.polygons:
        poly.use_smooth = smooth
    mesh.materials.append(material(colour))
    obj = bpy.data.objects.new(name, mesh)
    bpy.context.scene.collection.objects.link(obj)
    if bone:
        group = obj.vertex_groups.new(name=bone)
        group.add(range(len(mesh.vertices)), 1.0, "REPLACE")
    return obj


def place(location=(0, 0, 0), scale=(1, 1, 1), rotation=(0, 0, 0)) -> Matrix:
    """Transform matrix from location, per-axis scale and XYZ Euler (radians)."""
    from mathutils import Euler

    rot = Euler(rotation, "XYZ").to_matrix().to_4x4()
    scl = Matrix.Diagonal((*scale, 1.0))
    return Matrix.Translation(location) @ rot @ scl


def ellipsoid(name: str, colour: str, centre, radii, bone: str | None = None,
              segments: int = 24, rings: int = 14) -> bpy.types.Object:
    bm = bmesh.new()
    bmesh.ops.create_uvsphere(bm, u_segments=segments, v_segments=rings, radius=1.0)
    return _finish(bm, name, colour, bone, place(centre, radii))


def capsule(name: str, colour: str, start, end, radius: float, bone: str | None = None,
            segments: int = 16, end_radius: float | None = None) -> bpy.types.Object:
    """Capsule from `start` to `end` (the centres of its two round caps)."""
    start, end = Vector(start), Vector(end)
    axis = end - start
    length = axis.length
    r_end = radius if end_radius is None else end_radius
    steps = 4
    profile = []
    for i in range(steps + 1):  # bottom cap, pole to equator
        angle = math.radians(-90 + 90 * i / steps)
        profile.append((radius * math.sin(angle), radius * math.cos(angle)))
    for i in range(steps + 1):  # top cap, equator to pole
        angle = math.radians(90 * i / steps)
        profile.append((length + r_end * math.sin(angle), r_end * math.cos(angle)))
    bm = lathe_bmesh(profile, segments)
    rotation = Vector((0, 0, 1)).rotation_difference(axis.normalized()).to_matrix().to_4x4()
    return _finish(bm, name, colour, bone, Matrix.Translation(start) @ rotation)


def lathe_bmesh(profile: list[tuple[float, float]], segments: int = 16) -> bmesh.types.BMesh:
    """Surface of revolution around Z from (z, radius) points, bottom to top.
    A point with radius 0 becomes a single pole vertex."""
    bm = bmesh.new()
    rings: list[list[bmesh.types.BMVert]] = []
    for z, radius in profile:
        if radius < 1e-7:
            rings.append([bm.verts.new((0.0, 0.0, z))])
        else:
            rings.append([
                bm.verts.new((radius * math.cos(2 * math.pi * s / segments),
                              radius * math.sin(2 * math.pi * s / segments), z))
                for s in range(segments)
            ])
    for lower, upper in zip(rings, rings[1:]):
        for s in range(segments):
            n = (s + 1) % segments
            if len(lower) == 1 and len(upper) == 1:
                continue
            if len(lower) == 1:
                bm.faces.new((lower[0], upper[n], upper[s]))
            elif len(upper) == 1:
                bm.faces.new((lower[s], lower[n], upper[0]))
            else:
                bm.faces.new((lower[s], lower[n], upper[n], upper[s]))
    return bm


def lathe(name: str, colour: str, profile: list[tuple[float, float]], bone: str | None = None,
          segments: int = 16, transform: Matrix | None = None) -> bpy.types.Object:
    return _finish(lathe_bmesh(profile, segments), name, colour, bone, transform)


def prism(name: str, colour: str, outline: list[tuple[float, float]], depth: float,
          bevel: float = 0.008, transform: Matrix | None = None) -> bpy.types.Object:
    """A flat shape with thickness: `outline` (x, y), anticlockwise round the
    origin, which every point must be able to see, raised from z = 0 to
    `depth`. The top and bottom edges are slightly bevelled."""
    bm = bmesh.new()
    rings = []
    for z, inset in ((0.0, bevel), (bevel, 0.0), (depth - bevel, 0.0), (depth, bevel)):
        ring_verts = []
        for x, y in outline:
            reach = math.hypot(x, y)
            keep = (reach - inset) / reach if reach > 1e-6 else 1.0
            ring_verts.append(bm.verts.new((x * keep, y * keep, z)))
        rings.append(ring_verts)
    count = len(outline)
    for lower, upper in zip(rings, rings[1:]):
        for i in range(count):
            n = (i + 1) % count
            bm.faces.new((lower[i], lower[n], upper[n], upper[i]))
    low = bm.verts.new((0.0, 0.0, 0.0))
    high = bm.verts.new((0.0, 0.0, depth))
    for i in range(count):
        n = (i + 1) % count
        bm.faces.new((low, rings[0][n], rings[0][i]))
        bm.faces.new((high, rings[-1][i], rings[-1][n]))
    return _finish(bm, name, colour, None, transform)


def rounded_box(name: str, colour: str, centre, size, bevel: float, bone: str | None = None,
                taper_top: float = 1.0, taper_bottom: float = 1.0,
                segments: int = 3) -> bpy.types.Object:
    """Box with rounded edges. `taper_*` scale the X width at the top and bottom."""
    bm = bmesh.new()
    bmesh.ops.create_cube(bm, size=1.0)
    bmesh.ops.scale(bm, vec=size, verts=bm.verts)
    bmesh.ops.bevel(bm, geom=list(bm.edges), offset=bevel, segments=segments,
                    profile=0.5, affect="EDGES")
    half_height = size[2] / 2
    for vert in bm.verts:
        t = (vert.co.z + half_height) / size[2]
        vert.co.x *= taper_bottom + (taper_top - taper_bottom) * t
    return _finish(bm, name, colour, bone, Matrix.Translation(centre))


def shell(name: str, colour: str, centre, radii, keep, bone: str | None = None,
          segments: int = 24, rings: int = 16) -> bpy.types.Object:
    """Part of an ellipsoid surface: keeps the vertices for which `keep(x, y, z)`
    is true, with x, y, z on the unit sphere. Used for hair."""
    bm = bmesh.new()
    bmesh.ops.create_uvsphere(bm, u_segments=segments, v_segments=rings, radius=1.0)
    doomed = [v for v in bm.verts if not keep(v.co.x, v.co.y, v.co.z)]
    bmesh.ops.delete(bm, geom=doomed, context="VERTS")
    return _finish(bm, name, colour, bone, place(centre, radii))


def ring(name: str, colour: str, centre, half_width: float, half_height: float, tube: float,
         bone: str | None = None, squareness: float = 2.0, plane: str = "XZ",
         segments: int = 32, tube_segments: int = 8) -> bpy.types.Object:
    """Closed tube along a superellipse. `squareness` 2 is an ellipse, 4 and up a
    rounded rectangle. `plane` "XZ" stands upright facing -Y (glasses); "XY" lies
    flat (a band round the neck)."""
    bm = bmesh.new()
    power = 2.0 / squareness
    loops = []
    for i in range(segments):
        t = 2 * math.pi * i / segments
        c, s_ = math.cos(t), math.sin(t)
        u = half_width * math.copysign(abs(c) ** power, c)
        v = half_height * math.copysign(abs(s_) ** power, s_)
        out = Vector((u / half_width, v / half_height))
        out = out.normalized() if out.length > 1e-6 else Vector((1.0, 0.0))
        loop = []
        for j in range(tube_segments):
            a = 2 * math.pi * j / tube_segments
            along = math.cos(a) * tube  # in the plane, away from the centre
            across = math.sin(a) * tube  # out of the plane
            pu, pv = u + out.x * along, v + out.y * along
            point = (pu, across, pv) if plane == "XZ" else (pu, pv, across)
            loop.append(bm.verts.new(point))
        loops.append(loop)
    for i in range(segments):
        a, b = loops[i], loops[(i + 1) % segments]
        for j in range(tube_segments):
            k = (j + 1) % tube_segments
            bm.faces.new((a[j], b[j], b[k], a[k]))
    return _finish(bm, name, colour, bone, Matrix.Translation(centre))


def patch(name: str, colour: str, grid: list[list[tuple[float, float, float]]],
          bone: str | None = None) -> bpy.types.Object:
    """One-sided sheet through a grid of points, `grid[column][row]`. With columns
    running along +X and rows along +Z it faces -Y, the way a character faces."""
    bm = bmesh.new()
    verts = [[bm.verts.new(point) for point in column] for column in grid]
    for i in range(len(verts) - 1):
        for j in range(len(verts[0]) - 1):
            bm.faces.new((verts[i][j], verts[i + 1][j], verts[i + 1][j + 1], verts[i][j + 1]))
    return _finish(bm, name, colour, bone, None, recalc=False)


def polyline(name: str, colour: str, points: list, radius: float, bone: str | None = None,
             segments: int = 8) -> list[bpy.types.Object]:
    """Thin rounded tube through the given points: one capsule per segment."""
    return [capsule(f"{name}_{i}", colour, a, b, radius, bone=bone, segments=segments)
            for i, (a, b) in enumerate(zip(points, points[1:]))]


def weight_by_height(obj: bpy.types.Object, stops: list[tuple[float, str]]) -> None:
    """Blend an object's vertices between bones by height. `stops` are (z, bone)
    pairs from low to high: a vertex at a stop belongs fully to that bone, and
    one between two stops is shared linearly."""
    for group in list(obj.vertex_groups):
        obj.vertex_groups.remove(group)
    groups = {bone: obj.vertex_groups.new(name=bone) for _z, bone in stops}
    for vert in obj.data.vertices:
        z = vert.co.z
        if z <= stops[0][0]:
            groups[stops[0][1]].add([vert.index], 1.0, "REPLACE")
            continue
        if z >= stops[-1][0]:
            groups[stops[-1][1]].add([vert.index], 1.0, "REPLACE")
            continue
        for (z0, bone0), (z1, bone1) in zip(stops, stops[1:]):
            if z0 <= z <= z1:
                t = (z - z0) / (z1 - z0)
                if t < 1.0:
                    groups[bone0].add([vert.index], 1.0 - t, "REPLACE")
                if t > 0.0:
                    groups[bone1].add([vert.index], t, "REPLACE")
                break


def join(objects: list[bpy.types.Object], name: str, crisp: bool = False) -> bpy.types.Object:
    """Join objects into one mesh, keeping materials and vertex groups.

    `crisp` is for furniture and machines: big faces stay flat and only the
    bevels look rounded (a weighted-normal modifier, applied on export)."""
    target = objects[0]
    if len(objects) > 1:
        with bpy.context.temp_override(active_object=target, object=target,
                                       selected_objects=objects,
                                       selected_editable_objects=objects):
            bpy.ops.object.join()
    target.name = name
    target.data.name = name
    if crisp:
        modifier = target.modifiers.new("WeightedNormal", "WEIGHTED_NORMAL")
        modifier.keep_sharp = False
        modifier.weight = 100
    return target


KITS = Path(__file__).resolve().parents[2] / "third_party"


def kit(name: str, pack: str, piece: str, at=(0, 0, 0), turn: float = 0.0,
        scale: float = 1.0) -> bpy.types.Object:
    """A piece from a CC0 kit, art/third_party/<pack>/<piece>.gltf, as one
    object standing on `at`, turned `turn` degrees about the vertical. It
    keeps the kit's own material and texture; the game gives it the same
    shading and outline as everything else."""
    before = set(bpy.data.objects)
    bpy.ops.import_scene.gltf(filepath=str(KITS / pack / f"{piece}.gltf"))
    added = [o for o in bpy.data.objects if o not in before]
    meshes = [o for o in added if o.type == "MESH"]
    for obj in meshes:
        obj.data.transform(obj.matrix_world)
        obj.matrix_world = Matrix.Identity(4)
    for obj in added:
        if obj.type != "MESH":
            bpy.data.objects.remove(obj)
    target = join(meshes, name)
    target.data.transform(Matrix.Translation(at) @ Matrix.Rotation(math.radians(turn), 4, "Z")
                          @ Matrix.Scale(scale, 4))
    return target


def box(name: str, colour: str, centre, size, bevel: float | None = None) -> bpy.types.Object:
    """Rounded box for props. The bevel defaults to a small soft edge."""
    if bevel is None:
        bevel = min(0.02, min(size) * 0.3)
    return rounded_box(name, colour, centre, size, bevel, segments=2)


def cylinder(name: str, colour: str, base, radius: float, height: float, axis: str = "Z",
             segments: int = 24, bevel: float = 0.0) -> bpy.types.Object:
    """Capped cylinder standing on `base`, along the given axis."""
    b = min(bevel, radius * 0.5, height * 0.5)
    profile = [(0.0, 0.0), (0.0, radius - b), (b, radius), (height - b, radius),
               (height, radius - b), (height, 0.0)]
    rotation = Matrix.Identity(4)
    if axis == "Y":
        rotation = Matrix.Rotation(-math.pi / 2, 4, "X")
    elif axis == "-Y":
        rotation = Matrix.Rotation(math.pi / 2, 4, "X")
    elif axis == "X":
        rotation = Matrix.Rotation(math.pi / 2, 4, "Y")
    return _finish(lathe_bmesh(profile, segments), name, colour, None,
                   Matrix.Translation(base) @ rotation)


# The game's Fredoka at the weight of its headings (600), cut from the variable
# font by `make model-font`. Blender reads only a variable font's lightest weight.
FONT_FILE = Path(__file__).resolve().parents[1] / "fonts" / "fredoka-semibold.ttf"


def _lettering() -> bpy.types.VectorFont:
    """The game's display typeface, so that signs match the screen."""
    for font in bpy.data.fonts:
        if font.filepath == str(FONT_FILE):
            return font
    return bpy.data.fonts.load(str(FONT_FILE))


def text(name: str, colour: str, body: str, centre, height: float,
         depth: float = 0.03) -> bpy.types.Object:
    """Extruded lettering standing upright, facing -Y, centred on `centre`."""
    curve = bpy.data.curves.new(name, "FONT")
    curve.font = _lettering()
    # Few points per curve keeps the mesh small. No outline offset: it thins
    # the crossbar of an A, which this font draws as a separate shape.
    curve.resolution_u = 3
    curve.body = body
    curve.align_x = "CENTER"
    curve.align_y = "CENTER"
    curve.size = height
    curve.extrude = depth / 2
    temp = bpy.data.objects.new(f"{name}_curve", curve)
    bpy.context.scene.collection.objects.link(temp)
    depsgraph = bpy.context.evaluated_depsgraph_get()
    mesh = bpy.data.meshes.new_from_object(temp.evaluated_get(depsgraph))
    bpy.data.objects.remove(temp)
    mesh.transform(Matrix.Translation(centre) @ Matrix.Rotation(math.pi / 2, 4, "X"))
    mesh.materials.clear()
    mesh.materials.append(material(colour))
    obj = bpy.data.objects.new(name, mesh)
    bpy.context.scene.collection.objects.link(obj)
    return obj


# ----------------------------------------------------------------- armature


def build_armature(name: str, bones: list[tuple[str, str | None, tuple, tuple]]
                   ) -> bpy.types.Object:
    """Armature from (bone, parent, head, tail) tuples, in armature space."""
    data = bpy.data.armatures.new(name)
    obj = bpy.data.objects.new(name, data)
    bpy.context.scene.collection.objects.link(obj)
    bpy.context.view_layer.objects.active = obj
    bpy.ops.object.mode_set(mode="EDIT")
    for bone_name, parent, head, tail in bones:
        bone = data.edit_bones.new(bone_name)
        bone.head = head
        bone.tail = tail
        bone.roll = 0.0
        if parent:
            bone.parent = data.edit_bones[parent]
    bpy.ops.object.mode_set(mode="OBJECT")
    return obj


def bind(mesh_obj: bpy.types.Object, armature_obj: bpy.types.Object) -> None:
    # Modifier only, no parenting: glTF wants a skinned mesh at the scene root.
    modifier = mesh_obj.modifiers.new("Armature", "ARMATURE")
    modifier.object = armature_obj


class Animator:
    """Keyframes bone poses given in armature space, one action per clip, and
    leaves each clip on its own NLA track so the glTF exporter writes one
    animation per clip."""

    def __init__(self, armature_obj: bpy.types.Object,
                 ground_points: dict[str, list[tuple[float, float, float]]] | None = None):
        """`ground_points` maps a bone to points that rest on the floor (z = 0) in
        the rest pose, in armature space: the heel and toe under each foot."""
        self.arm = armature_obj
        self.ground_points = ground_points or {}
        self.arm.animation_data_create()
        for bone in self.arm.pose.bones:
            bone.rotation_mode = "QUATERNION"
        self.action = None
        self.clips: list[tuple[str, bpy.types.Action, int]] = []
        self.last_frame = 1

    def begin(self, clip_name: str) -> None:
        self._reset_pose()
        self.action = bpy.data.actions.new(clip_name)
        data = self.arm.animation_data
        data.action = self.action
        if hasattr(self.action, "slots") and not self.action.slots:
            slot = self.action.slots.new(id_type="OBJECT", name=self.arm.name)
            data.action_slot = slot
        self.last_frame = 1

    def key(self, frame: int, rotations: dict | None = None,
            offsets: dict[str, tuple[float, float, float]] | None = None,
            plant: bool = False, lift: float = 0.0) -> None:
        """Key a pose. `rotations` are, per bone, XYZ Euler degrees or a 3x3
        rotation matrix, in armature axes carried along by the parent bone and
        applied about the bone's head. `offsets` are armature-space translations
        in metres. Bones not mentioned are keyed at rest.

        `plant` moves the root up or down so the lowest ground point sits on the
        floor, or `lift` metres above it."""
        from mathutils import Euler

        rotations = rotations or {}
        offsets = offsets or {}
        root = None
        for bone in self.arm.pose.bones:
            rest = bone.bone.matrix_local.to_3x3()
            turn = rotations.get(bone.name, (0.0, 0.0, 0.0))
            if not isinstance(turn, Matrix):
                turn = Euler([math.radians(a) for a in turn], "XYZ").to_matrix()
            bone.rotation_quaternion = (rest.inverted() @ turn @ rest).to_quaternion()
            bone.keyframe_insert("rotation_quaternion", frame=frame)
            if bone.name in offsets or bone.parent is None:
                offset = Vector(offsets.get(bone.name, (0.0, 0.0, 0.0)))
                bone.location = rest.inverted() @ offset
                bone.keyframe_insert("location", frame=frame)
            if bone.parent is None:
                root = bone
        if plant and root is not None and self.ground_points:
            bpy.context.view_layer.update()
            lowest = min(
                (self.arm.pose.bones[name].matrix
                 @ self.arm.pose.bones[name].bone.matrix_local.inverted() @ Vector(point)).z
                for name, points in self.ground_points.items() for point in points)
            rest = root.bone.matrix_local.to_3x3()
            offset = Vector(offsets.get(root.name, (0.0, 0.0, 0.0)))
            offset.z += lift - lowest
            root.location = rest.inverted() @ offset
            root.keyframe_insert("location", frame=frame)
        self.last_frame = max(self.last_frame, frame)

    def end(self) -> None:
        self.clips.append((self.action.name, self.action, self.last_frame))
        self.arm.animation_data.action = None
        self._reset_pose()

    def finish(self) -> None:
        """Move every clip onto its own NLA track."""
        data = self.arm.animation_data
        for clip_name, action, _last in self.clips:
            track = data.nla_tracks.new()
            track.name = clip_name
            strip = track.strips.new(clip_name, 1, action)
            if hasattr(strip, "action_slot") and getattr(action, "slots", None):
                strip.action_slot = action.slots[0]
        bpy.context.scene.frame_start = 1
        bpy.context.scene.frame_end = max((c[2] for c in self.clips), default=1)

    def _reset_pose(self) -> None:
        for bone in self.arm.pose.bones:
            bone.rotation_quaternion = (1, 0, 0, 0)
            bone.location = (0, 0, 0)
            bone.scale = (1, 1, 1)


# ------------------------------------------------------------------- export


def export_glb(path: str, animations: bool = False, apply_modifiers: bool = False) -> None:
    out = Path(path)
    out.parent.mkdir(parents=True, exist_ok=True)
    options = dict(
        filepath=str(out),
        export_format="GLB",
        use_selection=False,
        export_yup=True,
        export_apply=apply_modifiers,
        export_animations=animations,
        export_skins=True,
        export_cameras=False,
        export_lights=False,
    )
    if animations:
        options["export_animation_mode"] = "NLA_TRACKS"
    bpy.ops.export_scene.gltf(**options)
    print(f"[export] {out} ({out.stat().st_size / 1024:.0f} KB)")
