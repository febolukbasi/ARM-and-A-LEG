"""Renders part GLBs side by side. Needs: pip install bpy
Usage: python render_part.py OUT.png WIDTH SAMPLES TURN_DEGREES IN.glb [IN.glb ...]"""
import math
import os
import sys
import bpy
from mathutils import Vector

out, (w, spp, turn) = os.path.abspath(sys.argv[1]), map(int, sys.argv[2:5])
files = sys.argv[5:]
bpy.ops.wm.read_factory_settings(use_empty=True)
sc = bpy.context.scene
GAP = .36
span, tall = GAP * len(files), 0
for i, f in enumerate(files):
    old = set(sc.objects)
    bpy.ops.import_scene.gltf(filepath=os.path.abspath(f))
    new = [o for o in sc.objects if o not in old]
    piv = bpy.data.objects.new("pivot", None)
    sc.collection.objects.link(piv)
    for o in new:
        if o.parent is None:
            o.parent = piv
        if o.type != "MESH":
            continue
        tall = max(tall, max(o.dimensions.z + o.location.z, max((o.matrix_world @ v.co).z for v in o.data.vertices)))
        o.data.polygons.foreach_set("use_smooth", [True] * len(o.data.polygons))
        nt = o.data.materials[0].node_tree
        b = next(n for n in nt.nodes if n.type == "BSDF_PRINCIPLED")
        if not b.inputs["Base Color"].is_linked:
            n = nt.nodes.new("ShaderNodeVertexColor")
            n.layer_name = o.data.color_attributes[0].name
            nt.links.new(n.outputs[0], b.inputs["Base Color"])
    piv.location.x = (i - (len(files) - 1) / 2) * GAP - .05
    piv.rotation_euler.z = math.radians(turn)
h = int(w * (tall + .14) / (span + .06))
bpy.ops.mesh.primitive_plane_add(size=8, location=(0, 0, -.004))
fl = bpy.data.materials.new("floor"); fl.use_nodes = True
b = next(n for n in fl.node_tree.nodes if n.type == "BSDF_PRINCIPLED")
b.inputs["Base Color"].default_value = (.035, .04, .045, 1); b.inputs["Roughness"].default_value = .28
bpy.context.object.data.materials.append(fl)
def area(loc, power, color, size):
    l = bpy.data.lights.new("l", "AREA"); l.energy, l.color, l.size = power, color, size
    o = bpy.data.objects.new("l", l); o.location = loc
    o.rotation_euler = (Vector((0, 0, tall * .45)) - Vector(loc)).to_track_quat("-Z", "Y").to_euler()
    sc.collection.objects.link(o)
area((-.9, -1.2, 1.2), 44, (1, .80, .58), .5)
area((1.3, -.7, .7), 18, (.55, .72, 1), .7)
area((.3, 1.2, 1.1), 55, (1, .55, .25), .5)
cam = bpy.data.objects.new("c", bpy.data.cameras.new("c")); cam.data.type, cam.data.ortho_scale = "ORTHO", max(span + .06, tall + .14)
cam.location = (0, -4, tall * .5 + .55); sc.collection.objects.link(cam); sc.camera = cam
cam.rotation_euler = (Vector((0, 0, tall * .5 - .01)) - cam.location).to_track_quat("-Z", "Y").to_euler()
wd = bpy.data.worlds.new("w"); sc.world = wd; wd.use_nodes = True
bg = next(n for n in wd.node_tree.nodes if n.type == "BACKGROUND"); bg.inputs[0].default_value = (.02, .028, .04, 1)
sc.render.engine = "CYCLES"; sc.cycles.samples = spp; sc.cycles.use_denoising = True
sc.render.resolution_x, sc.render.resolution_y = w, h
sc.render.filepath = out
bpy.ops.render.render(write_still=True)
