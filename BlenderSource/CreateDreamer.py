import bpy
import math
import os
from mathutils import Vector


HERE = os.path.dirname(os.path.abspath(__file__))
PROJECT = os.path.dirname(HERE)
BLEND_PATH = os.path.join(HERE, "little_dreamer.blend")
GLB_PATH = os.path.join(PROJECT, "little_dreamer.glb")
PREVIEW_PATH = os.path.join(HERE, "little_dreamer_preview.png")


bpy.ops.object.select_all(action="SELECT")
bpy.ops.object.delete(use_global=False)

bpy.ops.object.empty_add(type="PLAIN_AXES", location=(0, 0, 0))
hero_root = bpy.context.object
hero_root.name = "Mori_DreamGuide"
hero_objects = [hero_root]


def make_material(name, color, metallic=0.0, roughness=0.7, glow=None):
    mat = bpy.data.materials.new(name)
    mat.diffuse_color = (*color, 1)
    mat.metallic = metallic
    mat.roughness = roughness
    mat.use_nodes = True
    shader = mat.node_tree.nodes.get("Principled BSDF")
    shader.inputs["Base Color"].default_value = (*color, 1)
    shader.inputs["Metallic"].default_value = metallic
    shader.inputs["Roughness"].default_value = roughness
    emission_socket = shader.inputs.get("Emission Color")
    if glow and emission_socket:
        emission_socket.default_value = (*glow, 1)
        shader.inputs["Emission Strength"].default_value = 1.3
    return mat


body_mat = make_material("Midnight plum velvet", (0.19, 0.16, 0.34), roughness=0.82)
face_mat = make_material("Moonlit lavender face", (0.73, 0.72, 0.9), roughness=0.55)
teal_mat = make_material("Sea-glass teal", (0.24, 0.73, 0.72), metallic=0.14, roughness=0.38)
gold_mat = make_material("Starlight brass", (0.95, 0.67, 0.27), metallic=0.48, roughness=0.31, glow=(0.3, 0.13, 0.025))
eye_mat = make_material("Warm dream eyes", (1.0, 0.82, 0.45), roughness=0.24, glow=(0.9, 0.43, 0.08))
dark_mat = make_material("Ink-purple details", (0.11, 0.075, 0.18), roughness=0.46)
vial_mat = make_material("Glow potion glass", (0.29, 0.65, 0.89), metallic=0.12, roughness=0.25, glow=(0.13, 0.42, 0.78))


def finish(obj, name, material, bevel=0.04, smooth=True):
    obj.name = name
    if material:
        obj.data.materials.append(material)
    obj.parent = hero_root
    hero_objects.append(obj)
    if smooth and hasattr(obj.data, "polygons"):
        for poly in obj.data.polygons:
            poly.use_smooth = True
    if bevel and obj.type == "MESH":
        bevel_mod = obj.modifiers.new("Soft handmade edges", "BEVEL")
        bevel_mod.width = bevel
        bevel_mod.segments = 3
        obj.modifiers.new("Soft studio normals", "WEIGHTED_NORMAL")
    return obj


def sphere(name, location, scale, material, segments=32):
    bpy.ops.mesh.primitive_uv_sphere_add(segments=segments, ring_count=20, radius=1, location=location)
    obj = bpy.context.object
    obj.scale = scale
    bpy.ops.object.transform_apply(location=False, rotation=False, scale=True)
    return finish(obj, name, material, bevel=0)


def cube(name, location, dimensions, material, bevel=0.05, rotation=None):
    bpy.ops.mesh.primitive_cube_add(size=1, location=location)
    obj = bpy.context.object
    obj.dimensions = dimensions
    bpy.ops.object.transform_apply(location=False, rotation=False, scale=True)
    if rotation:
        obj.rotation_euler = rotation
    return finish(obj, name, material, bevel=bevel, smooth=False)


def cylinder(name, location, radius, depth, material, vertices=32):
    bpy.ops.mesh.primitive_cylinder_add(vertices=vertices, radius=radius, depth=depth, location=location)
    obj = bpy.context.object
    return finish(obj, name, material, bevel=0.025, smooth=True)


def cone(name, location, radius, depth, material, rotation=None):
    bpy.ops.mesh.primitive_cone_add(vertices=32, radius1=radius, radius2=0.025, depth=depth, location=location)
    obj = bpy.context.object
    if rotation:
        obj.rotation_euler = rotation
    return finish(obj, name, material, bevel=0.025, smooth=True)


def star_mesh(name, center, outer_radius, inner_radius, material):
    cx, cy, cz = center
    verts = []
    for i in range(10):
        angle = math.pi / 2 + i * math.pi / 5
        radius = outer_radius if i % 2 == 0 else inner_radius
        verts.append((cx + math.cos(angle) * radius, cy, cz + math.sin(angle) * radius))
    mesh = bpy.data.meshes.new(name + " mesh")
    mesh.from_pydata(verts, [], [tuple(range(10))])
    mesh.materials.append(material)
    obj = bpy.data.objects.new(name, mesh)
    bpy.context.collection.objects.link(obj)
    return finish(obj, name, material, bevel=0, smooth=False)


# Mori is a rounded, star-tufted dream sprite with a visible science vial.
# Its silhouette and colors are original and distinct from the reference game's characters.
sphere("Velvet teardrop body", (0, 0.02, 0.72), (0.5, 0.38, 0.67), body_mat)
sphere("Round moon face", (0, -0.16, 1.48), (0.48, 0.4, 0.46), face_mat)
sphere("Plum cap", (0, -0.02, 1.73), (0.51, 0.43, 0.31), body_mat)

# A pair of soft star tufts gives the mascot an unmistakable silhouette.
cone("Left star tuft", (-0.29, -0.015, 2.01), 0.16, 0.39, teal_mat, (0, -0.27, -0.17))
cone("Right star tuft", (0.3, -0.005, 2.02), 0.16, 0.41, gold_mat, (0, 0.22, 0.12))
sphere("Left tuft tip", (-0.34, -0.02, 2.19), (0.075, 0.075, 0.08), gold_mat)
sphere("Right tuft tip", (0.34, -0.01, 2.2), (0.075, 0.075, 0.08), teal_mat)

for x in (-0.16, 0.16):
    sphere("Dreamlight eye", (x, -0.535, 1.51), (0.075, 0.045, 0.095), dark_mat)
    sphere("Eye sparkle", (x - 0.018, -0.577, 1.545), (0.021, 0.014, 0.024), eye_mat)

# Little cape and sleeves.
cape_verts = [
    (-0.37, 0.24, 1.23), (0.37, 0.24, 1.23),
    (0.54, 0.41, 0.43), (-0.54, 0.41, 0.43),
    (0, 0.52, 0.29),
]
cape_faces = [(0, 1, 2, 4, 3)]
cape_mesh = bpy.data.meshes.new("Small comet cape mesh")
cape_mesh.from_pydata(cape_verts, [], cape_faces)
cape_mesh.materials.append(teal_mat)
cape = bpy.data.objects.new("Small comet cape", cape_mesh)
bpy.context.collection.objects.link(cape)
finish(cape, "Small comet cape", teal_mat, bevel=0, smooth=False)

for x in (-0.47, 0.47):
    sphere("Little mitten", (x, -0.03, 0.95), (0.19, 0.2, 0.22), body_mat)
    sphere("Boot", (x * 0.56, 0.02, 0.13), (0.19, 0.29, 0.16), dark_mat)

star_mesh("Chest star badge", (0, -0.378, 0.88), 0.17, 0.075, gold_mat)

# A small glass vial is held beside Mori as a link to the science missions.
cylinder("Vial glass", (0.69, -0.17, 0.91), 0.12, 0.4, vial_mat)
cylinder("Vial brass stopper", (0.69, -0.17, 1.15), 0.14, 0.1, gold_mat)
cylinder("Vial potion", (0.69, -0.17, 0.82), 0.095, 0.16, teal_mat)
cube("Vial label", (0.69, -0.296, 0.94), (0.12, 0.018, 0.09), face_mat, bevel=0.012)

# Presentation camera and lights remain in the editable Blender file only.
bpy.ops.object.light_add(type="AREA", location=(3.0, -4.5, 5.0))
warm_light = bpy.context.object
warm_light.name = "Warm key light"
warm_light.data.energy = 520
warm_light.data.shape = "DISK"
warm_light.data.size = 4.0
warm_light.rotation_euler = (Vector((0, 0, 1.15)) - warm_light.location).to_track_quat("-Z", "Y").to_euler()

bpy.ops.object.light_add(type="AREA", location=(-3.2, 1.8, 3.5))
rim_light = bpy.context.object
rim_light.name = "Cool rim light"
rim_light.data.energy = 340
rim_light.data.color = (0.3, 0.62, 1.0)
rim_light.data.size = 3.0
rim_light.rotation_euler = (Vector((0, 0, 1.2)) - rim_light.location).to_track_quat("-Z", "Y").to_euler()

bpy.ops.object.camera_add(location=(3.15, -7.0, 3.0))
camera = bpy.context.object
camera.name = "Mori portrait camera"
camera.rotation_euler = (Vector((0.05, 0.0, 1.18)) - camera.location).to_track_quat("-Z", "Y").to_euler()
camera.data.type = "ORTHO"
camera.data.ortho_scale = 3.65

scene = bpy.context.scene
scene.camera = camera
scene.render.engine = "BLENDER_EEVEE"
scene.render.resolution_x = 900
scene.render.resolution_y = 900
scene.render.resolution_percentage = 100
scene.render.image_settings.file_format = "PNG"
scene.render.filepath = PREVIEW_PATH
scene.world.color = (0.035, 0.04, 0.085)
scene.render.film_transparent = False
bpy.ops.wm.save_as_mainfile(filepath=BLEND_PATH)
bpy.ops.render.render(write_still=True)

# Export the mascot only; keep the portrait camera and studio lights in the .blend.
bpy.ops.object.select_all(action="DESELECT")
for obj in hero_objects:
    obj.select_set(True)
bpy.context.view_layer.objects.active = hero_root
bpy.ops.export_scene.gltf(
    filepath=GLB_PATH,
    export_format="GLB",
    export_apply=True,
    use_selection=True,
    export_cameras=False,
    export_lights=False,
)
