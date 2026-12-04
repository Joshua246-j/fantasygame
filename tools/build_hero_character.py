"""
Build High-Detail Textured Medieval Fantasy Hero Adventurer GLB (game/assets/characters/HeroAdventurer.glb):
- Generates crisp 512x512 PBR diffuse + normal + roughness maps for hammered weathered steel,
  quilted dark gambeson cloth, saddle leather, wolf-pelt fur collar, and tattered olive-charcoal
  cloak with subtle dark crimson ranger crest motif (matching reference images!).
- Keeps realistic CC0 daniel.glb Head/Neck/Eyes/Eyebrows/Hair rigidly skinned to DEF-head/DEF-neck.
- Builds clean non-clipping medieval armor, belt, pouches, boots, articulated gauntlets, and
  draped cloak (narrowed at collar so shoulders never spike or clip through during combat/walk!).
- Exports 24 UAL actions + renders hero_front_idle.png & hero_back_rpg.png using "Idle" & "Sword_Idle".
"""
import math
import os
import random
import sys
import numpy as np

if "--bake-tex" in sys.argv:
    from PIL import Image, ImageDraw, ImageFilter
else:
    import bmesh
    import bpy
    from mathutils import Vector

ROOT = os.path.dirname(os.path.dirname(os.path.abspath(__file__)))
ACG_DIR = os.path.join(ROOT, "assets_source", "ambientcg")
DANIEL_GLB = os.path.join(ROOT, "assets_source", "characters", "innerscene", "daniel.glb")
UAL_GLTF = os.path.join(ROOT, "assets_source", "characters", "ual_godot", "AnimationLibrary_Godot_Standard.gltf")
OUT_GLB = os.path.join(ROOT, "game", "assets", "characters", "HeroAdventurer.glb")
HERO_TEX_DIR = os.path.join(ROOT, "assets_work", "hero_tex")
PREV_DIR = os.path.join(ROOT, "assets_work", "previews")
os.makedirs(os.path.dirname(OUT_GLB), exist_ok=True)
os.makedirs(HERO_TEX_DIR, exist_ok=True)
os.makedirs(PREV_DIR, exist_ok=True)

KEEP_ACTIONS = {
    "A_TPose",
    "Idle_Loop",
    "Walk_Loop",
    "Jog_Fwd_Loop",
    "Sprint_Loop",
    "Jump_Start",
    "Jump_Loop",
    "Jump_Land",
    "Roll",
    "Sword_Idle",
    "Sword_Attack",
    "Punch_Cross",
    "Interact",
    "PickUp_Table",
    "Fixing_Kneeling",
    "Hit_Chest",
    "Death01",
    "Spell_Simple_Enter",
    "Spell_Simple_Idle_Loop",
    "Spell_Simple_Shoot",
    "Swim_Idle_Loop",
    "Swim_Fwd_Loop",
    "Crouch_Idle_Loop",
    "Crouch_Fwd_Loop",
}


def _load_acg_map(asset_id, suffix, size=512, mode="RGB"):
    p = os.path.join(ACG_DIR, asset_id, f"{asset_id}_1K-JPG_{suffix}.jpg")
    if not os.path.exists(p):
        return None
    im = Image.open(p).convert(mode)
    if im.size != (size, size):
        im = im.resize((size, size), Image.Resampling.LANCZOS)
    return np.asarray(im, dtype=np.float32)


def bake_hero_pbr_textures():
    """Bake crisp 512px PNG PBR sets from CC0 AmbientCG scans (Metal055A, Chainmail004, Leather037, Fabric060) + wolf fur."""
    N = 1024
    rng = np.random.default_rng(77)

    def save_png_set(tag, diff_arr, nor_arr, rough_arr):
        Image.fromarray(np.clip(diff_arr, 0, 255).astype(np.uint8), "RGB").save(
            os.path.join(HERO_TEX_DIR, f"{tag}_diff.png"), "PNG", optimize=True
        )
        Image.fromarray(np.clip(nor_arr, 0, 255).astype(np.uint8), "RGB").save(
            os.path.join(HERO_TEX_DIR, f"{tag}_nor.png"), "PNG", optimize=True
        )
        Image.fromarray(np.clip(rough_arr, 0, 255).astype(np.uint8), "L").save(
            os.path.join(HERO_TEX_DIR, f"{tag}_rough.png"), "PNG", optimize=True
        )

    def height_to_nor(height_arr, strength=2.6):
        h_img = Image.fromarray(np.clip(height_arr, 0, 255).astype(np.uint8), "L").filter(ImageFilter.GaussianBlur(0.8))
        hf = np.asarray(h_img, dtype=np.float32) / 255.0
        dy, dx = np.gradient(hf)
        nx, ny, nz = -dx * strength, -dy * strength, np.ones_like(dx)
        ln = np.sqrt(nx * nx + ny * ny + nz * nz)
        return np.stack([nx / ln * 0.5 + 0.5, ny / ln * 0.5 + 0.5, nz / ln * 0.5 + 0.5], axis=-1) * 255.0

    yy, xx = np.mgrid[0:N, 0:N].astype(np.float32)

    # 1. Weathered Dark Gunmetal Knight Iron/Steel (AmbientCG Metal055A heavily darkened & battle-worn)
    m_col = _load_acg_map("Metal055A", "Color", N, "RGB")
    m_nor = _load_acg_map("Metal055A", "NormalGL", N, "RGB")
    m_rgh = _load_acg_map("Metal055A", "Roughness", N, "L")
    if m_col is not None and m_nor is not None and m_rgh is not None:
        steel_d = np.stack([m_col[:, :, 0] * 0.32, m_col[:, :, 1] * 0.33, m_col[:, :, 2] * 0.36], axis=-1)
        save_png_set("steel", steel_d, m_nor, np.clip(m_rgh * 0.85 + 58.0, 92.0, 210.0))
    else:
        hammer = (np.sin(xx * 0.14 + np.cos(yy * 0.11) * 1.4) * np.cos(yy * 0.14) * 0.5 + 0.5) * 32.0
        scratches = rng.normal(0.0, 14.0, (N, N)).astype(np.float32)
        steel_d = np.stack([36.0 + hammer * 0.30, 38.0 + hammer * 0.30, 42.0 + hammer * 0.32], axis=-1)
        save_png_set("steel", steel_d, height_to_nor(128.0 + hammer + scratches), 125.0 + rng.normal(0.0, 16.0, (N, N)))

    # 2. Riveted Chainmail Sleeves / Hauberk (AmbientCG Chainmail004)
    c_col = _load_acg_map("Chainmail004", "Color", N, "RGB")
    c_nor = _load_acg_map("Chainmail004", "NormalGL", N, "RGB")
    c_rgh = _load_acg_map("Chainmail004", "Roughness", N, "L")
    c_opa = _load_acg_map("Chainmail004", "Opacity", N, "L")
    if c_col is not None and c_nor is not None and c_rgh is not None:
        # Darken gaps behind rings using Opacity so opaque chainmail mesh looks deep even without alpha cutout
        ring_ao = np.clip((c_opa if c_opa is not None else np.full((N, N), 255.0)) / 255.0, 0.18, 1.0)[:, :, None]
        mail_d = c_col * 0.72 * ring_ao
        save_png_set("chainmail", mail_d, c_nor, np.clip(c_rgh * 0.95 + 15.0, 55.0, 215.0))

    # 3. Saddle & Baldric Leather (AmbientCG Leather037 warm espresso oil-tanned tint)
    l_col = _load_acg_map("Leather037", "Color", N, "RGB")
    l_nor = _load_acg_map("Leather037", "NormalGL", N, "RGB")
    l_rgh = _load_acg_map("Leather037", "Roughness", N, "L")
    if l_col is not None and l_nor is not None and l_rgh is not None:
        leath_d = np.stack([l_col[:, :, 0] * 0.56 + 10.0, l_col[:, :, 1] * 0.42 + 4.0, l_col[:, :, 2] * 0.32], axis=-1)
        save_png_set("leather", leath_d, l_nor, np.clip(l_rgh * 0.90 + 20.0, 85.0, 225.0))
    else:
        grain = rng.normal(0.0, 22.0, (N, N)).astype(np.float32)
        save_png_set("leather", np.stack([48 + grain * 0.35, 30 + grain * 0.22, 19 + grain * 0.15], axis=-1), height_to_nor(128 + grain), 152 + grain * 0.45)

    # 4. Quilted Dark Gambeson & Heavy Wool Cloak (AmbientCG Fabric060)
    f_col = _load_acg_map("Fabric060", "Color", N, "RGB")
    f_nor = _load_acg_map("Fabric060", "NormalGL", N, "RGB")
    f_rgh = _load_acg_map("Fabric060", "Roughness", N, "L")
    if f_col is None:
        f_col = np.full((N, N, 3), 120.0, dtype=np.float32)
        f_nor = np.dstack([np.full((N, N), 128.0), np.full((N, N), 128.0), np.full((N, N), 255.0)])
        f_rgh = np.full((N, N), 220.0, dtype=np.float32)

    u_q = (xx + yy) * 0.16
    v_q = (xx - yy) * 0.16
    seam = np.minimum(np.abs(np.sin(u_q)), np.abs(np.sin(v_q)))
    puff = np.power(np.clip(seam, 0.0, 1.0), 0.45)
    gamb_d = f_col * (0.16 + 0.10 * puff[:, :, None])
    save_png_set("gambeson", gamb_d, f_nor, np.clip(f_rgh, 185.0, 250.0))

    # Dark Charcoal-Slate Tattered Knight Cape with subtle weathered dark-rust cross & trail-muddy hem (Reference 05)
    cloak_d = np.stack([f_col[:, :, 0] * 0.14, f_col[:, :, 1] * 0.145, f_col[:, :, 2] * 0.155], axis=-1)
    v_band = np.exp(-((xx - N * 0.5) ** 2) / (2.0 * (22.0 ** 2))) * (yy > N * 0.14) * (yy < N * 0.86)
    h_band = np.exp(-((yy - N * 0.36) ** 2) / (2.0 * (20.0 ** 2))) * (xx > N * 0.25) * (xx < N * 0.75)
    crest = np.clip(np.maximum(v_band, h_band), 0.0, 1.0)
    cloak_d[:, :, 0] += crest * 34.0
    cloak_d[:, :, 1] += crest * 9.0
    cloak_d[:, :, 2] += crest * 6.0
    mud = np.clip((yy - N * 0.72) / (N * 0.28), 0.0, 1.0) * 0.52
    cloak_d[:, :, 0] = cloak_d[:, :, 0] * (1.0 - mud) + 22.0 * mud
    cloak_d[:, :, 1] = cloak_d[:, :, 1] * (1.0 - mud) + 18.0 * mud
    cloak_d[:, :, 2] = cloak_d[:, :, 2] * (1.0 - mud) + 14.0 * mud
    save_png_set("cloak", cloak_d, f_nor, np.clip(f_rgh, 195.0, 252.0))

    # 5. Shaggy Dark Wolf-Pelt Fur Mantle Collar (layered coarse dark fur tufts)
    fur_noise = rng.normal(0.0, 28.0, (N // 4, N)).astype(np.float32)
    fur_streaks = np.repeat(fur_noise, 4, axis=0)
    fur_d = np.stack([46.0 + fur_streaks * 0.38, 40.0 + fur_streaks * 0.34, 34.0 + fur_streaks * 0.30], axis=-1)
    save_png_set("fur", fur_d, height_to_nor(128.0 + fur_streaks, 3.2), np.full((N, N), 242.0))


def make_pbr_tex(name, tex_tag, uv_scale=2.0, metallic=0.0, nor_str=0.85):
    mat = bpy.data.materials.new(name)
    mat.use_nodes = True
    nt = mat.node_tree
    nt.nodes.clear()
    out = nt.nodes.new("ShaderNodeOutputMaterial")
    bsdf = nt.nodes.new("ShaderNodeBsdfPrincipled")
    bsdf.inputs["Metallic"].default_value = metallic
    nt.links.new(bsdf.outputs["BSDF"], out.inputs["Surface"])

    tc = nt.nodes.new("ShaderNodeTexCoord")
    mp = nt.nodes.new("ShaderNodeMapping")
    mp.inputs["Scale"].default_value = (uv_scale, uv_scale, uv_scale)
    nt.links.new(tc.outputs["UV"], mp.inputs["Vector"])

    dp = os.path.join(HERO_TEX_DIR, f"{tex_tag}_diff.png")
    np_ = os.path.join(HERO_TEX_DIR, f"{tex_tag}_nor.png")
    rp = os.path.join(HERO_TEX_DIR, f"{tex_tag}_rough.png")
    if os.path.exists(dp):
        td = nt.nodes.new("ShaderNodeTexImage")
        td.image = bpy.data.images.load(dp, check_existing=True)
        td.image.colorspace_settings.name = "sRGB"
        nt.links.new(mp.outputs["Vector"], td.inputs["Vector"])
        nt.links.new(td.outputs["Color"], bsdf.inputs["Base Color"])
    if os.path.exists(np_):
        tn = nt.nodes.new("ShaderNodeTexImage")
        tn.image = bpy.data.images.load(np_, check_existing=True)
        tn.image.colorspace_settings.name = "Non-Color"
        nm = nt.nodes.new("ShaderNodeNormalMap")
        nm.inputs["Strength"].default_value = nor_str
        nt.links.new(mp.outputs["Vector"], tn.inputs["Vector"])
        nt.links.new(tn.outputs["Color"], nm.inputs["Color"])
        nt.links.new(nm.outputs["Normal"], bsdf.inputs["Normal"])
    if os.path.exists(rp):
        tr = nt.nodes.new("ShaderNodeTexImage")
        tr.image = bpy.data.images.load(rp, check_existing=True)
        tr.image.colorspace_settings.name = "Non-Color"
        nt.links.new(mp.outputs["Vector"], tr.inputs["Vector"])
        nt.links.new(tr.outputs["Color"], bsdf.inputs["Roughness"])
    return mat


def make_pbr_flat(name, color, metallic=0.0, roughness=0.75):
    mat = bpy.data.materials.new(name)
    mat.use_nodes = True
    bsdf = mat.node_tree.nodes.get("Principled BSDF")
    bsdf.inputs["Base Color"].default_value = color
    bsdf.inputs["Metallic"].default_value = metallic
    bsdf.inputs["Roughness"].default_value = roughness
    return mat


def apply_all_transforms(objs):
    bpy.ops.object.select_all(action="DESELECT")
    for o in objs:
        o.select_set(True)
    if objs:
        bpy.context.view_layer.objects.active = objs[0]
        bpy.ops.object.transform_apply(location=True, rotation=True, scale=True)


def auto_cube_uv(obj, size=1.0):
    bpy.ops.object.select_all(action="DESELECT")
    obj.select_set(True)
    bpy.context.view_layer.objects.active = obj
    bpy.ops.object.mode_set(mode="EDIT")
    bpy.ops.mesh.select_all(action="SELECT")
    bpy.ops.uv.cube_project(cube_size=size)
    bpy.ops.object.mode_set(mode="OBJECT")
    obj.select_set(False)


def decimate_mesh(obj, ratio):
    if obj.type != "MESH" or not obj.data or ratio >= 0.98:
        return
    mod = obj.modifiers.new("Dec", "DECIMATE")
    mod.ratio = ratio
    bpy.context.view_layer.objects.active = obj
    obj.select_set(True)
    bpy.ops.object.modifier_apply(modifier=mod.name)


def recolor_daniel_head_materials():
    for mat in bpy.data.materials:
        if not mat.use_nodes:
            continue
        nt = mat.node_tree
        bsdf = next((n for n in nt.nodes if n.type == "BSDF_PRINCIPLED"), None)
        if not bsdf:
            continue
        if "eyes" in mat.name.lower():
            for l in list(nt.links):
                if l.to_node == bsdf and l.to_socket.name == "Base Color":
                    nt.links.remove(l)
            bsdf.inputs["Base Color"].default_value = (0.045, 0.04, 0.038, 1.0)
            bsdf.inputs["Roughness"].default_value = 0.22


def prepare_daniel_head(daniel_meshes):
    eye_obj = next((o for o in daniel_meshes if "high-poly" in o.name.lower()), None)
    x_shift = 0.028
    if eye_obj and len(eye_obj.data.vertices) > 0:
        xs = [v.co.x for v in eye_obj.data.vertices]
        x_shift = -0.5 * (min(xs) + max(xs))

    base_obj = next((o for o in daniel_meshes if o.name == "man_body"), None)
    mins_z, maxs_z = 0.002, 1.794
    s_fac = 1.76 / (maxs_z - mins_z)

    for o in daniel_meshes:
        o.location = (x_shift * s_fac, 0.055, -mins_z * s_fac + 0.005)
        o.scale = (s_fac, s_fac, s_fac)
    apply_all_transforms(daniel_meshes)

    if base_obj:
        bm = bmesh.new()
        bm.from_mesh(base_obj.data)
        to_del = [v for v in bm.verts if v.co.z < 1.41]
        if to_del:
            bmesh.ops.delete(bm, geom=to_del, context="VERTS")
        bmesh.ops.recalc_face_normals(bm, faces=bm.faces)
        bm.to_mesh(base_obj.data)
        bm.free()
        base_obj.data.update()


def add_lathe_shell(name, profile_rz, y_scale=0.68, segs=20, y_offset=0.0, mat=None, solidify=0.0):
    bm = bmesh.new()
    rings = []
    for (r, z) in profile_rz:
        ring = []
        for s in range(segs):
            a = (s / float(segs)) * math.tau
            ring.append(bm.verts.new((math.cos(a) * r, math.sin(a) * r * y_scale + y_offset, z)))
        rings.append(ring)
    for i in range(len(rings) - 1):
        for s in range(segs):
            ns = (s + 1) % segs
            f = bm.faces.new((rings[i][s], rings[i][ns], rings[i + 1][ns], rings[i + 1][s]))
            f.smooth = True
    if solidify > 0.0:
        bmesh.ops.solidify(bm, geom=bm.faces[:], thickness=solidify)
    bmesh.ops.recalc_face_normals(bm, faces=bm.faces)
    m = bpy.data.meshes.new(name + "_Mesh")
    bm.to_mesh(m)
    bm.free()
    o = bpy.data.objects.new(name, m)
    bpy.context.scene.collection.objects.link(o)
    if mat:
        o.data.materials.append(mat)
    auto_cube_uv(o, 0.85)
    return o


def build_bone_tube(name, p_start, p_end, r_start, r_end, segs=12, rings_n=4, mat=None, y_stretch=1.0, bone_name=None):
    bm = bmesh.new()
    axis = (p_end - p_start)
    fwd = axis.normalized()
    up = Vector((0, 0, 1)) if abs(fwd.z) < 0.9 else Vector((1, 0, 0))
    ax_u = fwd.cross(up).normalized()
    ax_v = ax_u.cross(fwd).normalized()

    rings = []
    for i in range(rings_n):
        t = i / float(rings_n - 1)
        ctr = p_start.lerp(p_end, t)
        rad = r_start * (1.0 - t) + r_end * t
        ring = []
        for s in range(segs):
            a = (s / float(segs)) * math.tau
            off = ax_u * (math.cos(a) * rad) + ax_v * (math.sin(a) * rad * y_stretch)
            ring.append(bm.verts.new(ctr + off))
        rings.append(ring)
    for i in range(len(rings) - 1):
        for s in range(segs):
            ns = (s + 1) % segs
            f = bm.faces.new((rings[i][s], rings[i][ns], rings[i + 1][ns], rings[i + 1][s]))
            f.smooth = True
    bmesh.ops.contextual_create(bm, geom=rings[0])
    bmesh.ops.contextual_create(bm, geom=rings[-1])
    bmesh.ops.recalc_face_normals(bm, faces=bm.faces)
    m = bpy.data.meshes.new(name + "_M")
    bm.to_mesh(m)
    bm.free()
    o = bpy.data.objects.new(name, m)
    bpy.context.scene.collection.objects.link(o)
    if mat:
        o.data.materials.append(mat)
    auto_cube_uv(o, 0.55)
    if bone_name:
        vg = o.vertex_groups.new(name=bone_name)
        vg.add(range(len(o.data.vertices)), 1.0, "REPLACE")
    return o
    bpy.context.scene.collection.objects.link(o)
    if mat:
        o.data.materials.append(mat)
    auto_cube_uv(o, 0.75)
    return o


def build_medieval_body_and_armor(rig):
    objs = []
    mat_steel = make_pbr_tex("MatHeroSteel", "steel", uv_scale=2.2, metallic=0.84, nor_str=0.85)
    mat_chainmail = make_pbr_tex("MatHeroChainmail", "chainmail", uv_scale=3.8, metallic=0.78, nor_str=1.05)
    mat_trim = make_pbr_flat("MatHeroTrim", (0.52, 0.40, 0.20, 1.0), metallic=0.82, roughness=0.35)
    mat_gambeson = make_pbr_tex("MatHeroGambeson", "gambeson", uv_scale=2.6, metallic=0.0, nor_str=0.95)
    mat_trousers = make_pbr_tex("MatHeroTrousers", "gambeson", uv_scale=3.2, metallic=0.0, nor_str=0.65)
    mat_leather = make_pbr_tex("MatHeroLeather", "leather", uv_scale=2.4, metallic=0.05, nor_str=0.85)
    mat_fur = make_pbr_tex("MatHeroFur", "fur", uv_scale=2.0, metallic=0.0, nor_str=1.05)
    mat_cloak = make_pbr_tex("MatHeroCloak", "cloak", uv_scale=1.0, metallic=0.0, nor_str=0.78)

    # 1. Quilted Medieval Gambeson Inner Torso & War-Skirt
    tunic_prof = [
        (0.212, 0.67), (0.188, 0.79), (0.164, 0.93), (0.150, 1.05),
        (0.170, 1.22), (0.186, 1.38), (0.142, 1.45), (0.070, 1.49),
    ]
    objs.append(add_lathe_shell("HeroTunicSkirt", tunic_prof, y_scale=0.67, segs=22, y_offset=0.015, mat=mat_gambeson, solidify=0.010))

    # 2. Hammered Steel Cuirass + Brass Gorget + Leather Belt
    cuirass_prof = [(0.158, 1.03), (0.168, 1.13), (0.196, 1.27), (0.202, 1.38), (0.150, 1.445)]
    objs.append(add_lathe_shell("HeroCuirass", cuirass_prof, y_scale=0.69, segs=22, y_offset=0.012, mat=mat_steel, solidify=0.012))

    gorget_prof = [(0.134, 1.42), (0.098, 1.485)]
    objs.append(add_lathe_shell("HeroGorget", gorget_prof, y_scale=0.75, segs=18, y_offset=0.014, mat=mat_trim, solidify=0.010))

    belt_prof = [(0.186, 0.93), (0.182, 1.03)]
    objs.append(add_lathe_shell("HeroBelt", belt_prof, y_scale=0.73, segs=20, y_offset=0.012, mat=mat_leather, solidify=0.014))

    # Fitted Brass Belt Buckle Plate & Curved Front Cuirass Baldric Strap (zero rear poke-through!)
    bm_bk = bmesh.new()
    bmesh.ops.create_cube(bm_bk, size=1.0)
    for v in bm_bk.verts:
        v.co.x *= 0.072
        v.co.y *= 0.022
        v.co.z *= 0.056
        v.co += Vector((0.0, -0.128 - (v.co.x * v.co.x) * 0.25, 0.985))
    bmesh.ops.bevel(bm_bk, geom=bm_bk.edges[:], offset=0.008, segments=2, affect='EDGES')
    for f in bm_bk.faces:
        f.smooth = True
    m_bk = bpy.data.meshes.new("HeroBeltBuckle_M")
    bm_bk.to_mesh(m_bk); bm_bk.free()
    o_bk = bpy.data.objects.new("HeroBeltBuckle", m_bk)
    bpy.context.scene.collection.objects.link(o_bk)
    o_bk.data.materials.append(mat_trim)
    auto_cube_uv(o_bk, 0.35)
    vg_bk = o_bk.vertex_groups.new(name="DEF-hips")
    vg_bk.add(range(len(o_bk.data.vertices)), 1.0, "REPLACE")
    objs.append(o_bk)

    # Diagonal Front Chest Baldric hugging cuirass surface cleanly from right shoulder down to left hip
    bm_bd = bmesh.new()
    bd_rows = 12
    bd_cols = 4
    bd_grid = []
    for r in range(bd_rows):
        t = r / float(bd_rows - 1)
        ang = math.radians(-118.0 + t * 56.0)
        z = 1.425 - t * 0.415
        # Sample cuirass radius smoothly at z
        rad_x = 0.198 - abs(t - 0.35) * 0.04
        rad_y = rad_x * 0.70 + 0.020
        cx = 0.145 - t * 0.295
        cy = 0.012 - math.sqrt(max(0.05, 1.0 - min(0.95, (cx / rad_x) ** 2))) * rad_y
        row = []
        for c in range(bd_cols):
            u = (c / float(bd_cols - 1) - 0.5) * 0.052
            row.append(bm_bd.verts.new((cx + u * 0.75, cy, z + u * 0.55)))
        bd_grid.append(row)
    for r in range(bd_rows - 1):
        for c in range(bd_cols - 1):
            f = bm_bd.faces.new((bd_grid[r][c], bd_grid[r][c + 1], bd_grid[r + 1][c + 1], bd_grid[r + 1][c]))
            f.smooth = True
    bmesh.ops.solidify(bm_bd, geom=bm_bd.faces[:], thickness=0.010)
    bmesh.ops.recalc_face_normals(bm_bd, faces=bm_bd.faces)
    m_bd = bpy.data.meshes.new("HeroBaldricFront_M")
    bm_bd.to_mesh(m_bd); bm_bd.free()
    o_bd = bpy.data.objects.new("HeroBaldricFront", m_bd)
    bpy.context.scene.collection.objects.link(o_bd)
    o_bd.data.materials.append(mat_leather)
    auto_cube_uv(o_bd, 0.45)
    vg_s2 = o_bd.vertex_groups.new(name="DEF-spine.002")
    vg_s2.add(range(len(o_bd.data.vertices)), 1.0, "REPLACE")
    objs.append(o_bd)

    # Side Hip Leather Pouches & Armored Tassets
    for s, side in ((1.0, "L"), (-1.0, "R")):
        pouch = build_bone_tube(f"HeroBeltPouch_{side}", Vector((s * 0.175, -0.02, 0.96)), Vector((s * 0.195, -0.01, 0.82)), 0.048, 0.045, segs=8, rings_n=3, mat=mat_leather, y_stretch=0.75)
        vg_p = pouch.vertex_groups.new(name="DEF-hips")
        vg_p.add(range(len(pouch.data.vertices)), 1.0, "REPLACE")
        objs.append(pouch)

    # 3. Limbs Along Exact UAL Rig Joint Coordinates
    for s, side in ((1.0, "L"), (-1.0, "R")):
        def bone_pos(bn):
            b = rig.data.bones[bn]
            return (rig.matrix_world @ b.head_local, rig.matrix_world @ b.tail_local)

        ua_h, ua_t = bone_pos(f"DEF-upper_arm.{side}")
        fa_h, fa_t = bone_pos(f"DEF-forearm.{side}")
        hd_h, hd_t = bone_pos(f"DEF-hand.{side}")
        th_h, th_t = bone_pos(f"DEF-thigh.{side}")
        sh_h, sh_t = bone_pos(f"DEF-shin.{side}")
        ft_h, ft_t = bone_pos(f"DEF-foot.{side}")

        # Bind arm segments explicitly to upper_arm/forearm so armpits NEVER form stretching wings!
        objs.append(build_bone_tube(f"HeroSleeve_{side}", ua_h + Vector((0, 0, -0.015)), ua_t + Vector((s * 0.01, 0, 0)), 0.068, 0.056, mat=mat_chainmail, bone_name=f"DEF-upper_arm.{side}"))
        objs.append(build_bone_tube(f"HeroVambrace_{side}", fa_h - Vector((s * 0.01, 0, 0)), fa_t, 0.056, 0.043, mat=mat_steel, bone_name=f"DEF-forearm.{side}"))

        # Anatomical Armored Gauntlet Hand (metacarpal steel back + leather grip fingers + articulated thumb)
        hand_dir = (hd_t - hd_h).normalized()
        palm = build_bone_tube(f"HeroGauntletPalm_{side}", hd_h - hand_dir * 0.01, hd_h + hand_dir * 0.075, 0.042, 0.036, segs=12, rings_n=4, mat=mat_steel, y_stretch=0.56, bone_name=f"DEF-hand.{side}")
        objs.append(palm)
        digits = []
        for digit in ("f_index", "f_middle", "f_ring", "f_pinky", "thumb"):
            for segment in (1, 2, 3):
                joint = f"DEF-{digit}.{segment:02d}.{side}"
                start, end = bone_pos(joint)
                radius = (0.011 if digit == "thumb" else 0.009) * (1.1 - segment * 0.09)
                digits.append(build_bone_tube(joint, start, end, radius, radius * 0.86,
                    segs=10, rings_n=3, mat=mat_leather, bone_name=joint))
                digits.append(build_bone_tube(joint + "_plate", start.lerp(end, 0.09),
                    start.lerp(end, 0.66), radius * 1.13, radius, segs=10, rings_n=3,
                    mat=mat_steel, bone_name=joint))
        bpy.ops.object.select_all(action="DESELECT")
        for part in digits:
            part.select_set(True)
        bpy.context.view_layer.objects.active = digits[0]
        bpy.ops.object.join()
        digits[0].name = "ArticulatedGauntlet_" + side
        objs.append(digits[0])

        # Natural human-proportioned Articulated Steel Pauldrons (sleek, never giant silver spheres!)
        for tier, (rx, rad, z_lift, m_use) in enumerate([
            (0.205, 0.086, 1.472, mat_steel),
            (0.262, 0.068, 1.444, mat_steel),
        ]):
            bm = bmesh.new()
            bmesh.ops.create_uvsphere(bm, u_segments=14, v_segments=10, radius=1.0)
            for v in bm.verts:
                if v.co.z < -0.12:
                    v.co.z = -0.12
                v.co.x *= rad * 1.12
                v.co.y *= rad * 0.96
                v.co.z *= rad * 0.72
            for f in bm.faces:
                f.smooth = True
            bmesh.ops.recalc_face_normals(bm, faces=bm.faces)
            m = bpy.data.meshes.new(f"HeroPauldron_{side}_{tier}_M")
            bm.to_mesh(m)
            bm.free()
            o_p = bpy.data.objects.new(f"HeroPauldron_{side}_{tier}", m)
            bpy.context.scene.collection.objects.link(o_p)
            o_p.location = (s * rx, 0.055, z_lift)
            o_p.rotation_euler = (0.0, s * math.radians(16.0 + tier * 8.0), 0.0)
            o_p.data.materials.append(m_use)
            apply_all_transforms([o_p])
            auto_cube_uv(o_p, 0.5)
            vg = o_p.vertex_groups.new(name=f"DEF-upper_arm.{side}")
            vg.add(range(len(o_p.data.vertices)), 1.0, "REPLACE")
            objs.append(o_p)

        objs.append(build_bone_tube(f"HeroThigh_{side}", th_h + Vector((0, 0, 0.04)), th_t - Vector((0, 0, 0.015)), 0.095, 0.072, rings_n=5, mat=mat_trousers, bone_name=f"DEF-thigh.{side}"))
        objs.append(build_bone_tube(f"HeroBootShaft_{side}", sh_h + Vector((0, 0, 0.015)), sh_t - Vector((0, 0, 0.02)), 0.076, 0.058, rings_n=5, mat=mat_leather, bone_name=f"DEF-shin.{side}"))

        # Sculpted Domed Steel Knee Poleyn Cup flush over kneecap
        bm_k = bmesh.new()
        bmesh.ops.create_uvsphere(bm_k, u_segments=12, v_segments=8, radius=1.0)
        for v in bm_k.verts:
            if v.co.y > 0.15:
                v.co.y = 0.15
            v.co.x *= 0.058
            v.co.y *= 0.042
            v.co.z *= 0.068
        for f in bm_k.faces:
            f.smooth = True
        bmesh.ops.recalc_face_normals(bm_k, faces=bm_k.faces)
        mk = bpy.data.meshes.new(f"HeroKneePlate_{side}_M")
        bm_k.to_mesh(mk); bm_k.free()
        o_k = bpy.data.objects.new(f"HeroKneePlate_{side}", mk)
        bpy.context.scene.collection.objects.link(o_k)
        o_k.location = sh_h + Vector((0.0, -0.054, 0.012))
        o_k.data.materials.append(mat_steel)
        apply_all_transforms([o_k])
        auto_cube_uv(o_k, 0.4)
        vg_kn = o_k.vertex_groups.new(name=f"DEF-shin.{side}")
        vg_kn.add(range(len(o_k.data.vertices)), 1.0, "REPLACE")
        objs.append(o_k)

        boot_foot = build_bone_tube(f"HeroBootFoot_{side}", ft_h - Vector((0, -0.02, 0.01)), ft_t + Vector((0, 0.04, 0.015)), 0.058, 0.046, segs=12, rings_n=4, mat=mat_leather, y_stretch=0.72)
        vg_b = boot_foot.vertex_groups.new(name=f"DEF-foot.{side}")
        vg_b.add(range(len(boot_foot.data.vertices)), 1.0, "REPLACE")
        objs.append(boot_foot)

    # 4. Sculpted Wolf-Pelt Fur Mantle Collar (covers cloak collar seam cleanly!)
    bm_f = bmesh.new()
    bmesh.ops.create_uvsphere(bm_f, u_segments=24, v_segments=14, radius=1.0)
    rng = random.Random(55)
    for v in bm_f.verts:
        v.co.x *= 0.23
        v.co.y *= 0.155
        v.co.z *= 0.068
        if v.co.y < -0.04:
            v.co.z -= 0.028
        v.co += Vector((0.0, 0.055, 1.472)) + Vector((rng.uniform(-0.012, 0.012), rng.uniform(-0.012, 0.012), rng.uniform(-0.008, 0.008)))
    for f in bm_f.faces:
        f.smooth = True
    bmesh.ops.recalc_face_normals(bm_f, faces=bm_f.faces)
    m_f = bpy.data.meshes.new("HeroFurMantle_M")
    bm_f.to_mesh(m_f)
    bm_f.free()
    o_f = bpy.data.objects.new("HeroFurMantle", m_f)
    bpy.context.scene.collection.objects.link(o_f)
    o_f.data.materials.append(mat_fur)
    auto_cube_uv(o_f, 0.45)
    vg_f = o_f.vertex_groups.new(name="DEF-spine.003")
    vg_f.add(range(len(o_f.data.vertices)), 1.0, "REPLACE")
    objs.append(o_f)

    # 5. Draped Dark Knight Cloak with rich folds & tattered hem (Reference 05-character-and-cinematic-lighting.jpg!)
    bm_c = bmesh.new()
    uv_c = bm_c.loops.layers.uv.new("UVMap")
    cols, rows = 17, 16
    grid = []
    for r in range(rows):
        t = r / float(rows - 1)
        z = 1.45 - t * 1.18
        # Narrow collar tucked under fur shawl, draping naturally over armor & flaring slightly toward tattered hem
        w = 0.155 + pow(t, 0.78) * 0.255
        y_back = 0.172 + t * 0.140 + math.sin(t * 2.8) * 0.022
        row_v = []
        for c in range(cols):
            u = c / float(cols - 1) * 2.0 - 1.0
            x = u * w
            # Rich organic cloth folds & draped shoulder wrap
            fold = math.sin(u * 10.5 + t * 1.4) * (0.010 + t * 0.026) + math.cos(u * 19.0) * (0.004 + t * 0.008)
            y = y_back - (1.0 - t * 0.65) * (u * u) * 0.052 + fold
            # Deep organic tattered hem strips at bottom
            tatter = (abs(math.sin(u * 13.5)) * 0.085 + abs(math.cos(u * 23.0)) * 0.035) if r >= rows - 2 else 0.0
            if r == rows - 2:
                tatter *= 0.45
            tz = z - tatter
            row_v.append((bm_c.verts.new((x, y, tz)), (c / float(cols - 1), 1.0 - t)))
        grid.append(row_v)
    for r in range(rows - 1):
        for c in range(cols - 1):
            v00, uv00 = grid[r][c]
            v01, uv01 = grid[r][c + 1]
            v11, uv11 = grid[r + 1][c + 1]
            v10, uv10 = grid[r + 1][c]
            f = bm_c.faces.new((v00, v01, v11, v10))
            f.smooth = True
            for lp, uv in zip(f.loops, [uv00, uv01, uv11, uv10]):
                lp[uv_c].uv = uv
    bmesh.ops.solidify(bm_c, geom=bm_c.faces[:], thickness=0.008)
    bmesh.ops.recalc_face_normals(bm_c, faces=bm_c.faces)
    m_c = bpy.data.meshes.new("HeroCloak_M")
    bm_c.to_mesh(m_c)
    bm_c.free()
    o_c = bpy.data.objects.new("HeroCloak", m_c)
    bpy.context.scene.collection.objects.link(o_c)
    o_c.data.materials.append(mat_cloak)
    vg_s3 = o_c.vertex_groups.new(name="DEF-spine.003")
    vg_s2 = o_c.vertex_groups.new(name="DEF-spine.002")
    vg_s1 = o_c.vertex_groups.new(name="DEF-spine.001")
    vg_hp = o_c.vertex_groups.new(name="DEF-hips")
    for v in o_c.data.vertices:
        t = max(0.0, min(1.0, (1.445 - v.co.z) / 1.12))
        if t < 0.25:
            vg_s3.add([v.index], 1.0 - t * 2.5, "REPLACE")
            vg_s2.add([v.index], t * 2.5, "REPLACE")
        elif t < 0.58:
            f = (t - 0.25) / 0.33
            vg_s2.add([v.index], 1.0 - f, "REPLACE")
            vg_s1.add([v.index], f, "REPLACE")
        else:
            f = (t - 0.58) / 0.42
            vg_s1.add([v.index], 1.0 - f * 0.75, "REPLACE")
            vg_hp.add([v.index], f * 0.75, "REPLACE")
    objs.append(o_c)
    return objs


def point_seg_dist(p, a, b):
    ab = b - a
    denom = ab.dot(ab)
    if denom < 1e-8:
        return (p - a).length
    t = max(0.0, min(1.0, (p - a).dot(ab) / denom))
    return (p - (a + ab * t)).length


def skin_all_meshes(meshes, rig):
    head_parts = {"high-poly", "eyebrow", "short01"}
    core_bones = [
        "DEF-hips", "DEF-spine.001", "DEF-spine.002", "DEF-spine.003", "DEF-neck", "DEF-head",
        "DEF-upper_arm.L", "DEF-forearm.L", "DEF-hand.L",
        "DEF-upper_arm.R", "DEF-forearm.R", "DEF-hand.R",
        "DEF-thigh.L", "DEF-shin.L", "DEF-foot.L",
        "DEF-thigh.R", "DEF-shin.R", "DEF-foot.R",
    ]
    segs = {bn: (rig.matrix_world @ rig.data.bones[bn].head_local, rig.matrix_world @ rig.data.bones[bn].tail_local) for bn in core_bones}

    for o in meshes:
        if o.type != "MESH" or not o.data:
            continue
        o.parent = rig
        mod = o.modifiers.new("Armature", "ARMATURE")
        mod.object = rig

        if o.vertex_groups:
            continue

        if any(k in o.name.lower() for k in head_parts):
            vg = o.vertex_groups.new(name="DEF-head")
            vg.add(range(len(o.data.vertices)), 1.0, "REPLACE")
            continue

        if o.name == "man_body":
            vg_hd = o.vertex_groups.new(name="DEF-head")
            vg_nk = o.vertex_groups.new(name="DEF-neck")
            vg_s3 = o.vertex_groups.new(name="DEF-spine.003")
            for v in o.data.vertices:
                if v.co.z >= 1.545:
                    vg_hd.add([v.index], 1.0, "REPLACE")
                elif v.co.z >= 1.485:
                    f = (v.co.z - 1.485) / 0.060
                    vg_hd.add([v.index], f, "REPLACE")
                    vg_nk.add([v.index], 1.0 - f, "REPLACE")
                else:
                    f = max(0.0, (v.co.z - 1.41) / 0.075)
                    vg_nk.add([v.index], f, "REPLACE")
                    vg_s3.add([v.index], 1.0 - f, "REPLACE")
            continue

        vgs = {bn: o.vertex_groups.new(name=bn) for bn in core_bones}
        for v in o.data.vertices:
            p = v.co
            if p.z > 1.38 and abs(p.x) > 0.19:
                side = "L" if p.x > 0 else "R"
                cands = [f"DEF-upper_arm.{side}", f"DEF-forearm.{side}", f"DEF-hand.{side}"]
            elif p.z > 0.94:
                cands = ["DEF-hips", "DEF-spine.001", "DEF-spine.002", "DEF-spine.003"]
            else:
                side = "L" if p.x >= 0.0 else "R"
                cands = [f"DEF-thigh.{side}", f"DEF-shin.{side}", f"DEF-foot.{side}", "DEF-hips"]
            weights = [(bn, 1.0 / ((point_seg_dist(p, segs[bn][0], segs[bn][1]) + 0.03) ** 3)) for bn in cands]
            weights.sort(key=lambda it: it[1], reverse=True)
            top = weights[:3]
            tot = sum(w for _, w in top)
            for bn, w in top:
                vgs[bn].add([v.index], w / tot, "REPLACE")


def render_hero_previews(rig):
    scene = bpy.context.scene
    scene.render.engine = "BLENDER_EEVEE"
    scene.render.resolution_x = 960
    scene.render.resolution_y = 640
    scene.render.image_settings.media_type = "IMAGE"
    scene.render.image_settings.file_format = "PNG"

    world = bpy.data.worlds.new("HeroPrevWorld")
    scene.world = world
    world.use_nodes = True
    world.node_tree.nodes["Background"].inputs["Color"].default_value = (0.14, 0.19, 0.17, 1.0)
    world.node_tree.nodes["Background"].inputs["Strength"].default_value = 1.1

    sun_d = bpy.data.lights.new("Sun", "SUN")
    sun_d.energy = 3.4
    sun_d.color = (1.0, 0.89, 0.70)
    sun = bpy.data.objects.new("Sun", sun_d)
    sun.rotation_euler = (math.radians(45), 0.0, math.radians(35))
    scene.collection.objects.link(sun)

    fill_d = bpy.data.lights.new("Fill", "SUN")
    fill_d.energy = 1.4
    fill_d.color = (0.72, 0.86, 1.0)
    fill = bpy.data.objects.new("Fill", fill_d)
    fill.rotation_euler = (math.radians(60), 0.0, math.radians(-140))
    scene.collection.objects.link(fill)

    cam_d = bpy.data.cameras.new("Cam")
    cam = bpy.data.objects.new("Cam", cam_d)
    scene.collection.objects.link(cam)
    scene.camera = cam

    if not rig.animation_data:
        rig.animation_data_create()

    act = bpy.data.actions.get("Idle_Loop") or bpy.data.actions.get("Sword_Idle")
    if act:
        rig.animation_data.action = act
        scene.frame_set(4)
    cam.location = (0.95, -2.55, 1.25)
    cam.rotation_euler = (Vector((0, 0, 0.95)) - cam.location).to_track_quat("-Z", "Y").to_euler()
    scene.render.filepath = os.path.join(PREV_DIR, "hero_front_idle.png")
    bpy.ops.render.render(write_still=True)

    cam.location = (-0.85, 2.35, 1.48)
    cam.rotation_euler = (Vector((0, 0, 1.0)) - cam.location).to_track_quat("-Z", "Y").to_euler()
    scene.render.filepath = os.path.join(PREV_DIR, "hero_back_rpg.png")
    bpy.ops.render.render(write_still=True)

    act_t = bpy.data.actions.get("A_TPose")
    if act_t:
        rig.animation_data.action = act_t
        scene.frame_set(0)
    bpy.data.objects.remove(cam, do_unlink=True)
    bpy.data.objects.remove(sun, do_unlink=True)
    bpy.data.objects.remove(fill, do_unlink=True)


def main():
    if not os.path.exists(os.path.join(HERO_TEX_DIR, "chainmail_diff.png")):
        bake_hero_pbr_textures()
    bpy.ops.wm.read_factory_settings(use_empty=True)
    bpy.ops.import_scene.gltf(filepath=UAL_GLTF)
    rig = bpy.data.objects["Rig"]
    for nm in ("Mannequin", "Icosphere", "Cube", "Camera", "Light"):
        obj = bpy.data.objects.get(nm)
        if obj:
            bpy.data.objects.remove(obj, do_unlink=True)

    for act in list(bpy.data.actions):
        if act.name not in KEEP_ACTIONS:
            bpy.data.actions.remove(act)

    if "--knight" in sys.argv:
        bpy.ops.import_scene.gltf(filepath=os.path.join(ROOT, "assets_source", "mint_cc0", "medieval-knight-helmet.glb"))
        helm = next(obj for obj in bpy.context.selected_objects if obj.type == "MESH")
        helm.name = "RivetedGreatHelm"
        bm = bmesh.new()
        bm.from_mesh(helm.data)
        bmesh.ops.delete(bm, geom=[v for v in bm.verts if v.co.z < -0.73], context="VERTS")
        for vertex in bm.verts:
            vertex.co *= 0.232
            vertex.co += Vector((0.0, 0.016, 1.595))
        for f in bm.faces:
            f.smooth = True
        bm.to_mesh(helm.data)
        bm.free()
        decimate_mesh(helm, 0.18)
        helm.data.materials.clear()
        helm.data.materials.append(make_pbr_tex("MatKnightHelm", "steel", uv_scale=1.8, metallic=0.80, nor_str=0.85))
        helm.vertex_groups.new(name="DEF-head").add(range(len(helm.data.vertices)), 1.0, "REPLACE")
        daniel_meshes = [helm]
    else:
        bpy.ops.import_scene.gltf(filepath=DANIEL_GLB)
        for rm_name in ("man_body.teeth_base", "man_body.eyelashes01", "man_body.male_casualsuit05", "man_body.shoes01"):
            rm = bpy.data.objects.get(rm_name)
            if rm:
                bpy.data.objects.remove(rm, do_unlink=True)

        daniel_meshes = [o for o in bpy.context.scene.objects if o.type == "MESH"]
        ratios = {"base": 0.45, "short01": 0.55, "high-poly": 0.35}
        for o in daniel_meshes:
            for k, r in ratios.items():
                if k in o.name.lower():
                    decimate_mesh(o, r)
                    break
        recolor_daniel_head_materials()
        prepare_daniel_head(daniel_meshes)

    body_armor_objs = build_medieval_body_and_armor(rig)
    skin_all_meshes(daniel_meshes + body_armor_objs, rig)

    for idx, img in enumerate(bpy.data.images):
        if img.size[0] > 1024 or img.size[1] > 1024:
            img.scale(1024, 1024)
        if img.size[0] > 0:
            tmp_p = os.path.join(HERO_TEX_DIR, f"hero_packed_{idx:02d}.png")
            img.filepath_raw = tmp_p
            img.file_format = "PNG"
            try:
                img.save()
                if img.packed_file:
                    img.unpack(method="REMOVE")
                img.filepath = tmp_p
                img.reload()
                img.pack()
            except Exception as e:
                print("HERO TEX SAVE WARN:", img.name, e)

    if "--knight" not in sys.argv:
        render_hero_previews(rig)

    bpy.ops.export_scene.gltf(
        filepath=OUT_GLB.replace("HeroAdventurer", "TrailKnight") if "--knight" in sys.argv else OUT_GLB,
        export_format="GLB",
        export_apply=False,
        export_animations=True,
        export_animation_mode="ACTIONS",
        export_materials="EXPORT",
        export_image_format="AUTO",
        export_jpeg_quality=88,
        export_skins=True,
        use_visible=True,
    )
    print("EXPORTED HERO V4:", OUT_GLB, os.path.getsize(OUT_GLB), "actions:", len(bpy.data.actions))


if __name__ == "__main__":
    if "--bake-tex" in sys.argv:
        bake_hero_pbr_textures()
        print("BAKED HERO TEX TO:", HERO_TEX_DIR)
    else:
        main()
