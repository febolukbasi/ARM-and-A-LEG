"""Shows a rigged head in several expressions. Usage: python render_faces.py OUT.png TILE_PX SAMPLES head.glb ..."""
import math
import os
import runpy
import sys
import bpy
POSES = [{}, dict(blink_l=1, blink_r=1), dict(jaw_open=.55), dict(jaw_open=1, brows_up=1), dict(mouth_wide=1, jaw_open=.3), dict(mouth_round=1, jaw_open=.4), dict(blink_l=1, brows_up=.6, mouth_wide=.6)]
ZOOM = os.environ.get("ZOOM")                              # close-up of the face
POSES = [POSES[int(i)] for i in os.environ.get("POSES", "0123456")]
files = sys.argv[4:]
sys.argv = ["render_sheet.py", sys.argv[1], str(len(POSES)), sys.argv[2], sys.argv[3]] + [f"{f}@-14" for f in files for _ in POSES]
real = bpy.ops.render.render
heads = []


def go(**kw):
    hs = [o for o in bpy.context.scene.objects if o.type == "MESH" and o.data.shape_keys]
    for i, o in enumerate(hs):
        for k, v in POSES[i % len(POSES)].items():
            o.data.shape_keys.key_blocks[k].value = v
    if ZOOM:
        for o in bpy.context.scene.objects:
            if o.name.startswith("pivot"):
                p = o.matrix_world.translation.copy()
                c = o.matrix_world @ __import__("mathutils").Vector((0, -.09, -.005))
                q = sum((k.matrix_world.translation for k in o.children), __import__("mathutils").Vector()) / max(len(o.children), 1)
                tile = __import__("mathutils").Vector((round(q.x * 2) / 2, 0, q.z))
                o.scale *= 1.75
                bpy.context.view_layer.update()
                c2 = o.matrix_world @ __import__("mathutils").Vector((0, -.09, -.005))
                o.location += c - c2
    return real(**kw)


src = open(os.path.join(os.path.dirname(os.path.abspath(__file__)), "render_sheet.py")).read().replace("bpy.ops.render.render(", "go(")
exec(compile(src, "render_sheet.py", "exec"))
