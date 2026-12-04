"""
Batch Asset Processor for Lumenwood Native Godot 4.7.2 Project
Reads curated CC0 assets from assets_source/, decimates & splits multi-part photogrammetry sets,
grounds origin to bottom-center (Z=0), normalizes textures <= 1024px (512px for props/repeats),
exports clean GLBs into game/assets/{architecture,nature,props,equipment}/,
copies verified prop PBR textures so zero white-material bugs occur, and writes docs/ASSET_MANIFEST.json.
"""
import json
import math
import os
import shutil
import sys

if "--prep-tex" not in sys.argv:
    import bpy
    from mathutils import Vector

ROOT = r"d:\PROGRAMING\MY_Portfolio"
SRC_DIR = os.path.join(ROOT, "assets_source")
GAME_ASSETS = os.path.join(ROOT, "game", "assets")
TEX_WORK = os.path.join(ROOT, "assets_work", "clean_tex")
os.makedirs(TEX_WORK, exist_ok=True)


def clear_scene():
    bpy.ops.wm.read_factory_settings(use_empty=True)


def copy_base_resources():
    # 1. Audio OGG files
    aud_dst = os.path.join(GAME_ASSETS, "audio")
    os.makedirs(aud_dst, exist_ok=True)
    aud_src = os.path.join(SRC_DIR, "audio")
    copied_audio = []
    if os.path.isdir(aud_src):
        for fn in sorted(os.listdir(aud_src)):
            if fn.endswith(".ogg"):
                shutil.copy2(os.path.join(aud_src, fn), os.path.join(aud_dst, fn))
                copied_audio.append(fn)

    # 2. Sky HDR
    env_dst = os.path.join(GAME_ASSETS, "env")
    os.makedirs(env_dst, exist_ok=True)
    hdr_src = os.path.join(SRC_DIR, "polyhaven", "hdris", "alps_field_2k.hdr")
    if os.path.exists(hdr_src):
        shutil.copy2(hdr_src, os.path.join(env_dst, "alps_field_2k.hdr"))

    # 3. Clean 1024x1024 Terrain & Surface PBR Maps + 512x512 Prop Maps
    tex_dst = os.path.join(GAME_ASSETS, "textures")
    os.makedirs(tex_dst, exist_ok=True)
    try:
        from PIL import Image
        has_pil = True
    except ImportError:
        has_pil = False

    tex_ids = [
        "forest_ground_04",
        "brown_mud_leaves_01",
        "leaves_forest_ground",
        "aerial_grass_rock",
        "cliff_side",
        "mossy_rock",
        "mossy_stone_wall",
        "mossy_cobblestone",
        "cobblestone_floor_08",
        "castle_wall_slates",
        "castle_brick_07",
        "jolcham_oak_bark_01",
        "bark_brown_01",
        "weathered_brown_planks",
    ]
    exported_tex = []
    for tid in tex_ids:
        tdir = os.path.join(SRC_DIR, "polyhaven", "textures", tid)
        if not os.path.isdir(tdir):
            continue
        for sfx in ("diff", "nor", "rough"):
            src_p = None
            for res in ("1k", "2k"):
                for ext in (".jpg", ".png"):
                    cand = os.path.join(tdir, f"{tid}_{sfx}_{res}{ext}")
                    if os.path.exists(cand):
                        src_p = cand
                        break
                if src_p:
                    break
            if not src_p:
                continue
            out_p = os.path.join(tex_dst, f"{tid}_{sfx}.jpg")
            if not os.path.exists(out_p):
                if has_pil:
                    im = Image.open(src_p).convert("RGB")
                    if im.width > 1024 or im.height > 1024:
                        im = im.resize((1024, 1024), Image.Resampling.LANCZOS)
                    im.save(out_p, "JPEG", quality=86, optimize=True)
                else:
                    shutil.copy2(src_p, out_p)
            exported_tex.append(f"{tid}_{sfx}.jpg")

    # Ensure explicit 512px prop PBR diffuse+normal copies exist in textures/props/
    prop_tex_dst = os.path.join(tex_dst, "props")
    os.makedirs(prop_tex_dst, exist_ok=True)
    prop_map_sources = {
        "chest_diff.jpg": "polyhaven/models/treasure_chest/textures/treasure_chest_diff_1k.jpg",
        "chest_nor.jpg": "polyhaven/models/treasure_chest/textures/treasure_chest_nor_gl_1k.jpg",
        "crate_diff.jpg": "polyhaven/models/wooden_crate_01/textures/wooden_crate_01_diff_1k.jpg",
        "crate_nor.jpg": "polyhaven/models/wooden_crate_01/textures/wooden_crate_01_nor_gl_1k.jpg",
        "barrel_diff.jpg": "polyhaven/models/wooden_barrels_01/textures/wooden_barrels_01_barrel02_diff_1k.jpg",
        "barrel_nor.jpg": "polyhaven/models/wooden_barrels_01/textures/wooden_barrels_01_barrel02_nor_gl_1k.jpg",
        "axe_diff.jpg": "polyhaven/models/wooden_axe_02/textures/wooden_axe_02_diff_1k.jpg",
        "axe_nor.jpg": "polyhaven/models/wooden_axe_02/textures/wooden_axe_02_nor_gl_1k.jpg",
    }
    for out_name, rel_src in prop_map_sources.items():
        sp = os.path.join(SRC_DIR, rel_src.replace("/", os.sep))
        dp = os.path.join(prop_tex_dst, out_name)
        if os.path.exists(sp):
            if has_pil:
                im = Image.open(sp).convert("RGB")
                if im.width > 512 or im.height > 512:
                    im = im.resize((512, 512), Image.Resampling.LANCZOS)
                im.save(dp, "JPEG", quality=86, optimize=True)
            else:
                shutil.copy2(sp, dp)
            exported_tex.append(f"props/{out_name}")

    # Copy AmbientCG Moss002 (replaces flat moss) and Wet Soil / Water normal from tree_scene
    extra_maps = {
        "moss002_diff.jpg": ("ambientcg/Moss002/Moss002_1K-JPG_Color.jpg", False),
        "moss002_nor.jpg": ("ambientcg/Moss002/Moss002_1K-JPG_NormalGL.jpg", False),
        "wet_soil_diff.jpg": ("tree_scene/low-poly-tree-scene-free/textures/Wet_Soil_Base_Color.png", False),
        "wet_soil_nor.jpg": ("tree_scene/low-poly-tree-scene-free/textures/Wet_Soil_Normal_DirectX.png", True),
        "water_fine_nor.jpg": ("tree_scene/low-poly-tree-scene-free/textures/Water0236normal.jpeg", False),
    }
    for out_name, (rel_src, flip_g) in extra_maps.items():
        sp = os.path.join(SRC_DIR, rel_src.replace("/", os.sep))
        dp = os.path.join(tex_dst, out_name)
        if os.path.exists(sp):
            if has_pil:
                im = Image.open(sp).convert("RGB")
                if im.width > 1024 or im.height > 1024:
                    im = im.resize((1024, 1024), Image.Resampling.LANCZOS)
                if flip_g:
                    r, g, b = im.split()
                    from PIL import ImageOps
                    g = ImageOps.invert(g)
                    im = Image.merge("RGB", (r, g, b))
                im.save(dp, "JPEG", quality=86, optimize=True)
            else:
                shutil.copy2(sp, dp)
            exported_tex.append(out_name)

    return copied_audio, exported_tex


def count_tris(objs):
    return sum(
        sum(max(1, len(p.vertices) - 2) for p in o.data.polygons)
        for o in objs
        if o.type == "MESH" and o.data
    )


def decimate_object(obj, target_tris):
    if obj.type != "MESH" or not obj.data:
        return
    cur = sum(max(1, len(p.vertices) - 2) for p in obj.data.polygons)
    if cur <= target_tris or target_tris <= 0:
        return
    ratio = max(0.008, min(0.95, float(target_tris) / float(cur)))
    mod = obj.modifiers.new("DecimateOpt", "DECIMATE")
    mod.decimate_type = "COLLAPSE"
    mod.ratio = ratio
    mod.use_collapse_triangulate = True
    bpy.context.view_layer.objects.active = obj
    obj.select_set(True)
    bpy.ops.object.modifier_apply(modifier=mod.name)


def clean_and_resize_images(max_px=512):
    """Resize oversized images cleanly and save valid PNGs on disk before packing so Godot never hits corrupt JPEG buffers."""
    os.makedirs(TEX_WORK, exist_ok=True)
    for idx, img in enumerate(bpy.data.images):
        if img.size[0] <= 0 or img.size[1] <= 0:
            continue
        cs_name = img.colorspace_settings.name
        w, h = img.size[0], img.size[1]
        if w > max_px or h > max_px:
            scale = float(max_px) / float(max(w, h))
            nw = max(64, int(round(w * scale)))
            nh = max(64, int(round(h * scale)))
            try:
                img.scale(nw, nh)
            except Exception as e:
                print("TEX SCALE WARN:", img.name, e)
        safe_p = os.path.join(TEX_WORK, f"clean_{idx:03d}_{abs(hash(img.name)) % 100000}.png")
        try:
            img.filepath_raw = safe_p
            img.file_format = "PNG"
            img.save()
            if img.packed_file:
                img.unpack(method="REMOVE")
            img.filepath = safe_p
            img.reload()
            img.colorspace_settings.name = cs_name
            img.pack()
        except Exception as e:
            print("TEX PACK WARN:", img.name, e)


def tint_stone_materials(tint_rgb=(0.56, 0.62, 0.54)):
    """Give bright alabaster/limestone ruins an atmospheric weathered moss-stone tone."""
    for mat in bpy.data.materials:
        if not mat.use_nodes:
            continue
        nt = mat.node_tree
        bsdf = next((n for n in nt.nodes if n.type == "BSDF_PRINCIPLED"), None)
        if not bsdf:
            continue
        bc_in = bsdf.inputs.get("Base Color")
        if bc_in and bc_in.is_linked:
            src_sock = bc_in.links[0].from_socket
            nt.links.remove(bc_in.links[0])
            mix = nt.nodes.new("ShaderNodeMix")
            mix.data_type = "RGBA"
            mix.blend_type = "MULTIPLY"
            mix.inputs["Factor"].default_value = 1.0
            mix.inputs[7].default_value = (*tint_rgb, 1.0)
            nt.links.new(src_sock, mix.inputs[6])
            nt.links.new(mix.outputs[2], bc_in)


def ground_and_scale(objs, scale_factor=1.0, center_xy=True, ground_z=True, keep_origin=False):
    bpy.ops.object.select_all(action="DESELECT")
    mesh_objs = [o for o in objs if o.type == "MESH"]
    if not mesh_objs:
        return [0, 0, 0]
    root = bpy.data.objects.new("Root", None)
    bpy.context.scene.collection.objects.link(root)
    for o in objs:
        if o.parent is None and o != root:
            o.parent = root
    if abs(scale_factor - 1.0) > 1e-4:
        root.scale = (scale_factor, scale_factor, scale_factor)
    bpy.context.view_layer.update()

    mins = Vector((1e9, 1e9, 1e9))
    maxs = Vector((-1e9, -1e9, -1e9))
    for o in mesh_objs:
        for corner in o.bound_box:
            wc = o.matrix_world @ Vector(corner)
            mins.x, mins.y, mins.z = min(mins.x, wc.x), min(mins.y, wc.y), min(mins.z, wc.z)
            maxs.x, maxs.y, maxs.z = max(maxs.x, wc.x), max(maxs.y, wc.y), max(maxs.z, wc.z)

    if not keep_origin:
        dx = -(mins.x + maxs.x) * 0.5 if center_xy else 0.0
        dy = -(mins.y + maxs.y) * 0.5 if center_xy else 0.0
        dz = -mins.z if ground_z else -(mins.z + maxs.z) * 0.5
        root.location += Vector((dx, dy, dz))
        bpy.context.view_layer.update()
    return [round(maxs.x - mins.x, 2), round(maxs.y - mins.y, 2), round(maxs.z - mins.z, 2)]


def export_clean_glb(out_path):
    os.makedirs(os.path.dirname(out_path), exist_ok=True)
    bpy.ops.export_scene.gltf(
        filepath=out_path,
        export_format="GLB",
        export_apply=True,
        export_materials="EXPORT",
        export_image_format="AUTO",
        export_jpeg_quality=85,
        use_visible=True,
    )


def _import_any(src_p):
    if src_p.lower().endswith(".obj"):
        bpy.ops.wm.obj_import(filepath=src_p)
    else:
        bpy.ops.import_scene.gltf(filepath=src_p)


def process_single(src_rel, out_rel, target_tris=6000, scale_factor=1.0, max_tex=512, center_xy=True, ground_z=True, rot_deg=(0, 0, 0), stone_tint=None, keep_origin=False):
    clear_scene()
    src_p = os.path.join(ROOT, src_rel)
    if not os.path.exists(src_p):
        print("SKIP MISSING:", src_p)
        return None
    _import_any(src_p)
    objs = list(bpy.context.scene.objects)
    mesh_objs = [o for o in objs if o.type == "MESH"]
    total_before = count_tris(mesh_objs)
    if target_tris > 0 and total_before > target_tris:
        for o in mesh_objs:
            o_tris = sum(max(1, len(p.vertices) - 2) for p in o.data.polygons)
            share = max(120, int(target_tris * (o_tris / max(1, total_before))))
            decimate_object(o, share)
    if any(abs(a) > 0.01 for a in rot_deg):
        for o in objs:
            if o.parent is None:
                o.rotation_euler = (math.radians(rot_deg[0]), math.radians(rot_deg[1]), math.radians(rot_deg[2]))
        bpy.context.view_layer.update()
    if stone_tint is not None:
        tint_stone_materials(stone_tint)
    clean_and_resize_images(max_tex)
    size = ground_and_scale(objs, scale_factor=scale_factor, center_xy=center_xy, ground_z=ground_z, keep_origin=keep_origin)
    out_p = os.path.join(GAME_ASSETS, out_rel)
    export_clean_glb(out_p)
    total_after = count_tris(mesh_objs)
    rec = {
        "out": f"res://assets/{out_rel.replace(os.sep, '/')}",
        "source": src_rel.replace(os.sep, "/"),
        "tris_before": total_before,
        "tris_after": total_after,
        "size_m": size,
        "bytes": os.path.getsize(out_p),
    }
    print("PROCESSED:", rec)
    return rec


def process_split_set(src_rel, out_prefix, max_parts=6, target_tris_each=2200, scale_factor=1.0, max_tex=512):
    src_p = os.path.join(ROOT, src_rel)
    if not os.path.exists(src_p):
        print("SKIP MISSING SET:", src_p)
        return []
    clear_scene()
    bpy.ops.import_scene.gltf(filepath=src_p)
    mesh_objs = [o for o in bpy.context.scene.objects if o.type == "MESH" and o.data]
    def vol(o):
        b = [Vector(c) for c in o.bound_box]
        d = Vector((max(v.x for v in b)-min(v.x for v in b), max(v.y for v in b)-min(v.y for v in b), max(v.z for v in b)-min(v.z for v in b)))
        return d.x * d.y * d.z
    mesh_objs.sort(key=vol, reverse=True)
    selected_names = [o.name for o in mesh_objs[:max_parts]]

    results = []
    for idx, mname in enumerate(selected_names):
        clear_scene()
        bpy.ops.import_scene.gltf(filepath=src_p)
        target = None
        for o in list(bpy.context.scene.objects):
            if o.name == mname:
                target = o
            else:
                bpy.data.objects.remove(o, do_unlink=True)
        if target is None:
            continue
        tris_before = count_tris([target])
        decimate_object(target, target_tris_each)
        clean_and_resize_images(max_tex)
        size = ground_and_scale([target], scale_factor=scale_factor, center_xy=True, ground_z=True)
        out_rel = f"{out_prefix}_{idx+1:02d}.glb"
        out_p = os.path.join(GAME_ASSETS, out_rel)
        export_clean_glb(out_p)
        tris_after = count_tris([target])
        rec = {
            "out": f"res://assets/{out_rel.replace(os.sep, '/')}",
            "source": f"{src_rel}#{mname}",
            "tris_before": tris_before,
            "tris_after": tris_after,
            "size_m": size,
            "bytes": os.path.getsize(out_p),
        }
        print("SPLIT EXPORT:", rec)
        results.append(rec)
    return results


def export_lowpoly_tree_scene_assets():
    blend_p = os.path.join(SRC_DIR, "tree_scene", "low-poly-tree-scene-free", "source", "LowPolyTrees.blend")
    if not os.path.exists(blend_p):
        return []
    out_recs = []
    # Pair 1: Bark.001 + Leaves -> broadleaf deciduous tree (~5.6m), Pair 2: Bark + Leaves.001 -> alternate tree (~5.2m)
    tree_specs = [
        ("nature/tree_willow_01.glb", ("Bark.001", "Leaves"), 3.6),
        ("nature/tree_willow_02.glb", ("Bark", "Leaves.001"), 3.8),
        ("nature/grass_clump_scanned.glb", ("Grass_B_Low_Dense",), 1.4),
    ]
    for out_rel, names, sc_fac in tree_specs:
        clear_scene()
        bpy.ops.wm.open_mainfile(filepath=blend_p)
        keep_set = set(names)
        kept = []
        for o in list(bpy.data.objects):
            if o.name in keep_set and o.type == "MESH":
                o.parent = None
                kept.append(o)
            else:
                bpy.data.objects.remove(o, do_unlink=True)
        if not kept:
            continue
        # Normalize local origin around trunk/clump center before grounding Z=0
        avg_xy = sum((Vector((o.location.x, o.location.y, 0.0)) for o in kept), Vector()) / float(len(kept))
        for o in kept:
            o.location -= Vector((avg_xy.x, avg_xy.y, 0.0))
        bpy.context.view_layer.update()
        # Ensure Leaves/Grass materials have opaque/clip alpha + rich natural foliage tone
        for mat in bpy.data.materials:
            if not mat.use_nodes:
                continue
            mat.blend_method = "CLIP" if hasattr(mat, "blend_method") else "HASHED"
            nt = mat.node_tree
            bsdf = next((n for n in nt.nodes if n.type == "BSDF_PRINCIPLED"), None)
            if bsdf:
                if "Alpha" in bsdf.inputs and bsdf.inputs["Alpha"].is_linked is False:
                    bsdf.inputs["Alpha"].default_value = 1.0
                if "Roughness" in bsdf.inputs:
                    bsdf.inputs["Roughness"].default_value = 0.78
        clean_and_resize_images(512)
        size = ground_and_scale(kept, scale_factor=sc_fac, center_xy=True, ground_z=True)
        out_p = os.path.join(GAME_ASSETS, out_rel)
        export_clean_glb(out_p)
        out_recs.append({
            "out": f"res://assets/{out_rel}",
            "source": f"assets_source/tree_scene/low-poly-tree-scene-free/source/LowPolyTrees.blend#{','.join(names)}",
            "tris_after": count_tris(kept),
            "size_m": size,
            "bytes": os.path.getsize(out_p),
        })
        print("TREE SCENE EXPORT:", out_recs[-1])
    return out_recs


def export_woodland_deer():
    blend_p = os.path.join(SRC_DIR, "oga_cc0", "deer1.blend")
    if not os.path.exists(blend_p):
        return None
    clear_scene()
    bpy.ops.wm.open_mainfile(filepath=blend_p)
    for o in list(bpy.data.objects):
        if o.type in ("CAMERA", "LIGHT"):
            bpy.data.objects.remove(o, do_unlink=True)
    clean_and_resize_images(512)
    imgs = {im.name: im for im in bpy.data.images}
    tex_map = {
        "body": ("body", "deer-body-normal.png", 0.82),
        "head": ("head", "deer-head-normal.png", 0.80),
        "antlers": ("deer-antlers.png", "deer-antlers-normal.png", 0.65),
    }
    for mat in bpy.data.materials:
        key = mat.name.lower()
        mat.use_nodes = True
        nt = mat.node_tree
        nt.nodes.clear()
        out = nt.nodes.new("ShaderNodeOutputMaterial")
        bsdf = nt.nodes.new("ShaderNodeBsdfPrincipled")
        nt.links.new(bsdf.outputs["BSDF"], out.inputs["Surface"])
        if key == "eye":
            bsdf.inputs["Base Color"].default_value = (0.035, 0.02, 0.012, 1.0)
            bsdf.inputs["Roughness"].default_value = 0.12
        elif key not in tex_map:
            bsdf.inputs["Base Color"].default_value = (0.08, 0.065, 0.055, 1.0)
            bsdf.inputs["Roughness"].default_value = 0.60
        else:
            dname, nname, rgh = tex_map[key]
            bsdf.inputs["Roughness"].default_value = rgh
            if dname in imgs:
                td = nt.nodes.new("ShaderNodeTexImage")
                td.image = imgs[dname]
                nt.links.new(td.outputs["Color"], bsdf.inputs["Base Color"])
            if nname in imgs:
                tn = nt.nodes.new("ShaderNodeTexImage")
                tn.image = imgs[nname]
                tn.image.colorspace_settings.name = "Non-Color"
                nm = nt.nodes.new("ShaderNodeNormalMap")
                nt.links.new(tn.outputs["Color"], nm.inputs["Color"])
                nt.links.new(nm.outputs["Normal"], bsdf.inputs["Normal"])
    rig = next((o for o in bpy.data.objects if o.type == "ARMATURE"), None)
    if rig:
        rig.scale = (0.25, 0.25, 0.25)
    bpy.context.view_layer.update()
    out_p = os.path.join(GAME_ASSETS, "nature", "woodland_deer.glb")
    os.makedirs(os.path.dirname(out_p), exist_ok=True)
    bpy.ops.export_scene.gltf(
        filepath=out_p,
        export_format="GLB",
        export_apply=False,
        export_animations=True,
        export_animation_mode="ACTIONS",
        export_materials="EXPORT",
        export_image_format="AUTO",
        export_skins=True,
        use_visible=True,
    )
    meshes = [o for o in bpy.data.objects if o.type == "MESH"]
    rec = {
        "out": "res://assets/nature/woodland_deer.glb",
        "source": "assets_source/oga_cc0/deer1.blend",
        "tris_after": count_tris(meshes),
        "actions": [a.name for a in bpy.data.actions],
        "bytes": os.path.getsize(out_p),
    }
    print("DEER EXPORT:", rec)
    return rec


def main():
    audio_list, tex_list = copy_base_resources()
    manifest = {"audio": audio_list, "textures": tex_list, "models": []}

    jobs = [
        # Cliffs & Terrain Rocks (PolyHaven CC0 Photogrammetry — 512px crisp textures to stay well under 900 MB VRAM!)
        ("assets_source/polyhaven/models/coastal_cliff_01/coastal_cliff_01_1k.gltf", "nature/cliff_long_01.glb", 6500, 0.55, 512, True, True, (0, 0, 0), None),
        ("assets_source/polyhaven/models/coastal_cliff_02/coastal_cliff_02_1k.gltf", "nature/cliff_ridge_02.glb", 7000, 0.70, 512, True, True, (0, 0, 0), None),
        ("assets_source/polyhaven/models/mountainside/mountainside_1k.gltf", "nature/cliff_waterfall_wall.glb", 5800, 1.35, 512, True, True, (0, 0, 0), None),
        ("assets_source/polyhaven/models/rock_face_01/rock_face_01_1k.gltf", "nature/rock_face_01.glb", 2800, 1.30, 512, True, True, (0, 0, 0), None),
        ("assets_source/polyhaven/models/rock_face_02/rock_face_02_1k.gltf", "nature/rock_face_02.glb", 2800, 1.35, 512, True, True, (0, 0, 0), None),
        ("assets_source/polyhaven/models/coast_rocks_05/coast_rocks_05_1k.gltf", "nature/river_rocks_cluster.glb", 4200, 1.15, 512, True, True, (0, 0, 0), None),
        ("assets_source/polyhaven/models/boulder_01/boulder_01_1k.gltf", "nature/boulder_mossy_01.glb", 2200, 1.35, 512, True, True, (0, 0, 0), None),
        ("assets_source/polyhaven/models/dead_tree_trunk_02/dead_tree_trunk_02_1k.gltf", "nature/fallen_log_01.glb", 3000, 1.25, 512, True, True, (0, 0, 0), None),
        ("assets_source/polyhaven/models/tree_stump_01/tree_stump_01_1k.gltf", "nature/tree_stump_01.glb", 2600, 1.25, 512, True, True, (0, 0, 0), None),
        ("assets_source/polyhaven/models/root_cluster_01/root_cluster_01_1k.gltf", "nature/root_cluster_01.glb", 3200, 1.30, 512, True, True, (0, 0, 0), None),
        ("assets_source/polyhaven/models/pine_roots/pine_roots_1k.gltf", "nature/pine_roots.glb", 2600, 1.35, 512, True, True, (0, 0, 0), None),

        # Plants, Shrubs & Wildflowers (PolyHaven CC0)
        ("assets_source/polyhaven/models/shrub_02/shrub_02_1k.gltf", "nature/shrub_bush_01.glb", 3500, 1.0, 512, True, True, (0, 0, 0), None),
        ("assets_source/polyhaven/models/periwinkle_plant/periwinkle_plant_1k.gltf", "nature/wildflower_patch_01.glb", 2000, 1.8, 512, True, True, (0, 0, 0), None),
        ("assets_source/polyhaven/models/moss_01/moss_01_1k.gltf", "nature/moss_ground_patch.glb", 1400, 1.6, 512, True, True, (0, 0, 0), None),

        # Medieval Architecture, Overgrown Ruin Arches & Landmarks
        ("assets_source/polyhaven/models/gothic_statue/gothic_statue_1k.gltf", "architecture/sanctuary_statue.glb", 7500, 1.85, 512, True, True, (0, 0, 0), (0.62, 0.68, 0.60)),
        ("assets_source/polyhaven/models/large_iron_gate/large_iron_gate_1k.gltf", "architecture/castle_iron_gate.glb", 5500, 1.35, 512, True, True, (0, 0, 0), None),
        ("assets_source/mint_cc0/medieval-stone-castle.glb", "architecture/distant_keep_castle.glb", 10000, 13.5, 512, True, True, (0, 0, 0), (0.66, 0.72, 0.64)),
        ("assets_source/mint_cc0/old-stone-church.glb", "architecture/ruined_chapel.glb", 9500, 10.5, 512, True, True, (0, 0, 0), (0.62, 0.68, 0.60)),
        ("assets_source/mint_cc0/armored-fantasy-knight.glb", "architecture/knight_memorial_statue.glb", 7500, 1.65, 512, True, True, (0, 0, 0), None),
        ("assets_source/toxsam_cc0/Tower_Base_01_Art.glb", "architecture/sanctuary_rotunda.glb", 4200, 0.72, 512, True, True, (0, 0, 0), (0.64, 0.70, 0.62)),
        ("assets_source/toxsam_cc0/TempleArch01_Art.glb", "architecture/temple_arch_01.glb", 2600, 0.85, 512, True, True, (0, 0, 0), (0.62, 0.68, 0.58)),
        ("assets_source/toxsam_cc0/TempleArch02_Art.glb", "architecture/temple_arch_02.glb", 2600, 0.85, 512, True, True, (0, 0, 0), (0.62, 0.68, 0.58)),

        # Medieval Props, Lighting & Weapons (Photogrammetry CC0 + HF CC0)
        ("assets_source/polyhaven/models/wooden_lantern_01/wooden_lantern_01_1k.gltf", "props/wooden_lantern.glb", 2600, 1.35, 512, True, True, (0, 0, 0), None, False),
        ("assets_source/polyhaven/models/Lantern_01/Lantern_01_1k.gltf", "props/iron_lantern.glb", 2800, 1.8, 512, True, True, (0, 0, 0), None, False),
        ("assets_source/polyhaven/models/stone_fire_pit/stone_fire_pit_1k.gltf", "props/stone_brazier.glb", 3200, 1.25, 512, True, True, (0, 0, 0), None, False),
        ("assets_source/polyhaven/models/treasure_chest/treasure_chest_1k.gltf", "props/treasure_chest.glb", 3500, 1.15, 512, True, True, (0, 0, 0), None, False),
        ("assets_source/polyhaven/models/wooden_crate_01/wooden_crate_01_1k.gltf", "props/wooden_crate.glb", 1800, 1.4, 512, True, True, (0, 0, 0), None, False),
        ("assets_source/polyhaven/models/wooden_axe_02/wooden_axe_02_1k.gltf", "props/woodcutter_axe.glb", 1600, 1.1, 512, True, True, (0, 0, 0), None, False),
        ("assets_source/hf_cc0/banner-1.glb", "props/banner_01.glb", 0, 0.62, 512, True, True, (0, 0, 0), None, False),
        ("assets_source/hf_cc0/banner-2.glb", "props/banner_02.glb", 0, 0.62, 512, True, True, (0, 0, 0), None, False),
        ("assets_source/hf_cc0/anvil.glb", "props/smith_anvil.glb", 0, 0.52, 512, True, True, (0, 0, 0), None, False),
        ("assets_source/polyhaven/models/antique_estoc/antique_estoc_1k.gltf", "equipment/hero_longsword.glb", 4200, 0.74, 512, False, False, (0, 0, 0), None, True),
        ("assets_source/polyhaven/models/kite_shield/kite_shield_1k.gltf", "equipment/hero_shield.glb", 4200, 0.62, 512, False, False, (0, 0, 0), None, True),
        ("assets_source/polyhaven/models/ornate_war_hammer/ornate_war_hammer_1k.gltf", "equipment/guardian_hammer.glb", 3600, 2.30, 512, False, False, (0, 0, 0), None, True),

        # TerraScans Photogrammetry Nature & Ruins (CGTrader Royalty-Free tree scene)
        ("assets_source/tree_scene/TerraScansFree_OBJ/TerraScansFree_OBJ/Plants/Fern_1/Fern_1.obj", "nature/scan_fern.glb", 680, 1.65, 512, True, True, (0, 0, 0), None, False),
        ("assets_source/tree_scene/TerraScansFree_OBJ/TerraScansFree_OBJ/Debris/Mushroom_6/Mushroom_6.obj", "nature/forest_mushroom.glb", 900, 3.0, 512, True, True, (0, 0, 0), None, False),
        ("assets_source/tree_scene/TerraScansFree_OBJ/TerraScansFree_OBJ/Tree_Trunks_Logs/Log_6/Log_6.obj", "nature/scan_fallen_log.glb", 1600, 9.2, 512, True, True, (0, 0, 0), None, False),
        ("assets_source/tree_scene/TerraScansFree_OBJ/TerraScansFree_OBJ/Rocks/Rock_1/Rock_1.obj", "nature/scan_boulder.glb", 2000, 1.15, 512, True, True, (0, 0, 0), None, False),
        ("assets_source/tree_scene/TerraScansFree_OBJ/TerraScansFree_OBJ/Tree_Stumps/Broken_Snowy_Stump/Broken_Snowy_Stump.obj", "nature/scan_stump.glb", 2200, 1.20, 512, True, True, (0, 0, 0), (0.44, 0.42, 0.36), False),
        ("assets_source/tree_scene/TerraScansFree_OBJ/TerraScansFree_OBJ/Rubble/Mossy_Brick/Mossy_Brick.obj", "architecture/mossy_brick_rubble.glb", 900, 2.2, 512, True, True, (0, 0, 0), None, False),
        ("assets_source/tree_scene/TerraScansFree_OBJ/TerraScansFree_OBJ/Food_Crops/Pumpkin/Pumpkin.obj", "props/camp_pumpkin.glb", 850, 1.35, 512, True, True, (0, 0, 0), None, False),
        ("assets_source/tree_scene/TerraScansFree_OBJ/TerraScansFree_OBJ/Leafs/Autumn_Leaf_5_B/Autumn_Leaf_5_B.obj", "nature/autumn_leaf_scan.glb", 24, 1.8, 256, True, True, (0, 0, 0), None, False),
    ]

    for j in jobs:
        rec = process_single(*j)
        if rec:
            manifest["models"].append(rec)

    # Split Multi-Piece PolyHaven Kits (capped cleanly at 512px textures to eliminate 1.7GB VRAM spike!)
    manifest["models"].extend(process_split_set("assets_source/polyhaven/models/modular_fort_01/modular_fort_01_1k.gltf", "architecture/fort_piece", max_parts=5, target_tris_each=2400, scale_factor=0.68, max_tex=512))
    manifest["models"].extend(process_split_set("assets_source/polyhaven/models/rock_moss_set_01/rock_moss_set_01_1k.gltf", "nature/mossy_rock", max_parts=4, target_tris_each=1400, scale_factor=1.35, max_tex=512))
    manifest["models"].extend(process_split_set("assets_source/polyhaven/models/rock_moss_set_02/rock_moss_set_02_1k.gltf", "nature/river_stone", max_parts=4, target_tris_each=1400, scale_factor=1.35, max_tex=512))
    manifest["models"].extend(process_split_set("assets_source/polyhaven/models/fern_02/fern_02_1k.gltf", "nature/fern_clump", max_parts=3, target_tris_each=1200, scale_factor=1.85, max_tex=512))
    manifest["models"].extend(process_split_set("assets_source/polyhaven/models/wooden_barrels_01/wooden_barrels_01_1k.gltf", "props/wooden_barrel", max_parts=2, target_tris_each=1800, scale_factor=1.15, max_tex=512))
    manifest["models"].extend(process_split_set("assets_source/polyhaven/models/bark_debris_01/bark_debris_01_1k.gltf", "nature/bark_debris", max_parts=3, target_tris_each=1000, scale_factor=1.5, max_tex=512))
    manifest["models"].extend(process_split_set("assets_source/polyhaven/models/root_cluster_02/root_cluster_02_1k.gltf", "nature/forest_roots", max_parts=4, target_tris_each=1400, scale_factor=1.45, max_tex=512))

    # Extract LowPolyTrees.blend broadleaf willow trees + grass tuft from assets_source/tree_scene
    manifest["models"].extend(export_lowpoly_tree_scene_assets())
    # Export CC0 rigged animated Woodland Deer from oga_cc0/deer1.blend
    deer_rec = export_woodland_deer()
    if deer_rec:
        manifest["models"].append(deer_rec)

    manifest_p = os.path.join(ROOT, "docs", "ASSET_MANIFEST.json")
    with open(manifest_p, "w", encoding="utf-8") as f:
        json.dump(manifest, f, indent=2)
    print("WROTE MANIFEST:", manifest_p, "models:", len(manifest["models"]))


if __name__ == "__main__":
    if "--prep-tex" in sys.argv:
        a, t = copy_base_resources()
        print("PREPARED BASE TEXTURES:", len(t), "AUDIO:", len(a))
    elif "--only-deer" in sys.argv:
        export_woodland_deer()
    else:
        main()
