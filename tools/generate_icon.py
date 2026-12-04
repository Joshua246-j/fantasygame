"""
Render a rich AAA-quality 3D fantasy medallion application icon for Lumenwood (Iteration 3)
using Blender 5.3 Cycles:
- Dark forged iron outer bezel + burnished antique gold inner ring
- Atmospheric deep forest emerald/gold backlit valley behind a mossy stone ruin archway
- Natural deep-to-turquoise water with crisp wave normal reflections (no washed-out glow)
- Real botanical pine boughs framing left & right
- Crisp vertical forged steel & gold medieval longsword centered cleanly in the golden sunbeam
"""
import os
import subprocess

ROOT = r"d:\PROGRAMING\MY_Portfolio"
BLENDER_EXE = r"C:\Program Files\Blender Foundation\Blender 5.3\blender.exe"
WORK_RENDER = os.path.join(ROOT, "assets_work", "icon_render_512.png")
OUT_DIR = os.path.join(ROOT, "game", "assets", "icons")
os.makedirs(os.path.dirname(WORK_RENDER), exist_ok=True)
os.makedirs(OUT_DIR, exist_ok=True)

BLENDER_SCRIPT = r'''
import math, os, random, bmesh, bpy
from mathutils import Vector

ROOT = r"d:\PROGRAMING\MY_Portfolio"
TEX_DIR = os.path.join(ROOT, "game", "assets", "textures")
WATER_DIR = os.path.join(ROOT, "game", "assets", "water")
PINE_GLB = os.path.join(ROOT, "game", "assets", "nature", "tree_pine_medium.glb")
OUT_RAW = r"''' + WORK_RENDER + r'''"

bpy.ops.wm.read_factory_settings(use_empty=True)
scene = bpy.context.scene
scene.render.engine = "CYCLES"
scene.cycles.device = "CPU"
scene.cycles.samples = 64
scene.cycles.use_denoising = True
scene.render.resolution_x = 768
scene.render.resolution_y = 768
scene.render.film_transparent = True
scene.view_settings.view_transform = "AgX" if "AgX" in [e.identifier for e in scene.view_settings.bl_rna.properties["view_transform"].enum_items] else "Filmic"
scene.view_settings.exposure = 0.25

world = bpy.data.worlds.new("IconWorld")
scene.world = world
world.use_nodes = True
nt = world.node_tree
nt.nodes["Background"].inputs["Color"].default_value = (0.012, 0.024, 0.028, 1.0)
nt.nodes["Background"].inputs["Strength"].default_value = 0.7

def pbr_tex_mat(name, prefix, scale=1.0, tint=(1,1,1,1), rough=0.82, metal=0.0):
    m = bpy.data.materials.new(name)
    m.use_nodes = True
    t = m.node_tree
    t.nodes.clear()
    o = t.nodes.new("ShaderNodeOutputMaterial")
    b = t.nodes.new("ShaderNodeBsdfPrincipled")
    b.inputs["Metallic"].default_value = metal
    b.inputs["Roughness"].default_value = rough
    t.links.new(b.outputs["BSDF"], o.inputs["Surface"])
    tc = t.nodes.new("ShaderNodeTexCoord")
    mp = t.nodes.new("ShaderNodeMapping")
    mp.inputs["Scale"].default_value = (scale, scale, scale)
    t.links.new(tc.outputs["UV"], mp.inputs["Vector"])
    dp = os.path.join(TEX_DIR, f"{prefix}_diff.jpg")
    np_ = os.path.join(TEX_DIR, f"{prefix}_nor.jpg")
    if os.path.exists(dp):
        td = t.nodes.new("ShaderNodeTexImage")
        td.image = bpy.data.images.load(dp)
        mix = t.nodes.new("ShaderNodeMix")
        mix.data_type = "RGBA"
        mix.blend_type = "MULTIPLY"
        mix.inputs["Factor"].default_value = 1.0
        mix.inputs[7].default_value = tint
        t.links.new(mp.outputs["Vector"], td.inputs["Vector"])
        t.links.new(td.outputs["Color"], mix.inputs[6])
        t.links.new(mix.outputs[2], b.inputs["Base Color"])
    else:
        b.inputs["Base Color"].default_value = tint
    if os.path.exists(np_):
        tn = t.nodes.new("ShaderNodeTexImage")
        tn.image = bpy.data.images.load(np_)
        tn.image.colorspace_settings.name = "Non-Color"
        nm = t.nodes.new("ShaderNodeNormalMap")
        nm.inputs["Strength"].default_value = 1.2
        t.links.new(mp.outputs["Vector"], tn.inputs["Vector"])
        t.links.new(tn.outputs["Color"], nm.inputs["Color"])
        t.links.new(nm.outputs["Normal"], b.inputs["Normal"])
    return m

m_stone = pbr_tex_mat("MossStone", "mossy_stone_wall", 0.9, (0.62, 0.70, 0.60, 1.0), 0.88)
m_slate = pbr_tex_mat("DarkSlate", "castle_wall_slates", 0.9, (0.48, 0.54, 0.52, 1.0), 0.72)
m_grip = pbr_tex_mat("SwordGrip", "weathered_brown_planks", 2.0, (0.35, 0.22, 0.12, 1.0), 0.82)

m_gold = bpy.data.materials.new("AntiqueGold")
m_gold.use_nodes = True
gb = m_gold.node_tree.nodes["Principled BSDF"]
gb.inputs["Base Color"].default_value = (0.85, 0.62, 0.24, 1.0)
gb.inputs["Metallic"].default_value = 0.95
gb.inputs["Roughness"].default_value = 0.22

m_iron = bpy.data.materials.new("DarkIronRim")
m_iron.use_nodes = True
ib = m_iron.node_tree.nodes["Principled BSDF"]
ib.inputs["Base Color"].default_value = (0.06, 0.07, 0.08, 1.0)
ib.inputs["Metallic"].default_value = 0.90
ib.inputs["Roughness"].default_value = 0.36

m_blade = bpy.data.materials.new("ForgedBlade")
m_blade.use_nodes = True
blb = m_blade.node_tree.nodes["Principled BSDF"]
blb.inputs["Base Color"].default_value = (0.76, 0.82, 0.88, 1.0)
blb.inputs["Metallic"].default_value = 0.96
blb.inputs["Roughness"].default_value = 0.14

m_back = bpy.data.materials.new("DeepEmeraldNight")
m_back.use_nodes = True
bb = m_back.node_tree.nodes["Principled BSDF"]
bb.inputs["Base Color"].default_value = (0.015, 0.04, 0.045, 1.0)
bb.inputs["Roughness"].default_value = 0.85

# Rich Emerald-Turquoise Water with deep shaded waves
m_water = bpy.data.materials.new("EmeraldWater")
m_water.use_nodes = True
wt = m_water.node_tree
wt.nodes.clear()
wo_w = wt.nodes.new("ShaderNodeOutputMaterial")
wb = wt.nodes.new("ShaderNodeBsdfPrincipled")
wb.inputs["Base Color"].default_value = (0.015, 0.26, 0.32, 1.0)
wb.inputs["Roughness"].default_value = 0.08
wb.inputs["Specular IOR Level"].default_value = 0.90
wb.inputs["Emission Color"].default_value = (0.02, 0.36, 0.42, 1.0)
wb.inputs["Emission Strength"].default_value = 0.28
wt.links.new(wb.outputs["BSDF"], wo_w.inputs["Surface"])
wn_p = os.path.join(WATER_DIR, "water_normal_a.png")
if os.path.exists(wn_p):
    wtn = wt.nodes.new("ShaderNodeTexImage")
    wtn.image = bpy.data.images.load(wn_p)
    wtn.image.colorspace_settings.name = "Non-Color"
    wnm = wt.nodes.new("ShaderNodeNormalMap")
    wnm.inputs["Strength"].default_value = 1.4
    wt.links.new(wtn.outputs["Color"], wnm.inputs["Color"])
    wt.links.new(wnm.outputs["Normal"], wb.inputs["Normal"])

# 1. Outer Dark Iron + Inner Antique Gold Medallion Rim
bpy.ops.mesh.primitive_torus_add(major_radius=1.06, minor_radius=0.055, major_segments=72, minor_segments=16, location=(0, 0, 0.04))
bpy.context.active_object.data.materials.append(m_iron)
bpy.ops.object.shade_smooth()

bpy.ops.mesh.primitive_torus_add(major_radius=0.985, minor_radius=0.052, major_segments=72, minor_segments=16, location=(0, 0, 0.08))
bpy.context.active_object.data.materials.append(m_gold)
bpy.ops.object.shade_smooth()

bpy.ops.mesh.primitive_cylinder_add(vertices=72, radius=1.02, depth=0.14, location=(0, 0, -0.55))
bpy.context.active_object.data.materials.append(m_back)

# 2. Lower Turquoise River Disc
bpy.ops.mesh.primitive_cylinder_add(vertices=64, radius=1.00, depth=0.10, location=(0, -0.56, -0.18))
riv = bpy.context.active_object
riv.scale = (1.02, 0.56, 1.0)
riv.data.materials.append(m_water)

# 3. Mossy Stone Ruin Archway
def add_stone_box(loc, scale, rot, mat, seed=0, noisy=True):
    bm = bmesh.new()
    bmesh.ops.create_cube(bm, size=1.0)
    if noisy:
        bmesh.ops.subdivide_edges(bm, edges=bm.edges[:], cuts=2, use_grid_fill=True)
    rng = random.Random(seed)
    for v in bm.verts:
        nx = rng.uniform(-0.012, 0.012) if noisy else 0.0
        ny = rng.uniform(-0.012, 0.012) if noisy else 0.0
        nz = rng.uniform(-0.012, 0.012) if noisy else 0.0
        v.co.x = v.co.x * scale[0] + nx
        v.co.y = v.co.y * scale[1] + ny
        v.co.z = v.co.z * scale[2] + nz
    bmesh.ops.bevel(bm, geom=bm.edges[:], offset=0.014 if noisy else 0.008, segments=1, affect="EDGES")
    bmesh.ops.recalc_face_normals(bm, faces=bm.faces)
    m = bpy.data.meshes.new("StoneM")
    bm.to_mesh(m)
    bm.free()
    o = bpy.data.objects.new("StoneObj", m)
    scene.collection.objects.link(o)
    o.location = loc
    o.rotation_euler = rot
    o.data.materials.append(mat)
    bpy.context.view_layer.objects.active = o
    o.select_set(True)
    bpy.ops.object.mode_set(mode="EDIT")
    bpy.ops.mesh.select_all(action="SELECT")
    bpy.ops.uv.cube_project(cube_size=1.2)
    bpy.ops.object.mode_set(mode="OBJECT")
    o.select_set(False)
    return o

add_stone_box((-0.47, -0.06, 0.02), (0.24, 0.72, 0.24), (0, 0, 0), m_stone, 1)
add_stone_box((0.47, -0.06, 0.02), (0.24, 0.72, 0.24), (0, 0, 0), m_stone, 2)
for i in range(9):
    ang = math.pi * (i / 8.0)
    x = math.cos(ang) * 0.47
    y = 0.27 + math.sin(ang) * 0.43
    add_stone_box((x, y, 0.06), (0.16, 0.22, 0.24), (0, 0, ang - math.pi * 0.5), m_slate if i % 2 else m_stone, 10 + i)

# 4. Real Botanical Pines framing left/right
if os.path.exists(PINE_GLB):
    for px, py, sc in [(-0.74, -0.34, 0.085), (0.74, -0.34, 0.085), (-0.56, -0.24, 0.060), (0.56, -0.24, 0.060)]:
        before = set(bpy.data.objects)
        bpy.ops.import_scene.gltf(filepath=PINE_GLB)
        for o in set(bpy.data.objects) - before:
            if o.parent is None:
                o.location = (px, py, -0.06)
                o.rotation_euler = (math.radians(90), 0, 0.3 if px > 0 else -0.3)
                o.scale = (sc, sc, sc)

# 5. Crisp Vertical Forged Medieval Longsword centered cleanly
bm_sw = bmesh.new()
# Clean bevelled diamond blade with fuller ridge
b_verts = [
    bm_sw.verts.new((0.0, 0.64, 0.24)),      # tip
    bm_sw.verts.new((-0.056, 0.44, 0.22)),   # taper L
    bm_sw.verts.new((0.056, 0.44, 0.22)),    # taper R
    bm_sw.verts.new((-0.072, -0.16, 0.21)),  # base L
    bm_sw.verts.new((0.072, -0.16, 0.21)),   # base R
    bm_sw.verts.new((0.0, 0.44, 0.265)),     # upper spine
    bm_sw.verts.new((0.0, -0.16, 0.275)),    # lower spine
    bm_sw.verts.new((0.0, -0.16, 0.16)),     # back
]
for tri in [
    (0, 1, 5), (0, 5, 2),
    (1, 3, 6), (1, 6, 5),
    (5, 6, 4), (5, 4, 2),
    (0, 2, 7), (0, 7, 1),
    (1, 7, 3), (2, 4, 7), (3, 7, 4),
]:
    bm_sw.faces.new([b_verts[k] for k in tri])
bmesh.ops.recalc_face_normals(bm_sw, faces=bm_sw.faces)
msw = bpy.data.meshes.new("BladeM")
bm_sw.to_mesh(msw)
bm_sw.free()
osw = bpy.data.objects.new("HeroSword", msw)
scene.collection.objects.link(osw)
osw.data.materials.append(m_blade)

# Clean crisp faceted Gold Crossguard (angled slightly down-flared!), Grip, and Pommel
add_stone_box((0.0, -0.18, 0.22), (0.38, 0.052, 0.065), (0, 0, 0), m_gold, 99, noisy=False)
add_stone_box((-0.17, -0.195, 0.22), (0.08, 0.062, 0.070), (0, 0, math.radians(-18)), m_gold, 100, noisy=False)
add_stone_box((0.17, -0.195, 0.22), (0.08, 0.062, 0.070), (0, 0, math.radians(18)), m_gold, 101, noisy=False)

bpy.ops.mesh.primitive_cylinder_add(vertices=20, radius=0.030, depth=0.25, rotation=(math.pi * 0.5, 0, 0), location=(0.0, -0.32, 0.22))
grip = bpy.context.active_object
grip.data.materials.append(m_grip)
bpy.ops.object.shade_smooth()

bpy.ops.mesh.primitive_uv_sphere_add(segments=24, ring_count=16, radius=0.056, location=(0.0, -0.47, 0.22))
pom = bpy.context.active_object
pom.data.materials.append(m_gold)
bpy.ops.object.shade_smooth()

# 6. Golden Sun Core + Rim Lights
sun_core = bpy.data.lights.new("SunCore", "POINT")
sun_core.energy = 110.0
sun_core.color = (1.0, 0.78, 0.34)
sun_core.shadow_soft_size = 0.28
l_core = bpy.data.objects.new("SunCore", sun_core)
l_core.location = (0.0, 0.22, -0.18)
scene.collection.objects.link(l_core)

key = bpy.data.lights.new("KeySun", "AREA")
key.energy = 150.0
key.color = (1.0, 0.90, 0.72)
key.size = 1.6
l_key = bpy.data.objects.new("KeySun", key)
l_key.location = (1.0, 1.2, 2.2)
l_key.rotation_euler = (math.radians(-26), math.radians(22), 0)
scene.collection.objects.link(l_key)

rim_l = bpy.data.lights.new("TurquoiseRim", "AREA")
rim_l.energy = 65.0
rim_l.color = (0.22, 0.82, 0.88)
rim_l.size = 1.2
l_rim = bpy.data.objects.new("TurquoiseRim", rim_l)
l_rim.location = (0.0, -1.0, 1.1)
l_rim.rotation_euler = (math.radians(48), 0, 0)
scene.collection.objects.link(l_rim)

cam_d = bpy.data.cameras.new("Cam")
cam_d.type = "ORTHO"
cam_d.ortho_scale = 2.28
cam = bpy.data.objects.new("Cam", cam_d)
cam.location = (0.0, 0.0, 3.0)
scene.collection.objects.link(cam)
scene.camera = cam

scene.render.filepath = OUT_RAW
bpy.ops.render.render(write_still=True)
'''


def generate_icon():
    tmp_py = os.path.join(ROOT, "assets_work", "render_icon_tmp.py")
    with open(tmp_py, "w", encoding="utf-8") as f:
        f.write(BLENDER_SCRIPT)
    subprocess.run([BLENDER_EXE, "-b", "--factory-startup", "-P", tmp_py], check=True)

    from PIL import Image, ImageDraw, ImageFilter
    raw = Image.open(WORK_RENDER).convert("RGBA").resize((512, 512), Image.Resampling.LANCZOS)

    N = 512
    mask = Image.new("L", (N, N), 0)
    md = ImageDraw.Draw(mask)
    md.ellipse([10, 10, N - 10, N - 10], fill=255)
    mask = mask.filter(ImageFilter.GaussianBlur(1.0))

    bg_plate = Image.new("RGBA", (N, N), (10, 22, 24, 255))
    glow = Image.new("RGBA", (N, N), (0, 0, 0, 0))
    gd = ImageDraw.Draw(glow)
    for r, a in [(165, 42), (120, 82), (76, 138), (40, 195)]:
        gd.ellipse([256 - r, 212 - r, 256 + r, 212 + r], fill=(255, 205, 105, a))
    glow = glow.filter(ImageFilter.GaussianBlur(22))
    bg_plate = Image.alpha_composite(bg_plate, glow)

    out = Image.new("RGBA", (N, N), (0, 0, 0, 0))
    out = Image.composite(bg_plate, out, mask)
    out = Image.alpha_composite(out, raw)
    out.putalpha(Image.composite(out.getchannel("A"), Image.new("L", (N, N), 0), mask))

    png_p = os.path.join(OUT_DIR, "lumenwood_icon.png")
    ico_p = os.path.join(OUT_DIR, "lumenwood_icon.ico")
    out.save(png_p, "PNG", optimize=True)
    out.save(ico_p, format="ICO", sizes=[(256, 256), (128, 128), (64, 64), (48, 48), (32, 32), (16, 16)])
    print("3D ICON V3 GENERATED:", png_p, ico_p, os.path.getsize(ico_p))


if __name__ == "__main__":
    generate_icon()
