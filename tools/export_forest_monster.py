"""Promote the licensed CC0 forest creature to a compact Godot GLB."""
import bpy
from pathlib import Path

ROOT = Path(__file__).resolve().parents[1]
SOURCE = ROOT / "assets_source/candidates/oga/forest_monster_extracted"
OUTPUT = ROOT / "game/assets/characters/ForestStalker.glb"

# Keep the authored rig and six actions, while excluding the presentation tree,
# camera and studio lights that are part of the source Blender scene.
for obj in list(bpy.data.objects):
    if obj.name in {"Tree", "Camera", "Hemi", "Hemi.001", "Lamp", "Target"}:
        bpy.data.objects.remove(obj, do_unlink=True)

skin = bpy.data.images.load(str(SOURCE / "texture/forest-monster-skin.png"), check_existing=True)
normal = bpy.data.images.load(str(SOURCE / "texture/forest-monster-norm.png"), check_existing=True)
ao = bpy.data.images.load(str(SOURCE / "texture/forest-monster-AO.png"), check_existing=True)
material = bpy.data.materials.new("Forest Stalker | CC0 Creature Skin")
material.diffuse_color = (0.24, 0.19, 0.13, 1.0)
material.use_nodes = True
nodes, links = material.node_tree.nodes, material.node_tree.links
bsdf = nodes.get("Principled BSDF")
color = nodes.new("ShaderNodeTexImage")
color.image = skin
links.new(color.outputs["Color"], bsdf.inputs["Base Color"])
normal_node = nodes.new("ShaderNodeTexImage")
normal_node.image = normal
normal_node.image.colorspace_settings.name = "Non-Color"
bump = nodes.new("ShaderNodeBump")
bump.inputs["Strength"].default_value = 0.22
bump.inputs["Distance"].default_value = 0.08
links.new(normal_node.outputs["Color"], bump.inputs["Height"])
links.new(bump.outputs["Normal"], bsdf.inputs["Normal"])
ao_node = nodes.new("ShaderNodeTexImage")
ao_node.image = ao
ao_node.image.colorspace_settings.name = "Non-Color"
mix = nodes.new("ShaderNodeMixRGB")
mix.blend_type = "MULTIPLY"
mix.inputs[0].default_value = 0.24
links.new(color.outputs["Color"], mix.inputs[1])
links.new(ao_node.outputs["Color"], mix.inputs[2])
links.new(mix.outputs["Color"], bsdf.inputs["Base Color"])
bsdf.inputs["Roughness"].default_value = 0.78
bsdf.inputs["Metallic"].default_value = 0.0

for obj in bpy.data.objects:
    if obj.type == "MESH" and obj.name != "Tree":
        obj.data.materials.clear()
        obj.data.materials.append(material)

OUTPUT.parent.mkdir(parents=True, exist_ok=True)
for obj in bpy.data.objects:
    if obj.type in {"MESH", "ARMATURE"}:
        obj.hide_render = False
        obj.hide_viewport = False
bpy.ops.export_scene.gltf(
    filepath=str(OUTPUT),
    export_format="GLB",
    use_selection=False,
    export_animations=True,
    export_skins=True,
    export_morph=False,
    export_apply=True,
    export_texcoords=True,
    export_normals=True,
    export_tangents=True,
    export_materials="EXPORT",
    export_image_format="AUTO",
)
print(f"ForestStalker exported: {OUTPUT.stat().st_size} bytes; {len(bpy.data.actions)} source actions")
