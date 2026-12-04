"""
Build 5 crisp realistic botanical forest tree species + 3D Grass Tuft Clump in Blender 5.3 for Lumenwood:
- tree_oak_ancient.glb (wide gnarled mossy oak with root flares down to Z=-0.45 & dense layered canopy)
- tree_oak_golden.glb (sunlit autumn/golden forest beech/oak)
- tree_pine_tall.glb (towering conifer with 14 dense downward-draping needle tiers & bark roots)
- tree_pine_medium.glb (mid-height alpine spruce)
- tree_willow_moss.glb (leaning riverbank oak/willow)
- grass_tuft_lush.glb (3 intersecting curved botanical grass-tuft cards for MultiMesh, ~48 tris!)
"""
import math
import os
import random
import bmesh
import bpy
from mathutils import Vector

ROOT = r"d:\PROGRAMING\MY_Portfolio"
TEX_DIR = os.path.join(ROOT, "game", "assets", "textures")
OUT_DIR = os.path.join(ROOT, "game", "assets", "nature")
os.makedirs(OUT_DIR, exist_ok=True)


def make_bark_material(name, bark_id="jolcham_oak_bark_01"):
    mat = bpy.data.materials.new(name)
    mat.use_nodes = True
    nt = mat.node_tree
    nt.nodes.clear()
    out = nt.nodes.new("ShaderNodeOutputMaterial")
    bsdf = nt.nodes.new("ShaderNodeBsdfPrincipled")
    bsdf.inputs["Roughness"].default_value = 0.88
    bsdf.inputs["Metallic"].default_value = 0.0
    nt.links.new(bsdf.outputs["BSDF"], out.inputs["Surface"])

    diff_p = os.path.join(TEX_DIR, f"{bark_id}_diff.jpg")
    nor_p = os.path.join(TEX_DIR, f"{bark_id}_nor.jpg")
    if os.path.exists(diff_p):
        td = nt.nodes.new("ShaderNodeTexImage")
        td.image = bpy.data.images.load(diff_p, check_existing=True)
        td.image.colorspace_settings.name = "sRGB"
        nt.links.new(td.outputs["Color"], bsdf.inputs["Base Color"])
    if os.path.exists(nor_p):
        tn = nt.nodes.new("ShaderNodeTexImage")
        tn.image = bpy.data.images.load(nor_p, check_existing=True)
        tn.image.colorspace_settings.name = "Non-Color"
        nm = nt.nodes.new("ShaderNodeNormalMap")
        nm.inputs["Strength"].default_value = 1.0
        nt.links.new(tn.outputs["Color"], nm.inputs["Color"])
        nt.links.new(nm.outputs["Normal"], bsdf.inputs["Normal"])
    return mat


def make_leaf_material(name, tex_base="leaf_branch_lush"):
    mat = bpy.data.materials.new(name)
    mat.use_nodes = True
    nt = mat.node_tree
    nt.nodes.clear()
    out = nt.nodes.new("ShaderNodeOutputMaterial")
    bsdf = nt.nodes.new("ShaderNodeBsdfPrincipled")
    bsdf.inputs["Roughness"].default_value = 0.70
    bsdf.inputs["Metallic"].default_value = 0.0
    nt.links.new(bsdf.outputs["BSDF"], out.inputs["Surface"])

    tex_p = os.path.join(TEX_DIR, f"{tex_base}.png")
    nor_p = os.path.join(TEX_DIR, f"{tex_base}_nor.png")
    if os.path.exists(tex_p):
        td = nt.nodes.new("ShaderNodeTexImage")
        td.image = bpy.data.images.load(tex_p, check_existing=True)
        td.image.colorspace_settings.name = "sRGB"
        nt.links.new(td.outputs["Color"], bsdf.inputs["Base Color"])
        nt.links.new(td.outputs["Alpha"], bsdf.inputs["Alpha"])
    if os.path.exists(nor_p):
        tn = nt.nodes.new("ShaderNodeTexImage")
        tn.image = bpy.data.images.load(nor_p, check_existing=True)
        tn.image.colorspace_settings.name = "Non-Color"
        nm = nt.nodes.new("ShaderNodeNormalMap")
        nm.inputs["Strength"].default_value = 0.75
        nt.links.new(tn.outputs["Color"], nm.inputs["Color"])
        nt.links.new(nm.outputs["Normal"], bsdf.inputs["Normal"])
    mat.blend_method = "CLIP" if hasattr(mat, "blend_method") else "OPAQUE"
    return mat


def add_branch_tube(bm, uv_layer, points_radii, sides=7, flare_base=0.0):
    rings = []
    cum_len = 0.0
    for idx, (pt, rad) in enumerate(points_radii):
        if idx > 0:
            cum_len += (pt - points_radii[idx - 1][0]).length
        tangent = (points_radii[min(len(points_radii) - 1, idx + 1)][0] - points_radii[max(0, idx - 1)][0]).normalized()
        up = Vector((1, 0, 0)) if abs(tangent.z) > 0.92 else Vector((0, 0, 1))
        side_x = tangent.cross(up).normalized()
        side_y = side_x.cross(tangent).normalized()
        ring = []
        for s in range(sides):
            ang = (s / float(sides)) * math.tau
            root_bump = 1.0 + flare_base * max(0.0, math.cos(ang * 4.0)) * (1.0 if idx == 0 else (0.45 if idx == 1 else 0.0))
            offset = (side_x * math.cos(ang) + side_y * math.sin(ang)) * (rad * root_bump)
            ring.append(bm.verts.new(pt + offset))
        rings.append((ring, cum_len))

    for i in range(len(rings) - 1):
        r0, v0 = rings[i]
        r1, v1 = rings[i + 1]
        for s in range(sides):
            ns = (s + 1) % sides
            f = bm.faces.new((r0[s], r0[ns], r1[ns], r1[s]))
            f.smooth = True
            u0 = (s / float(sides)) * 2.0
            u1 = ((s + 1) / float(sides)) * 2.0
            for loop, uv in zip(f.loops, [(u0, v0 * 0.45), (u1, v0 * 0.45), (u1, v1 * 0.45), (u0, v1 * 0.45)]):
                loop[uv_layer].uv = uv


def add_root_buttresses(bm, uv_layer, count=4, radius=0.45, seed=1):
    rng = random.Random(seed)
    for i in range(count):
        ang = (i / float(count)) * math.tau + rng.uniform(-0.25, 0.25)
        dx, dy = math.cos(ang), math.sin(ang)
        pts = [
            (Vector((dx * radius * 0.45, dy * radius * 0.45, 0.65)), radius * 0.34),
            (Vector((dx * radius * 1.15, dy * radius * 1.15, 0.08)), radius * 0.24),
            (Vector((dx * radius * 1.95, dy * radius * 1.95, -0.45)), radius * 0.11),
        ]
        add_branch_tube(bm, uv_layer, pts, sides=5)


def add_foliage_cluster_card(bm, uv_layer, anchor, direction, size_w, size_h, bend_down=0.22, cross=True):
    fwd = direction.normalized()
    up = Vector((0, 0, 1)) if abs(fwd.z) < 0.92 else Vector((1, 0, 0))
    right = fwd.cross(up).normalized()
    ortho_up = right.cross(fwd).normalized()

    planes = [(right, ortho_up)]
    if cross:
        c_right = (right * 0.42 + ortho_up * 0.90).normalized()
        c_up = (ortho_up * 0.42 - right * 0.90).normalized()
        planes.append((c_right, c_up))

    for (ax_r, ax_u) in planes:
        grid = []
        for iy in range(3):
            vy = iy / 2.0
            row = []
            for ix in range(3):
                vx = ix / 2.0 - 0.5
                p = anchor + fwd * (vy * size_h) + ax_r * (vx * size_w) + ax_u * (math.sin(vy * math.pi) * size_w * 0.14 - vy * vy * bend_down)
                row.append(bm.verts.new(p))
            grid.append(row)
        for iy in range(2):
            for ix in range(2):
                f = bm.faces.new((grid[iy][ix], grid[iy][ix + 1], grid[iy + 1][ix + 1], grid[iy + 1][ix]))
                f.smooth = True
                u0, u1 = ix * 0.5, (ix + 1) * 0.5
                v0, v1 = iy * 0.5, (iy + 1) * 0.5
                for loop, uv in zip(f.loops, [(u0, v0), (u1, v0), (u1, v1), (u0, v1)]):
                    loop[uv_layer].uv = uv


def build_broadleaf_tree(filename, bark_id, leaf_tex, height=9.5, spread=4.4, seed=42, lean=0.0):
    bpy.ops.wm.read_factory_settings(use_empty=True)
    rng = random.Random(seed)
    root = bpy.data.objects.new(os.path.splitext(filename)[0], None)
    bpy.context.scene.collection.objects.link(root)

    bm_wood = bmesh.new()
    uv_wood = bm_wood.loops.layers.uv.new("UVMap")
    trunk_pts = []
    segs = 7
    for i in range(segs):
        t = i / float(segs - 1)
        wx = math.sin(t * 2.5 + seed) * 0.28 + lean * t * 1.4
        wy = math.cos(t * 2.1 + seed) * 0.22
        wz = -0.42 + t * (height * 0.65)
        rad = (0.50 - t * 0.32) * (height / 9.5)
        trunk_pts.append((Vector((wx, wy, wz)), max(0.08, rad)))
    add_branch_tube(bm_wood, uv_wood, trunk_pts, sides=8, flare_base=0.52)
    add_root_buttresses(bm_wood, uv_wood, count=5, radius=0.52 * (height / 9.5), seed=seed)

    tip_anchors = []
    num_limbs = 7
    for i in range(num_limbs):
        ang = (i / float(num_limbs)) * math.tau + rng.uniform(-0.20, 0.20)
        start_idx = 3 + (i % 3)
        base_pt = trunk_pts[start_idx][0]
        limb_len = spread * rng.uniform(0.75, 1.15)
        dir_v = Vector((math.cos(ang), math.sin(ang), rng.uniform(0.42, 0.85))).normalized()
        pts = [
            (base_pt, trunk_pts[start_idx][1] * 0.72),
            (base_pt + dir_v * (limb_len * 0.5) + Vector((0, 0, 0.35)), trunk_pts[start_idx][1] * 0.45),
            (base_pt + dir_v * limb_len + Vector((0, 0, 0.45)), 0.055),
        ]
        add_branch_tube(bm_wood, uv_wood, pts, sides=6)
        tip_anchors.append((pts[1][0], dir_v))
        tip_anchors.append((pts[2][0], dir_v))
        fork_a = ang + rng.choice((-0.55, 0.55))
        f_dir = Vector((math.cos(fork_a), math.sin(fork_a), rng.uniform(0.32, 0.72))).normalized()
        f_pts = [(pts[1][0], 0.09), (pts[1][0] + f_dir * (limb_len * 0.58), 0.04)]
        add_branch_tube(bm_wood, uv_wood, f_pts, sides=5)
        tip_anchors.append((f_pts[1][0], f_dir))

    top_pt = trunk_pts[-1][0]
    add_branch_tube(bm_wood, uv_wood, [(top_pt, 0.14), (top_pt + Vector((0, 0, height * 0.26)), 0.045)], sides=5)
    tip_anchors.append((top_pt + Vector((0, 0, height * 0.18)), Vector((0.2, 0.1, 0.9)).normalized()))

    bmesh.ops.recalc_face_normals(bm_wood, faces=bm_wood.faces)
    m_wood = bpy.data.meshes.new("TrunkMesh")
    bm_wood.to_mesh(m_wood)
    bm_wood.free()
    o_wood = bpy.data.objects.new("Trunk", m_wood)
    bpy.context.scene.collection.objects.link(o_wood)
    o_wood.parent = root
    o_wood.data.materials.append(make_bark_material("MatBark", bark_id))

    bm_leaf = bmesh.new()
    uv_leaf = bm_leaf.loops.layers.uv.new("UVMap")
    for (anc, d) in tip_anchors:
        for _ in range(3):
            off = Vector((rng.uniform(-0.85, 0.85), rng.uniform(-0.85, 0.85), rng.uniform(-0.35, 0.55)))
            card_dir = (d + Vector((rng.uniform(-0.55, 0.55), rng.uniform(-0.55, 0.55), rng.uniform(0.05, 0.45)))).normalized()
            add_foliage_cluster_card(bm_leaf, uv_leaf, anc + off, card_dir, rng.uniform(2.6, 3.8), rng.uniform(2.6, 3.8), bend_down=0.48, cross=True)
    for k in range(6):
        ang_c = (k / 6.0) * math.tau
        c_pos = top_pt + Vector((math.cos(ang_c) * 1.1, math.sin(ang_c) * 1.1, rng.uniform(-0.4, 0.7)))
        c_dir = Vector((math.cos(ang_c), math.sin(ang_c), 0.7)).normalized()
        add_foliage_cluster_card(bm_leaf, uv_leaf, c_pos, c_dir, 3.0, 3.2, bend_down=0.35, cross=True)

    bmesh.ops.recalc_face_normals(bm_leaf, faces=bm_leaf.faces)
    m_leaf = bpy.data.meshes.new("CanopyMesh")
    bm_leaf.to_mesh(m_leaf)
    bm_leaf.free()
    o_leaf = bpy.data.objects.new("Canopy", m_leaf)
    bpy.context.scene.collection.objects.link(o_leaf)
    o_leaf.parent = root
    o_leaf.data.materials.append(make_leaf_material("MatCanopy", leaf_tex))

    out_p = os.path.join(OUT_DIR, filename)
    bpy.ops.export_scene.gltf(filepath=out_p, export_format="GLB", export_apply=True, export_materials="EXPORT", export_image_format="AUTO")
    print("TREE EXPORTED:", filename, os.path.getsize(out_p))


def build_conifer_tree(filename, height=14.2, base_radius=3.4, seed=77):
    bpy.ops.wm.read_factory_settings(use_empty=True)
    rng = random.Random(seed)
    root = bpy.data.objects.new(os.path.splitext(filename)[0], None)
    bpy.context.scene.collection.objects.link(root)

    bm_wood = bmesh.new()
    uv_wood = bm_wood.loops.layers.uv.new("UVMap")
    trunk_pts = []
    segs = 8
    for i in range(segs):
        t = i / float(segs - 1)
        wx = math.sin(t * 2.0 + seed) * 0.14
        wy = math.cos(t * 1.8 + seed) * 0.12
        trunk_pts.append((Vector((wx, wy, -0.45 + t * (height + 0.30))), max(0.035, (0.38 * (1.0 - t * 0.88)) * (height / 14.0))))
    add_branch_tube(bm_wood, uv_wood, trunk_pts, sides=7, flare_base=0.45)
    add_root_buttresses(bm_wood, uv_wood, count=4, radius=0.42 * (height / 14.0), seed=seed)

    bm_leaf = bmesh.new()
    uv_leaf = bm_leaf.loops.layers.uv.new("UVMap")
    tiers = 14
    for tier in range(tiers):
        tf = tier / float(tiers - 1)
        z = height * (0.14 + tf * 0.81)
        boughs = max(5, int(9 - tf * 4))
        r_tier = base_radius * (1.0 - tf * 0.82)
        for b in range(boughs):
            ang = (b / float(boughs)) * math.tau + tier * 0.62 + rng.uniform(-0.22, 0.22)
            out_dir = Vector((math.cos(ang), math.sin(ang), -0.34 + tf * 0.42)).normalized()
            p0 = Vector((0.0, 0.0, z))
            p1 = p0 + out_dir * (r_tier * 0.72)
            add_branch_tube(bm_wood, uv_wood, [(p0, 0.055 * (1.0 - tf * 0.5)), (p1, 0.018)], sides=4)
            add_foliage_cluster_card(bm_leaf, uv_leaf, p0 - Vector((0, 0, 0.18)), out_dir, r_tier * 1.10, r_tier * 1.05, bend_down=0.62 * (1.0 - tf * 0.35), cross=True)
            add_foliage_cluster_card(bm_leaf, uv_leaf, p0 + out_dir * (r_tier * 0.28), out_dir, r_tier * 0.86, r_tier * 0.88, bend_down=0.58 * (1.0 - tf * 0.4), cross=True)

    add_foliage_cluster_card(bm_leaf, uv_leaf, Vector((0, 0, height * 0.87)), Vector((0.1, 0, 1.0)).normalized(), 1.5, 2.2, bend_down=0.12, cross=True)

    bmesh.ops.recalc_face_normals(bm_wood, faces=bm_wood.faces)
    m_wood = bpy.data.meshes.new("PineTrunkMesh")
    bm_wood.to_mesh(m_wood)
    bm_wood.free()
    o_wood = bpy.data.objects.new("PineTrunk", m_wood)
    bpy.context.scene.collection.objects.link(o_wood)
    o_wood.parent = root
    o_wood.data.materials.append(make_bark_material("MatPineBark", "bark_brown_01"))

    bmesh.ops.recalc_face_normals(bm_leaf, faces=bm_leaf.faces)
    m_leaf = bpy.data.meshes.new("PineNeedlesMesh")
    bm_leaf.to_mesh(m_leaf)
    bm_leaf.free()
    o_leaf = bpy.data.objects.new("PineNeedles", m_leaf)
    bpy.context.scene.collection.objects.link(o_leaf)
    o_leaf.parent = root
    o_leaf.data.materials.append(make_leaf_material("MatPineNeedles", "pine_frond_rgba"))

    out_p = os.path.join(OUT_DIR, filename)
    bpy.ops.export_scene.gltf(filepath=out_p, export_format="GLB", export_apply=True, export_materials="EXPORT", export_image_format="AUTO")
    print("CONIFER EXPORTED:", filename, os.path.getsize(out_p))


def build_grass_tuft_clump():
    """Build ultra-lightweight 3-plane crossed arched grass clump (24 tris!) for MultiMeshInstance3D."""
    bpy.ops.wm.read_factory_settings(use_empty=True)
    bm = bmesh.new()
    uv_layer = bm.loops.layers.uv.new("UVMap")
    w, h = 1.05, 0.56
    for k in range(3):
        ang = (k / 3.0) * math.pi + 0.25
        ca, sa = math.cos(ang), math.sin(ang)
        # 2-row slightly arched tuft card rooted at z=-0.04
        rows = []
        for iy, (vz, curve) in enumerate([(-0.04, 0.0), (h * 0.55, 0.06), (h, 0.14)]):
            v_uv = 1.0 - (iy / 2.0) # Blender image UV 0=bottom in PIL? No: UV.y=0 is bottom of texture (roots!), 1=top (tips!)
            v_uv = iy / 2.0
            row = []
            for ix, ux in enumerate([-0.5, 0.5]):
                p = Vector((ca * ux * w + (-sa) * curve, sa * ux * w + ca * curve, vz))
                row.append((bm.verts.new(p), (float(ix), v_uv)))
            rows.append(row)
        for r in range(2):
            v00, uv00 = rows[r][0]
            v01, uv01 = rows[r][1]
            v11, uv11 = rows[r + 1][1]
            v10, uv10 = rows[r + 1][0]
            f = bm.faces.new((v00, v01, v11, v10))
            f.smooth = True
            for lp, uv in zip(f.loops, [uv00, uv01, uv11, uv10]):
                lp[uv_layer].uv = uv

    bmesh.ops.recalc_face_normals(bm, faces=bm.faces)
    m = bpy.data.meshes.new("GrassTuftMesh")
    bm.to_mesh(m)
    bm.free()
    o = bpy.data.objects.new("GrassTuft", m)
    bpy.context.scene.collection.objects.link(o)
    o.data.materials.append(make_leaf_material("MatGrassTuft", "grass_tuft_rgba"))

    out_p = os.path.join(OUT_DIR, "grass_tuft_lush.glb")
    bpy.ops.export_scene.gltf(filepath=out_p, export_format="GLB", export_apply=True, export_materials="EXPORT", export_image_format="AUTO")
    print("GRASS TUFT EXPORTED:", out_p, os.path.getsize(out_p))


if __name__ == "__main__":
    build_broadleaf_tree("tree_oak_ancient.glb", "jolcham_oak_bark_01", "leaf_branch_lush", height=10.8, spread=5.0, seed=11, lean=0.12)
    build_broadleaf_tree("tree_oak_golden.glb", "jolcham_oak_bark_01", "leaf_branch_autumn", height=9.2, spread=4.2, seed=23, lean=-0.10)
    build_conifer_tree("tree_pine_tall.glb", height=15.0, base_radius=3.5, seed=41)
    build_conifer_tree("tree_pine_medium.glb", height=10.8, base_radius=2.8, seed=63)
    build_broadleaf_tree("tree_willow_moss.glb", "bark_brown_01", "leaf_branch_lush", height=8.4, spread=4.6, seed=89, lean=0.95)
    build_grass_tuft_clump()
