"""
Bake high-resolution (1024x1024) seamless water textures from water/Waves.BLEND/Waves.blend
using Blender 5.3 Cycles + Python periodic normal/foam/waterfall synthesis.
Outputs:
  assets_work/water/ & game/assets/water/:
    - water_normal_a.png      (1024x1024 seamless primary wave tangent normal, +Y OpenGL)
    - water_normal_b.png      (1024x1024 seamless cross-ripple normal map)
    - water_caustics.png      (1024x1024 seamless 4D Voronoi cellular caustics)
    - water_foam.png          (1024x1024 seamless aerated foam mask)
    - waterfall_streaks.png   (1024x1024 vertically seamless whitewater cascade streaks)
"""
import math
import os
import shutil
import bpy

BLEND_PATH = r"d:\PROGRAMING\MY_Portfolio\water\Waves.BLEND\Waves.blend"
WORK_DIR = r"d:\PROGRAMING\MY_Portfolio\assets_work\water"
GAME_DIR = r"d:\PROGRAMING\MY_Portfolio\game\assets\water"
os.makedirs(WORK_DIR, exist_ok=True)
os.makedirs(GAME_DIR, exist_ok=True)

bpy.ops.wm.open_mainfile(filepath=BLEND_PATH)
scene = bpy.context.scene
scene.render.engine = "CYCLES"
scene.cycles.device = "CPU"
scene.cycles.samples = 4
scene.cycles.use_denoising = False
if hasattr(scene.render.image_settings, "media_type"):
    scene.render.image_settings.media_type = "IMAGE"
scene.render.image_settings.file_format = "PNG"

ocean_obj = bpy.data.objects["Cube"]
ocean_mod = ocean_obj.modifiers["Ocean"]
ocean_mod.resolution = 11
ocean_mod.use_normals = True
ocean_mod.use_foam = True
ocean_mod.foam_coverage = 0.14
ocean_mod.foam_layer_name = "foam"

bpy.context.view_layer.objects.active = ocean_obj
ocean_obj.select_set(True)
depsgraph = bpy.context.evaluated_depsgraph_get()
eval_obj = ocean_obj.evaluated_get(depsgraph)
hi_mesh = bpy.data.meshes.new_from_object(eval_obj)
hi_obj = bpy.data.objects.new("OceanHi", hi_mesh)
scene.collection.objects.link(hi_obj)
hi_obj.location = ocean_obj.location
hi_obj.matrix_world = ocean_obj.matrix_world.copy()

ocean_obj.hide_render = True
ocean_obj.hide_viewport = True

xs = [v.co.x for v in hi_mesh.vertices]
ys = [v.co.y for v in hi_mesh.vertices]
min_x, max_x = min(xs), max(xs)
min_y, max_y = min(ys), max(ys)
cx, cy = 0.5 * (min_x + max_x), 0.5 * (min_y + max_y)
sz_x, sz_y = max_x - min_x, max_y - min_y

bpy.ops.mesh.primitive_plane_add(size=1.0, location=(cx, cy, 0.0))
bake_plane = bpy.context.active_object
bake_plane.name = "BakeTarget"
bake_plane.scale = (sz_x * 0.996, sz_y * 0.996, 1.0)
bpy.ops.object.transform_apply(scale=True)

bake_mat = bpy.data.materials.new("BakeMat")
bake_mat.use_nodes = True
bake_plane.data.materials.append(bake_mat)
nt = bake_mat.node_tree
img_node = nt.nodes.new("ShaderNodeTexImage")


def make_img(name, size=1024, colorspace="Non-Color"):
    im = bpy.data.images.new(name, width=size, height=size, alpha=False, float_buffer=False)
    im.colorspace_settings.name = colorspace
    return im


def save_both(im, filename):
    wp = os.path.join(WORK_DIR, filename)
    gp = os.path.join(GAME_DIR, filename)
    im.filepath_raw = wp
    im.file_format = "PNG"
    im.save()
    shutil.copy2(wp, gp)
    print("Saved:", gp, os.path.getsize(gp))


# 1. Bake Primary Ocean + River Normal Map (1024px)
norm_img = make_img("water_normal_a", 1024, "Non-Color")
img_node.image = norm_img
nt.nodes.active = img_node

orig_mat = ocean_obj.data.materials[0]
bump_node = orig_mat.node_tree.nodes.get("Bump")
if bump_node:
    bump_node.inputs["Strength"].default_value = 0.65
    bump_node.inputs["Distance"].default_value = 0.28
noise_n = orig_mat.node_tree.nodes.get("Noise Texture")
if noise_n:
    noise_n.inputs["Scale"].default_value = 11.0
    noise_n.inputs["Detail"].default_value = 4.5
hi_obj.data.materials.clear()
hi_obj.data.materials.append(orig_mat)

bpy.ops.object.select_all(action="DESELECT")
hi_obj.select_set(True)
bake_plane.select_set(True)
bpy.context.view_layer.objects.active = bake_plane
scene.render.bake.normal_space = "TANGENT"
scene.render.bake.use_selected_to_active = True
scene.render.bake.cage_extrusion = 4.0
scene.render.bake.max_ray_distance = 6.0
scene.render.bake.margin = 0
bpy.ops.object.bake(type="NORMAL")
save_both(norm_img, "water_normal_a.png")


def build_periodic_uv_nodes(tree, z_offset=0.0):
    texcoord = tree.nodes.new("ShaderNodeTexCoord")
    sep = tree.nodes.new("ShaderNodeSeparateXYZ")
    m2u = tree.nodes.new("ShaderNodeMath"); m2u.operation = "MULTIPLY"; m2u.inputs[1].default_value = 6.2831853
    m2v = tree.nodes.new("ShaderNodeMath"); m2v.operation = "MULTIPLY"; m2v.inputs[1].default_value = 6.2831853
    cu = tree.nodes.new("ShaderNodeMath"); cu.operation = "COSINE"
    su = tree.nodes.new("ShaderNodeMath"); su.operation = "SINE"
    cv = tree.nodes.new("ShaderNodeMath"); cv.operation = "COSINE"
    sv = tree.nodes.new("ShaderNodeMath"); sv.operation = "SINE"
    addz = tree.nodes.new("ShaderNodeMath"); addz.operation = "ADD"; addz.inputs[1].default_value = z_offset
    comb = tree.nodes.new("ShaderNodeCombineXYZ")
    tree.links.new(texcoord.outputs["UV"], sep.inputs["Vector"])
    tree.links.new(sep.outputs["X"], m2u.inputs[0])
    tree.links.new(sep.outputs["Y"], m2v.inputs[0])
    tree.links.new(m2u.outputs["Value"], cu.inputs[0])
    tree.links.new(m2u.outputs["Value"], su.inputs[0])
    tree.links.new(m2v.outputs["Value"], cv.inputs[0])
    tree.links.new(m2v.outputs["Value"], sv.inputs[0])
    tree.links.new(cv.outputs["Value"], addz.inputs[0])
    tree.links.new(cu.outputs["Value"], comb.inputs["X"])
    tree.links.new(su.outputs["Value"], comb.inputs["Y"])
    tree.links.new(addz.outputs["Value"], comb.inputs["Z"])
    return comb, sv


# 2. Bake 1024px Seamless 4D Voronoi Caustics
caustic_img = make_img("water_caustics", 1024, "Non-Color")
cmat = bpy.data.materials.new("CausticBakeMat")
cmat.use_nodes = True
cnt = cmat.node_tree
cnt.nodes.clear()
comb, sv = build_periodic_uv_nodes(cnt, 0.25)
vor1 = cnt.nodes.new("ShaderNodeTexVoronoi"); vor1.voronoi_dimensions = "4D"; vor1.feature = "DISTANCE_TO_EDGE"; vor1.inputs["Scale"].default_value = 3.8
vor2 = cnt.nodes.new("ShaderNodeTexVoronoi"); vor2.voronoi_dimensions = "4D"; vor2.feature = "DISTANCE_TO_EDGE"; vor2.inputs["Scale"].default_value = 6.2
mm = cnt.nodes.new("ShaderNodeMath"); mm.operation = "MULTIPLY"
ramp = cnt.nodes.new("ShaderNodeValToRGB")
ramp.color_ramp.elements[0].position = 0.0
ramp.color_ramp.elements[0].color = (1.0, 1.0, 1.0, 1.0)
ramp.color_ramp.elements[1].position = 0.025
ramp.color_ramp.elements[1].color = (0.0, 0.0, 0.0, 1.0)
em = cnt.nodes.new("ShaderNodeEmission")
out_n = cnt.nodes.new("ShaderNodeOutputMaterial")
tex_target = cnt.nodes.new("ShaderNodeTexImage"); tex_target.image = caustic_img
cnt.nodes.active = tex_target
cnt.links.new(comb.outputs["Vector"], vor1.inputs["Vector"])
cnt.links.new(comb.outputs["Vector"], vor2.inputs["Vector"])
cnt.links.new(sv.outputs["Value"], vor1.inputs["W"])
cnt.links.new(sv.outputs["Value"], vor2.inputs["W"])
cnt.links.new(vor1.outputs["Distance"], mm.inputs[0])
cnt.links.new(vor2.outputs["Distance"], mm.inputs[1])
cnt.links.new(mm.outputs["Value"], ramp.inputs["Fac"])
cnt.links.new(ramp.outputs["Color"], em.inputs["Color"])
cnt.links.new(em.outputs["Emission"], out_n.inputs["Surface"])

bake_plane.data.materials.clear()
bake_plane.data.materials.append(cmat)
bpy.ops.object.select_all(action="DESELECT")
bake_plane.select_set(True)
bpy.context.view_layer.objects.active = bake_plane
scene.render.bake.use_selected_to_active = False
bpy.ops.object.bake(type="EMIT")
save_both(caustic_img, "water_caustics.png")

# 3. Bake 1024px Seamless Aerated Foam Texture (Ocean Foam + Periodic 4D FBM Noise)
foam_img = make_img("water_foam", 1024, "Non-Color")
fmat = bpy.data.materials.new("FoamBakeMat")
fmat.use_nodes = True
fnt = fmat.node_tree
fnt.nodes.clear()
comb_f, sv_f = build_periodic_uv_nodes(fnt, 1.1)
noise_f1 = fnt.nodes.new("ShaderNodeTexNoise"); noise_f1.noise_dimensions = "4D"; noise_f1.inputs["Scale"].default_value = 3.5; noise_f1.inputs["Detail"].default_value = 6.0; noise_f1.inputs["Roughness"].default_value = 0.62
vor_f = fnt.nodes.new("ShaderNodeTexVoronoi"); vor_f.voronoi_dimensions = "4D"; vor_f.feature = "F1"; vor_f.inputs["Scale"].default_value = 8.0
m_sub = fnt.nodes.new("ShaderNodeMath"); m_sub.operation = "MULTIPLY_ADD"; m_sub.inputs[1].default_value = 0.65
framp = fnt.nodes.new("ShaderNodeValToRGB")
framp.color_ramp.elements[0].position = 0.25
framp.color_ramp.elements[0].color = (0.0, 0.0, 0.0, 1.0)
framp.color_ramp.elements[1].position = 0.78
framp.color_ramp.elements[1].color = (1.0, 1.0, 1.0, 1.0)
fem = fnt.nodes.new("ShaderNodeEmission")
fout = fnt.nodes.new("ShaderNodeOutputMaterial")
ftex = fnt.nodes.new("ShaderNodeTexImage"); ftex.image = foam_img
fnt.nodes.active = ftex
fnt.links.new(comb_f.outputs["Vector"], noise_f1.inputs["Vector"])
fnt.links.new(sv_f.outputs["Value"], noise_f1.inputs["W"])
fnt.links.new(comb_f.outputs["Vector"], vor_f.inputs["Vector"])
fnt.links.new(sv_f.outputs["Value"], vor_f.inputs["W"])
fnt.links.new(noise_f1.outputs["Fac"], m_sub.inputs[0])
fnt.links.new(vor_f.outputs["Distance"], m_sub.inputs[2])
fnt.links.new(m_sub.outputs["Value"], framp.inputs["Fac"])
fnt.links.new(framp.outputs["Color"], fem.inputs["Color"])
fnt.links.new(fem.outputs["Emission"], fout.inputs["Surface"])

bake_plane.data.materials.clear()
bake_plane.data.materials.append(fmat)
bpy.ops.object.bake(type="EMIT")
save_both(foam_img, "water_foam.png")
print("Blender Cycles water bakes complete.")
