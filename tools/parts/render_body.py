"""Assembles body pieces into standing people. Usage: python render_body.py OUT.png PX_HEIGHT SAMPLES PIECES_DIR HEADS_PATTERN turn,turn,... who[:head] ..."""
import math
import os
import sys
import bpy
from mathutils import Euler, Matrix, Vector

out, px, spp, pieces, heads, turns = os.path.abspath(sys.argv[1]), int(sys.argv[2]), int(sys.argv[3]), sys.argv[4], sys.argv[5], [float(t) for t in sys.argv[6].split(",")]
people = sys.argv[7:]
UPPER, FORE, THIGH, SHIN = .285, .250, .420, .400
bpy.ops.wm.read_factory_settings(use_empty=True)
sc = bpy.context.scene


def load(path, parent, at, scale=(1, 1, 1), rot=(0, 0, 0)):
    old = set(sc.objects)
    bpy.ops.import_scene.gltf(filepath=os.path.abspath(path))
    e = bpy.data.objects.new("j", None)
    sc.collection.objects.link(e)
    e.parent, e.location, e.rotation_euler, e.scale = parent, at, [math.radians(a) for a in rot], scale
    for o in set(sc.objects) - old - {e}:
        if o.parent is None:
            o.parent = e
        if o.type == "MESH":
            o.data.polygons.foreach_set("use_smooth", [True] * len(o.data.polygons))
            nt = o.data.materials[0].node_tree
            b = next(n for n in nt.nodes if n.type == "BSDF_PRINCIPLED")
            if not b.inputs["Base Color"].is_linked:
                n = nt.nodes.new("ShaderNodeVertexColor")
                n.layer_name = o.data.color_attributes[0].name
                nt.links.new(n.outputs[0], b.inputs["Base Color"])
    return e


def person(who, x, turn):
    body, _, head = who.partition(":")
    find = lambda part: next(p for p in (f"{pieces}/{body}_{part}.glb", f"{pieces}/{body}_{part}/{body}_{part}.glb") if os.path.exists(p))
    root = bpy.data.objects.new("person", None)
    sc.collection.objects.link(root)
    root.location, root.rotation_euler = (x, 0, 1.0), (0, 0, math.radians(turn))
    load(find("torso"), root, (0, 0, 0))
    load(find("pelvis"), root, (0, 0, 0))
    load(heads.format(head or body), root, (0, -.008, .592), (1.12,) * 3)
    for s in (1, -1):
        up = load(find("arm_upper"), root, (s * .198, .004, .395), (s, 1, 1), (4, -s * 9, 0))
        lo = load(find("arm_lower"), up, (0, .003, -UPPER), rot=(-14, 0, 0))
        load(find("hand"), lo, (0, -.002, -FORE))
        th = load(find("leg_upper"), root, (s * .098, .004, -.095), (s, 1, 1), (0, -s * 2.0, 0))
        sh = load(find("leg_lower"), th, (0, 0, -THIGH), rot=(2, 0, 0))
        load(find("foot"), sh, (0, .006, -SHIN), rot=(-2, 0, 12))


for i, who in enumerate(people):
    for j, t in enumerate(turns):
        person(who, (i * len(turns) + j) * .80, t)
n = len(people) * len(turns)
bpy.ops.mesh.primitive_plane_add(size=60)
w = bpy.data.materials.new("floor")
b = next(k for k in w.node_tree.nodes if k.type == "BSDF_PRINCIPLED")
b.inputs["Base Color"].default_value, b.inputs["Roughness"].default_value = (.07, .075, .085, 1), .7
bpy.context.object.data.materials.append(w)
dark = os.environ.get("DARK")
for ang, power, color, angle in (((50, 0, -35), .5 if dark else 3.4, (1, .90, .78), 10), ((62, 0, 65), .4 if dark else 1.0, (.55, .74, 1), 40), ((-58, 0, 20), 2.4 if dark else 1.8, (1, .55, .25), 16)):
    l = bpy.data.lights.new("sun", "SUN")
    l.energy, l.color, l.angle = power, color, math.radians(angle)
    o = bpy.data.objects.new("sun", l)
    o.rotation_euler = [math.radians(a) for a in ang]
    sc.collection.objects.link(o)
cam = bpy.data.objects.new("c", bpy.data.cameras.new("c"))
z0, z1 = [float(k) for k in os.environ.get("ZRANGE", "-.04,1.96").split(",")]
W, H = n * .80, z1 - z0
cam.data.type, cam.data.ortho_scale = "ORTHO", max(W, H)
cam.location, cam.rotation_euler = ((n - 1) * .40, -8, (z0 + z1) / 2), (math.radians(90), 0, 0)
sc.collection.objects.link(cam)
sc.camera = cam
wd = bpy.data.worlds.new("w")
sc.world = wd
next(k for k in wd.node_tree.nodes if k.type == "BACKGROUND").inputs[0].default_value = (.03, .035, .045, 1) if dark else (.16, .18, .21, 1)
sc.render.engine, sc.cycles.samples, sc.cycles.use_denoising = "CYCLES", spp, True
sc.render.resolution_x, sc.render.resolution_y = int(px * W / H), px
sc.render.filepath = out
bpy.ops.render.render(write_still=True)
