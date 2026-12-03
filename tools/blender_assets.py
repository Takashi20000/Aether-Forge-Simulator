"""Gera AetherPickaxe e RunicAnvil low-poly com fluxo Roblox-ready."""
import bpy
import bmesh
import math
import os
from mathutils import Vector

ROOT = os.path.abspath(os.path.join(os.path.dirname(__file__), ".."))
OUT = os.path.join(ROOT, "assets", "models")
os.makedirs(OUT, exist_ok=True)
STUD = 0.28


def setup():
    bpy.ops.object.select_all(action='SELECT')
    bpy.ops.object.delete(use_global=False)
    for data in (bpy.data.meshes, bpy.data.materials, bpy.data.cameras, bpy.data.lights):
        for block in list(data):
            if block.users == 0:
                data.remove(block)
    s = bpy.context.scene
    s.unit_settings.system = 'METRIC'
    s.unit_settings.scale_length = 1.0
    s.unit_settings.length_unit = 'METERS'
    return s


def mat(nome, cor, metal=0.0, rough=0.75, emission=None, strength=0.0):
    m = bpy.data.materials.new(name=nome)
    m.diffuse_color = (*cor, 1.0)
    m.use_nodes = True
    p = m.node_tree.nodes.get("Principled BSDF")
    p.inputs["Base Color"].default_value = (*cor, 1.0)
    p.inputs["Roughness"].default_value = rough
    p.inputs["Metallic"].default_value = metal
    p.inputs["Specular IOR Level"].default_value = 0.25
    if emission:
        p.inputs["Emission Color"].default_value = (*emission, 1.0)
        p.inputs["Emission Strength"].default_value = strength
    return m


def new_mesh(name, verts, faces, material):
    mesh = bpy.data.meshes.new(name + "_Mesh")
    mesh.from_pydata(verts, [], faces)
    mesh.update()
    obj = bpy.data.objects.new(name, mesh)
    bpy.context.collection.objects.link(obj)
    obj.data.materials.append(material)
    return obj


def finish(asset_name, scene):
    for obj in list(scene.objects):
        if obj.type != 'MESH':
            continue
        bm = bmesh.new()
        bm.from_mesh(obj.data)
        bmesh.ops.remove_doubles(bm, verts=bm.verts, dist=0.0001)
        bmesh.ops.recalc_face_normals(bm, faces=bm.faces)
        bm.to_mesh(obj.data)
        bm.free()
        obj.data.update()
        for poly in obj.data.polygons:
            poly.use_smooth = False
        bpy.context.view_layer.objects.active = obj
        bpy.ops.object.transform_apply(location=False, rotation=True, scale=True)
        # Arestas vivas em ângulos agudos (sem custo de polígono).
        bm = bmesh.new(); bm.from_mesh(obj.data)
        for edge in bm.edges:
            if len(edge.link_faces) == 2 and edge.link_faces[0].normal.dot(edge.link_faces[1].normal) < 0.55:
                edge.smooth = False
        bm.to_mesh(obj.data); bm.free()
    # Render de inspeção (frente em -Y).
    bpy.ops.object.camera_add(location=(2.6, -3.4, 2.1))
    cam = bpy.context.object
    cam.rotation_euler = (Vector((0, 0, 0.5)) - cam.location).to_track_quat('-Z', 'Y').to_euler()
    scene.camera = cam
    scene.render.engine = 'BLENDER_WORKBENCH'
    scene.render.resolution_x, scene.render.resolution_y = 960, 720
    scene.render.resolution_percentage = 100
    scene.display.shading.light = 'STUDIO'
    scene.display.shading.color_type = 'MATERIAL'
    scene.render.filepath = os.path.join(OUT, asset_name + "_preview.png")
    bpy.ops.render.render(write_still=True)
    # Exportação FBX com parâmetros anti-escala.
    bpy.ops.object.select_all(action='DESELECT')
    for obj in scene.objects:
        if obj.type == 'MESH':
            obj.select_set(True)
    bpy.context.view_layer.objects.active = next(o for o in scene.objects if o.type == 'MESH')
    fbx = os.path.join(OUT, asset_name + ".fbx")
    bpy.ops.export_scene.fbx(
        filepath=fbx, use_selection=True, global_scale=0.01,
        apply_unit_scale=True, apply_scale_options='FBX_SCALE_ALL',
        bake_space_transform=True, object_types={'MESH'},
        mesh_smooth_type='FACE', add_leaf_bones=False)
    tris = sum(len(p.vertices) - 2 for o in scene.objects if o.type == 'MESH' for p in o.data.polygons)
    xs = [v.co.x for o in scene.objects if o.type == 'MESH' for v in o.data.vertices]
    ys = [v.co.y for o in scene.objects if o.type == 'MESH' for v in o.data.vertices]
    zs = [v.co.z for o in scene.objects if o.type == 'MESH' for v in o.data.vertices]
    dims = (max(xs)-min(xs), max(ys)-min(ys), max(zs)-min(zs))
    print("RESULT %s triangulos=%d dims_m=%.3f,%.3f,%.3f dims_studs=%.1f,%.1f,%.1f fbx=%s" % (
        asset_name, tris, dims[0], dims[1], dims[2],
        dims[0]/STUD, dims[1]/STUD, dims[2]/STUD, fbx))


# ---------------------------------------------------------------- AetherPickaxe
scene = setup()
wood = mat("Mat_Wood_Handle", (0.16, 0.10, 0.07), rough=0.8)
iron = mat("Mat_Iron_Forged", (0.20, 0.22, 0.26), metal=0.85, rough=0.35)
crystal = mat("Mat_Aether_Crystal", (0.20, 0.90, 0.95), rough=0.6,
              emission=(0.15, 0.85, 1.0), strength=0.6)
leather = mat("Mat_Leather_Grip", (0.28, 0.16, 0.09), rough=0.8)

# Cabo levemente curvado: 8 lados, 9 anéis, z de -0.30 a 0.80 (grip em z=0).
verts, faces = [], []
sides, rings = 8, 9
for r in range(rings):
    z = -0.30 + r * (1.10 / (rings - 1))
    x = 0.05 * math.sin((z + 0.30) / 1.10 * math.pi)
    radius = 0.045 if r not in (0, rings-1) else 0.038
    for i in range(sides):
        a = i * 2 * math.pi / sides
        verts.append((x + radius*math.cos(a), radius*math.sin(a), z))
for r in range(rings-1):
    for i in range(sides):
        j = (i+1) % sides
        faces.append((r*sides+i, r*sides+j, (r+1)*sides+j, (r+1)*sides+i))
faces.append(tuple(range(sides-1, -1, -1)))
faces.append(tuple((rings-1)*sides+i for i in range(sides)))
new_mesh("AetherPickaxe_Handle", verts, faces, wood)

# Pomo metálico na base e faixas de couro/metal no meio.
def ring_cyl(name, z, radius, depth, material):
    bpy.ops.mesh.primitive_cylinder_add(vertices=8, radius=radius, depth=depth, location=(0, 0, z))
    o = bpy.context.object; o.name = name; o.data.materials.append(material); return o
ring_cyl("AetherPickaxe_Pommel", -0.27, 0.065, 0.07, iron)
ring_cyl("AetherPickaxe_GripBand", 0.02, 0.052, 0.13, leather)
ring_cyl("AetherPickaxe_MidBand", 0.46, 0.052, 0.06, iron)

# Cabeça de metal forjado (bloco com chanfros simples).
bpy.ops.mesh.primitive_cube_add(size=1, location=(0.03, 0.0, 0.82))
head = bpy.context.object
head.name = "AetherPickaxe_Head"; head.dimensions = (0.14, 0.34, 0.16)
head.data.materials.append(iron)
bpy.ops.mesh.primitive_cylinder_add(vertices=8, radius=0.075, depth=0.18, location=(0.03, 0, 0.82))
head.data.materials.append(iron)

# Ponta principal: cristal afiado apontando para -Y.
def spike(name, y0, y1, z, half_w, half_h, material, sharp=True):
    v = [
        (0, y0, z-half_h), (half_w, y0, z), (0, y0, z+half_h), (-half_w, y0, z),
        (0, y1, z),
    ]
    f = [(0,1,4),(1,2,4),(2,3,4),(3,0,4),(3,2,1,0)]
    return new_mesh(name, v, f, material)
spike("AetherPickaxe_Crystal_Main", -0.14, -0.78, 0.82, 0.10, 0.13, crystal)
spike("AetherPickaxe_Crystal_Secondary", 0.14, 0.48, 0.82, 0.16, 0.11, crystal)

finish("AetherPickaxe", scene)

# ------------------------------------------------------------------ RunicAnvil
scene = setup()
stone = mat("Mat_Runic_Stone", (0.30, 0.33, 0.40), rough=0.82)
anvil_iron = mat("Mat_Anvil_Iron", (0.23, 0.25, 0.30), metal=0.75, rough=0.4)
rune = mat("Mat_Rune_Glow", (0.45, 0.80, 1.0), rough=0.6,
           emission=(0.25, 0.75, 1.0), strength=0.8)

# Base de pedra escalonada (pivô em Z=0).
bpy.ops.mesh.primitive_cylinder_add(vertices=12, radius=1.30, depth=0.18, location=(0, 0, 0.09))
bpy.context.object.name = "RunicAnvil_Base"; bpy.context.object.data.materials.append(stone)
bpy.ops.mesh.primitive_cylinder_add(vertices=12, radius=1.02, depth=0.14, location=(0, 0, 0.25))
bpy.context.object.name = "RunicAnvil_Step"; bpy.context.object.data.materials.append(stone)

# Anel rúnic luminoso na base.
v, f = [], []
seg = 12
for i in range(seg):
    a = i*2*math.pi/seg
    v.append((1.05*math.cos(a), 1.05*math.sin(a), 0.33))
    v.append((1.25*math.cos(a), 1.25*math.sin(a), 0.33))
for i in range(seg):
    j = (i+1) % seg
    f.append((2*i, 2*j, 2*j+1, 2*i+1))
new_mesh("RunicAnvil_RuneRing", v, f, rune)

# Corpo da bigorna, topo e chifre.
def box(name, loc, dim, material):
    bpy.ops.mesh.primitive_cube_add(size=1, location=loc)
    o = bpy.context.object; o.name = name; o.dimensions = dim; o.data.materials.append(material); return o
box("RunicAnvil_Body", (0, 0, 0.70), (0.62, 0.38, 0.62), anvil_iron)
box("RunicAnvil_Top", (0, 0, 1.07), (1.08, 0.46, 0.16), anvil_iron)
bpy.ops.mesh.primitive_cone_add(vertices=8, radius1=0.20, radius2=0.02, depth=0.60, location=(0.74, 0, 1.07))
bpy.context.object.name = "RunicAnvil_Horn"
bpy.context.object.rotation_euler[1] = math.pi/2
bpy.context.object.data.materials.append(anvil_iron)

# Cristais rúnicos nos cantos (4 braseiros).
for i in range(4):
    a = i*math.pi/2 + math.pi/4
    x, y = 0.90*math.cos(a), 0.90*math.sin(a)
    bpy.ops.mesh.primitive_cylinder_add(vertices=6, radius=0.09, depth=0.55, location=(x, y, 0.60))
    bpy.context.object.name = "RunicAnvil_Pillar_%d" % (i+1)
    bpy.context.object.data.materials.append(stone)
    bpy.ops.mesh.primitive_ico_sphere_add(subdivisions=0, radius=0.15, location=(x, y, 0.94))
    bpy.context.object.name = "RunicAnvil_RuneGem_%d" % (i+1)
    bpy.context.object.data.materials.append(rune)

finish("RunicAnvil", scene)
