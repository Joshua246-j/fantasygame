import math
import pathlib
import sys
import bpy
import bmesh
import numpy as np
from mathutils import Euler, Matrix, Quaternion, Vector
from mathutils.kdtree import KDTree

ROOT = pathlib.Path(r"d:\PROGRAMING\MY_Portfolio")
TEX_SHARED = ROOT / "assets_work" / "textures_shared"
TEX_OPT = ROOT / "assets_work" / "textures_opt"
TEX_OPT.mkdir(parents=True, exist_ok=True)
OUT_CHAR_DIR = ROOT / "game" / "assets" / "characters"
OUT_EQUIP_DIR = ROOT / "game" / "assets" / "equipment"
OUT_PREV_DIR = ROOT / "assets_work" / "previews" / "characters_v2"
OUT_CHAR_DIR.mkdir(parents=True, exist_ok=True)
OUT_EQUIP_DIR.mkdir(parents=True, exist_ok=True)
OUT_PREV_DIR.mkdir(parents=True, exist_ok=True)

UAL_PATH = ROOT / "assets_source" / "characters" / "ual_godot" / "AnimationLibrary_Godot_Standard.gltf"
ARMOR_BLEND = ROOT / "assets_source" / "candidates" / "oga" / "armored_knight_extracted" / "armor.blend"
DANIEL_GLB = ROOT / "assets_source" / "characters" / "innerscene" / "daniel.glb"

GE_TO_UAL = {
    "Root": "root",
    "pelvis": "DEF-hips",
    "spine_01": "DEF-spine.001",
    "spine_02": "DEF-spine.002",
    "spine_03": "DEF-spine.003",
    "neck_01": "DEF-neck",
    "head": "DEF-head",
    "clavicle_l": "DEF-shoulder.L",
    "upperarm_l": "DEF-upper_arm.L",
    "lowerarm_l": "DEF-forearm.L",
    "hand_l": "DEF-hand.L",
    "index_01_l": "DEF-f_index.01.L",
    "index_02_l": "DEF-f_index.02.L",
    "index_03_l": "DEF-f_index.03.L",
    "middle_01_l": "DEF-f_middle.01.L",
    "middle_02_l": "DEF-f_middle.02.L",
    "middle_03_l": "DEF-f_middle.03.L",
    "pinky_01_l": "DEF-f_pinky.01.L",
    "pinky_02_l": "DEF-f_pinky.02.L",
    "pinky_03_l": "DEF-f_pinky.03.L",
    "ring_01_l": "DEF-f_ring.01.L",
    "ring_02_l": "DEF-f_ring.02.L",
    "ring_03_l": "DEF-f_ring.03.L",
    "thumb_01_l": "DEF-thumb.01.L",
    "thumb_02_l": "DEF-thumb.02.L",
    "thumb_03_l": "DEF-thumb.03.L",
    "clavicle_r": "DEF-shoulder.R",
    "upperarm_r": "DEF-upper_arm.R",
    "lowerarm_r": "DEF-forearm.R",
    "hand_r": "DEF-hand.R",
    "index_01_r": "DEF-f_index.01.R",
    "index_02_r": "DEF-f_index.02.R",
    "index_03_r": "DEF-f_index.03.R",
    "middle_01_r": "DEF-f_middle.01.R",
    "middle_02_r": "DEF-f_middle.02.R",
    "middle_03_r": "DEF-f_middle.03.R",
    "pinky_01_r": "DEF-f_pinky.01.R",
    "pinky_02_r": "DEF-f_pinky.02.R",
    "pinky_03_r": "DEF-f_pinky.03.R",
    "ring_01_r": "DEF-f_ring.01.R",
    "ring_02_r": "DEF-f_ring.02.R",
    "ring_03_r": "DEF-f_ring.03.R",
    "thumb_01_r": "DEF-thumb.01.R",
    "thumb_02_r": "DEF-thumb.02.R",
    "thumb_03_r": "DEF-thumb.03.R",
    "thigh_l": "DEF-thigh.L",
    "calf_l": "DEF-shin.L",
    "foot_l": "DEF-foot.L",
    "ball_l": "DEF-toe.L",
    "thigh_r": "DEF-thigh.R",
    "calf_r": "DEF-shin.R",
    "foot_r": "DEF-foot.R",
    "ball_r": "DEF-toe.R",
}

BONE_ORDER = [
    "DEF-hips", "DEF-spine.001", "DEF-spine.002", "DEF-spine.003", "DEF-neck", "DEF-head",
    "DEF-shoulder.L", "DEF-upper_arm.L", "DEF-forearm.L", "DEF-hand.L",
    "DEF-f_index.01.L", "DEF-f_index.02.L", "DEF-f_index.03.L",
    "DEF-f_middle.01.L", "DEF-f_middle.02.L", "DEF-f_middle.03.L",
    "DEF-f_ring.01.L", "DEF-f_ring.02.L", "DEF-f_ring.03.L",
    "DEF-f_pinky.01.L", "DEF-f_pinky.02.L", "DEF-f_pinky.03.L",
    "DEF-thumb.01.L", "DEF-thumb.02.L", "DEF-thumb.03.L",
    "DEF-shoulder.R", "DEF-upper_arm.R", "DEF-forearm.R", "DEF-hand.R",
    "DEF-f_index.01.R", "DEF-f_index.02.R", "DEF-f_index.03.R",
    "DEF-f_middle.01.R", "DEF-f_middle.02.R", "DEF-f_middle.03.R",
    "DEF-f_ring.01.R", "DEF-f_ring.02.R", "DEF-f_ring.03.R",
    "DEF-f_pinky.01.R", "DEF-f_pinky.02.R", "DEF-f_pinky.03.R",
    "DEF-thumb.01.R", "DEF-thumb.02.R", "DEF-thumb.03.R",
    "DEF-thigh.L", "DEF-shin.L", "DEF-foot.L", "DEF-toe.L",
    "DEF-thigh.R", "DEF-shin.R", "DEF-foot.R", "DEF-toe.R",
]

ACTIONS_HERO = [
    "Idle_Loop", "Idle_Talking_Loop", "Walk_Loop", "Walk_Formal_Loop",
    "Jog_Fwd_Loop", "Sprint_Loop", "Jump_Start", "Jump_Loop", "Jump_Land",
    "Roll", "Sword_Idle", "Sword_Attack", "Hit_Chest", "Death01",
    "Swim_Idle_Loop", "Swim_Fwd_Loop", "Fixing_Kneeling", "Interact",
]
ACTIONS_NPC = [
    "Idle_Loop", "Idle_Talking_Loop", "Walk_Loop", "Walk_Formal_Loop",
    "Jog_Fwd_Loop", "Hit_Chest", "Death01", "Swim_Idle_Loop", "Swim_Fwd_Loop",
    "Fixing_Kneeling", "Interact", "Sitting_Idle_Loop", "Sitting_Talking_Loop",
]
ACTIONS_GUARD = [
    "Idle_Loop", "Idle_Talking_Loop", "Walk_Formal_Loop",
    "Jog_Fwd_Loop", "Sword_Idle", "Sword_Attack", "Hit_Chest", "Death01",
]


def opt_img(src_path: pathlib.Path, out_name: str, max_dim: int = 1024, keep_alpha: bool = False, tint_rgb=None, saturation=1.0) -> pathlib.Path:
    ext = ".png" if keep_alpha else ".jpg"
    dest = TEX_OPT / (out_name + ext)
    if dest.exists() and tint_rgb is None and saturation == 1.0:
        return dest
    im = bpy.data.images.load(str(src_path), check_existing=False)
    w, h = im.size[0], im.size[1]
    if max(w, h) > max_dim and w > 0 and h > 0:
        sc = max_dim / float(max(w, h))
        im.scale(max(1, int(w * sc)), max(1, int(h * sc)))
        w, h = im.size[0], im.size[1]
    px = np.array(im.pixels[:], dtype=np.float32).reshape(-1, 4)
    if tint_rgb is not None or saturation != 1.0:
        rgb = px[:, :3]
        if saturation != 1.0:
            lum = (rgb[:, 0] * 0.299 + rgb[:, 1] * 0.587 + rgb[:, 2] * 0.114)[:, None]
            rgb = np.clip(lum + (rgb - lum) * saturation, 0.0, 1.0)
        if tint_rgb is not None:
            rgb = np.clip(rgb * np.array(tint_rgb, dtype=np.float32), 0.0, 1.0)
        px[:, :3] = rgb
    bpy.data.images.remove(im)
    out_im = bpy.data.images.new(out_name, width=w, height=h, alpha=keep_alpha)
    out_im.pixels.foreach_set(px.ravel())
    out_im.filepath_raw = str(dest)
    out_im.file_format = "PNG" if keep_alpha else "JPEG"
    bpy.context.scene.render.image_settings.quality = 88
    out_im.save()
    bpy.data.images.remove(out_im)
    return dest


def pack_orm_img(out_name: str, rgh_path: pathlib.Path, met_path: pathlib.Path = None, max_dim: int = 1024) -> pathlib.Path:
    dest = TEX_OPT / (out_name + ".jpg")
    if dest.exists():
        return dest
    ir = bpy.data.images.load(str(rgh_path), check_existing=False)
    w, h = ir.size[0], ir.size[1]
    if max(w, h) > max_dim and w > 0 and h > 0:
        sc = max_dim / float(max(w, h))
        ir.scale(max(1, int(w * sc)), max(1, int(h * sc)))
        w, h = ir.size[0], ir.size[1]
    pr = np.array(ir.pixels[:], dtype=np.float32).reshape(-1, 4)
    out_px = np.ones((w * h, 4), dtype=np.float32)
    out_px[:, 0] = 1.0
    out_px[:, 1] = pr[:, 0]
    if met_path and met_path.exists():
        im = bpy.data.images.load(str(met_path), check_existing=False)
        if im.size[0] != w or im.size[1] != h:
            im.scale(w, h)
        pm = np.array(im.pixels[:], dtype=np.float32).reshape(-1, 4)
        out_px[:, 2] = pm[:, 0]
        bpy.data.images.remove(im)
    else:
        out_px[:, 2] = 0.0
    bpy.data.images.remove(ir)
    packed = bpy.data.images.new(out_name, width=w, height=h)
    packed.pixels.foreach_set(out_px.ravel())
    packed.filepath_raw = str(dest)
    packed.file_format = "JPEG"
    bpy.context.scene.render.image_settings.quality = 88
    packed.save()
    bpy.data.images.remove(packed)
    return dest


def generate_realistic_eye_texture(out_name: str, iris_rgb=(0.24, 0.13, 0.05)) -> pathlib.Path:
    """Generate a high-detail 512x512 procedural human iris/pupil/sclera texture centered dead at UV (0.5, 0.5)."""
    dest = TEX_OPT / (out_name + ".jpg")
    w = h = 512
    yy, xx = np.mgrid[0:h, 0:w].astype(np.float32)
    dx = (xx / (w - 1.0)) - 0.5
    dy = (yy / (h - 1.0)) - 0.5
    r = np.sqrt(dx * dx + dy * dy)
    ang = np.arctan2(dy, dx)

    # Sclera warm off-white with gentle orbital shadow near outer corner
    px = np.ones((h, w, 4), dtype=np.float32)
    scl_shade = np.clip(0.92 - np.maximum(0.0, (r - 0.31) * 0.55), 0.72, 0.94)
    px[:, :, 0] = scl_shade * 0.96
    px[:, :, 1] = scl_shade * 0.93
    px[:, :, 2] = scl_shade * 0.91

    # Fibrous iris ring (r in 0.11..0.28) with dark limbal edge & warm golden collarette
    fibers = 0.78 + 0.22 * np.sin(ang * 34.0 + np.sin(ang * 9.0) * 1.5) * np.cos(r * 45.0)
    limbal = np.clip(1.0 - np.maximum(0.0, (r - 0.235) / 0.055) * 0.78, 0.22, 1.0)
    collarette = np.clip(1.0 - np.abs(r - 0.145) / 0.045, 0.0, 1.0) * 0.35
    iris_mask = (r <= 0.285)
    for c, base in enumerate(iris_rgb):
        col = base * fibers * limbal + collarette * (0.20 if c < 2 else 0.06)
        # Soft feather at iris outer boundary
        blend = np.clip((0.290 - r) / 0.015, 0.0, 1.0)
        px[:, :, c] = np.where(iris_mask, px[:, :, c] * (1.0 - blend) + np.clip(col, 0.0, 1.0) * blend, px[:, :, c])

    # Crisp deep black pupil (r <= 0.105) + tiny natural corneal catchlight dot (top-left)
    pupil_blend = np.clip((0.112 - r) / 0.012, 0.0, 1.0)
    for c in range(3):
        px[:, :, c] = px[:, :, c] * (1.0 - pupil_blend) + 0.015 * pupil_blend
    glint_r = np.sqrt((dx + 0.055) ** 2 + (dy - 0.055) ** 2)
    glint = np.clip((0.028 - glint_r) / 0.012, 0.0, 1.0) * 0.75
    for c in range(3):
        px[:, :, c] = np.clip(px[:, :, c] + glint, 0.0, 1.0)

    out_im = bpy.data.images.new(out_name, width=w, height=h, alpha=False)
    out_im.pixels.foreach_set(px.ravel())
    out_im.filepath_raw = str(dest)
    out_im.file_format = "JPEG"
    bpy.context.scene.render.image_settings.quality = 92
    out_im.save()
    bpy.data.images.remove(out_im)
    return dest


def load_bpy_img(path: pathlib.Path, colorspace: str = "sRGB"):
    im = bpy.data.images.load(str(path), check_existing=True)
    im.colorspace_settings.name = colorspace
    return im


def make_pbr_mat(name: str, diff_path: pathlib.Path = None, norm_path: pathlib.Path = None,
                 rough_path: pathlib.Path = None, orm_path: pathlib.Path = None,
                 base_color=(0.5, 0.5, 0.5, 1.0), metallic=0.0, roughness=0.65,
                 alpha_scissor=False, double_sided=False):
    mat = bpy.data.materials.new(name=name)
    mat.use_nodes = True
    nt = mat.node_tree
    nt.nodes.clear()
    out = nt.nodes.new("ShaderNodeOutputMaterial")
    bsdf = nt.nodes.new("ShaderNodeBsdfPrincipled")
    bsdf.inputs["Base Color"].default_value = base_color
    bsdf.inputs["Metallic"].default_value = metallic
    bsdf.inputs["Roughness"].default_value = roughness
    nt.links.new(bsdf.outputs["BSDF"], out.inputs["Surface"])

    if diff_path and diff_path.exists():
        tex = nt.nodes.new("ShaderNodeTexImage")
        tex.image = load_bpy_img(diff_path, "sRGB")
        nt.links.new(tex.outputs["Color"], bsdf.inputs["Base Color"])
        if alpha_scissor:
            nt.links.new(tex.outputs["Alpha"], bsdf.inputs["Alpha"])
            mat.alpha_threshold = 0.18 if ("Brows" in name or "Lash" in name) else 0.30

    if norm_path and norm_path.exists():
        ntex = nt.nodes.new("ShaderNodeTexImage")
        ntex.image = load_bpy_img(norm_path, "Non-Color")
        nmap = nt.nodes.new("ShaderNodeNormalMap")
        nmap.inputs["Strength"].default_value = 0.80
        nt.links.new(ntex.outputs["Color"], nmap.inputs["Color"])
        nt.links.new(nmap.outputs["Normal"], bsdf.inputs["Normal"])

    if orm_path and orm_path.exists():
        otex = nt.nodes.new("ShaderNodeTexImage")
        otex.image = load_bpy_img(orm_path, "Non-Color")
        sep = nt.nodes.new("ShaderNodeSeparateColor")
        nt.links.new(otex.outputs["Color"], sep.inputs["Color"])
        nt.links.new(sep.outputs["Green"], bsdf.inputs["Roughness"])
        nt.links.new(sep.outputs["Blue"], bsdf.inputs["Metallic"])
    elif rough_path and rough_path.exists():
        rtex = nt.nodes.new("ShaderNodeTexImage")
        rtex.image = load_bpy_img(rough_path, "Non-Color")
        sep = nt.nodes.new("ShaderNodeSeparateColor")
        nt.links.new(rtex.outputs["Color"], sep.inputs["Color"])
        nt.links.new(sep.outputs["Green"], bsdf.inputs["Roughness"])

    mat.use_backface_culling = not double_sided
    return mat


def decimate_obj(obj, ratio: float):
    if not obj or ratio >= 0.99:
        return
    mod = obj.modifiers.new("Decimate", "DECIMATE")
    mod.ratio = ratio
    bpy.context.view_layer.objects.active = obj
    bpy.ops.object.modifier_apply(modifier=mod.name)


def bake_shape_keys(obj):
    if obj and obj.type == "MESH" and obj.data.shape_keys:
        bpy.ops.object.select_all(action="DESELECT")
        obj.select_set(True)
        bpy.context.view_layer.objects.active = obj
        bpy.ops.object.shape_key_remove(all=True, apply_mix=True)


def transfer_weights_kdtree(src_mesh, dst_mesh, rig, k=8, exclude_groups=None, max_neck_weight=1.0, isolate_limbs=False):
    """Transfer anatomical skinning weights cleanly from source human basemesh to multi-shell armor/clothes."""
    exclude_groups = set(exclude_groups or ())
    kd = KDTree(len(src_mesh.data.vertices))
    for i, v in enumerate(src_mesh.data.vertices):
        kd.insert(src_mesh.matrix_world @ v.co, i)
    kd.balance()

    arm_groups = {"clavicle_l", "upperarm_l", "lowerarm_l", "hand_l", "clavicle_r", "upperarm_r", "lowerarm_r", "hand_r"}
    torso_groups = {"pelvis", "spine_01", "spine_02", "spine_03", "neck_01", "thigh_l", "thigh_r", "calf_l", "calf_r", "foot_l", "foot_r"}

    src_vg_names = {vg.index: vg.name for vg in src_mesh.vertex_groups}
    dst_mesh.vertex_groups.clear()
    dst_vgs = {}
    for b in rig.data.bones:
        if b.name not in exclude_groups:
            dst_vgs[b.name] = dst_mesh.vertex_groups.new(name=b.name)

    for v in dst_mesh.data.vertices:
        wp = dst_mesh.matrix_world @ v.co
        hits = kd.find_n(wp, k)
        accum = {}
        is_torso_core = isolate_limbs and (abs(wp.x) < 0.165 or wp.z < 1.12)
        is_outer_arm = isolate_limbs and abs(wp.x) > 0.25 and wp.z >= 1.05
        for _, idx, dist in hits:
            inv_d = 1.0 / ((dist + 0.008) ** 2)
            for g in src_mesh.data.vertices[idx].groups:
                gname = src_vg_names.get(g.group)
                if not gname or gname in exclude_groups or gname not in dst_vgs:
                    continue
                if is_torso_core and gname in arm_groups:
                    continue
                if is_outer_arm and gname in torso_groups:
                    continue
                accum[gname] = accum.get(gname, 0.0) + g.weight * inv_d
        if not accum:
            # Retry unrestricted if zone filter emptied hits
            for _, idx, dist in hits:
                inv_d = 1.0 / ((dist + 0.008) ** 2)
                for g in src_mesh.data.vertices[idx].groups:
                    gname = src_vg_names.get(g.group)
                    if gname and gname not in exclude_groups and gname in dst_vgs:
                        accum[gname] = accum.get(gname, 0.0) + g.weight * inv_d
        if "neck_01" in accum and max_neck_weight < 1.0:
            accum["neck_01"] = min(accum["neck_01"], sum(accum.values()) * max_neck_weight)
        tot = sum(accum.values())
        if tot <= 1e-6:
            fallback = "spine_03" if "spine_03" in dst_vgs else next(iter(dst_vgs))
            dst_vgs[fallback].add([v.index], 1.0, "REPLACE")
            continue
        for gname, w in accum.items():
            nw = w / tot
            if nw > 0.01:
                dst_vgs[gname].add([v.index], nw, "REPLACE")

    dst_mesh.parent = rig
    dst_mesh.matrix_local = Matrix.Identity(4)
    for m in list(dst_mesh.modifiers):
        if m.type == "ARMATURE":
            dst_mesh.modifiers.remove(m)
    am = dst_mesh.modifiers.new("Armature", "ARMATURE")
    am.object = rig


def snap_face_features_from_daniel(basemesh, rig, skin_eye_tex: pathlib.Path, include_hair: bool = False, hair_tint=(0.35, 0.25, 0.18), is_female=False):
    """Build clean UV-centered spherical eyes + symmetrized MakeHuman brows/lashes/(male hair) aligned to MPFB2 eye helpers."""
    def group_bbox(vg_name):
        vg = basemesh.vertex_groups.get(vg_name)
        if not vg:
            return None, 0.025
        pts = [basemesh.matrix_world @ v.co for v in basemesh.data.vertices if any(g.group == vg.index and g.weight > 0.5 for g in v.groups)]
        if not pts:
            return None, 0.025
        c = sum(pts, Vector()) / len(pts)
        span_x = max(p.x for p in pts) - min(p.x for p in pts)
        return c, max(0.020, span_x)

    l_c, l_span = group_bbox("helper-l-eye")
    r_c, r_span = group_bbox("helper-r-eye")
    if not l_c or not r_c:
        return []
    tgt_mid = (l_c + r_c) * 0.5
    tgt_ipd = max(0.03, (l_c - r_c).length)

    # 1. Procedural clean dual spherical eyeballs with forward-facing (-Y) iris UVs centered at (0.5, 0.5)
    eye_r = max(0.0114, min(0.0145, 0.5 * 0.5 * (l_span + r_span) * 0.94))
    eye_tex = generate_realistic_eye_texture(
        "princess_eye_proc" if is_female else "male_eye_proc",
        iris_rgb=(0.28, 0.15, 0.055) if is_female else (0.14, 0.18, 0.16),
    )
    eye_mesh = bpy.data.meshes.new("FaceEyesMesh")
    ebm = bmesh.new()
    l_eye_c = l_c + Vector((0.0, -0.0012, -0.0010))
    r_eye_c = r_c + Vector((0.0, -0.0012, -0.0010))
    for c in (l_eye_c, r_eye_c):
        res = bmesh.ops.create_uvsphere(ebm, u_segments=22, v_segments=16, radius=eye_r)
        for bv in res["verts"]:
            bv.co += c
    uv_lay = ebm.loops.layers.uv.new("UVMap")
    for f in ebm.faces:
        f.smooth = True
        fc = f.calc_center_median()
        ec = l_eye_c if fc.x >= tgt_mid.x else r_eye_c
        for loop in f.loops:
            rel = (loop.vert.co - ec) / eye_r
            if rel.y < 0.08:
                u = max(0.03, min(0.97, 0.5 + rel.x * 0.50))
                v = max(0.03, min(0.97, 0.5 + rel.z * 0.50))
            else:
                u, v = 0.06, 0.06
            loop[uv_lay].uv = (u, v)
    ebm.to_mesh(eye_mesh)
    ebm.free()
    eye_obj = bpy.data.objects.new("FaceEyes", eye_mesh)
    bpy.context.scene.collection.objects.link(eye_obj)

    bpy.ops.import_scene.gltf(filepath=str(DANIEL_GLB))
    src_eyes = bpy.data.objects.get("man_body.high-poly")
    src_brows = bpy.data.objects.get("man_body.eyebrow001")
    src_lashes = bpy.data.objects.get("man_body.eyelashes01")
    src_hair = bpy.data.objects.get("man_body.short01")

    e_pts = [src_eyes.matrix_world @ v.co for v in src_eyes.data.vertices]
    cx = sum(p.x for p in e_pts) / len(e_pts)
    l_pts = [p for p in e_pts if p.x > cx]
    r_pts = [p for p in e_pts if p.x <= cx]
    src_l = sum(l_pts, Vector()) / len(l_pts)
    src_r = sum(r_pts, Vector()) / len(r_pts)
    src_mid = (src_l + src_r) * 0.5
    src_ipd = max(0.03, (src_l - src_r).length)
    scale_f = tgt_ipd / src_ipd
    # Undo daniel.glb slight head roll/yaw so brows, lashes & short hair align symmetrically onto neutral head
    q_level = (src_l - src_r).normalized().rotation_difference(Vector((1.0, 0.0, 0.0)))

    keep_src = [src_brows, src_lashes] + ([src_hair] if include_hair and src_hair else [])
    for o in list(bpy.data.objects):
        if o.name.startswith("man_body") and o not in keep_src:
            bpy.data.objects.remove(o, do_unlink=True)
    for arm in list(bpy.data.objects):
        if arm.type == "ARMATURE" and arm != rig and arm.name != "UAL_SourceRig":
            bpy.data.objects.remove(arm, do_unlink=True)

    brow_diff = opt_img(TEX_SHARED / ("mh_f_eyebrow008_png.png" if is_female else "mh_m_eyebrow001.png"), "brow_f_512" if is_female else "brow_m_512", 512, True, tint_rgb=(0.10, 0.06, 0.04))
    lash_diff = opt_img(TEX_SHARED / "mh_m_eyelashes01.png", "lash_512", 512, True, tint_rgb=(0.06, 0.04, 0.03))
    hair_diff = opt_img(TEX_SHARED / "mh_m_hair_color.png", "male_hair_512", 512, True, tint_rgb=hair_tint, saturation=1.25) if (TEX_SHARED / "mh_m_hair_color.png").exists() else None

    out_objs = []
    # Attach Eyes cleanly
    eye_obj.vertex_groups.clear()
    eye_obj.vertex_groups.new(name="head").add(list(range(len(eye_obj.data.vertices))), 1.0, "REPLACE")
    am_e = eye_obj.modifiers.new("Armature", "ARMATURE")
    am_e.object = rig
    eye_obj.data.materials.clear()
    eye_obj.data.materials.append(make_pbr_mat("FaceEyesMat", diff_path=eye_tex, roughness=0.04))
    out_objs.append(eye_obj)

    for obj, new_name, tex_path, rough in [
        (src_brows, "FaceBrows", brow_diff, 0.72),
        (src_lashes, "FaceLashes", lash_diff, 0.65),
        (src_hair if include_hair else None, "MaleShortHair", hair_diff, 0.72),
    ]:
        if not obj:
            continue
        obj.parent = None
        bpy.ops.object.select_all(action="DESELECT")
        obj.select_set(True)
        bpy.context.view_layer.objects.active = obj
        bpy.ops.object.transform_apply(location=True, rotation=True, scale=True)
        for v in obj.data.vertices:
            rel = q_level @ (v.co - src_mid)
            v.co = rel * scale_f + tgt_mid
        # Recenter X symmetry & push brows/lashes slightly forward so skin never buries them
        xs = [v.co.x for v in obj.data.vertices]
        cx_shift = tgt_mid.x - 0.5 * (min(xs) + max(xs))
        y_nudge = -0.0052 if new_name in ("FaceBrows", "FaceLashes") else 0.004
        z_nudge = 0.003 if new_name == "MaleShortHair" else (-0.002 if new_name == "FaceBrows" else 0.0)
        for v in obj.data.vertices:
            v.co.x += cx_shift
            v.co.y += y_nudge
            v.co.z += z_nudge
        if new_name == "MaleShortHair":
            # Trim stray sideburn triangles near cheek/jaw while puffing hair cap cleanly outside scalp
            bm_h = bmesh.new()
            bm_h.from_mesh(obj.data)
            low_v = [bv for bv in bm_h.verts if bv.co.z < (tgt_mid.z - 0.015) and bv.co.y < (tgt_mid.y + 0.048)]
            if low_v:
                bmesh.ops.delete(bm_h, geom=low_v, context="VERTS")
            hc = Vector((tgt_mid.x, tgt_mid.y + 0.055, tgt_mid.z + 0.02))
            for bv in bm_h.verts:
                bv.co = hc + (bv.co - hc) * 1.036
                bv.co.z += 0.004
            bm_h.to_mesh(obj.data)
            bm_h.free()
        obj.name = new_name
        obj.vertex_groups.clear()
        obj.vertex_groups.new(name="head").add(list(range(len(obj.data.vertices))), 1.0, "REPLACE")
        for m in list(obj.modifiers):
            obj.modifiers.remove(m)
        am = obj.modifiers.new("Armature", "ARMATURE")
        am.object = rig
        obj.data.materials.clear()
        if tex_path and tex_path.exists():
            is_cutout = new_name in ("FaceBrows", "FaceLashes", "MaleShortHair")
            obj.data.materials.append(make_pbr_mat(new_name + "Mat", diff_path=tex_path, roughness=rough, alpha_scissor=is_cutout, double_sided=is_cutout))
        else:
            obj.data.materials.append(make_pbr_mat(new_name + "Mat", base_color=(0.14, 0.10, 0.08, 1.0), roughness=0.6))
        out_objs.append(obj)
    return out_objs


def rename_ge_bones_and_vgroups_to_ual(meshes, rig):
    """Rename game_engine skeleton bones AND mesh vertex groups cleanly to DEF-* UAL names IN PLACE without altering rest pose."""
    bpy.context.view_layer.objects.active = rig
    bpy.ops.object.mode_set(mode="EDIT")
    for b in rig.data.edit_bones:
        if b.name in GE_TO_UAL:
            b.name = GE_TO_UAL[b.name]
    bpy.ops.object.mode_set(mode="OBJECT")
    for o in meshes:
        if o:
            for vg in o.vertex_groups:
                if vg.name in GE_TO_UAL:
                    vg.name = GE_TO_UAL[vg.name]


def bake_ual_actions_onto_apose_rig(ual_rig, tgt_rig, keep_actions):
    """Retarget UAL Actions cleanly onto A-pose DEF-* tgt_rig via pure parent-relative quaternions (zero matrix/scale drift)."""
    bpy.context.view_layer.objects.active = ual_rig
    bpy.ops.object.mode_set(mode="POSE")
    for pb in ual_rig.pose.bones:
        pb.rotation_mode = "QUATERNION"
        pb.rotation_quaternion = Quaternion()
        pb.location = Vector()
    if ual_rig.animation_data:
        ual_rig.animation_data.action = None
    bpy.ops.object.mode_set(mode="OBJECT")

    bpy.context.view_layer.objects.active = tgt_rig
    bpy.ops.object.mode_set(mode="POSE")
    for pb in tgt_rig.pose.bones:
        pb.rotation_mode = "QUATERNION"
        pb.rotation_quaternion = Quaternion()
        pb.location = Vector()
    bpy.ops.object.mode_set(mode="OBJECT")
    bpy.context.view_layer.update()

    mw_ual = ual_rig.matrix_world
    mw_tgt = tgt_rig.matrix_world

    # Precompute rest world orientation & parent-relative rest offsets for tgt_rig
    tgt_rest_w = {}
    q_local_rest = {}
    for b in tgt_rig.data.bones:
        tgt_rest_w[b.name] = (mw_tgt @ b.matrix_local).to_quaternion()
    for b in tgt_rig.data.bones:
        if b.parent:
            q_local_rest[b.name] = tgt_rest_w[b.parent.name].inverted() @ tgt_rest_w[b.name]
        else:
            q_local_rest[b.name] = tgt_rest_w[b.name]

    # Measure T-pose rest_delta in Pose Mode temporarily
    bpy.context.view_layer.objects.active = tgt_rig
    bpy.ops.object.mode_set(mode="POSE")
    for bname in BONE_ORDER:
        pb = tgt_rig.pose.bones.get(bname)
        ub = ual_rig.data.bones.get(bname)
        if not pb or not ub:
            continue
        bpy.context.view_layer.update()
        cur_dir = ((mw_tgt @ pb.tail) - (mw_tgt @ pb.head)).normalized()
        tgt_dir = ((mw_ual @ ub.tail_local) - (mw_ual @ ub.head_local)).normalized()
        if cur_dir.length > 1e-4 and tgt_dir.length > 1e-4:
            rot_w = cur_dir.rotation_difference(tgt_dir).to_matrix().to_4x4()
            mat_w = mw_tgt @ pb.matrix
            new_w = Matrix.Translation(mat_w.translation) @ rot_w @ mat_w.to_quaternion().to_matrix().to_4x4()
            pb.matrix = mw_tgt.inverted() @ new_w

    for hname in ("DEF-hand.L", "DEF-hand.R"):
        pb = tgt_rig.pose.bones.get(hname)
        ub = ual_rig.data.bones.get(hname)
        if pb and ub:
            bpy.context.view_layer.update()
            cm = mw_tgt @ pb.matrix
            cy = Vector(cm.col[1][:3]).normalized()
            cz = Vector(cm.col[2][:3]).normalized()
            tz = Vector((mw_ual @ ub.matrix_local).col[2][:3]).normalized()
            tz_o = (tz - cy * tz.dot(cy)).normalized()
            cz_o = (cz - cy * cz.dot(cy)).normalized()
            if tz_o.length > 0.1 and cz_o.length > 0.1:
                tw = cz_o.rotation_difference(tz_o).to_matrix().to_4x4()
                pb.matrix = mw_tgt.inverted() @ (Matrix.Translation(cm.translation) @ tw @ cm.to_quaternion().to_matrix().to_4x4())
    bpy.context.view_layer.update()

    rest_delta = {}
    for bname in BONE_ORDER:
        pb = tgt_rig.pose.bones.get(bname)
        ub = ual_rig.data.bones.get(bname)
        if pb and ub:
            q_ual = (mw_ual @ ub.matrix_local).to_quaternion()
            q_tgt = (mw_tgt @ pb.matrix).to_quaternion()
            rest_delta[bname] = q_ual.inverted() @ q_tgt

    ual_hips_rest = (mw_ual @ ual_rig.data.bones["DEF-hips"].head_local).copy()
    tgt_hips_rest = (mw_tgt @ tgt_rig.data.bones["DEF-hips"].head_local).copy()
    hips_scale = tgt_hips_rest.z / max(0.5, ual_hips_rest.z)

    for pb in tgt_rig.pose.bones:
        pb.rotation_quaternion = Quaternion()
        pb.location = Vector()
    bpy.ops.object.mode_set(mode="OBJECT")

    if not ual_rig.animation_data:
        ual_rig.animation_data_create()
    if not tgt_rig.animation_data:
        tgt_rig.animation_data_create()

    baked_actions = []
    for act_name in keep_actions:
        src_act = bpy.data.actions.get(act_name)
        if not src_act:
            continue
        new_act = bpy.data.actions.new(name=act_name)
        ual_rig.animation_data.action = src_act
        tgt_rig.animation_data.action = new_act

        f0 = int(round(src_act.frame_range[0]))
        f1 = int(round(src_act.frame_range[1]))
        frames = sorted(set(list(range(f0, f1 + 1, 2)) + [f1]))
        for f in frames:
            bpy.context.scene.frame_set(f)
            pb_uh = ual_rig.pose.bones.get("DEF-hips")
            pb_th = tgt_rig.pose.bones.get("DEF-hips")
            if pb_uh and pb_th:
                cur_uh_w = mw_ual @ pb_uh.head
                delta_w = (cur_uh_w - ual_hips_rest) * hips_scale
                tgt_head_w = tgt_hips_rest + delta_w
                bone_rest_m = tgt_rig.data.bones["DEF-hips"].matrix_local
                pb_th.location = bone_rest_m.inverted() @ (mw_tgt.inverted() @ tgt_head_w)
                pb_th.keyframe_insert(data_path="location", frame=f)

            cur_tgt_w = {}
            root_b = tgt_rig.data.bones.get("root")
            if root_b:
                cur_tgt_w["root"] = tgt_rest_w["root"]

            for bname in BONE_ORDER:
                pb_u = ual_rig.pose.bones.get(bname)
                pb_t = tgt_rig.pose.bones.get(bname)
                if not pb_u or not pb_t or bname not in rest_delta:
                    continue
                q_u_w = (mw_ual @ pb_u.matrix).to_quaternion()
                q_t_w = (q_u_w @ rest_delta[bname]).normalized()
                parent_b = tgt_rig.data.bones[bname].parent
                if parent_b:
                    q_parent_w = cur_tgt_w.get(parent_b.name, tgt_rest_w[parent_b.name])
                    q_base_w = q_parent_w @ q_local_rest[bname]
                else:
                    q_base_w = q_local_rest[bname]
                pb_t.rotation_quaternion = (q_base_w.inverted() @ q_t_w).normalized()
                cur_tgt_w[bname] = q_t_w
                pb_t.keyframe_insert(data_path="rotation_quaternion", frame=f)
        baked_actions.append(new_act)

    tgt_rig.animation_data.action = None
    bpy.data.objects.remove(ual_rig, do_unlink=True)
    for act in list(bpy.data.actions):
        if act not in baked_actions:
            bpy.data.actions.remove(act, do_unlink=True)
    for act in sorted(baked_actions, key=lambda a: a.name):
        tr = tgt_rig.animation_data.nla_tracks.new()
        tr.name = act.name
        st = tr.strips.new(act.name, int(act.frame_range[0]), act)
        st.name = act.name
    print(f"[BAKED ACTIONS] {len(baked_actions)} clips onto {tgt_rig.name}", flush=True)


def normalize_rig_and_meshes_height(meshes, rig, target_height: float):
    """Scale rig bones and mesh vertices uniformly on Identity transforms so clothes/hair/skeleton stay 100% locked."""
    all_objs = [o for o in meshes if o is not None]
    bpy.ops.object.select_all(action="DESELECT")
    rig.select_set(True)
    bpy.context.view_layer.objects.active = rig
    bpy.ops.object.transform_apply(location=True, rotation=True, scale=True)
    for o in all_objs:
        mw_o = o.matrix_world.copy()
        o.parent = None
        o.matrix_world = mw_o
        bpy.ops.object.select_all(action="DESELECT")
        o.select_set(True)
        bpy.context.view_layer.objects.active = o
        bpy.ops.object.transform_apply(location=True, rotation=True, scale=True)

    all_zs = [v.co.z for o in all_objs for v in o.data.vertices]
    min_z = min(all_zs)
    max_z = max(all_zs)
    sf = target_height / max(0.5, max_z - min_z)

    for o in all_objs:
        for v in o.data.vertices:
            v.co = Vector((v.co.x * sf, v.co.y * sf, (v.co.z - min_z) * sf))
        o.data.update()

    bpy.context.view_layer.objects.active = rig
    bpy.ops.object.mode_set(mode="EDIT")
    for eb in rig.data.edit_bones:
        eb.head = Vector((eb.head.x * sf, eb.head.y * sf, (eb.head.z - min_z) * sf))
        eb.tail = Vector((eb.tail.x * sf, eb.tail.y * sf, (eb.tail.z - min_z) * sf))
    bpy.ops.object.mode_set(mode="OBJECT")

    for o in all_objs:
        o.parent = rig
        o.matrix_local = Matrix.Identity(4)
        if not any(m.type == "ARMATURE" and m.object == rig for m in o.modifiers):
            am = o.modifiers.new("Armature", "ARMATURE")
            am.object = rig


def extract_armor_and_equipment():
    bpy.ops.wm.open_mainfile(filepath=str(ARMOR_BLEND))
    bpy.ops.object.select_all(action="DESELECT")
    for n in ("Group61487", "Group61487.001"):
        o = bpy.data.objects[n]
        o.select_set(True)
        bpy.context.view_layer.objects.active = o
    bpy.ops.object.transform_apply(location=True, rotation=True, scale=True)
    bpy.ops.mesh.separate(type="LOOSE")

    all_m = [o for o in bpy.data.objects if o.type == "MESH"]
    body = max(all_m, key=lambda o: len(o.data.vertices))
    shield = next(o for o in all_m if o != body and len(o.data.vertices) > 700 and min(v.co.x for v in o.data.vertices) > 0.7)
    sword = next(o for o in all_m if len(o.data.vertices) == 339 and min(v.co.x for v in o.data.vertices) < -1.5)
    helm = next(o for o in all_m if len(o.data.vertices) > 400 and min(v.co.z for v in o.data.vertices) > 2.1)
    rivets = [o for o in all_m if o not in (body, shield, sword, helm) and min(v.co.z for v in o.data.vertices) > 2.1]
    undergarb = [o for o in all_m if o not in (body, shield, sword, helm) and o not in rivets]

    if rivets:
        bpy.ops.object.select_all(action="DESELECT")
        for r in rivets:
            r.select_set(True)
        helm.select_set(True)
        bpy.context.view_layer.objects.active = helm
        bpy.ops.object.join()
    if undergarb:
        bpy.ops.object.select_all(action="DESELECT")
        for u in undergarb:
            u.select_set(True)
        body.select_set(True)
        bpy.context.view_layer.objects.active = body
        bpy.ops.object.join()

    a_diff = opt_img(TEX_SHARED / "armor_armor_default_color_png.png", "armor_diff_1k", 1024, False)
    a_nrm = opt_img(TEX_SHARED / "armor_armor_default_nmap_png.png", "armor_nrm_1k", 1024, False)
    a_orm = pack_orm_img("armor_orm_1k", TEX_SHARED / "armor_armor_default_rough_png.png", TEX_SHARED / "armor_armor_default_metalness_png.png", 1024)

    body.name = "ArmorBodySrc"
    helm.name = "ArmorHelmSrc"
    stage_blend = ROOT / "assets_work" / "armor_split_stage.blend"

    s = 1.825 / (3.16 - (-2.39))
    for part in (body, helm, sword, shield):
        part.scale = (s, s, s)
        part.location = (0.0, -0.02, 2.39 * s)
    bpy.ops.object.select_all(action="DESELECT")
    for part in (body, helm, sword, shield):
        part.select_set(True)
    bpy.context.view_layer.objects.active = body
    bpy.ops.object.transform_apply(location=True, rotation=True, scale=True)

    # Trim ONLY the inner head-column coif inside ArmorBodySrc (including spiky ear-edge gorget shards up to r<0.125)
    bbm = bmesh.new()
    bbm.from_mesh(body.data)
    hood_del = [
        v for v in bbm.verts
        if (v.co.z > 1.576 and math.hypot(v.co.x, v.co.y + 0.02) < 0.126)
        or (v.co.z > 1.560 and v.co.y < -0.030 and abs(v.co.x) < 0.115)
    ]
    bmesh.ops.delete(bbm, geom=hood_del, context="VERTS")
    bbm.to_mesh(body.data)
    bbm.free()

    # Scale ArmorHelmSrc comfortably outside full human skull + hair so face/hair never clips through steel
    helm_piv = Vector((0.0, -0.02, 1.58))
    for v in helm.data.vertices:
        rel = v.co - helm_piv
        v.co = helm_piv + Vector((rel.x * 1.22, rel.y * 1.26 - 0.015, rel.z * 1.16 + 0.015))
    helm.data.update()

    sw_mat = make_pbr_mat("ArmorSwordMat", a_diff, a_nrm, orm_path=a_orm)
    bpy.ops.object.select_all(action="DESELECT")
    sword.select_set(True)
    bpy.context.view_layer.objects.active = sword
    sword.data.materials.clear()
    sword.data.materials.append(sw_mat)
    sw_pts = [v.co.copy() for v in sword.data.vertices]
    hilt_c = Vector((sum(p.x for p in sw_pts)/len(sw_pts), max(p.y for p in sw_pts) - 0.14, sum(p.z for p in sw_pts)/len(sw_pts)))
    for v in sword.data.vertices:
        v.co -= hilt_c
        v.co = Vector((v.co.x, -v.co.z, -v.co.y))
    bpy.ops.export_scene.gltf(filepath=str(OUT_EQUIP_DIR / "knight_longsword.glb"), export_format="GLB", use_selection=True)

    bpy.ops.object.select_all(action="DESELECT")
    shield.select_set(True)
    bpy.context.view_layer.objects.active = shield
    shield.data.materials.clear()
    shield.data.materials.append(sw_mat)
    sh_pts = [v.co.copy() for v in shield.data.vertices]
    sh_c = sum(sh_pts, Vector()) / len(sh_pts)
    for v in shield.data.vertices:
        v.co -= sh_c
    bpy.ops.export_scene.gltf(filepath=str(OUT_EQUIP_DIR / "knight_heater_shield.glb"), export_format="GLB", use_selection=True)

    bpy.data.objects.remove(sword, do_unlink=True)
    bpy.data.objects.remove(shield, do_unlink=True)
    bpy.ops.wm.save_as_mainfile(filepath=str(stage_blend))
    return stage_blend, a_diff, a_nrm, a_orm


def export_rigged_glb(rig, meshes, out_path: pathlib.Path):
    keep = {rig} | {m for m in meshes if m}
    for o in list(bpy.data.objects):
        if o not in keep:
            bpy.data.objects.remove(o, do_unlink=True)
    bpy.ops.object.select_all(action="DESELECT")
    rig.select_set(True)
    for m in meshes:
        if m:
            m.select_set(True)
    bpy.context.view_layer.objects.active = rig
    bpy.ops.export_scene.gltf(
        filepath=str(out_path),
        export_format="GLB",
        use_selection=True,
        export_apply=False,
        export_animations=True,
        export_nla_strips=True,
        export_image_format="AUTO",
    )
    print(f"[EXPORTED GLB] {out_path.name} ({out_path.stat().st_size // 1024} KB)", flush=True)


def build_princess_lyra():
    print("=== BUILDING Princess.glb ===", flush=True)
    bpy.ops.wm.read_factory_settings(use_empty=True)
    bpy.ops.preferences.addon_enable(module="bl_ext.user_default.mpfb")
    bpy.ops.import_scene.gltf(filepath=str(UAL_PATH))
    ual_rig = next(o for o in bpy.data.objects if o.type == "ARMATURE")
    ual_rig.name = "UAL_SourceRig"
    for o in list(bpy.data.objects):
        if o.type == "MESH":
            bpy.data.objects.remove(o, do_unlink=True)

    from bl_ext.user_default.mpfb.services.humanservice import HumanService
    from bl_ext.user_default.mpfb.services.targetservice import TargetService

    d = TargetService.get_default_macro_info_dict()
    d["gender"] = 0.0
    d["age"] = 0.42
    d["muscle"] = 0.30
    d["weight"] = 0.36
    d["height"] = 0.45
    h = HumanService.create_human(mask_helpers=True, detailed_helpers=True, extra_vertex_groups=True, feet_on_ground=True, scale=0.1, macro_detail_dict=d)
    ge_rig = HumanService.add_builtin_rig(h, "game_engine", import_weights=True)

    skin_diff = opt_img(ROOT / "assets_source/candidates/mh/skin_1125/young_lightskinned_female_diffuse4.png", "princess_skin_1k", 1024, False)
    eye_diff = opt_img(TEX_SHARED / "mh_f_brown_eye_png.png", "princess_eye_512", 512, False)
    dress_diff = opt_img(ROOT / "assets_source/candidates/mh/1379_Medieval_Dress__non-hist/medievaldress.png", "princess_dress_royal_1k", 1024, False, tint_rgb=(0.88, 0.85, 0.82), saturation=0.95)
    dress_nrm = opt_img(ROOT / "assets_source/candidates/mh/1379_Medieval_Dress__non-hist/medievaldress_norm.png", "princess_dress_nrm_1k", 1024, False)
    hair_diff = opt_img(ROOT / "assets_source/candidates/mh/1471_O4saken_long01/o4saken_long01.png", "princess_hair_1k", 1024, True, tint_rgb=(0.55, 0.38, 0.25))
    hair_nrm = opt_img(ROOT / "assets_source/candidates/mh/1471_O4saken_long01/o4saken_long01_nrm.png", "princess_hair_nrm_512", 512, False)
    boots_diff = opt_img(ROOT / "assets_source/candidates/mh/1381_Medieval_Boots__non-hist/medievalboots.png", "princess_boots_512", 512, False)

    h.data.materials.clear()
    h.data.materials.append(make_pbr_mat("PrincessSkinMat", diff_path=skin_diff, roughness=0.50))

    dress = HumanService.add_mhclo_asset(str(ROOT / "assets_source/candidates/mh/1379_Medieval_Dress__non-hist/medievaldress.mhclo"), h, asset_type="Clothes", subdiv_levels=0, material_type="NONE", set_up_rigging=True, interpolate_weights=True, import_subrig=False, import_weights=True)
    decimate_obj(dress, 0.65)
    dress.data.materials.clear()
    dress.data.materials.append(make_pbr_mat("PrincessDressMat", diff_path=dress_diff, norm_path=dress_nrm, roughness=0.78, double_sided=True))

    crown = HumanService.add_mhclo_asset(str(ROOT / "assets_source/candidates/mh/1383_brass_circlet_crown/brass_circlet_crown.mhclo"), h, asset_type="Clothes", subdiv_levels=0, material_type="NONE", set_up_rigging=True, interpolate_weights=True, import_subrig=False, import_weights=True)
    decimate_obj(crown, 0.55)
    crown.data.materials.clear()
    crown.data.materials.append(make_pbr_mat("PrincessCrownMat", base_color=(0.86, 0.66, 0.24, 1.0), metallic=0.92, roughness=0.26, double_sided=True))

    hair = HumanService.add_mhclo_asset(str(ROOT / "assets_source/candidates/mh/1471_O4saken_long01/o4saken_long01.mhclo"), h, asset_type="Hair", subdiv_levels=0, material_type="NONE", set_up_rigging=True, interpolate_weights=True, import_subrig=False, import_weights=True)
    decimate_obj(hair, 0.72)
    hair.data.materials.clear()
    hair.data.materials.append(make_pbr_mat("PrincessHairMat", diff_path=hair_diff, roughness=0.68, alpha_scissor=True, double_sided=True))

    boots = HumanService.add_mhclo_asset(str(ROOT / "assets_source/candidates/mh/1381_Medieval_Boots__non-hist/medievalboots.mhclo"), h, asset_type="Clothes", subdiv_levels=0, material_type="NONE", set_up_rigging=True, interpolate_weights=True, import_subrig=False, import_weights=True)
    decimate_obj(boots, 0.55)
    boots.data.materials.clear()
    boots.data.materials.append(make_pbr_mat("PrincessBootsMat", diff_path=boots_diff, roughness=0.58))

    # Bake macro shape keys, THEN fit eyes/brows/lashes BEFORE applying MASK modifiers that delete helper-*-eye!
    bake_shape_keys(h)
    hmw = hair.matrix_world
    eye_pts = [h.matrix_world @ v.co for v in h.data.vertices if any(g.group == h.vertex_groups["helper-l-eye"].index and g.weight > 0.5 for g in v.groups)]
    eye_z = (sum(p.z for p in eye_pts) / len(eye_pts)) if eye_pts else 1.40
    # Tuck front horizontal forehead bang card cleanly upward behind gold circlet crown so brow/eyebrows stay crystal clear
    hb_m = bmesh.new()
    hb_m.from_mesh(hair.data)
    for bv in hb_m.verts:
        wp = hmw @ bv.co
        if wp.y < -0.045 and abs(wp.x) < 0.068 and wp.z > (eye_z + 0.005) and wp.z < (eye_z + 0.095):
            side = 1.0 if wp.x >= 0.0 else -1.0
            wp.x += side * (0.068 - abs(wp.x)) * 0.55
            wp.z += 0.042
            wp.y += 0.018
            bv.co = hmw.inverted() @ wp
    hb_m.to_mesh(hair.data)
    hb_m.free()

    face_objs = snap_face_features_from_daniel(h, ge_rig, eye_diff, include_hair=False, is_female=True)

    for m in list(h.modifiers):
        if m.type == "MASK":
            if m.vertex_group == "body":
                bpy.context.view_layer.objects.active = h
                bpy.ops.object.modifier_apply(modifier=m.name)
            else:
                h.modifiers.remove(m)

    # Trim torso/pelvis/legs strictly inside medievaldress so zero body skin clips dress front or back during runs!
    pelvis_z = (ge_rig.matrix_world @ ge_rig.data.bones["pelvis"].head_local).z
    chest_z = (ge_rig.matrix_world @ ge_rig.data.bones["spine_03"].head_local).z
    hide_groups = {"pelvis", "spine_01", "spine_02", "thigh_l", "thigh_r", "calf_l", "calf_r", "foot_l", "foot_r"}
    hide_idx = {h.vertex_groups[g].index for g in hide_groups if g in h.vertex_groups}
    arm_idx = {h.vertex_groups[g].index for g in ("clavicle_l", "clavicle_r", "upperarm_l", "upperarm_r", "lowerarm_l", "lowerarm_r", "hand_l", "hand_r") if g in h.vertex_groups}
    bm = bmesh.new()
    bm.from_mesh(h.data)
    del_verts = [
        v for v in bm.verts
        if any(g.group in hide_idx and g.weight > 0.35 for g in h.data.vertices[v.index].groups)
        and not any(g.group in arm_idx and g.weight > 0.15 for g in h.data.vertices[v.index].groups)
        and (h.matrix_world @ v.co).z < (chest_z + 0.04)
    ]
    bmesh.ops.delete(bm, geom=del_verts, context="VERTS")
    bm.to_mesh(h.data)
    bm.free()

    meshes = [h] + face_objs + [dress, crown, hair, boots]
    normalize_rig_and_meshes_height(meshes, ge_rig, target_height=1.70)
    ge_rig.name = "Rig"
    rename_ge_bones_and_vgroups_to_ual(meshes, ge_rig)
    bake_ual_actions_onto_apose_rig(ual_rig, ge_rig, ACTIONS_NPC)
    export_rigged_glb(ge_rig, meshes, OUT_CHAR_DIR / "Princess.glb")
    return OUT_CHAR_DIR / "Princess.glb"


def build_hero_knight(stage_blend: pathlib.Path, a_diff, a_nrm, a_orm, guard_variant=False):
    out_name = "RoyalGuard.glb" if guard_variant else "HeroKnight.glb"
    print(f"=== BUILDING {out_name} ===", flush=True)
    bpy.ops.wm.read_factory_settings(use_empty=True)
    bpy.ops.preferences.addon_enable(module="bl_ext.user_default.mpfb")
    bpy.ops.import_scene.gltf(filepath=str(UAL_PATH))
    ual_rig = next(o for o in bpy.data.objects if o.type == "ARMATURE")
    ual_rig.name = "UAL_SourceRig"
    for o in list(bpy.data.objects):
        if o.type == "MESH":
            bpy.data.objects.remove(o, do_unlink=True)

    from bl_ext.user_default.mpfb.services.humanservice import HumanService
    from bl_ext.user_default.mpfb.services.targetservice import TargetService

    d = TargetService.get_default_macro_info_dict()
    d["gender"] = 1.0
    d["age"] = 0.54
    d["muscle"] = 0.70
    d["weight"] = 0.50
    d["height"] = 0.58
    h = HumanService.create_human(mask_helpers=True, detailed_helpers=True, extra_vertex_groups=True, feet_on_ground=True, scale=0.1, macro_detail_dict=d)
    ge_rig = HumanService.add_builtin_rig(h, "game_engine", import_weights=True)

    skin_diff = opt_img(TEX_SHARED / "mh_m_Jartur_mid_old_Slavic_Male_with_Genitals.png", "male_skin_1k", 1024, False)
    skin_nrm = opt_img(TEX_SHARED / "mh_m_skin_male_african_middleage_NRM.png", "male_skin_nrm_512", 512, False)
    eye_diff = opt_img(TEX_SHARED / "mh_m_eye_color.png", "male_eye_512", 512, False)
    if guard_variant:
        cape_diff = opt_img(ROOT / "assets_source/candidates/ambientcg/Fabric081C/Fabric081C_1K-JPG_Color.jpg", "guard_cape_blue_1k", 1024, False, tint_rgb=(0.06, 0.14, 0.42), saturation=1.20)
    else:
        cape_diff = opt_img(ROOT / "assets_source/candidates/ambientcg/Fabric081C/Fabric081C_1K-JPG_Color.jpg", "knight_cape_crimson_1k", 1024, False, tint_rgb=(0.56, 0.035, 0.030), saturation=1.20)
    cape_nrm = opt_img(ROOT / "assets_source/candidates/ambientcg/Fabric081C/Fabric081C_1K-JPG_NormalGL.jpg", "knight_cape_nrm_512", 512, False)

    h.data.materials.clear()
    h.data.materials.append(make_pbr_mat("KnightSkinMat", diff_path=skin_diff, norm_path=skin_nrm, roughness=0.56))

    cape = HumanService.add_mhclo_asset(str(ROOT / "assets_source/candidates/mh/2406_Hero_cape_3/hero_cape_3.mhclo"), h, asset_type="Clothes", subdiv_levels=0, material_type="NONE", set_up_rigging=True, interpolate_weights=True, import_subrig=False, import_weights=True)
    decimate_obj(cape, 0.36)
    cape.data.materials.clear()
    cape.data.materials.append(make_pbr_mat("KnightCapeMat", diff_path=cape_diff, norm_path=cape_nrm, roughness=0.88, double_sided=True))

    # Bake male shape keys & snap facial features BEFORE applying MASK modifiers!
    bake_shape_keys(h)
    face_objs = snap_face_features_from_daniel(h, ge_rig, eye_diff, include_hair=(not guard_variant), hair_tint=(0.016, 0.009, 0.005), is_female=False)

    for m in list(h.modifiers):
        if m.type == "MASK":
            if m.vertex_group == "body":
                bpy.context.view_layer.objects.active = h
                bpy.ops.object.modifier_apply(modifier=m.name)
            else:
                h.modifiers.remove(m)

    # Normalize human + face_objs + cape + ge_rig FIRST to 1.825m to match ArmorBodySrc exact size!
    pre_meshes = [h] + face_objs + [cape]
    normalize_rig_and_meshes_height(pre_meshes, ge_rig, target_height=1.825)

    # Pose ge_rig arms slightly up (~17 deg) so ge_rig sits cleanly inside ArmorBodySrc arms (-31 deg A-pose)
    bpy.context.view_layer.objects.active = ge_rig
    bpy.ops.object.mode_set(mode="POSE")
    for side in ("l", "r"):
        sign = 1.0 if side == "l" else -1.0
        ua = ge_rig.pose.bones[f"upperarm_{side}"]
        ua.rotation_mode = "XYZ"
        ua.rotation_euler = Euler((0.0, 0.0, math.radians(-17.0 * sign)), "XYZ")
        la = ge_rig.pose.bones[f"lowerarm_{side}"]
        la.rotation_mode = "XYZ"
        la.rotation_euler = Euler((math.radians(18.0), 0.0, 0.0), "XYZ")
        th = ge_rig.pose.bones[f"thigh_{side}"]
        th.rotation_mode = "XYZ"
        th.rotation_euler = Euler((0.0, math.radians(-4.0 * sign), 0.0), "XYZ")
    bpy.ops.object.mode_set(mode="OBJECT")
    bpy.context.view_layer.update()

    # Apply posed A-pose onto pre_meshes + Apply Selected as Rest Pose on ge_rig
    for o in pre_meshes:
        bpy.ops.object.select_all(action="DESELECT")
        o.select_set(True)
        bpy.context.view_layer.objects.active = o
        for m in list(o.modifiers):
            if m.type == "ARMATURE":
                bpy.ops.object.modifier_apply(modifier=m.name)
    bpy.ops.object.select_all(action="DESELECT")
    ge_rig.select_set(True)
    bpy.context.view_layer.objects.active = ge_rig
    bpy.ops.object.mode_set(mode="POSE")
    bpy.ops.pose.armature_apply()
    bpy.ops.object.mode_set(mode="OBJECT")
    for o in pre_meshes:
        am = o.modifiers.new("Armature", "ARMATURE")
        am.object = ge_rig

    # Append ArmorBodySrc and ArmorHelmSrc
    with bpy.data.libraries.load(str(stage_blend), link=False) as (data_from, data_to):
        data_to.objects = ["ArmorBodySrc", "ArmorHelmSrc"]
    armor_body = bpy.data.objects["ArmorBodySrc"]
    armor_helm = bpy.data.objects["ArmorHelmSrc"]
    for ap in (armor_body, armor_helm):
        if ap.name not in bpy.context.scene.collection.objects:
            bpy.context.scene.collection.objects.link(ap)

    if guard_variant:
        gd_diff = opt_img(TEX_SHARED / "armor_armor_default_color_png.png", "guard_armor_diff_1k", 1024, False, tint_rgb=(1.15, 1.15, 1.18), saturation=0.45)
        arm_mat = make_pbr_mat("GuardArmorMat", gd_diff, a_nrm, orm_path=a_orm)
    else:
        arm_mat = make_pbr_mat("HeroArmorMat", a_diff, a_nrm, orm_path=a_orm)

    armor_body.data.materials.clear()
    armor_body.data.materials.append(arm_mat)
    armor_helm.data.materials.clear()
    armor_helm.data.materials.append(arm_mat)
    armor_body.name = "HeroPlateArmor"
    armor_helm.name = "KnightHelmet"

    # Shape cape collar smoothly BEHIND shoulder pauldrons & backplate (y_max=0.252) so zero steel pokes through!
    neck_z = (ge_rig.matrix_world @ ge_rig.data.bones["neck_01"].head_local).z
    neck_y = (ge_rig.matrix_world @ ge_rig.data.bones["neck_01"].head_local).y
    cbm = bmesh.new()
    cbm.from_mesh(cape.data)
    front_flap = [v for v in cbm.verts if v.co.y < (neck_y - 0.010)]
    bmesh.ops.delete(cbm, geom=front_flap, context="VERTS")
    for v in cbm.verts:
        if v.co.z > (neck_z - 0.05):
            v.co.z = min(v.co.z, neck_z - 0.035)
            v.co.y = max(v.co.y, 0.225)
        elif v.co.z > 1.25:
            v.co.y = max(v.co.y, 0.258)
        else:
            v.co.y = max(v.co.y, 0.210)
    cbm.to_mesh(cape.data)
    cbm.free()

    # Dark leather collar liner sitting cleanly INSIDE outer armor ring & BELOW full neck skin
    liner_mesh = bpy.data.meshes.new("KnightCollarLinerMesh")
    lbm = bmesh.new()
    for ring_idx, (rz, rr) in enumerate([(neck_z - 0.090, 0.095), (neck_z - 0.055, 0.074), (neck_z - 0.025, 0.052), (neck_z - 0.005, 0.042)]):
        for seg in range(18):
            ang = 2.0 * math.pi * seg / 18.0
            lbm.verts.new((math.cos(ang) * rr, math.sin(ang) * rr * 0.88 + neck_y, rz))
    lbm.verts.ensure_lookup_table()
    for r in range(3):
        for s in range(18):
            sn = (s + 1) % 18
            lbm.faces.new((lbm.verts[r*18+s], lbm.verts[r*18+sn], lbm.verts[(r+1)*18+sn], lbm.verts[(r+1)*18+s]))
    for f in lbm.faces:
        f.smooth = True
    lbm.to_mesh(liner_mesh)
    lbm.free()
    collar_liner = bpy.data.objects.new("KnightCollarLiner", liner_mesh)
    bpy.context.scene.collection.objects.link(collar_liner)
    collar_liner.data.materials.append(make_pbr_mat("KnightCollarLinerMat", base_color=(0.010, 0.009, 0.009, 1.0), metallic=0.0, roughness=0.90, double_sided=True))
    transfer_weights_kdtree(h, collar_liner, ge_rig, k=4, exclude_groups={"head"})

    # Transfer anatomical weights cleanly onto HeroPlateArmor (with torso/arm boundary guard!) + Cape (torso-only so arm swings never snag cape!)
    transfer_weights_kdtree(h, armor_body, ge_rig, k=10, exclude_groups={"head"}, max_neck_weight=0.20, isolate_limbs=True)
    transfer_weights_kdtree(h, cape, ge_rig, k=6, exclude_groups={"head", "neck_01", "clavicle_l", "clavicle_r", "upperarm_l", "upperarm_r", "lowerarm_l", "lowerarm_r", "hand_l", "hand_r"})

    # Parent & weight Helmet strictly 100% to 'head'
    armor_helm.vertex_groups.clear()
    armor_helm.vertex_groups.new(name="head").add(list(range(len(armor_helm.data.vertices))), 1.0, "REPLACE")
    armor_helm.parent = ge_rig
    armor_helm.matrix_local = Matrix.Identity(4)
    hm = armor_helm.modifiers.new("Armature", "ARMATURE")
    hm.object = ge_rig

    # Keep FULL head/jaw/chin/neck down inside leather collar liner (zero sawtooth boundary at neck_z!)
    head_idx = h.vertex_groups["head"].index
    neck_idx = h.vertex_groups["neck_01"].index
    bm = bmesh.new()
    bm.from_mesh(h.data)
    del_v = []
    for v in bm.verts:
        gs = {g.group: g.weight for g in h.data.vertices[v.index].groups}
        hw = gs.get(head_idx, 0.0)
        nw = gs.get(neck_idx, 0.0)
        if hw > 0.08 or v.co.z >= (neck_z - 0.010):
            continue
        if (hw + nw) < 0.08 or v.co.z < (neck_z - 0.055):
            del_v.append(v)
    bmesh.ops.delete(bm, geom=del_v, context="VERTS")
    for v in bm.verts:
        if v.co.z < (neck_z - 0.020):
            r = math.hypot(v.co.x, v.co.y - neck_y)
            if r > 0.044:
                sc = 0.044 / r
                v.co.x *= sc
                v.co.y = neck_y + (v.co.y - neck_y) * sc
    bm.to_mesh(h.data)
    bm.free()

    meshes = [h] + face_objs + [cape, collar_liner, armor_body, armor_helm]
    ge_rig.name = "Rig"
    rename_ge_bones_and_vgroups_to_ual(meshes, ge_rig)
    bake_ual_actions_onto_apose_rig(ual_rig, ge_rig, ACTIONS_GUARD if guard_variant else ACTIONS_HERO)
    export_rigged_glb(ge_rig, meshes, OUT_CHAR_DIR / out_name)
    return OUT_CHAR_DIR / out_name


def render_turnaround(glb_path: pathlib.Path, label: str):
    bpy.ops.wm.read_factory_settings(use_empty=True)
    bpy.ops.import_scene.gltf(filepath=str(glb_path))
    scene = bpy.context.scene
    world = bpy.data.worlds.new("Studio")
    scene.world = world
    world.use_nodes = True
    world.node_tree.nodes["Background"].inputs[0].default_value = (0.17, 0.19, 0.21, 1.0)
    world.node_tree.nodes["Background"].inputs[1].default_value = 0.9

    def add_light(name, loc, rot_tgt, energy, color):
        ld = bpy.data.lights.new(name, "AREA")
        ld.energy = energy
        ld.color = color
        ld.size = 2.0
        lo = bpy.data.objects.new(name, ld)
        scene.collection.objects.link(lo)
        lo.location = Vector(loc)
        lo.rotation_euler = (Vector(rot_tgt) - Vector(loc)).to_track_quat("-Z", "Y").to_euler()

    add_light("Key", (2.2, -2.5, 2.5), (0, 0, 1.0), 160.0, (1.0, 0.92, 0.80))
    add_light("Fill", (-2.2, -2.0, 1.4), (0, 0, 1.0), 65.0, (0.78, 0.88, 1.0))
    add_light("Rim", (0.2, 2.4, 2.2), (0, 0, 1.2), 140.0, (1.0, 0.88, 0.68))

    cd = bpy.data.cameras.new("Cam")
    co = bpy.data.objects.new("Cam", cd)
    scene.collection.objects.link(co)
    scene.camera = co
    engines = {e.identifier for e in bpy.types.RenderSettings.bl_rna.properties["engine"].enum_items}
    scene.render.engine = "BLENDER_EEVEE_NEXT" if "BLENDER_EEVEE_NEXT" in engines else "BLENDER_EEVEE"
    scene.render.resolution_x = 576
    scene.render.resolution_y = 640

    arm = next((o for o in bpy.data.objects if o.type == "ARMATURE"), None)
    if arm and bpy.data.actions:
        idle = next((a for a in bpy.data.actions if "Idle_Loop" in a.name), bpy.data.actions[0])
        if not arm.animation_data:
            arm.animation_data_create()
        arm.animation_data.action = idle
        scene.frame_set(int(idle.frame_range[0]) + 4)

    views = [
        ("front", (0.55, -2.55, 1.08), (0.0, 0.0, 0.96), "Idle_Loop"),
        ("face", (0.18, -0.72, 1.56), (0.0, 0.0, 1.50), "Idle_Loop"),
        ("back", (-0.85, 2.45, 1.38), (0.0, 0.0, 1.05), "Idle_Loop"),
        ("pose", (1.25, -2.25, 1.12), (0.0, 0.0, 0.96), "Sword_Attack" if "knight" in label or "guard" in label else "Jog_Fwd_Loop"),
    ]
    for tag, loc, tgt, act_key in views:
        if arm and bpy.data.actions:
            act = next((a for a in bpy.data.actions if act_key in a.name), bpy.data.actions[0])
            arm.animation_data.action = act
            mid_f = int(round(0.45 * (act.frame_range[0] + act.frame_range[1])))
            scene.frame_set(mid_f)
        helm = bpy.data.objects.get("KnightHelmet")
        if helm:
            helm.hide_render = (tag == "face")
        co.location = Vector(loc)
        co.rotation_euler = (Vector(tgt) - Vector(loc)).to_track_quat("-Z", "Y").to_euler()
        scene.render.filepath = str(OUT_PREV_DIR / f"{label}_{tag}.png")
        bpy.ops.render.render(write_still=True)

    tris = sum(sum(max(0, len(p.vertices) - 2) for p in o.data.polygons) for o in bpy.data.objects if o.type == "MESH")
    print(f"[PREVIEW] {label}: total_tris={tris} bones={len(arm.data.bones) if arm else 0} actions={len(bpy.data.actions)}", flush=True)


def main():
    stage_blend, a_diff, a_nrm, a_orm = extract_armor_and_equipment()
    only = sys.argv[sys.argv.index("--") + 1:] if "--" in sys.argv else ["knight", "princess", "guard"]
    if "princess" in only:
        p_glb = build_princess_lyra()
        render_turnaround(p_glb, "princess_v2")
    if "knight" in only:
        k_glb = build_hero_knight(stage_blend, a_diff, a_nrm, a_orm, guard_variant=False)
        render_turnaround(k_glb, "knight_v2")
    if "guard" in only:
        g_glb = build_hero_knight(stage_blend, a_diff, a_nrm, a_orm, guard_variant=True)
        render_turnaround(g_glb, "guard_v2")


if __name__ == "__main__":
    main()
