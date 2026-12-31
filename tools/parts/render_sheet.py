"""Contact sheet of part GLBs. Usage: python render_sheet.py OUT.png COLUMNS TILE_PX SAMPLES IN.glb[@turn] ..."""
import math
import os
import sys
import bpy
from mathutils import Matrix, Vector

out, cols, px, spp = os.path.abspath(sys.argv[1]), *map(int, sys.argv[2:5])
items = sys.argv[5:]
rows = -(-len(items) // cols)
bpy.ops.wm.read_factory_settings(use_empty=True)
sc = bpy.context.scene
for i, it in enumerate(items):
    f, _, turn = it.partition("@")
    old = set(sc.objects)
    bpy.ops.import_scene.gltf(filepath=os.path.abspath(f))
    new = [o for o in sc.objects if o not in old]
    bpy.context.view_layer.update()
    rot = Matrix.Rotation(math.radians(float(turn or 0)), 4, "Z")
    ms = [o for o in new if o.type == "MESH"]
    pts = [rot @ o.matrix_world @ v.co for o in ms for v in list(o.data.vertices)[::7]]
    lo = Vector([min(p[k] for p in pts) for k in range(3)])
    hi = Vector([max(p[k] for p in pts) for k in range(3)])
    s = .84 / max(hi.x - lo.x, hi.z - lo.z)
    pos = Vector((i % cols - (cols - 1) / 2, 0, (rows - 1) / 2 - i // cols + .03))
    m = Matrix.Translation(pos) @ Matrix.Scale(s, 4) @ Matrix.Translation(-(lo + hi) / 2) @ rot
    piv = bpy.data.objects.new("pivot", None)
    sc.collection.objects.link(piv)
    for o in new:
        if o.parent is None:
            o.parent = piv
    piv.matrix_world = m
    for o in ms:
        o.data.polygons.foreach_set("use_smooth", [True] * len(o.data.polygons))
        nt = o.data.materials[0].node_tree
        b = next(n for n in nt.nodes if n.type == "BSDF_PRINCIPLED")
        if not b.inputs["Base Color"].is_linked:
            n = nt.nodes.new("ShaderNodeVertexColor")
            n.layer_name = o.data.color_attributes[0].name
            nt.links.new(n.outputs[0], b.inputs["Base Color"])
bpy.ops.mesh.primitive_plane_add(size=80, location=(0, 1.1, 0), rotation=(math.radians(90), 0, 0))
w = bpy.data.materials.new("wall")
b = next(n for n in w.node_tree.nodes if n.type == "BSDF_PRINCIPLED")
b.inputs["Base Color"].default_value, b.inputs["Roughness"].default_value = (.045, .055, .065, 1), .9
bpy.context.object.data.materials.append(w)
for ang, power, color, angle in (((52, 0, -38), 3.6, (1, .90, .78), 14), ((70, 0, 62), 1.1, (.60, .76, 1), 40), ((-60, 0, 20), 2.0, (1, .62, .38), 20)):
    l = bpy.data.lights.new("sun", "SUN")
    l.energy, l.color, l.angle = power, color, math.radians(angle)
    o = bpy.data.objects.new("sun", l)
    o.rotation_euler = [math.radians(a) for a in ang]
    sc.collection.objects.link(o)
cam = bpy.data.objects.new("c", bpy.data.cameras.new("c"))
cam.data.type, cam.data.ortho_scale = "ORTHO", max(cols, rows)
cam.location, cam.rotation_euler = (0, -8, 0), (math.radians(90), 0, 0)
sc.collection.objects.link(cam)
sc.camera = cam
wd = bpy.data.worlds.new("w")
sc.world = wd
next(n for n in wd.node_tree.nodes if n.type == "BACKGROUND").inputs[0].default_value = (.10, .11, .13, 1)
sc.render.engine, sc.cycles.samples, sc.cycles.use_denoising = "CYCLES", spp, True
sc.render.resolution_x, sc.render.resolution_y = cols * px, rows * px
sc.render.filepath = out
bpy.ops.render.render(write_still=True)
