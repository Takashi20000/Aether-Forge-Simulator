"""Gera a Forja Central low-poly e exporta FBX compatível com Roblox."""
import bpy
import bmesh
import math
import os
from mathutils import Vector

ROOT = os.path.abspath(os.path.join(os.path.dirname(__file__), ".."))
OUT = os.path.join(ROOT, "assets", "models")
os.makedirs(OUT, exist_ok=True)

# 1. Cena em unidades métricas (1 unit = 1 m; 1 stud ~= 0.28 m).
scene = bpy.context.scene
scene.unit_settings.system = 'METRIC'
scene.unit_settings.scale_length = 1.0
scene.unit_settings.length_unit = 'METERS'

# Limpeza dos objetos padrão.
bpy.ops.object.select_all(action='SELECT')
bpy.ops.object.delete(use_global=False)
for data in (bpy.data.meshes, bpy.data.materials, bpy.data.cameras, bpy.data.lights):
    for block in list(data):
        if block.users == 0:
            data.remove(block)


def material(nome, cor, metal=0.0, rough=0.75):
    m = bpy.data.materials.new(name=nome)
    m.diffuse_color = (*cor, 1.0)
    m.use_nodes = True
    p = m.node_tree.nodes.get("Principled BSDF")
    p.inputs["Base Color"].default_value = (*cor, 1.0)
    p.inputs["Roughness"].default_value = rough
    p.inputs["Metallic"].default_value = metal
    p.inputs["Specular IOR Level"].default_value = 0.25
    return m

mat_stone = material("Mat_Stone_Base", (0.38, 0.40, 0.45), rough=0.85)
mat_metal = material("Mat_Metal_Anvil", (0.22, 0.24, 0.28), metal=0.6, rough=0.6)
mat_magma = material("Mat_Magma_Core", (1.0, 0.38, 0.08), rough=0.7)
mat_crystal = material("Mat_Crystal_Brazier", (0.35, 0.85, 1.0), rough=0.65)


def new_mesh(name, verts, faces, mat):
    mesh = bpy.data.meshes.new(name + "_Mesh")
    mesh.from_pydata(verts, [], faces)
    mesh.update()
    obj = bpy.data.objects.new(name, mesh)
    bpy.context.collection.objects.link(obj)
    obj.data.materials.append(mat)
    return obj


def cylinder(name, radius, depth, sides, mat, z):
    bpy.ops.mesh.primitive_cylinder_add(vertices=sides, radius=radius, depth=depth, location=(0, 0, z))
    obj = bpy.context.object
    obj.name = name
    obj.data.materials.append(mat)
    return obj


# Base circular de pedra com dois degraus.
cylinder("Forja_Base_Inferior", 1.55, 0.16, 16, mat_stone, 0.08)
cylinder("Forja_Base_Superior", 1.25, 0.12, 16, mat_stone, 0.22)

# Anel de lava entre os degraus (malha anular simples).
verts, faces = [], []
seg = 16
for i in range(seg):
    a = i * 2 * math.pi / seg
    verts.append((1.28 * math.cos(a), 1.28 * math.sin(a), 0.17))
    verts.append((1.48 * math.cos(a), 1.48 * math.sin(a), 0.17))
for i in range(seg):
    j = (i + 1) % seg
    faces.append((2*i, 2*j, 2*j+1, 2*i+1))
new_mesh("Forja_Anel_Magma", verts, faces, mat_magma)

# Bigorna: corpo, topo e chifre cônico.
bpy.ops.mesh.primitive_cube_add(size=1, location=(0, 0, 0.62))
anvil = bpy.context.object
anvil.name = "Forja_Bigorna_Corpo"
anvil.dimensions = (0.62, 0.34, 0.60)
anvil.data.materials.append(mat_metal)

bpy.ops.mesh.primitive_cube_add(size=1, location=(0, 0, 0.98))
topo = bpy.context.object
topo.name = "Forja_Bigorna_Topo"
topo.dimensions = (1.05, 0.42, 0.16)
topo.data.materials.append(mat_metal)

bpy.ops.mesh.primitive_cone_add(vertices=8, radius1=0.21, radius2=0.02, depth=0.62, location=(0.72, 0, 0.98))
chifre = bpy.context.object
chifre.name = "Forja_Bigorna_Chifre"
chifre.rotation_euler[1] = math.pi / 2
chifre.data.materials.append(mat_metal)

# Núcleo de magma flutuando sobre a bigorna.
bpy.ops.mesh.primitive_ico_sphere_add(subdivisions=1, radius=0.22, location=(0, 0, 1.42))
core = bpy.context.object
core.name = "Forja_Nucleo_Magma"
core.data.materials.append(mat_magma)

# Quatro pilares com braseiros de cristal.
for i in range(4):
    a = i * math.pi / 2 + math.pi / 4
    x, y = 1.30 * math.cos(a), 1.30 * math.sin(a)
    bpy.ops.mesh.primitive_cylinder_add(vertices=8, radius=0.10, depth=0.90, location=(x, y, 0.65))
    p = bpy.context.object
    p.name = "Forja_Pilar_%d" % (i + 1)
    p.data.materials.append(mat_stone)
    bpy.ops.mesh.primitive_ico_sphere_add(subdivisions=0, radius=0.16, location=(x, y, 1.18))
    g = bpy.context.object
    g.name = "Forja_Braseiro_%d" % (i + 1)
    g.data.materials.append(mat_crystal)

# Limpeza topológica e normais.
for obj in list(bpy.context.scene.objects):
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
        poly.use_smooth = False  # Flat shading
    bpy.context.view_layer.objects.active = obj
    bpy.ops.object.transform_apply(location=False, rotation=True, scale=True)
    # Origem na base inferior central.
    bpy.context.scene.cursor.location = (obj.location.x, obj.location.y, 0.0)
    bpy.ops.object.origin_set(type='ORIGIN_CURSOR')

# 4. Inspeção visual: render Workbench da cena.
bpy.ops.object.camera_add(location=(3.6, -4.2, 2.6))
cam = bpy.context.object
direction = Vector((0, 0, 0.7)) - cam.location
cam.rotation_euler = direction.to_track_quat('-Z', 'Y').to_euler()
scene.camera = cam
scene.render.engine = 'BLENDER_WORKBENCH'
scene.render.resolution_x = 960
scene.render.resolution_y = 720
scene.render.resolution_percentage = 100
scene.display.shading.light = 'STUDIO'
scene.display.shading.color_type = 'MATERIAL'
scene.render.filepath = os.path.join(OUT, "ForjaCentral_preview.png")
bpy.ops.render.render(write_still=True)

# 5. Exportação FBX com parâmetros anti-escala.
bpy.ops.object.select_all(action='DESELECT')
for obj in bpy.context.scene.objects:
    if obj.type == 'MESH':
        obj.select_set(True)
bpy.context.view_layer.objects.active = next(o for o in scene.objects if o.type == 'MESH')

fbx = os.path.join(OUT, "ForjaCentral.fbx")
bpy.ops.export_scene.fbx(
    filepath=fbx,
    use_selection=True,
    global_scale=0.01,
    apply_unit_scale=True,
    apply_scale_options='FBX_SCALE_ALL',
    bake_space_transform=True,
    object_types={'MESH'},
    mesh_smooth_type='FACE',
    add_leaf_bones=False,
)

tris = sum(len(p.vertices) - 2 for o in scene.objects if o.type == 'MESH' for p in o.data.polygons)
xs = [v.co.x for o in scene.objects if o.type == 'MESH' for v in o.data.vertices]
ys = [v.co.y for o in scene.objects if o.type == 'MESH' for v in o.data.vertices]
zs = [v.co.z for o in scene.objects if o.type == 'MESH' for v in o.data.vertices]
dims = (max(xs) - min(xs), max(ys) - min(ys), max(zs) - min(zs))
print("RESULT triangulos=%d dimensoes_m=%.3f,%.3f,%.3f dimensoes_studs=%.1f,%.1f,%.1f fbx=%s" % (
    tris, dims[0], dims[1], dims[2], dims[0]/0.28, dims[1]/0.28, dims[2]/0.28, fbx))
