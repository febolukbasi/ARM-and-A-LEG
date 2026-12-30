"""Title logo in Blender: upright balloon letters, with the long severed leg as the L.
Usage: python render_logo.py stacked|line FONT.ttf LEG.glb OUT.png WIDTH SAMPLES [OUT.blend]
Needs: pip install bpy numpy scipy scikit-image pillow"""
import math
import os
import sys
import numpy as np
import scipy.sparse as sp
from scipy.sparse.linalg import spsolve
from scipy.ndimage import distance_transform_edt, gaussian_filter
from skimage.measure import marching_cubes
from PIL import Image, ImageDraw, ImageFont
import bpy
from mathutils import Vector

layout, font, leg, out = sys.argv[1], *map(os.path.abspath, sys.argv[2:5])
width, spp = int(sys.argv[5]), int(sys.argv[6])
RES = 190      # grid cells per capital height


def balloon(ch):
    """Inflates a flat glyph like a real membrane (Poisson equation). Capital height = 1."""
    f = ImageFont.truetype(font, 1000)
    cap = f.getbbox("E")
    f = ImageFont.truetype(font, 1000 * RES * 4 / (cap[3] - cap[1]))
    x0, y0, x1, y1 = f.getbbox(ch)
    im = Image.new("L", (int(x1 - x0) + 160, int(y1 - y0) + 160))
    ImageDraw.Draw(im).text((80 - x0, 80 - y0), ch, font=f, fill=255)
    big = gaussian_filter(np.asarray(im, float) / 255, 7)[::-1].T > .5
    dist = gaussian_filter((distance_transform_edt(big) - distance_transform_edt(~big)) / 4, 5)[::4, ::4]
    g = big[::4, ::4]
    inside = g
    n = inside.sum()
    ids = -np.ones(g.shape, int)
    ids[inside] = np.arange(n)
    ii, jj = np.nonzero(inside)
    A = sp.diags([np.full(n, 4.0)], [0]).tolil()
    A = A.tocsr()
    for di, dj in ((1, 0), (-1, 0), (0, 1), (0, -1)):
        k = ids[ii + di, jj + dj]
        ok = k >= 0
        A = A - sp.csr_matrix((np.ones(ok.sum()), (np.nonzero(ok)[0], k[ok])), shape=(n, n))
    u = np.zeros(g.shape)
    u[inside] = spsolve(A.tocsc(), np.ones(n))
    # Near the outline use the smooth distance, so the edge does not follow the grid steps.
    edt, near = distance_transform_edt(inside), distance_transform_edt(~(inside & (dist > 3)), return_indices=True)[1]
    ratio = gaussian_filter((u / np.maximum(edt, .5))[tuple(near)], 5)
    w = np.clip((dist - 3) / 9, 0, 1)
    w = w * w * (3 - 2 * w)
    u = gaussian_filter(w * u + (1 - w) * ratio * dist, 1.0)
    depth = int(np.sqrt(u.max() * 2.6)) + 4
    y = np.arange(-depth, depth + 1)
    field = y[None, :, None] ** 2 - 2.6 * u[:, None, :]
    v, t, _, _ = marching_cubes(field.astype(np.float32), 0)
    v = (v - [(g.shape[0] - 1) / 2, depth, 0]) / RES
    v[:, 2] -= v[:, 2].min()
    return v, t[:, ::-1]


bpy.ops.wm.read_factory_settings(use_empty=True)
sc = bpy.context.scene


def latex(name, color):
    m = bpy.data.materials.new(name)
    m.use_nodes = True
    p = next(n for n in m.node_tree.nodes if n.type == "BSDF_PRINCIPLED")
    for k, v in {"Base Color": (*color, 1), "Roughness": .22, "Coat Weight": 1.0, "Coat Roughness": .03,
                 "Subsurface Weight": .35, "Subsurface Scale": .12}.items():
        p.inputs[k].default_value = v
    return m


PURPLE = latex("latex", (.23, .045, .62))
# character, centre x, bottom z, size
if layout == "stacked":
    text = [("A", -1.46, .55, 1.0), ("R", -.46, .55, 1.0), ("M", .70, .55, 1.0), ("&", -1.20, -.42, .72), ("a", -.33, -.42, .72),
            ("E", 1.20, -1.60, 1.0), ("G", 2.10, -1.60, 1.0)]
    foot, size, frame, aspect, mid = (.32, -1.60), 1.78, 4.75, .72, (.33, .0)
else:
    text = [("A", -3.60, 0, 1.0), ("R", -2.60, 0, 1.0), ("M", -1.46, 0, 1.0), ("&", -.28, 0, .85), ("a", .60, 0, .85),
            ("E", 2.36, 0, 1.0), ("G", 3.32, 0, 1.0)]
    foot, size, frame, aspect, mid = (1.46, 0), 1.62, 8.4, .25, (-.12, .78)

for ch, x, z, s in text:
    v, t = balloon(ch)
    me = bpy.data.meshes.new(ch)
    me.from_pydata((v * s).tolist(), [], t.tolist())
    me.polygons.foreach_set("use_smooth", [True] * len(me.polygons))
    me.materials.append(PURPLE)
    o = bpy.data.objects.new("letter_" + ch, me)
    o.location = (x, 0, z)
    sc.collection.objects.link(o)
    print(ch, "width", round(float(np.ptp(v[:, 0]) * s), 2), "depth", round(float(np.ptp(v[:, 1]) * s), 2))

old = set(sc.objects)
bpy.ops.import_scene.gltf(filepath=leg)
piv = bpy.data.objects.new("leg_L", None)
sc.collection.objects.link(piv)
for o in [o for o in sc.objects if o not in old and o is not piv]:
    if o.parent is None:
        o.parent = piv
    if o.type != "MESH":
        continue
    o.data.polygons.foreach_set("use_smooth", [True] * len(o.data.polygons))
    nt = o.data.materials[0].node_tree
    b = next(n for n in nt.nodes if n.type == "BSDF_PRINCIPLED")
    if not b.inputs["Base Color"].is_linked:
        n = nt.nodes.new("ShaderNodeVertexColor")
        n.layer_name = o.data.color_attributes[0].name
        nt.links.new(n.outputs[0], b.inputs["Base Color"])
piv.location, piv.scale = (foot[0], 0, foot[1]), (size,) * 3
piv.rotation_euler.z = math.radians(-16)


def area(loc, power, color, sz):
    l = bpy.data.lights.new("l", "AREA")
    l.energy, l.color, l.size = power, color, sz
    o = bpy.data.objects.new("light", l)
    o.location = (loc[0] + mid[0], loc[1], loc[2] + mid[1])
    o.rotation_euler = (-Vector(loc)).to_track_quat("-Z", "Y").to_euler()
    sc.collection.objects.link(o)


k = frame / 4.75
area((-2.8 * k, -4 * k, 3.6 * k), 420 * k * k, (1, .93, .85), 1.5 * k)
area((3.4 * k, -3.2 * k, .4), 110 * k * k, (.62, .76, 1), 1.8 * k)
area((.4, 3 * k, 3 * k), 320 * k * k, (1, .62, .40), 2.0 * k)
cam = bpy.data.objects.new("camera", bpy.data.cameras.new("camera"))
cam.data.type, cam.data.ortho_scale = "ORTHO", frame
cam.location, cam.rotation_euler = (mid[0], -9, mid[1]), (math.radians(90), 0, 0)
sc.collection.objects.link(cam)
sc.camera = cam
wd = bpy.data.worlds.new("w")
sc.world = wd
wd.use_nodes = True
next(n for n in wd.node_tree.nodes if n.type == "BACKGROUND").inputs[0].default_value = (.16, .17, .20, 1)
sc.render.engine = "CYCLES"
sc.cycles.samples, sc.cycles.use_denoising = spp, True
sc.render.film_transparent = True
sc.render.resolution_x, sc.render.resolution_y = width, int(width * aspect)
sc.render.filepath = out
bpy.ops.render.render(write_still=True)
if len(sys.argv) > 7:
    sc.render.filepath = "//title_logo.png"
    bpy.ops.wm.save_as_mainfile(filepath=os.path.abspath(sys.argv[7]), compress=True)
