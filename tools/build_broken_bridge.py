"""
Build high-detail weathered medieval stone arch Broken Bridge + Natural Irregular River Rubble +
Repaired Timber/Stone Span using Blender 5.3 bmesh chamfering and PolyHaven PBR textures.
Note: Exports WITHOUT re-embedding massive 1024px copies inside every single bridge GLB!
Instead uses lightweight 512px embedded maps AND crisp shared Godot PBR overrides, keeping VRAM tiny.
"""
import math
import os
import random
import sys

if "--bake-tex" not in sys.argv:
    import bmesh
    import bpy

ROOT = r"d:\PROGRAMING\MY_Portfolio"
SRC_TEX = os.path.join(ROOT, "assets_source", "polyhaven", "textures")
CACHE_512 = os.path.join(ROOT, "assets_work", "tex_512")
OUT_DIR = os.path.join(ROOT, "game", "assets", "architecture")
os.makedirs(CACHE_512, exist_ok=True)
os.makedirs(OUT_DIR, exist_ok=True)


def prepare_clean_tex(asset_id, suffix, tint=None, rough_mult=1.0, max_size=512):
    tag = f"{asset_id}_{suffix}_{max_size}"
    if tint is not None and suffix == "diff":
        tag += f"_t{int(tint[0]*100)}_{int(tint[1]*100)}_{int(tint[2]*100)}"
    if suffix == "rough" and abs(rough_mult - 1.0) > 0.01:
        tag += f"_r{int(rough_mult*100)}"
    out_p = os.path.join(CACHE_512, f"{tag}.jpg")
    if os.path.exists(out_p):
        return out_p
    d = os.path.join(SRC_TEX, asset_id)
    src = None
    if os.path.isdir(d):
        for res in ("1k", "2k"):
            for ext in (".jpg", ".png"):
                p = os.path.join(d, f"{asset_id}_{suffix}_{res}{ext}")
                if os.path.exists(p):
                    src = p
                    break
            if src:
                break
    if not src:
        return None
    from PIL import Image
    import numpy as np
    img = Image.open(src).convert("RGB")
    if img.width > max_size or img.height > max_size:
        img = img.resize((max_size, max_size), Image.Resampling.LANCZOS)
    if suffix == "diff" and tint is not None:
        arr = np.asarray(img, dtype=np.float32) / 255.0
        tinted = arr * (0.28 + 0.72 * np.array(tint[:3], dtype=np.float32))
        img = Image.fromarray((np.clip(tinted, 0.0, 1.0) * 255.0).astype(np.uint8), "RGB")
    elif suffix == "rough" and abs(rough_mult - 1.0) > 0.01:
        arr = np.asarray(img, dtype=np.float32) * rough_mult
        img = Image.fromarray(np.clip(arr, 0.0, 255.0).astype(np.uint8), "RGB")
    img.save(out_p, "JPEG", quality=84, optimize=True)
    return out_p


def load_pbr_mat(name, asset_id, tex_scale=0.5, tint=(0.72, 0.78, 0.70, 1.0), rough_mult=1.0, nor_str=1.15):
    mat = bpy.data.materials.new(name)
    mat.use_nodes = True
    nt = mat.node_tree
    nt.nodes.clear()
    out = nt.nodes.new("ShaderNodeOutputMaterial")
    bsdf = nt.nodes.new("ShaderNodeBsdfPrincipled")
    bsdf.inputs["Metallic"].default_value = 0.0
    nt.links.new(bsdf.outputs["BSDF"], out.inputs["Surface"])

    tc = nt.nodes.new("ShaderNodeTexCoord")
    mp = nt.nodes.new("ShaderNodeMapping")
    mp.inputs["Scale"].default_value = (tex_scale, tex_scale, tex_scale)
    nt.links.new(tc.outputs["UV"], mp.inputs["Vector"])

    diff_p = prepare_clean_tex(asset_id, "diff", tint=tint, max_size=512)
    nor_p = prepare_clean_tex(asset_id, "nor", max_size=512)
    rough_p = prepare_clean_tex(asset_id, "rough", rough_mult=rough_mult, max_size=512)

    if diff_p:
        td = nt.nodes.new("ShaderNodeTexImage")
        td.image = bpy.data.images.load(diff_p, check_existing=True)
        td.image.colorspace_settings.name = "sRGB"
        nt.links.new(mp.outputs["Vector"], td.inputs["Vector"])
        nt.links.new(td.outputs["Color"], bsdf.inputs["Base Color"])
    else:
        bsdf.inputs["Base Color"].default_value = tint

    if nor_p:
        tn = nt.nodes.new("ShaderNodeTexImage")
        tn.image = bpy.data.images.load(nor_p, check_existing=True)
        tn.image.colorspace_settings.name = "Non-Color"
        nm = nt.nodes.new("ShaderNodeNormalMap")
        nm.inputs["Strength"].default_value = nor_str
        nt.links.new(mp.outputs["Vector"], tn.inputs["Vector"])
        nt.links.new(tn.outputs["Color"], nm.inputs["Color"])
        nt.links.new(nm.outputs["Normal"], bsdf.inputs["Normal"])

    if rough_p:
        tr = nt.nodes.new("ShaderNodeTexImage")
        tr.image = bpy.data.images.load(rough_p, check_existing=True)
        tr.image.colorspace_settings.name = "Non-Color"
        nt.links.new(mp.outputs["Vector"], tr.inputs["Vector"])
        nt.links.new(tr.outputs["Color"], bsdf.inputs["Roughness"])
    else:
        bsdf.inputs["Roughness"].default_value = 0.85

    return mat


def add_stone_block(parent_obj, name, loc, dim, mat, rot=(0.0, 0.0, 0.0), bevel_amt=0.04, noise_seed=0, break_x=0.0, taper_top=0.0):
    bm = bmesh.new()
    bmesh.ops.create_cube(bm, size=1.0)
    bmesh.ops.subdivide_edges(bm, edges=bm.edges[:], cuts=2, use_grid_fill=True)
    rng = random.Random(noise_seed)
    for v in bm.verts:
        if taper_top != 0.0 and v.co.z > 0.0:
            v.co.x *= 1.0 - taper_top
            v.co.y *= 1.0 - taper_top
        if break_x != 0.0 and ((break_x > 0 and v.co.x > 0.25) or (break_x < 0 and v.co.x < -0.25)):
            v.co.x += rng.uniform(-0.26, 0.18) * (1.0 if break_x > 0 else -1.0)
            v.co.z += rng.uniform(-0.10, 0.06)
        v.co.x = v.co.x * dim[0] + rng.uniform(-0.022, 0.022)
        v.co.y = v.co.y * dim[1] + rng.uniform(-0.018, 0.018)
        v.co.z = v.co.z * dim[2] + rng.uniform(-0.018, 0.018)
    if bevel_amt > 0.0:
        bmesh.ops.bevel(bm, geom=bm.edges[:], offset=bevel_amt, segments=1, affect="EDGES")
    bmesh.ops.recalc_face_normals(bm, faces=bm.faces)
    mesh = bpy.data.meshes.new(name)
    bm.to_mesh(mesh)
    bm.free()
    obj = bpy.data.objects.new(name, mesh)
    bpy.context.scene.collection.objects.link(obj)
    obj.parent = parent_obj
    obj.location = loc
    obj.rotation_euler = rot
    obj.data.materials.append(mat)
    bpy.ops.object.select_all(action="DESELECT")
    obj.select_set(True)
    bpy.context.view_layer.objects.active = obj
    bpy.ops.object.mode_set(mode="EDIT")
    bpy.ops.mesh.select_all(action="SELECT")
    bpy.ops.uv.cube_project(cube_size=2.4)
    bpy.ops.object.mode_set(mode="OBJECT")
    return obj


def add_jagged_boulder(parent_obj, name, loc, rad_xyz, mat, rot=(0.0, 0.0, 0.0), seed=0):
    """Organic irregular river stone / shattered masonry slab — never a sharp box!"""
    bm = bmesh.new()
    bmesh.ops.create_icosphere(bm, subdivisions=2, radius=1.0)
    rng = random.Random(seed)
    for v in bm.verts:
        # Quantized angular rock facets + deterministic noise
        n = 0.72 + 0.36 * abs(math.sin(v.co.x * 3.1 + seed) * math.cos(v.co.y * 2.7 - seed * 0.5))
        v.co.x = v.co.x * rad_xyz[0] * n + rng.uniform(-0.04, 0.04)
        v.co.y = v.co.y * rad_xyz[1] * n + rng.uniform(-0.04, 0.04)
        v.co.z = v.co.z * rad_xyz[2] * n + rng.uniform(-0.03, 0.03)
    bmesh.ops.recalc_face_normals(bm, faces=bm.faces)
    mesh = bpy.data.meshes.new(name)
    bm.to_mesh(mesh)
    bm.free()
    obj = bpy.data.objects.new(name, mesh)
    bpy.context.scene.collection.objects.link(obj)
    obj.parent = parent_obj
    obj.location = loc
    obj.rotation_euler = rot
    obj.data.materials.append(mat)
    bpy.ops.object.select_all(action="DESELECT")
    obj.select_set(True)
    bpy.context.view_layer.objects.active = obj
    bpy.ops.object.mode_set(mode="EDIT")
    bpy.ops.mesh.select_all(action="SELECT")
    bpy.ops.uv.cube_project(cube_size=2.0)
    bpy.ops.object.mode_set(mode="OBJECT")
    return obj


def export_glb(name):
    out_p = os.path.join(OUT_DIR, name)
    bpy.ops.export_scene.gltf(
        filepath=out_p,
        export_format="GLB",
        export_apply=True,
        export_materials="EXPORT",
        export_image_format="AUTO",
        export_jpeg_quality=85,
    )
    print("EXPORTED:", out_p, os.path.getsize(out_p))


def build_broken_half(side_sign: int, filename: str, root_name: str):
    bpy.ops.wm.read_factory_settings(use_empty=True)
    root = bpy.data.objects.new(root_name, None)
    bpy.context.scene.collection.objects.link(root)

    m_wall = load_pbr_mat("Mat_MossyAshlar", "mossy_stone_wall", 0.55, (0.68, 0.76, 0.66, 1.0), 1.0, 1.25)
    m_cobble = load_pbr_mat("Mat_MossyCobble", "mossy_cobblestone", 0.65, (0.72, 0.78, 0.70, 1.0), 0.95, 1.1)
    m_slate = load_pbr_mat("Mat_DarkSlate", "castle_wall_slates", 0.60, (0.58, 0.64, 0.62, 1.0), 1.0, 1.2)
    m_wood = load_pbr_mat("Mat_OldTimber", "weathered_brown_planks", 0.85, (0.62, 0.52, 0.42, 1.0), 1.0, 1.0)

    d = 1.0 if side_sign < 0 else -1.0

    # 1. Battered Tapered Stone Abutment Pier & Stepped Buttresses
    add_stone_block(root, "PierBase", (-d * 2.6, 0.0, -2.1), (3.4, 4.8, 5.2), m_slate, bevel_amt=0.07, noise_seed=11, taper_top=0.12)
    add_stone_block(root, "PierCap", (-d * 2.6, 0.0, 0.60), (3.6, 4.9, 0.48), m_wall, bevel_amt=0.05, noise_seed=12)
    add_stone_block(root, "ApproachRamp", (-d * 4.8, 0.0, -0.35), (2.4, 4.3, 2.2), m_cobble, rot=(0.0, d * 0.16, 0.0), bevel_amt=0.05, noise_seed=13)
    for sy in (-2.35, 2.35):
        add_stone_block(root, f"Buttress_{sy}", (-d * 1.45, sy, -1.35), (1.3, 0.75, 4.0), m_slate, bevel_amt=0.06, noise_seed=14, taper_top=0.18)

    # 2. Curved Stone Arch Vault + Crumbling Voussoirs + Timber Under-Trusses
    for i in range(6):
        t = i / 5.0
        ax = -1.6 + t * 3.1
        az = 0.05 + math.sin(t * 1.38) * 1.45
        pitch = 0.48 - t * 0.34
        add_stone_block(root, f"ArchVault_{i}", (d * ax, 0.0, az - 0.18), (0.82, 3.85, 0.42), m_wall, rot=(0.0, -d * pitch, 0.0), bevel_amt=0.04, noise_seed=20 + i)
        for sy in (-1.85, 1.85):
            add_stone_block(root, f"Voussoir_{i}_{sy}", (d * ax, sy, az), (0.84, 0.56, 0.56), m_slate, rot=(0.0, -d * pitch, 0.0), bevel_amt=0.04, noise_seed=30 + i)

    # 3. Cobblestone Deck Slabs with Jagged Snapped Break
    deck_segs = [
        (-3.6, 0.90, 0.12, 2.2, 4.1, 0.44, 0.0),
        (-1.7, 1.24, 0.18, 1.9, 4.1, 0.46, 0.0),
        (0.05, 1.54, 0.12, 1.75, 4.0, 0.44, d),
        (1.35, 1.38, -0.34, 1.15, 3.9, 0.36, d),
    ]
    for i, (ax, az, pitch, lx, ly, hz, bx) in enumerate(deck_segs):
        add_stone_block(root, f"Deck_{i}", (d * ax, 0.0, az), (lx, ly, hz), m_cobble, rot=(0.0, -d * pitch, 0.0), bevel_amt=0.04, noise_seed=40 + i, break_x=bx)

    # 4. Fractured Timber Deck Planks & Snapped Beams jutting past break
    for k in range(5):
        px = -0.5 + k * 0.62
        pz = 1.62 + (0.14 if k < 3 else -0.24 * (k - 2))
        pitch = 0.06 if k < 3 else -0.34 - (k - 3) * 0.18
        add_stone_block(root, f"BrokenPlank_{k}", (d * px, (k % 2 - 0.5) * 0.25, pz), (0.50, 3.3 - k * 0.16, 0.12), m_wood, rot=(0.03 * (k % 3 - 1), -d * pitch, 0.04 * (k % 2)), bevel_amt=0.02, noise_seed=60 + k, break_x=d if k >= 3 else 0.0)

    for sy in (-1.35, 1.35):
        add_stone_block(root, f"JutBeam_{sy}", (d * 1.45, sy, 1.38), (2.2, 0.22, 0.22), m_wood, rot=(0.0, d * 0.24, 0.05 * sy), bevel_amt=0.02, noise_seed=75, break_x=d)

    # 5. Low Weathered Stone Parapets & Gate Posts
    for sy in (-1.92, 1.92):
        add_stone_block(root, f"CornerPost_{sy}", (-d * 3.6, sy, 1.50), (0.82, 0.82, 1.65), m_slate, bevel_amt=0.05, noise_seed=80)
        add_stone_block(root, f"PostCap_{sy}", (-d * 3.6, sy, 2.38), (0.94, 0.94, 0.22), m_wall, bevel_amt=0.04, noise_seed=81)
        add_stone_block(root, f"ParapetA_{sy}", (-d * 1.7, sy, 1.68), (2.1, 0.44, 0.86), m_wall, rot=(0.0, -d * 0.14, 0.0), bevel_amt=0.04, noise_seed=82)
        add_stone_block(root, f"ParapetB_{sy}", (d * 0.15, sy, 1.88), (1.45, 0.42, 0.62), m_wall, rot=(0.0, -d * 0.04, 0.0), bevel_amt=0.04, noise_seed=83, break_x=d)

    export_glb(filename)


def build_river_rubble(filename: str):
    """Organic irregular mossy boulders & shattered stone slabs resting realistically in the rapids."""
    bpy.ops.wm.read_factory_settings(use_empty=True)
    root = bpy.data.objects.new("BridgeRubbleRoot", None)
    bpy.context.scene.collection.objects.link(root)
    m_wall = load_pbr_mat("Mat_RubbleStone", "mossy_stone_wall", 0.7, (0.48, 0.56, 0.50, 1.0), 0.72, 1.2)
    m_slate = load_pbr_mat("Mat_RubbleSlate", "castle_wall_slates", 0.7, (0.42, 0.48, 0.46, 1.0), 0.75, 1.2)
    m_wood = load_pbr_mat("Mat_RubbleWood", "weathered_brown_planks", 0.9, (0.46, 0.40, 0.32, 1.0), 0.72, 0.95)

    boulders = [
        ("RubbleRock_1", (-1.55, -0.65, -0.18), (1.05, 0.82, 0.55), (0.20, 0.35, 0.15), m_wall, 101),
        ("RubbleRock_2", (1.35, 0.75, -0.14), (0.95, 0.76, 0.50), (-0.25, -0.32, 0.22), m_slate, 102),
        ("RubbleRock_3", (0.15, -1.35, -0.28), (0.85, 0.68, 0.46), (0.18, -0.22, 0.55), m_wall, 103),
        ("RubbleRock_4", (-0.65, 1.32, -0.24), (0.76, 0.60, 0.42), (-0.20, 0.30, -0.4), m_slate, 104),
        ("RubbleRock_5", (0.25, 0.15, -0.35), (0.72, 0.58, 0.38), (0.10, -0.14, 0.9), m_wall, 105),
    ]
    for nm, loc, rxyz, rot, mat, sd in boulders:
        add_jagged_boulder(root, nm, loc, rxyz, mat, rot=rot, seed=sd)

    for i, (nm, loc, dim, rot) in enumerate([
        ("RubbleBeam_1", (-0.4, 0.2, 0.08), (2.1, 0.22, 0.20), (0.14, 0.36, 0.55)),
        ("RubbleBeam_2", (0.85, -0.45, 0.02), (1.85, 0.20, 0.18), (-0.16, -0.30, -0.7)),
    ]):
        add_stone_block(root, nm, loc, dim, m_wood, rot=rot, bevel_amt=0.02, noise_seed=110 + i, break_x=1.0)
    export_glb(filename)


def build_repaired_center(filename: str):
    bpy.ops.wm.read_factory_settings(use_empty=True)
    root = bpy.data.objects.new("BridgeRepairedRoot", None)
    bpy.context.scene.collection.objects.link(root)
    m_wood = load_pbr_mat("Mat_RepWood", "weathered_brown_planks", 0.85, (0.74, 0.64, 0.52, 1.0), 0.95, 1.0)
    m_stone = load_pbr_mat("Mat_RepStone", "mossy_stone_wall", 0.6, (0.70, 0.76, 0.70, 1.0), 1.0, 1.1)

    for i in range(19):
        t = (i / 18.0) * 2.0 - 1.0
        px = t * 4.6
        pz = 1.54 + (1.0 - t * t) * 0.44
        pitch = -t * 0.14
        add_stone_block(root, f"RepPlank_{i}", (px, 0.0, pz), (0.48, 3.8, 0.16), m_wood, rot=(0.0, pitch, 0.0), bevel_amt=0.02, noise_seed=200 + i)

    for sy in (-1.68, 1.68):
        add_stone_block(root, f"RepStringer_{sy}", (0.0, sy, 1.42), (9.6, 0.28, 0.34), m_wood, bevel_amt=0.02, noise_seed=220)
        add_stone_block(root, f"RepTopRail_{sy}", (0.0, sy, 2.50), (9.6, 0.16, 0.16), m_wood, bevel_amt=0.02, noise_seed=221)
        for px in (-3.8, -1.9, 0.0, 1.9, 3.8):
            t = px / 4.6
            pz = 1.54 + (1.0 - t * t) * 0.44
            add_stone_block(root, f"RepPost_{sy}_{px}", (px, sy, pz + 0.48), (0.22, 0.22, 1.05), m_stone, bevel_amt=0.03, noise_seed=230)

    export_glb(filename)


if __name__ == "__main__":
    if "--bake-tex" in sys.argv:
        for aid, tint, rm in [
            ("mossy_stone_wall", (0.68, 0.76, 0.66, 1.0), 1.0),
            ("mossy_stone_wall", (0.48, 0.56, 0.50, 1.0), 0.72),
            ("mossy_stone_wall", (0.70, 0.76, 0.70, 1.0), 1.0),
            ("mossy_cobblestone", (0.72, 0.78, 0.70, 1.0), 0.95),
            ("castle_wall_slates", (0.58, 0.64, 0.62, 1.0), 1.0),
            ("castle_wall_slates", (0.42, 0.48, 0.46, 1.0), 0.75),
            ("weathered_brown_planks", (0.62, 0.52, 0.42, 1.0), 1.0),
            ("weathered_brown_planks", (0.46, 0.40, 0.32, 1.0), 0.72),
            ("weathered_brown_planks", (0.74, 0.64, 0.52, 1.0), 0.95),
        ]:
            prepare_clean_tex(aid, "diff", tint=tint, max_size=512)
            prepare_clean_tex(aid, "nor", max_size=512)
            prepare_clean_tex(aid, "rough", rough_mult=rm, max_size=512)
        print("BAKED BRIDGE TEX TO:", CACHE_512)
    else:
        build_broken_half(-1, "bridge_broken_west.glb", "BridgeWestRoot")
        build_broken_half(1, "bridge_broken_east.glb", "BridgeEastRoot")
        build_river_rubble("bridge_rubble.glb")
        build_repaired_center("bridge_repaired_center.glb")
