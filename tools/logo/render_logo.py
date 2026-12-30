"""Title logo: chunky crooked letters, with the severed leg as the L. Transparent background.
Layout follows docs/reference/title-sketch.png loosely, it is not traced.
Usage: python render_logo.py FONT.ttf LEG.glb OUT.png WIDTH SAMPLES"""
import math
import os
import sys
import bpy
from mathutils import Vector

font, leg, out = map(os.path.abspath, sys.argv[1:4])
width, spp = int(sys.argv[4]), int(sys.argv[5])
bpy.ops.wm.read_factory_settings(use_empty=True)
sc = bpy.context.scene
import random
random.seed(5)
FONT = bpy.data.fonts.load(font)


def material(name, color, rough, grime=None):
    m = bpy.data.materials.new(name)
    m.use_nodes = True
    nt = m.node_tree
    p = next(n for n in nt.nodes if n.type == "BSDF_PRINCIPLED")
    p.inputs["Base Color"].default_value, p.inputs["Roughness"].default_value = (*color, 1), rough
    if grime:                                   # worn, stained paint
        co, tex, ramp, bump = [nt.nodes.new("ShaderNode" + k) for k in ("TexCoord", "TexNoise", "ValToRGB", "Bump")]
        tex.inputs["Scale"].default_value, tex.inputs["Detail"].default_value, tex.inputs["Roughness"].default_value = 5, 9, .68
        ramp.color_ramp.elements[0].position, ramp.color_ramp.elements[1].position = .36, .56
        ramp.color_ramp.elements[0].color, ramp.color_ramp.elements[1].color = (*grime, 1), (*color, 1)
        bump.inputs["Strength"].default_value, bump.inputs["Distance"].default_value = .5, .012
        nt.links.new(co.outputs["Object"], tex.inputs["Vector"])
        nt.links.new(tex.outputs[0], ramp.inputs[0])
        nt.links.new(ramp.outputs[0], p.inputs["Base Color"])
        nt.links.new(tex.outputs[0], bump.inputs["Height"])
        nt.links.new(bump.outputs[0], p.inputs["Normal"])
    return m


PAINT = material("paint", (.80, .70, .50), .5, (.27, .16, .08))
SIDE = material("side", (.17, .012, .012), .45)
BLOOD = material("drip", (.20, .002, .004), .07)


def drip(x, z, length, r):
    c = bpy.data.curves.new("drip", "CURVE")
    c.dimensions, c.bevel_depth, c.bevel_resolution, c.use_fill_caps = "3D", r, 6, True
    s = c.splines.new("NURBS")
    pts = [(-.10, .1), (-.07, 1.1), (.0, 1.7), (.14, 1.05), (.35, .62), (.7, .5), (.88, .8), (.96, 1.15), (1.0, .95), (1.035, .15)]
    s.points.add(len(pts) - 1)
    for q, (t, w) in zip(s.points, pts):
        q.co, q.radius = (x, -.115, z + .03 - (length + .03) * t, 1), w
    s.use_endpoint_u, s.order_u = True, 4
    c.materials.append(BLOOD)
    sc.collection.objects.link(bpy.data.objects.new("drip", c))


# text, centre x, centre z, size, tilt, where drips hang (fraction of width)
for ch, x, z, size, tilt, drips in [
    ("A", -1.30, .74, 1.02, 7, [.12, .84]), ("R", -.62, .66, .84, -5, [.80]), ("M", .16, .74, 1.00, 4, [.12, .20, .86]),
    ("&", -.62, -.10, .66, -9, [.45]), ("a", .42, -.17, .58, 10, []),
    ("E", .86, -.84, .88, -4, [.22, .70]), ("G", 1.50, -.76, .94, 6, [.40, .52])]:
    c = bpy.data.curves.new(ch, "FONT")
    c.body, c.font, c.size, c.extrude, c.bevel_depth, c.bevel_resolution = ch, FONT, size, .10, .005, 3
    c.materials.append(PAINT)
    o = bpy.data.objects.new(ch, c)
    sc.collection.objects.link(o)
    bpy.context.view_layer.update()
    me = bpy.data.meshes.new_from_object(o.evaluated_get(bpy.context.evaluated_depsgraph_get()))
    bpy.data.objects.remove(o)
    me.materials.append(SIDE)
    for f in me.polygons:
        f.material_index = 0 if f.normal.z > .5 else 1
    xs, ys = [v.co.x for v in me.vertices], [v.co.y for v in me.vertices]
    cx, cy = (min(xs) + max(xs)) / 2, (min(ys) + max(ys)) / 2
    for v in me.vertices:
        v.co.x, v.co.y = v.co.x - cx, v.co.y - cy
    o = bpy.data.objects.new(ch, me)
    o.location, o.rotation_euler = (x, 0, z), (math.radians(90), math.radians(-tilt), 0)
    sc.collection.objects.link(o)
    bpy.context.view_layer.update()
    pts = [o.matrix_world @ v.co for v in me.vertices]
    x0, x1 = min(p.x for p in pts), max(p.x for p in pts)
    for d in drips:
        dx = x0 + (x1 - x0) * d
        near = [p.z for p in pts if abs(p.x - dx) < .06]
        if near:
            drip(dx, min(near) + .02, random.uniform(.10, .26), random.uniform(.013, .020))
before = set(sc.objects)
bpy.ops.import_scene.gltf(filepath=leg)
new = [o for o in sc.objects if o not in before]
piv = bpy.data.objects.new("leg", None)
sc.collection.objects.link(piv)
for o in new:
    if o.parent is None:
        o.parent = piv
piv.scale = (1.45,) * 3
piv.location = (.20, 0, -1.22)
piv.rotation_euler = (0, math.radians(-2), math.radians(-14))
for o in [o for o in new if o.type == "MESH"]:
    o.data.polygons.foreach_set("use_smooth", [True] * len(o.data.polygons))
    m = o.data.materials[0]
    nt = m.node_tree
    b = next(n for n in nt.nodes if n.type == "BSDF_PRINCIPLED")
    if not b.inputs["Base Color"].is_linked:
        n = nt.nodes.new("ShaderNodeVertexColor")
        n.layer_name = o.data.color_attributes[0].name
        nt.links.new(n.outputs[0], b.inputs["Base Color"])
    if "skin" in m.name or "toe" in m.name:            # pores
        tex, bump = nt.nodes.new("ShaderNodeTexNoise"), nt.nodes.new("ShaderNodeBump")
        co = nt.nodes.new("ShaderNodeTexCoord")
        tex.inputs["Scale"].default_value, tex.inputs["Detail"].default_value = 170, 4
        bump.inputs["Strength"].default_value, bump.inputs["Distance"].default_value = .35, .002
        nt.links.new(co.outputs["Object"], tex.inputs["Vector"])
        nt.links.new(tex.outputs[0], bump.inputs["Height"])
        nt.links.new(bump.outputs["Normal"], b.inputs["Normal"])
def area(loc, power, color, size):
    l = bpy.data.lights.new("l", "AREA"); l.energy, l.color, l.size = power, color, size
    o = bpy.data.objects.new("l", l); o.location = loc
    o.rotation_euler = (-Vector(loc)).to_track_quat("-Z", "Y").to_euler()
    sc.collection.objects.link(o)
area((-2.6, -3.2, 3.0), 260, (1, .84, .66), 1.0)
area((3.2, -2.4, .2), 70, (.55, .72, 1), 1.4)
area((.5, 2.6, 2.6), 260, (1, .50, .22), 1.6)
cam = bpy.data.objects.new("c", bpy.data.cameras.new("c"))
cam.data.type, cam.data.ortho_scale = "ORTHO", 3.75
cam.location, cam.rotation_euler = (.05, -6, -.06), (math.radians(90), 0, 0)
sc.collection.objects.link(cam); sc.camera = cam
wd = bpy.data.worlds.new("w"); sc.world = wd; wd.use_nodes = True
bg = next(n for n in wd.node_tree.nodes if n.type == "BACKGROUND"); bg.inputs[0].default_value = (.10, .11, .13, 1)
sc.render.engine = "CYCLES"; sc.cycles.samples = spp; sc.cycles.use_denoising = True
sc.render.film_transparent = True
sc.render.resolution_x, sc.render.resolution_y = width, int(width * .70)
sc.render.filepath = out
bpy.ops.render.render(write_still=True)
