"""Turns a detailed head into a light, animated game head.
One textured mesh with a real mouth opening, teeth and tongue, plus two separate eyes that can turn.
Face shapes: blink_l, blink_r, jaw_open, mouth_wide, mouth_round, brows_up.
Usage: python rig_head.py OUT_DIR HEADS_DIR person ...      (needs bpy)"""
import os
import sys
import time
import bpy  # must come before bmesh
import bmesh
import numpy as np
from mathutils import Vector
from scipy.spatial import cKDTree
sys.path.insert(0, os.path.dirname(os.path.abspath(__file__)))
from heads import PEOPLE, Person  # noqa: E402
from kit import A, curve  # noqa: E402

SIZE = 1024
BUDGET = dict(skin=7500, muscle=500, blood=700, bone=250, glasses=900, earrings=400, nose_ring=150, patch=900, stitches=400, lashes=720)
smooth = lambda x: np.clip(x, 0, 1) ** 2 * (3 - 2 * np.clip(x, 0, 1))


def coords(o, me=None):
    me = me or o.data
    v = np.empty(len(me.vertices) * 3, np.float32)
    me.vertices.foreach_get("co", v)
    return v.reshape(-1, 3).astype(float)


def put(o, v):
    o.data.vertices.foreach_set("co", np.asarray(v, np.float32).ravel())
    o.data.update()


def select(objs, active):
    bpy.ops.object.select_all(action="DESELECT")
    for o in objs:
        o.select_set(True)
    active.select_set(True)
    bpy.context.view_layer.objects.active = active


def copy(o, name):
    c = o.copy()
    c.data = o.data.copy()
    c.name = c.data.name = name
    bpy.context.scene.collection.objects.link(c)
    return c


def modify(o, kind, **kw):
    m = o.modifiers.new("m", kind)
    for k, v in kw.items():
        setattr(m, k, v)
    select([], o)
    bpy.ops.object.modifier_apply(modifier="m")


def decimate(o, tris, group=None):
    n = sum(len(p.vertices) - 2 for p in o.data.polygons)
    if n > tris:
        kw = dict(vertex_group=group, vertex_group_factor=2.0, invert_vertex_group=True) if group else {}
        modify(o, "DECIMATE", ratio=tris / n, **kw)


def drop_crumbs(o, least=.03):
    """Removes loose bits smaller than a share of the biggest piece."""
    bm = bmesh.new()
    bm.from_mesh(o.data)
    seen, groups = set(), []
    for start in bm.verts:
        if start in seen:
            continue
        seen.add(start)
        todo, g = [start], []
        while todo:
            q = todo.pop()
            g.append(q)
            for e in q.link_edges:
                n = e.other_vert(q)
                if n not in seen:
                    seen.add(n)
                    todo.append(n)
        groups.append(g)
    big = max(map(len, groups))
    bmesh.ops.delete(bm, geom=[q for g in groups if len(g) < big * least for q in g], context="VERTS")
    bm.to_mesh(o.data)
    bm.free()


def new_mesh(name, v, f):
    me = bpy.data.meshes.new(name)
    me.from_pydata([tuple(map(float, x)) for x in v], [], f)
    o = bpy.data.objects.new(name, me)
    bpy.context.scene.collection.objects.link(o)
    return o


def node(mat, kind):
    return next(n for n in mat.node_tree.nodes if n.type == kind)


class Face:
    """Where the mouth, jaw and lids of one person are, and how they move."""

    def __init__(self, P):
        self.P, self.o = P, P.o
        g = curve(P.gap, 12)
        self.g = g[np.argsort(g[:, 0])]
        self.c = .028 * P.o["mouth"]

    def fwd(self, q):
        z = q[:, 2] * self.o["tall"]
        return np.c_[q[:, 0] * self.P.w(z) + self.P.shift(z), q[:, 1] * self.o["deep"], z]

    def line(self, x):
        return np.interp(x, self.g[:, 0], self.g[:, 2]), np.interp(x, self.g[:, 0], self.g[:, 1])

    def jaw(self, v, side, angle=.23):
        """side: 1 upper lip, -1 lower lip, 0 decide by height, 2 lower teeth and tongue, 3 fixed."""
        p = self.P.back(v)
        ax, y, z = np.abs(p[:, 0]), p[:, 1], p[:, 2]
        lz, _ = self.line(p[:, 0])
        e = np.clip(1 - (ax / self.c) ** 2, 0, 1) ** .6
        # outside the lips the dividing line climbs to the jaw hinge
        back = np.clip((ax - self.c) / .03, 0, 1) + np.clip((y + .066) / .06, 0, 1)
        h = z - (lz + .030 * np.clip(back, 0, 1))
        mid = .4 + .6 * e
        low = mid + (1 - mid) * smooth(-h / .022)
        up = .4 * (1 - e) * (1 - smooth(h / .022))
        w = np.where(side == 1, up, np.where(side == -1, low, np.where(h < 0, low, up)))
        w = w * (1 - smooth((y + .022) / .034)) * (1 - smooth((-.092 - z - np.clip((-.05 - y) * .8, 0, .02)) / .030))
        w = np.where(side == 2, 1, np.where(side == 3, 0, w)) * 1.0
        c, s = np.cos(angle * w), np.sin(angle * w)
        dy, dz = y - .004, z + .012
        return self.fwd(np.c_[p[:, 0], .004 + dy * c - dz * s, -.012 + dy * s + dz * c]) - v

    def mouth(self, v, tag, kind):
        p = self.P.back(v)
        lz, ly = self.line(p[:, 0])
        d = np.sqrt((np.clip(np.abs(p[:, 0]) - self.c, 0, None) / .016) ** 2 + ((p[:, 2] - lz) / .017) ** 2)
        w = (1 - smooth(d)) * (p[:, 1] < -.055) * np.isin(tag, (0, 1, -1))
        r = np.clip(p[:, 0] / self.c, -1.3, 1.3)
        q = p.copy()
        if kind == "wide":
            q[:, 0] += w * .0085 * r
            q[:, 1] += w * .0045 * r ** 2
            q[:, 2] += w * .0060 * r ** 2
        else:
            q[:, 0] -= w * .30 * p[:, 0]
            q[:, 1] -= w * .0075 * (1 - .4 * r ** 2)
            q[:, 2] += w * np.sign(p[:, 2] - lz + 1e-9) * .0012 * (1 - np.clip(np.abs(r), 0, 1))
        return self.fwd(q) - v

    def blink(self, v, i):
        """The lashes follow the upper lid."""
        o, c, R = self.o, self.P.eye[i], self.o["eye_r"]
        u, l = o["lids"][i]
        r = v - c
        sl = o["slant"] * (1 if c[0] > 0 else -1)
        w = np.clip(1 - (r[:, 0] / (R * 1.12)) ** 2, 0, 1)
        zz = r[:, 2] - r[:, 0] * sl
        rad = np.hypot(r[:, 1], zz)
        a = np.arctan2(zz, -r[:, 1])
        rr = np.sqrt(np.clip((R + .002) ** 2 - r[:, 0] ** 2, 1e-6, None))
        edge, goal, top = np.arcsin(np.clip(u * w / rr, -1, 1)), np.arcsin(np.clip((-l * w * .92 - .0004) / rr, -1, 1)), 1.35
        t = np.clip((top - a) / (top - edge), 0, 1.12)
        move = (goal - edge) * t
        near = (r[:, 1] < 0) * 1.0
        b = a + move * near
        return np.c_[np.zeros(len(v)), -np.cos(b) * rad - r[:, 1], np.sin(b) * rad - zz]

    def brows(self, v):
        p = self.P.back(v)
        w = np.exp(-((p[:, 2] - .042) / .015) ** 2) * (1 - smooth((np.abs(p[:, 0]) - .038) / .026)) * (p[:, 1] < -.03)
        q = p.copy()
        q[:, 2] += w * .0075
        q[:, 1] -= w * .0012
        return self.fwd(q) - v


def open_mouth(o, F):
    """Cuts the skin along the line between the lips, so they can part."""
    v0 = coords(o)
    p = F.P.back(v0)
    lz, _ = F.line(p[:, 0])
    flat = np.c_[p[:, 0], p[:, 1], p[:, 2] - lz]
    put(o, flat)
    bm = bmesh.new()
    bm.from_mesh(o.data)
    near = [f for f in bm.faces if abs(f.calc_center_median().x) < F.c + .003 and f.calc_center_median().y < -.060 and abs(f.calc_center_median().z) < .02]
    geom = list({x for f in near for x in (*f.verts, *f.edges, f)})
    bmesh.ops.bisect_plane(bm, geom=geom, dist=1e-5, plane_co=(0, 0, 0), plane_no=(0, 0, 1))
    seam = [e for e in bm.edges if all(abs(q.co.z) < 2e-5 and abs(q.co.x) < F.c * 1.0 and q.co.y < -.060 for q in e.verts)]
    bmesh.ops.split_edges(bm, edges=seam)
    lay = bm.verts.layers.int.new("tag")
    for q in bm.verts:
        q[lay] = 0
        if abs(q.co.z) < 2e-5 and q.is_boundary:
            q[lay] = 1 if np.mean([f.calc_center_median().z for f in q.link_faces]) > 0 else -1
    bm.to_mesh(o.data)
    bm.free()
    q = coords(o)
    lz, _ = F.line(q[:, 0])
    put(o, F.fwd(np.c_[q[:, 0], q[:, 1], q[:, 2] + lz]))
    return len(seam)


def mouth_parts(F):
    grin = F.o["grin"]
    out = []
    # the bag behind the lips, open at the front
    n, k = 20, 6
    V, tags = [], []
    for j in range(k):
        s = j / (k - 1)
        for i in range(n):
            a = 2 * np.pi * i / n
            x = np.cos(a) * F.c * 1.10 * (1 - s ** 2.2)
            lz, ly = F.line(np.clip(x, -F.c, F.c))
            V.append((x, ly + .0050 + .007 * grin + .036 * s, lz + np.sin(a) * (.0050 + .008 * min(s * 3, 1)) * (1 - s ** 3)))
            tags.append(-1 if np.sin(a) < -1e-6 else 1)
    fs = [(j * n + i, j * n + (i + 1) % n, (j + 1) * n + (i + 1) % n, (j + 1) * n + i) for j in range(k - 1) for i in range(n)]
    out.append(("bag", V, fs, tags, (.42, .07, .08), .4))
    rows = {3: ([], []), 2: ([], [])}
    h = .0040 + .0012 * grin
    for tag, s in ((3, 1), (2, -1)):
        vs, fc = rows[tag]
        for t in np.linspace(-.66, .66, 8):
            x = t * F.c * .92
            lz, ly = F.line(x)
            y = ly + .0062 - .0018 * grin + (.0010 if s < 0 else 0)
            dx = F.c * .0820
            b = len(vs)
            slope = (F.line(x + .001)[1] - F.line(x - .001)[1]) / .002
            for zz, kx in ((0, .88), (.5, 1.0), (1, .85)):
                for ox, oy in ((-1, -1), (1, -1), (1, 1), (-1, 1)):
                    vs.append((x + ox * dx * kx, y + oy * .0014 + ox * dx * slope, lz - .0036 * (1 - grin) + s * (.0002 + zz * h * 2)))
            for r in (0, 4):
                fc += [tuple(b + r + q for q in (i, (i + 1) % 4, 4 + (i + 1) % 4, 4 + i)) for i in range(4)]
            fc += [(b, b + 1, b + 2, b + 3), (b + 8, b + 9, b + 10, b + 11)]
        out.append((f"teeth{tag}", vs, fc, [tag] * len(vs), (.86, .78, .58), .2))
    T, tf = [], []
    for j in range(7):
        a = np.pi * j / 6
        for i in range(10):
            b = 2 * np.pi * i / 10
            T.append((np.sin(a) * np.cos(b) * F.c * .62, -.064 - np.cos(a) * .018, F.line(0)[0] - .0085 + np.sin(a) * np.sin(b) * .0042))
    tf = [(j * 10 + i, j * 10 + (i + 1) % 10, (j + 1) * 10 + (i + 1) % 10, (j + 1) * 10 + i) for j in range(6) for i in range(10)]
    out.append(("tongue", T, tf, [2] * len(T), (.62, .20, .20), .35))
    objs = []
    for name, V, fs, tags, col, rough in out:
        o = new_mesh(name, F.fwd(np.array(V, float)), fs)
        o.data.attributes.new("tag", "INT", "POINT")
        o.data.attributes["tag"].data.foreach_set("value", np.array(tags, np.int32))
        objs.append((o, col, rough))
    return objs


def lids(F, i):
    """Clean upper and lower lids for one eye: curved strips that slide over the eyeball."""
    o, c, R = F.o, F.P.eye[i], F.o["eye_r"]
    u, l = o["lids"][i]
    sl = o["slant"] * (1 if c[0] > 0 else -1)
    n, k = 15, 7
    out = []
    for upper in (True, False):
        V, D, fs = [], [], []
        for j in range(k + 2):
            for a in range(n):
                x = -R * 1.07 + 2.14 * R * a / (n - 1)
                w = max(1 - (x / (R * 1.12)) ** 2, 0)
                rad = R + (.0029 if j else .0004)            # row 0 tucks the edge in against the eye
                rr = np.sqrt(max(rad ** 2 - x ** 2, 1e-7))
                lim = lambda z: np.arcsin(np.clip(z / rr, -.97, .97))
                eu, el = lim(u * w - .0005), lim(-l * w + .0004)
                goal = el + .02
                far = 1.15 if upper else -1.05
                t = max(j - 1, 0) / k
                ang0 = eu + (far - eu) * t if upper else el + (far - el) * t
                ang1 = goal + (far - goal) * t if upper else ang0
                sink = 1 - .16 * max(t - .55, 0) - .10 * (abs(x) / R) ** 6
                P0, P1 = (A(x, -np.cos(q) * rr * sink, np.sin(q) * rr * sink + x * sl) for q in (ang0, ang1))
                V.append(c + P0)
                D.append(P1 - P0)
        for j in range(k + 1):
            for a in range(n - 1):
                q = (j * n + a, j * n + a + 1, (j + 1) * n + a + 1, (j + 1) * n + a)
                fs.append(q if upper else q[::-1])
        ob = new_mesh(f"lid{i}{int(upper)}", np.array(V), fs)
        ob.data.attributes.new("tag", "INT", "POINT")
        ob.data.attributes["tag"].data.foreach_set("value", np.full(len(V), 6 + i, np.int32))
        ob.data.attributes.new("close", "FLOAT_VECTOR", "POINT")
        ob.data.attributes["close"].data.foreach_set("vector", np.array(D, np.float32).ravel())
        out.append(ob)
    return out


def rig(who, src, outdir):
    t0 = time.time()
    bpy.ops.wm.read_factory_settings(use_empty=True)
    bpy.ops.import_scene.gltf(filepath=os.path.abspath(f"{src}/head_{who}.glb"))
    sc = bpy.context.scene
    sc.render.threads_mode, sc.render.threads = "FIXED", int(os.environ.get("THREADS", 4))
    P = Person(**PEOPLE[who])
    F = Face(P)
    high = {o.name.split(".")[0]: o for o in sc.objects if o.type == "MESH"}
    rough = {}
    for o in high.values():
        select([], o)
        bpy.ops.object.transform_apply(location=True, rotation=True, scale=True)
        o.data.polygons.foreach_set("use_smooth", [True] * len(o.data.polygons))
        m = o.data.materials[0]
        rough[o.name] = float(node(m, "BSDF_PRINCIPLED").inputs["Roughness"].default_value)
        a = m.node_tree.nodes.new("ShaderNodeVertexColor")
        a.name, a.layer_name = "vc", o.data.color_attributes[0].name
    low, eyes = [], []                                     # (low object, high objects or colour, roughness, ray length)
    for k, o in high.items():
        if k in ("mouth", "teeth", "brows") or (k == "hair" and P.o["hair"] == "buzz") or (k == "beard" and P.o["beard"][0] == "moustache" and False):
            continue
        c = copy(o, "low_" + k)
        if k.startswith("eye_"):
            decimate(c, 500)
            eyes.append((c, [o], int(k[-1])))
            continue
        group = None
        if k == "skin":
            v = coords(c)
            q = P.back(v)
            w = np.where(q[:, 1] < -.045, .35, 0.0)
            for e in P.eye:
                w = np.maximum(w, 1 - smooth((np.linalg.norm(v - e, axis=1) - P.o["eye_r"] * 1.25) / .008))
            lz, _ = F.line(q[:, 0])
            w = np.maximum(w, (np.hypot(np.clip(np.abs(q[:, 0]) - F.c, 0, 9), q[:, 2] - lz) < .009) * (q[:, 1] < -.066) * .9)
            g = c.vertex_groups.new(name="keep")
            for lvl in np.unique(np.round(w, 1)):
                g.add(np.where(np.round(w, 1) == lvl)[0].tolist(), float(lvl), "REPLACE")
            group = "keep"
        if k in ("hair", "beard"):
            full = k == "beard" and P.o["beard"][0] == "full"
            modify(c, "DISPLACE", strength=.0012 if full else .0006, mid_level=0)
            modify(c, "REMESH", mode="VOXEL", voxel_size=.0018 if k == "hair" else .0014)
            modify(c, "SMOOTH", factor=.5, iterations=4 if k == "hair" else 2)
            drop_crumbs(c)
            decimate(c, {"hair": 6000, "beard": 3000 if full else 1400}[k])
        else:
            decimate(c, BUDGET.get(k, 500), group)
        if k == "skin":
            c.vertex_groups.clear()
            assert open_mouth(c, F) > 4, "no mouth seam"
        else:
            t = c.data.attributes.new("tag", "INT", "POINT").data
            t.foreach_set("value", [{"glasses": 5, "earrings": 5, "patch": 5, "lashes": 4, "nose_ring": 5}.get(k, 0)] * len(c.data.vertices))
        hs = [o] + ([high["brows"]] if k == "skin" and "brows" in high else []) + ([high["hair"]] if k == "skin" and P.o["hair"] == "buzz" else [])
        low.append((c, hs, None, .006 if k == "hair" else .0045))
    for i in (0, 1):
        if not (P.o["patch"] and i):
            for ob in lids(F, i):                          # coloured like the skin around the eye
                sv = coords(high["skin"])
                ca = high["skin"].data.color_attributes[0]
                sc_ = np.empty(len(ca.data) * 4, np.float32)
                ca.data.foreach_get("color", sc_)
                sc_ = sc_.reshape(-1, 4)
                if ca.domain == "CORNER":
                    vi = np.empty(len(ca.data), np.int32)
                    high["skin"].data.loops.foreach_get("vertex_index", vi)
                    per = np.empty((len(sv), 4), np.float32)
                    per[vi] = sc_
                    sc_ = per
                r_ = sv - P.eye[i]
                ok = (np.linalg.norm(r_, axis=1) > P.o["eye_r"] + .0014) & (np.linalg.norm(r_, axis=1) < .030) & (r_[:, 1] < .002)
                _, near = cKDTree(sv[ok]).query(coords(ob), k=60)
                col = sc_[ok][near].mean(1)
                at = ob.data.color_attributes.new(name="Col", type="FLOAT_COLOR", domain="POINT")
                at.data.foreach_set("color", col.astype(np.float32).ravel())
                low.append((ob, "own", .44, 0))
    for o, col, r in mouth_parts(F):
        low.append((o, col, r, 0))
    # one shared texture sheet for the head, a small one for the eyes
    objs = [x[0] for x in low]
    for group, active in ((objs, objs[0]), ([e[0] for e in eyes], eyes[0][0])):
        for o in group:
            while o.data.uv_layers:
                o.data.uv_layers.remove(o.data.uv_layers[0])
            o.data.uv_layers.new(name="UVMap")
            o.data.polygons.foreach_set("use_smooth", [not o.name.startswith("teeth")] * len(o.data.polygons))
        select(group, active)
        bpy.ops.object.mode_set(mode="EDIT")
        bpy.ops.mesh.select_all(action="SELECT")
        if group is objs:
            bpy.ops.uv.smart_project(angle_limit=1.2, island_margin=.003)
        else:
            bpy.ops.uv.smart_project(angle_limit=1.5, island_margin=.02)
        bpy.ops.object.mode_set(mode="OBJECT")
    sc.render.engine, sc.cycles.samples = "CYCLES", 2
    bk = sc.render.bake
    bk.use_clear, bk.margin = False, 6
    sheets = {}
    for sheet, size, group in (("head", SIZE, low), ("eyes", 256, [(o, hs, None, .0015) for o, hs, _ in eyes])):
        img = {}
        for kind in ("color", "rough", "normal"):
            i = bpy.data.images.new(f"{who}_{sheet}_{kind}", size, size)
            i.colorspace_settings.name = "sRGB" if kind == "color" else "Non-Color"
            i.generated_color = (.5, .5, 1, 1) if kind == "normal" else (.3, .2, .18, 1)
            img[kind] = i
        final = bpy.data.materials.new(sheet)
        final.use_backface_culling = sheet == "eyes"
        nt = final.node_tree
        tex = nt.nodes.new("ShaderNodeTexImage")
        nt.nodes.active = tex
        for o, hs, r, reach in group:
            o.data.materials.clear()
            while o.data.color_attributes and hs != "own":
                o.data.color_attributes.remove(o.data.color_attributes[0])
            solo = isinstance(hs, (tuple, str))
            if solo:                                       # plain colour, baked from itself
                m = bpy.data.materials.new("solo")
                o.data.materials.append(m)
                em = m.node_tree.nodes.new("ShaderNodeEmission")
                t2 = m.node_tree.nodes.new("ShaderNodeTexImage")
                m.node_tree.nodes.active = t2
                bk.use_selected_to_active = False
                select([], o)
            else:
                o.data.materials.append(final)
                bk.use_selected_to_active, bk.cage_extrusion, bk.max_ray_distance = True, reach, reach * 2.6
                select(hs, o)
            for kind in img:
                (t2 if solo else tex).image = img[kind]
                for h in ([None] if solo else hs):
                    mm = m if solo else h.data.materials[0]
                    n2 = mm.node_tree
                    out = node(mm, "OUTPUT_MATERIAL").inputs[0]
                    if kind == "normal":
                        n2.links.new(node(mm, "BSDF_PRINCIPLED").outputs[0], out)
                        continue
                    e = em if solo else (n2.nodes.get("be") or n2.nodes.new("ShaderNodeEmission"))
                    e.name = "be"
                    for lk in list(e.inputs[0].links):
                        n2.links.remove(lk)
                    if kind == "rough":
                        e.inputs[0].default_value = ((r if solo else rough[h.name] + (.25 if h.name.startswith(("hair", "beard")) else 0)),) * 3 + (1,)
                    elif hs == "own":
                        a = n2.nodes.new("ShaderNodeVertexColor")
                        a.layer_name = "Col"
                        n2.links.new(a.outputs[0], e.inputs[0])
                    elif solo:
                        e.inputs[0].default_value = tuple(x ** 1.5 for x in hs) + (1,)
                    else:
                        n2.links.new(n2.nodes["vc"].outputs[0], e.inputs[0])
                    n2.links.new(e.outputs[0], out)
                bpy.ops.object.bake(type="NORMAL" if kind == "normal" else "EMIT")
            if solo:
                while o.data.color_attributes:
                    o.data.color_attributes.remove(o.data.color_attributes[0])
                o.data.materials.clear()
                o.data.materials.append(final)
        for i in img.values():
            i.pack()
        b = node(final, "BSDF_PRINCIPLED")
        tex.image = img["color"]
        nt.links.new(tex.outputs[0], b.inputs["Base Color"])
        tr, sep = nt.nodes.new("ShaderNodeTexImage"), nt.nodes.new("ShaderNodeSeparateColor")
        tr.image = img["rough"]
        nt.links.new(tr.outputs[0], sep.inputs[0])
        nt.links.new(sep.outputs[1], b.inputs["Roughness"])
        tn, nm = nt.nodes.new("ShaderNodeTexImage"), nt.nodes.new("ShaderNodeNormalMap")
        tn.image = img["normal"]
        nt.links.new(tn.outputs[0], nm.inputs["Color"])
        nt.links.new(nm.outputs[0], b.inputs["Normal"])
        sheets[sheet] = final
    select(objs, objs[0])
    bpy.ops.object.join()
    head = bpy.context.view_layer.objects.active
    head.name = head.data.name = "head"
    # face shapes
    v = coords(head)
    tag = np.empty(len(v), np.int32)
    head.data.attributes["tag"].data.foreach_get("value", tag)
    fixed = tag == 5
    close = np.empty(len(v) * 3, np.float32)
    head.data.attributes["close"].data.foreach_get("vector", close)
    close = close.reshape(-1, 3)
    jaw_side = np.where(tag >= 4, 3, tag)
    skin = np.isin(tag, (0, 1, -1))
    shapes = {
        **{n: np.where((tag == 6 + i)[:, None], close, 0) + np.where(((tag == 4) & (np.linalg.norm(v - P.eye[i], axis=1) < .03))[:, None], F.blink(v, i), 0) for n, i in (("blink_l", 1), ("blink_r", 0))},
        "jaw_open": F.jaw(v, jaw_side), "mouth_wide": F.mouth(v, tag, "wide"), "mouth_round": F.mouth(v, tag, "round"),
        "brows_up": np.where(skin[:, None], F.brows(v), 0)}
    head.shape_key_add(name="Basis")
    for n, d in shapes.items():
        d = np.where(fixed[:, None], 0, d)
        k = head.shape_key_add(name=n)
        k.data.foreach_set("co", (v + d).astype(np.float32).ravel())
        k.value = 0
    keep = [head]
    for o, _, i in eyes:
        o.name = o.data.name = "eye_l" if i else "eye_r"
        c = P.eye[i]
        o.data.transform(__import__("mathutils").Matrix.Translation(-Vector(c)))
        o.location = c
        o.parent = head
        keep.append(o)
    for o in list(high.values()):
        bpy.data.objects.remove(o)
    select(keep, head)
    os.makedirs(outdir, exist_ok=True)
    dst = os.path.abspath(f"{outdir}/head_{who}.glb")
    bpy.ops.export_scene.gltf(filepath=dst, use_selection=True, export_image_format="JPEG", export_image_quality=88, export_morph=True, export_morph_normal=True, export_tangents=False)
    n = sum(len(p.vertices) - 2 for o in keep for p in o.data.polygons)
    print(f"RIG {who:10} {n:6} tris {os.path.getsize(dst) // 1024:5} KB {time.time() - t0:5.1f}s", flush=True)


if __name__ == "__main__":
    for w in sys.argv[3:]:
        try:
            rig(w, sys.argv[2], sys.argv[1])
        except Exception:
            import traceback
            print("RIG FAILED", w, traceback.format_exc()[-900:], flush=True)
