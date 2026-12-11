"""Render a .glb from several angles with Blender's EEVEE renderer.

    blender --background --python tools/render_turntable.py -- \
        --in build/models/characters/x.glb --out build/renders/characters/x \
        [--views 8] [--size 480x600] [--clip Idle] [--frame 1]

Writes view_00.png … into the --out folder. The model turns; camera and lights
stay put, so every view is lit the same way.
"""

import argparse
import math
import sys
from pathlib import Path

import bpy
from mathutils import Vector

BACKDROP = (0.83, 0.86, 0.90)  # light cool grey, linear
GROUND_ALBEDO = 0.62
KEY_ENERGY = 2.3
RIM_ENERGY = 0.9
AMBIENT = 0.55


def parse_args():
    argv = sys.argv[sys.argv.index("--") + 1 :] if "--" in sys.argv else []
    parser = argparse.ArgumentParser()
    parser.add_argument("--in", dest="src", required=True)
    parser.add_argument("--out", required=True)
    parser.add_argument("--views", type=int, default=8)
    parser.add_argument("--size", default="480x600")
    parser.add_argument("--clip", default="", help="animation to pose the model with")
    parser.add_argument("--frame", type=int, default=1)
    parser.add_argument("--start-angle", type=float, default=0.0)
    return parser.parse_args(argv)


def world_bounds(objects):
    depsgraph = bpy.context.evaluated_depsgraph_get()
    low = Vector((1e9, 1e9, 1e9))
    high = Vector((-1e9, -1e9, -1e9))
    for obj in objects:
        if obj.type != "MESH":
            continue
        evaluated = obj.evaluated_get(depsgraph)
        mesh = evaluated.to_mesh()
        for vert in mesh.vertices:
            point = evaluated.matrix_world @ vert.co
            low = Vector(map(min, low, point))
            high = Vector(map(max, high, point))
        evaluated.to_mesh_clear()
    return low, high


def apply_clip(objects, clip: str, frame: int) -> None:
    for obj in objects:
        data = obj.animation_data
        if not data:
            continue
        for track in data.nla_tracks:
            track.mute = True
        if clip:
            action = next((a for a in bpy.data.actions if a.name.split(".")[0] == clip), None)
            if action is None:
                names = sorted(a.name for a in bpy.data.actions)
                raise SystemExit(f"no animation called {clip!r}; found {names}")
            data.action = action
            if hasattr(data, "action_slot") and getattr(action, "slots", None):
                data.action_slot = action.slots[0]
        else:
            data.action = None
    bpy.context.scene.frame_set(frame)


def main() -> None:
    args = parse_args()
    width, height = (int(v) for v in args.size.split("x"))
    out = Path(args.out)
    out.mkdir(parents=True, exist_ok=True)

    bpy.ops.wm.read_factory_settings(use_empty=True)
    scene = bpy.context.scene
    bpy.ops.import_scene.gltf(filepath=args.src)
    # The importer adds a hidden helper mesh for bone shapes; leave it out.
    imported = [o for o in scene.objects if o.visible_get()]
    apply_clip(imported, args.clip, args.frame)

    turntable = bpy.data.objects.new("turntable", None)
    scene.collection.objects.link(turntable)
    for obj in imported:
        if obj.parent is None:
            obj.parent = turntable

    low, high = world_bounds(imported)
    centre = (low + high) / 2
    size = high - low
    radius = max(size.x, size.y) / 2

    # Ground: a big disc in the backdrop colour, so the model casts a soft shadow.
    bpy.ops.mesh.primitive_circle_add(vertices=64, radius=40, fill_type="NGON",
                                      location=(0, 0, low.z))
    ground = bpy.context.active_object
    ground_mat = bpy.data.materials.new("ground")
    if not ground_mat.node_tree:
        ground_mat.use_nodes = True
    bsdf = next(n for n in ground_mat.node_tree.nodes if n.type == "BSDF_PRINCIPLED")
    # Darker than the backdrop: lit by the key light it lands on the same value.
    bsdf.inputs["Base Color"].default_value = (*(c * GROUND_ALBEDO for c in BACKDROP), 1)
    bsdf.inputs["Roughness"].default_value = 1.0
    ground.data.materials.append(ground_mat)

    world = bpy.data.worlds.new("world")
    if not world.node_tree:
        world.use_nodes = True
    background = next(n for n in world.node_tree.nodes if n.type == "BACKGROUND")
    background.inputs["Color"].default_value = (*BACKDROP, 1)
    background.inputs["Strength"].default_value = AMBIENT
    scene.world = world

    def add_sun(name, rotation_deg, energy, angle_deg):
        light = bpy.data.lights.new(name, "SUN")
        light.energy = energy
        light.angle = math.radians(angle_deg)
        obj = bpy.data.objects.new(name, light)
        obj.rotation_euler = [math.radians(a) for a in rotation_deg]
        scene.collection.objects.link(obj)

    add_sun("key", (52, 0, 35), KEY_ENERGY, 12)  # from the front left, above
    add_sun("rim", (60, 0, 200), RIM_ENERGY, 20)  # from behind, to lift the silhouette

    # Camera: long lens, slightly above eye level, looking at the model's centre.
    camera_data = bpy.data.cameras.new("camera")
    camera_data.lens = 85
    camera_data.sensor_fit = "VERTICAL"
    camera = bpy.data.objects.new("camera", camera_data)
    scene.collection.objects.link(camera)
    scene.camera = camera
    fov_v = 2 * math.atan(camera_data.sensor_height / 2 / camera_data.lens)
    fov_h = 2 * math.atan(math.tan(fov_v / 2) * width / height)
    margin = 1.12
    distance = max((size.z / 2) * margin / math.tan(fov_v / 2),
                   radius * margin / math.tan(fov_h / 2)) + radius
    elevation = math.radians(8)
    camera.location = centre + Vector((0, -distance * math.cos(elevation),
                                       distance * math.sin(elevation)))
    direction = centre - camera.location
    camera.rotation_euler = direction.to_track_quat("-Z", "Y").to_euler()

    scene.render.engine = "BLENDER_EEVEE" if "BLENDER_EEVEE" in {
        item.identifier for item in
        bpy.types.RenderSettings.bl_rna.properties["engine"].enum_items
    } else "BLENDER_EEVEE_NEXT"
    scene.render.resolution_x = width
    scene.render.resolution_y = height
    scene.render.resolution_percentage = 100
    scene.render.image_settings.file_format = "PNG"
    scene.view_settings.view_transform = "Standard"  # keep palette colours as authored
    scene.view_settings.look = "None"

    for index in range(args.views):
        angle = args.start_angle + 360.0 * index / args.views
        turntable.rotation_euler = (0, 0, math.radians(angle))
        scene.render.filepath = str(out / f"view_{index:02d}.png")
        bpy.ops.render.render(write_still=True)
    print(f"[render] {args.views} views -> {out}")


main()
