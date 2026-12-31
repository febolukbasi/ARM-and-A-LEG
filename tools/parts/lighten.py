"""Makes a light, textured game version of a detailed part: one closed mesh, one material, baked colour, normal and roughness.
Usage: python lighten.py OUT_DIR TRIS TEXTURE IN.glb ...      (needs bpy)"""
import os
import sys
import time
import bpy

outdir, tris, size = sys.argv[1], int(sys.argv[2]), int(sys.argv[3])
os.makedirs(outdir, exist_ok=True)


def node(mat, kind):
    return next(n for n in mat.node_tree.nodes if n.type == kind)


def emit(mat, socket_or_value):
    """Makes a material show one plain value, for baking."""
    nt = mat.node_tree
    e = nt.nodes.get("bake_emit") or nt.nodes.new("ShaderNodeEmission")
    e.name = "bake_emit"
    for l in list(e.inputs[0].links):
        nt.links.remove(l)
    if isinstance(socket_or_value, float):
        e.inputs[0].default_value = (socket_or_value,) * 3 + (1,)
    else:
        nt.links.new(socket_or_value, e.inputs[0])
    nt.links.new(e.outputs[0], node(mat, "OUTPUT_MATERIAL").inputs[0])


def lighten(src):
    name = os.path.splitext(os.path.basename(src))[0]
    t0 = time.time()
    bpy.ops.wm.read_factory_settings(use_empty=True)
    bpy.ops.import_scene.gltf(filepath=os.path.abspath(src))
    sc = bpy.context.scene
    sc.render.threads_mode, sc.render.threads = "FIXED", int(os.environ.get("THREADS", 4))
    high = [o for o in sc.objects if o.type == "MESH"]
    rough = {}
    for o in high:
        m = o.data.materials[0]
        rough[m] = float(node(m, "BSDF_PRINCIPLED").inputs["Roughness"].default_value)
        a = m.node_tree.nodes.new("ShaderNodeVertexColor")
        a.name, a.layer_name = "vc", o.data.color_attributes[0].name
        o.data.polygons.foreach_set("use_smooth", [True] * len(o.data.polygons))
    bpy.ops.object.select_all(action="DESELECT")
    solid = [o for o in high if o.name.split(".")[0] not in ("hair", "stubble", "brows", "moustache")] or high
    dup = []
    for o in solid:
        c = o.copy()
        c.data = o.data.copy()
        sc.collection.objects.link(c)
        c.select_set(True)
        dup.append(c)
    bpy.context.view_layer.objects.active = dup[0]
    if len(dup) > 1:
        bpy.ops.object.join()
    low = bpy.context.view_layer.objects.active
    bpy.ops.object.transform_apply(location=True, rotation=True, scale=True)
    big = max(low.dimensions)
    r = low.modifiers.new("remesh", "REMESH")
    r.mode, r.voxel_size = "VOXEL", big / 210
    bpy.ops.object.modifier_apply(modifier="remesh")
    me = low.data
    n = len(me.polygons) * 2
    d = low.modifiers.new("dec", "DECIMATE")
    d.ratio = min(1, tris / max(n, 1))
    bpy.ops.object.modifier_apply(modifier="dec")
    low.data.polygons.foreach_set("use_smooth", [True] * len(low.data.polygons))
    bpy.ops.object.mode_set(mode="EDIT")
    bpy.ops.mesh.select_all(action="SELECT")
    bpy.ops.uv.smart_project(angle_limit=1.15, island_margin=.006)
    bpy.ops.object.mode_set(mode="OBJECT")
    low.name = low.data.name = name
    low.data.materials.clear()
    while low.data.color_attributes:
        low.data.color_attributes.remove(low.data.color_attributes[0])
    mat = bpy.data.materials.new(name)
    low.data.materials.append(mat)
    nt = mat.node_tree
    tex = nt.nodes.new("ShaderNodeTexImage")
    nt.nodes.active = tex
    sc.render.engine, sc.cycles.samples = "CYCLES", 2
    bk = sc.render.bake
    bk.use_selected_to_active, bk.cage_extrusion, bk.max_ray_distance, bk.margin = True, big / 45, big / 18, 8
    bpy.ops.object.select_all(action="DESELECT")
    for o in high:
        o.select_set(True)
    low.select_set(True)
    bpy.context.view_layer.objects.active = low
    img = {}
    for kind in ("color", "rough", "normal"):
        i = bpy.data.images.new(f"{name}_{kind}", size, size)
        i.colorspace_settings.name = "sRGB" if kind == "color" else "Non-Color"
        tex.image = i
        for m, v in rough.items():
            emit(m, m.node_tree.nodes["vc"].outputs[0] if kind == "color" else v) if kind != "normal" else \
                m.node_tree.links.new(node(m, "BSDF_PRINCIPLED").outputs[0], node(m, "OUTPUT_MATERIAL").inputs[0])
        bpy.ops.object.bake(type="NORMAL" if kind == "normal" else "EMIT")
        i.pack()
        img[kind] = i
    b = node(mat, "BSDF_PRINCIPLED")
    tex.image = img["color"]
    nt.links.new(tex.outputs[0], b.inputs["Base Color"])
    tr = nt.nodes.new("ShaderNodeTexImage")
    tr.image = img["rough"]
    sep = nt.nodes.new("ShaderNodeSeparateColor")
    nt.links.new(tr.outputs[0], sep.inputs[0])
    nt.links.new(sep.outputs[1], b.inputs["Roughness"])
    b.inputs["Metallic"].default_value = 0
    tn, nm = nt.nodes.new("ShaderNodeTexImage"), nt.nodes.new("ShaderNodeNormalMap")
    tn.image = img["normal"]
    nt.links.new(tn.outputs[0], nm.inputs["Color"])
    nt.links.new(nm.outputs[0], b.inputs["Normal"])
    bpy.ops.object.select_all(action="DESELECT")
    low.select_set(True)
    dst = os.path.abspath(f"{outdir}/{name}.glb")
    bpy.ops.export_scene.gltf(filepath=dst, use_selection=True, export_image_format="JPEG", export_image_quality=86, export_tangents=False)
    low.data.calc_loop_triangles()
    print(f"LIGHT {name:20} {len(low.data.loop_triangles):6} tris {os.path.getsize(dst) // 1024:5} KB {time.time() - t0:5.1f}s", flush=True)


for f in sys.argv[4:]:
    try:
        lighten(f)
    except Exception as e:
        print("LIGHT FAILED", f, repr(e)[:300], flush=True)
