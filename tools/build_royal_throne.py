"""Build the Lumenwood royal throne from authored Gothic forms and CC0 PBR maps."""
import bpy
import math
from mathutils import Vector
from pathlib import Path

ROOT = Path(__file__).resolve().parents[1]
OUT = ROOT / "game/assets/architecture/royal_throne_gothic.glb"
WORK = ROOT / "assets_work/architecture"
WORK.mkdir(parents=True, exist_ok=True)

bpy.ops.object.select_all(action="SELECT")
bpy.ops.object.delete(use_global=False)
for block in list(bpy.data.materials):
    bpy.data.materials.remove(block)

def pbr(name, color, metallic, roughness, color_map=None, normal_map=None, rough_map=None):
    m = bpy.data.materials.new(name)
    m.diffuse_color = (*color, 1)
    m.use_nodes = True
    nodes, links = m.node_tree.nodes, m.node_tree.links
    bsdf = nodes.get("Principled BSDF")
    bsdf.inputs["Base Color"].default_value = (*color, 1)
    bsdf.inputs["Metallic"].default_value = metallic
    bsdf.inputs["Roughness"].default_value = roughness
    if color_map:
        tex = nodes.new("ShaderNodeTexImage")
        tex.image = bpy.data.images.load(str(color_map), check_existing=True)
        tex.image.pack()
        links.new(tex.outputs["Color"], bsdf.inputs["Base Color"])
    if rough_map:
        tex = nodes.new("ShaderNodeTexImage")
        tex.image = bpy.data.images.load(str(rough_map), check_existing=True)
        tex.image.pack()
        links.new(tex.outputs["Color"], bsdf.inputs["Roughness"])
    if normal_map:
        tex = nodes.new("ShaderNodeTexImage")
        tex.image = bpy.data.images.load(str(normal_map), check_existing=True)
        tex.image.pack()
        normal = nodes.new("ShaderNodeNormalMap")
        links.new(tex.outputs["Color"], normal.inputs["Color"])
        links.new(normal.outputs["Normal"], bsdf.inputs["Normal"])
    return m

tex = ROOT / "game/assets/textures/royal"
gold = pbr("Antique Gilt - engraved bronze", (0.43, 0.26, 0.10), .88, .30,
           tex/"antique_gold_color.jpg", tex/"antique_gold_normal.jpg", tex/"antique_gold_roughness.jpg")
blue = pbr("Midnight Sapphire Velvet", (0.015, 0.045, 0.13), 0, .88,
           tex/"blue_velvet_color.jpg", tex/"blue_velvet_normal.jpg", tex/"blue_velvet_roughness.jpg")
dark = pbr("Blackened wrought iron", (.035, .047, .066), .72, .43)
gem = pbr("Royal lapis enamel", (.012, .065, .30), .48, .19)

parts = {gold: [], blue: [], dark: [], gem: []}

def register(obj, mat, bevel=0):
    obj.data.materials.clear()
    obj.data.materials.append(mat)
    if bevel and obj.type == "MESH":
        mod = obj.modifiers.new("Soft hand-finished arrises", "BEVEL")
        mod.width, mod.segments = bevel, 2
        mod2 = obj.modifiers.new("Weighted carved highlights", "WEIGHTED_NORMAL")
        bpy.context.view_layer.objects.active = obj
        bpy.ops.object.modifier_apply(modifier=mod.name)
        bpy.ops.object.modifier_apply(modifier=mod2.name)
    parts[mat].append(obj)
    return obj

def box(name, loc, scale, mat, bevel=.025):
    bpy.ops.mesh.primitive_cube_add(size=1, location=loc)
    obj = bpy.context.object
    obj.name = name
    obj.dimensions = scale
    bpy.ops.object.transform_apply(location=False, rotation=False, scale=True)
    return register(obj, mat, bevel)

def sphere(name, loc, scale, mat, segments=16, rings=10):
    bpy.ops.mesh.primitive_uv_sphere_add(segments=segments, ring_count=rings, radius=1, location=loc)
    obj = bpy.context.object
    obj.name = name
    obj.scale = scale
    bpy.ops.object.transform_apply(location=False, rotation=False, scale=True)
    return register(obj, mat)

def cylinder_between(name, a, b, radius, mat, vertices=12, radius2=None):
    a, b = Vector(a), Vector(b)
    d = b - a
    bpy.ops.mesh.primitive_cone_add(vertices=vertices, radius1=radius, radius2=radius if radius2 is None else radius2,
                                    depth=d.length, location=(a+b)*.5)
    obj = bpy.context.object
    obj.name = name
    obj.rotation_mode = "QUATERNION"
    obj.rotation_quaternion = d.to_track_quat("Z", "Y")
    return register(obj, mat)

def tube(name, points, radius, mat, cyclic=False, resolution=16):
    cu = bpy.data.curves.new(name, "CURVE")
    cu.dimensions = "3D"
    cu.resolution_u = 12
    cu.bevel_depth = radius
    cu.bevel_resolution = 3
    spline = cu.splines.new("POLY")
    spline.points.add(len(points)-1)
    for p, co in zip(spline.points, points):
        p.co = (*co, 1)
    spline.use_cyclic_u = cyclic
    obj = bpy.data.objects.new(name, cu)
    bpy.context.collection.objects.link(obj)
    bpy.context.view_layer.objects.active = obj
    obj.select_set(True)
    bpy.ops.object.convert(target="MESH")
    obj = bpy.context.object
    obj.select_set(False)
    return register(obj, mat)

def arch_points(width, bottom, top, depth, steps=36):
    pts = [(-width, depth, bottom), (-width, depth, top-width*.56)]
    # lancet shoulders converge to a crisp apex
    for i in range(steps+1):
        t = i / steps
        x = -width + 2*width*t
        z = top-width*.56 + width*.56 * math.sin(math.pi*t)
        pts.append((x, depth, z))
    pts.append((width, depth, bottom))
    return pts

# Broad, low base; sized to a seated adult and designed to sit on a separate stone dais.
box("Gilt floating plinth", (0, 0, .16), (3.55, 1.95, .28), gold, .055)
box("Ebony plinth reveal", (0, 0, .34), (3.34, 1.82, .15), dark, .035)
box("Velvet seat frame", (0, -.02, .66), (2.55, 1.55, .30), gold, .07)
box("Blue seat cushion", (0, -.12, .91), (2.32, 1.36, .38), blue, .16)
box("Quilted back upholstery", (0, -.66, 2.22), (2.34, .30, 2.48), blue, .16)
box("Back carved shell", (0, -.48, 2.24), (2.75, .33, 2.96), dark, .08)

# Three nested, pointed Gothic profiles with chased twin rails and terminal finials.
for width, base, top, depth, radius, material in [
    (1.62, .55, 3.92, -.74, .068, gold),
    (1.42, .82, 3.70, -.90, .036, gold),
    (1.19, 1.02, 3.45, -.91, .021, gold),
]:
    tube("Hand-forged pointed lancet", arch_points(width, base, top, depth), radius, material)
    for side in (-1, 1):
        sphere("Gilt terminal boss", (side*width, depth, base+.05), (.105,.075,.105), gold, 12, 8)

# Velvet diamond quilting with recessed seams, subtle brass nail heads and a sewn perimeter.
front_y = -.835
for row in range(7):
    for col in range(5):
        x = -1.075 + col*.43
        z = 1.08 + row*.30
        points = [(x+.215,front_y,z),(x+.43,front_y,z+.15),(x+.215,front_y,z+.30),(x,front_y,z+.15)]
        tube("Velvet diamond quilting", points, .012, dark, True)
        # Shallow padded velvet lozenges make the upholstery read as buttoned,
        # compressed leatherwork in the medium shot instead of a flat grid.
        pad = sphere("Padded sapphire velvet lozenge", (x+.215, -.846, z+.15), (.152,.046,.112), blue, 14, 9)
        pad.rotation_euler[1] = math.radians(42)
        sphere("Antique brass tuft tack", (x+.215, -.864, z+.15), (.035,.018,.035), gold, 10, 6)

# Carved floral tracery: paired scrolls and leaf forms across crest, apron, wings and arms.
for side in (-1, 1):
    x = side
    # Swept side standards curl from the seat rails into the shoulders.
    tube("Acanthus side sweep", [(x*1.52,-.82,.55),(x*1.67,-.82,.93),(x*1.63,-.82,1.24),
         (x*1.48,-.82,1.51),(x*1.55,-.82,1.82),(x*1.68,-.82,2.08),(x*1.54,-.82,2.34)], .068, gold)
    tube("Arm scroll", [(x*1.24,-.90,.98),(x*1.47,-1.10,1.17),(x*1.67,-1.10,1.26),
         (x*1.74,-1.10,1.13),(x*1.65,-1.10,1.06),(x*1.57,-1.10,1.12)], .044, gold)
    box("Sculpted arm pad", (x*1.36,-.50,1.19), (.52,1.05,.22), dark, .10)
    box("Gold arm cap", (x*1.36,-.53,1.31), (.54,1.02,.08), gold, .045)
    sphere("Arm lion boss", (x*1.38,-1.02,1.32), (.20,.16,.16), gold, 16, 10)
    # Small leaf-shaped acanthus buds, oriented up the vertical frame.
    for z in (.83, 1.10, 1.39, 1.70, 2.05, 2.42, 2.77, 3.10):
        sphere("Carved acanthus leaf", (x*(1.48 + .06*math.sin(z*2)),-.90,z), (.105,.045,.22), gold, 12, 8)
    # Delicate tracery inside side fields.
    tube("Gothic side lancet", [(x*.92,-.89,1.35),(x*.93,-.89,2.02),(x*1.08,-.89,2.28),(x*1.23,-.89,2.02),(x*1.23,-.89,1.35)], .022, gold)

# Centre crest: layered quatrefoil, lapis shield and a crown-shaped pinnacle.
for radius in (.36, .22):
    tube("Quatrefoil medallion", [(radius*math.cos(a*math.pi/16),-.94,3.10+radius*math.sin(a*math.pi/16)) for a in range(32)], .025, gold, True)
for side in (-1, 1):
    tube("Crest diamond", [(0,-.96,3.60),(side*.38,-.96,3.20),(0,-.96,2.83),(-side*.38,-.96,3.20)], .047, gold)
sphere("Lapis crest cabochon", (0,-.985,3.22), (.17,.045,.23), gem, 16, 12)
for x in (-.22, 0, .22):
    base = 3.67 if x else 3.88
    cylinder_between("Crown fleur-de-lis spear", (x,-.72,base), (x,-.72,base+.28+(.13 if x==0 else 0)), .043, gold, 8, .008)

# Lower apron: mirrored open scrolls form a visible carved silhouette below the seat.
for side in (-1,1):
    tube("Openwork apron volute", [(0,-.88,.52),(side*.32,-.91,.45),(side*.62,-.91,.53),
         (side*.75,-.91,.76),(side*.64,-.91,.90),(side*.49,-.91,.82),(side*.52,-.91,.69),
         (side*.67,-.91,.69)], .045, gold)
    tube("Foot leaf scroll", [(side*.88,-.88,.32),(side*1.04,-.89,.48),(side*1.17,-.89,.65),
         (side*1.24,-.89,.81)], .058, gold)
    cylinder_between("Turned front leg", (side*1.18,-.23,.31), (side*1.18,-.23,.77), .095, gold, 12, .12)
    sphere("Foot rosette", (side*1.18,-.89,.38), (.13,.05,.13), gold, 14, 8)
for i in range(5):
    x = (i-2)*.20
    sphere("Apron hammered stud", (x,-.93,.55+(.10 if i==2 else 0)), (.04,.025,.04), gold, 10, 6)

# Fine engraved bands and edge beading catch candlelight without excessive triangles.
for z in (.50,.59,.78,1.10,3.60):
    tube("Fine chased horizontal beading", [(-1.28,-.90,z),(1.28,-.90,z)], .015, gold)

# Collapse each material to one mesh draw surface and preserve the four PBR material slots.
for mat, objects in parts.items():
    bpy.ops.object.select_all(action="DESELECT")
    for o in objects:
        o.select_set(True)
    bpy.context.view_layer.objects.active = objects[0]
    bpy.ops.object.join()
    joined = bpy.context.object
    joined.name = "Throne_" + mat.name.replace(" ", "_")
    joined.data.name = joined.name + "_Mesh"

for image in bpy.data.images:
    if image.source == "FILE":
        image.pack()

bpy.ops.object.select_all(action="SELECT")
bpy.context.view_layer.objects.active = bpy.data.objects[0]
bpy.context.view_layer.update()
triangles = sum(len(obj.data.polygons) for obj in bpy.data.objects if obj.type == "MESH")
bpy.ops.wm.save_as_mainfile(filepath=str(WORK / "royal_throne_gothic.blend"))
bpy.ops.export_scene.gltf(filepath=str(OUT), export_format="GLB", use_selection=False,
                          export_apply=True, export_texcoords=True, export_normals=True,
                          export_materials="NONE", export_cameras=False, export_lights=False)
print("THRONE_EXPORT", OUT, "triangles=", triangles, "bytes=", OUT.stat().st_size)
