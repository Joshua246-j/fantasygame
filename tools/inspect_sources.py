"""
Inspect all candidate 3D models in assets_source/ (mint_cc0, toxsam_cc0, polyhaven)
and render preview contact thumbnails into assets_work/previews/sources/ for visual inspection.
"""
import json
import math
import os
import bpy
from mathutils import Vector

ROOT = r"d:\PROGRAMING\MY_Portfolio"
PREV_DIR = os.path.join(ROOT, "assets_work", "previews", "sources")
os.makedirs(PREV_DIR, exist_ok=True)


def clear_scene():
    bpy.ops.wm.read_factory_settings(use_empty=True)


def scene_stats(objs):
    tris = 0
    mats = set()
    mins = Vector((1e9, 1e9, 1e9))
    maxs = Vector((-1e9, -1e9, -1e9))
    for o in objs:
        if o.type == "MESH" and o.data:
            tris += sum(max(1, len(p.vertices) - 2) for p in o.data.polygons)
            for m in o.data.materials:
                if m:
                    mats.add(m.name)
            for corner in o.bound_box:
                wc = o.matrix_world @ Vector(corner)
                mins.x, mins.y, mins.z = min(mins.x, wc.x), min(mins.y, wc.y), min(mins.z, wc.z)
                maxs.x, maxs.y, maxs.z = max(maxs.x, wc.x), max(maxs.y, wc.y), max(maxs.z, wc.z)
    if mins.x > 1e8:
        return 0, [0, 0, 0], [0, 0, 0], 0
    size = maxs - mins
    return tris, [round(mins.x, 2), round(mins.y, 2), round(mins.z, 2)], [round(size.x, 2), round(size.y, 2), round(size.z, 2)], len(mats)


def setup_preview_studio(size, center):
    scene = bpy.context.scene
    scene.render.engine = "BLENDER_EEVEE"
    scene.render.resolution_x = 640
    scene.render.resolution_y = 480
    scene.render.image_settings.media_type = "IMAGE"
    scene.render.image_settings.file_format = "PNG"

    world = bpy.data.worlds.new("PrevWorld")
    scene.world = world
    world.use_nodes = True
    bg = world.node_tree.nodes.get("Background")
    if bg:
        bg.inputs["Color"].default_value = (0.14, 0.17, 0.16, 1.0)
        bg.inputs["Strength"].default_value = 0.85

    sun_d = bpy.data.lights.new("Sun", "SUN")
    sun_d.energy = 3.2
    sun_d.color = (1.0, 0.92, 0.78)
    sun = bpy.data.objects.new("Sun", sun_d)
    sun.rotation_euler = (math.radians(48), 0.0, math.radians(38))
    scene.collection.objects.link(sun)

    fill_d = bpy.data.lights.new("Fill", "SUN")
    fill_d.energy = 1.1
    fill_d.color = (0.68, 0.82, 0.96)
    fill = bpy.data.objects.new("Fill", fill_d)
    fill.rotation_euler = (math.radians(65), 0.0, math.radians(-135))
    scene.collection.objects.link(fill)

    diag = max(1.0, math.sqrt(size[0] ** 2 + size[1] ** 2 + size[2] ** 2))
    cam_d = bpy.data.cameras.new("Cam")
    cam = bpy.data.objects.new("Cam", cam_d)
    scene.collection.objects.link(cam)
    cam.location = (center[0] + diag * 1.15, center[1] - diag * 1.25, center[2] + diag * 0.52)
    direction = Vector(center) - cam.location
    cam.rotation_euler = direction.to_track_quat("-Z", "Y").to_euler()
    scene.camera = cam


def inspect_file(path, render_name=None):
    clear_scene()
    bpy.ops.import_scene.gltf(filepath=path)
    objs = list(bpy.context.scene.objects)
    tris, mins, size, nmats = scene_stats(objs)
    if render_name and tris > 0:
        center = (mins[0] + size[0] * 0.5, mins[1] + size[1] * 0.5, mins[2] + size[2] * 0.5)
        setup_preview_studio(size, center)
        bpy.context.scene.render.filepath = os.path.join(PREV_DIR, f"{render_name}.png")
        bpy.ops.render.render(write_still=True)
    return {"file": os.path.basename(path), "tris": tris, "mins": mins, "size": size, "materials": nmats}


def main():
    report = {"mint_cc0": [], "toxsam_cc0": [], "polyhaven": []}
    mint_dir = os.path.join(ROOT, "assets_source", "mint_cc0")
    render_mint = {
        "medieval-stone-castle.glb",
        "gothic-stone-cathedral.glb",
        "old-stone-church.glb",
        "blue-spruce-tree.glb",
        "dead-leafless-tree.glb",
        "granite-cliff-rock.glb",
        "mossy-boulder.glb",
        "armored-fantasy-knight.glb",
        "knight-heater-shield.glb",
        "medieval-longsword.glb",
        "amethyst-crystal-cluster.glb",
    }
    for fn in sorted(os.listdir(mint_dir)):
        if fn.endswith(".glb"):
            p = os.path.join(mint_dir, fn)
            rn = os.path.splitext(fn)[0] if fn in render_mint else None
            info = inspect_file(p, rn)
            report["mint_cc0"].append(info)
            print("MINT:", info)

    tox_dir = os.path.join(ROOT, "assets_source", "toxsam_cc0")
    for fn in sorted(os.listdir(tox_dir)):
        if fn.endswith(".glb"):
            p = os.path.join(tox_dir, fn)
            rn = "tox_" + os.path.splitext(fn)[0]
            info = inspect_file(p, rn)
            report["toxsam_cc0"].append(info)
            print("TOXSAM:", info)

    ph_dir = os.path.join(ROOT, "assets_source", "polyhaven", "models")
    skip_heavy = {"pine_tree_01", "fir_tree_01", "island_tree_01", "island_tree_02", "island_tree_03", "tree_small_02", "coastal_cliff_04"}
    for sub in sorted(os.listdir(ph_dir)):
        if sub in skip_heavy:
            continue
        gltf_p = os.path.join(ph_dir, sub, f"{sub}_1k.gltf")
        if os.path.exists(gltf_p):
            rn = f"ph_{sub}" if sub in {"modular_fort_01", "gothic_statue", "coastal_cliff_01", "coastal_cliff_02", "fern_02", "shrub_02", "rock_moss_set_01", "Lantern_01"} else None
            info = inspect_file(gltf_p, rn)
            info["id"] = sub
            report["polyhaven"].append(info)
            print("POLY:", info)

    out_json = os.path.join(ROOT, "assets_work", "source_asset_stats.json")
    with open(out_json, "w", encoding="utf-8") as f:
        json.dump(report, f, indent=2)
    print("WROTE:", out_json)


if __name__ == "__main__":
    main()
