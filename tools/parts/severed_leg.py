"""Builds the severed leg (title-screen L and body part) as a GLB. Original, fully procedural.

Needs: pip install numpy scipy scikit-image trimesh fast_simplification
Usage: python severed_leg.py OUT.glb
Metres, Z up while modelling, foot points +X; exported Y up.
"""
import sys
import numpy as np
import trimesh
from scipy.ndimage import map_coordinates
from skimage.measure import marching_cubes

RNG = np.random.default_rng(7)
LATTICE = RNG.random((32, 32, 32))
CUT = 0.465          # height of the cut
SEAM = 0.315         # height of the stitched join
LOWER = [.72, .47, .34]
UPPER = [.80, .63, .54]   # a different donor above the seam
HAIR = (.20, .44, 210, .72)   # from, to, count, share missing above the seam


def noise(p, freq, off=0.0):
    c = np.stack([p[..., i] * freq + off * (i + 1) + 100 for i in range(3)])
    return map_coordinates(LATTICE, c, order=1, mode="grid-wrap") * 2 - 1


def cone(p, a, b, ra, rb, squash=1.0):
    a, b = np.array(a, float), np.array(b, float)
    ab = b - a
    t = np.clip(((p - a) @ ab) / (ab @ ab), 0, 1)
    d = p - (a + t[..., None] * ab)
    d = d * np.array([1, squash, 1])
    return np.sqrt((d ** 2).sum(-1)) - (ra + (rb - ra) * t)


def smin(a, b, k):
    h = np.clip(0.5 + 0.5 * (b - a) / k, 0, 1)
    return b + (a - b) * h - k * h * (1 - h)


def smax(a, b, k):
    return -smin(-a, -b, k)


def big_toe(p):
    d = cone(p, (.150, -.022, .030), (.205, -.025, .025), .017, .0135)
    return smin(d, cone(p, (.212, -.025, .026), (.226, -.024, .029), .0155, .0145), .010)


def flesh(p):
    d = cone(p, (0, 0, .085), (-.004, 0, .19), .034, .038)
    d = smin(d, cone(p, (-.004, 0, .19), (-.020, 0, .345), .036, .056), .03)
    d = smin(d, cone(p, (-.020, 0, .345), (-.004, 0, .52), .056, .053), .03)
    d = smin(d, cone(p, (.018, 0, .16), (.030, 0, .47), .020, .026), .02)      # shin ridge
    d = smin(d, cone(p, (-.030, 0, .034), (-.012, 0, .085), .033, .029), .03)  # heel
    d = smin(d, cone(p, (.005, 0, .075), (.110, -.004, .040), .037, .029, .85), .035)
    d = smin(d, cone(p, (-.020, 0, .028), (.140, 0, .024), .027, .024, .62), .025)
    for y in (-.031, .031):
        d = smin(d, cone(p, (.002, y, .092), (.004, y, .094), .011, .011), .014)
    for i, (y, x) in enumerate([(-.002, .208), (.014, .200), (.028, .190), (.040, .177)]):
        d = smin(d, cone(p, (.145, y * .85, .028), (x, y, .017), .013, .0112 - i * .0005), .008)
    d = smin(d, big_toe(p), .008)
    seam = np.abs(p[..., 2] - seam_z(p))
    return d + .0028 * np.exp(-(seam / .0035) ** 2) + noise(p, 38) * .0012


def seam_z(p):
    return SEAM + p[..., 0] * .35 + p[..., 1] * .25


def rim(p):
    return CUT + noise(p, 60, 3) * .010 + noise(p, 150, 5) * .005


def skin(p, f):
    d = smax(f, p[..., 2] - rim(p), .003)
    return smax(d, -np.maximum(f + .0065, CUT - .040 - p[..., 2]), .002)


def muscle(p, f):
    bundles = np.abs(np.sin(p[..., 0] * 190 + noise(p, 40, 1) * 2) * np.sin(p[..., 1] * 210 + noise(p, 40, 2) * 2))
    top = CUT + .002 + bundles * .008 + noise(p, 70, 8) * .005
    return smax(smax(f + .0068, p[..., 2] - top, .004), CUT - .055 - p[..., 2], .002)


BONES = [((.016, -.004), .0165, .555, .0085), ((-.026, .020), .0085, .512, .004)]


def bone(p, f):
    out = np.full(p.shape[:-1], 1.0)
    for (x, y), r, top, hole in BONES:
        rad = np.hypot(p[..., 0] - x, p[..., 1] - y)
        flare = np.clip((p[..., 2] - top + .05) / .05, 0, 1) * .002
        jag = top + noise(p, 110, 9) * .012 + (p[..., 0] - x) * .9
        d = smax(rad - r - flare - noise(p, 60, 4) * .0008, p[..., 2] - jag, .002)
        d = smax(d, -np.maximum(rad - hole, top - .022 - p[..., 2]), .0015)
        out = np.minimum(out, smax(d, CUT - .035 - p[..., 2], .002))
    return out


def sock(p, f):
    z = p[..., 2]
    th = np.arctan2(p[..., 1], p[..., 0] + .004)
    slump = .185 + .010 * np.sin(th + .6) + noise(p, 25, 6) * .004
    cuff = np.clip((z - slump + .034) / .006, 0, 1)
    folds = np.sin((z + p[..., 0] * .5) * 260 + noise(p, 22, 7) * 3) * np.exp(-((z - .115) / .035) ** 2) * .0022
    thick = .0042 + cuff * (.0035 + .0011 * np.sin(th * 44)) + folds
    d = smax(f - thick, z - slump, .004)
    hole = np.maximum(big_toe(p) - .0062 - noise(p, 130, 2) * .002, .188 - p[..., 0] + noise(p, 90, 3) * .006)
    return smax(d, -hole, .002)


def nail(p, f):
    c = np.array([.2285, -.0245, .0385])
    q = (p - c) / np.array([.0095, .0098, .0052])
    return (np.sqrt((q ** 2).sum(-1)) - 1) * .005


DRIPS = [(-2.5, .010, .345), (-1.9, .006, .400), (-1.45, .012, .262), (-.95, .007, .372), (-.4, .010, .325),
         (.3, .007, .39), (1.1, .011, .30), (2.0, .008, .36), (2.8, .010, .33)]


def blood(p, f):
    th = np.arctan2(p[..., 1], p[..., 0] + .008)
    z = p[..., 2]
    h = np.full(z.shape, -.004)
    for i, (a, w, end) in enumerate(DRIPS):
        wob = .10 * np.sin(z * 45 + i * 2) * np.clip((CUT - z) / .1, 0, 1)
        lat = .055 * np.abs((th - a - wob + np.pi) % (2 * np.pi) - np.pi)
        bulb = np.exp(-((z - end - .008) / .010) ** 2) * .55
        width = w * (.40 + .75 * np.clip((z - CUT + .045) / .045, 0, 1) + bulb)
        below = np.clip((end - z) / .006, 0, 3)
        h = np.maximum(h, (.0021 + bulb * .0022) * (1 - (lat / width) ** 2 - below ** 2))
    return smax(f - np.clip(h, -.004, .01), z - rim(p) - .001, .002)


def sample(fn, lo, hi, step, band=9, coarse=4):
    """Samples fn on a grid, computing full detail only near the surface."""
    lo = np.array(lo, float)
    n = [int(np.ceil((h - l) / step / coarse)) + 1 for l, h in zip(lo, hi)]
    grid = np.stack(np.meshgrid(*[l + np.arange(k) * step * coarse for l, k in zip(lo, n)], indexing="ij"), -1)
    rough = fn(grid)
    idx = np.stack(np.meshgrid(*[np.arange((k - 1) * coarse) for k in n], indexing="ij")).astype(np.float32)
    full = map_coordinates(rough.astype(np.float32), idx / coarse, order=1)
    near = np.abs(full) < band * step
    full[near] = fn(lo + idx[:, near].T * step)
    return full.astype(np.float32)


def build(fn, lo, hi, step, faces):
    v, t, _, _ = marching_cubes(sample(lambda p: fn(p, flesh(p)), lo, hi, step), 0, spacing=(step,) * 3)
    m = trimesh.Trimesh(v + np.array(lo), t[:, ::-1], process=True)
    keep = [c for c in m.split(only_watertight=False) if len(c.faces) > 60]
    m = trimesh.util.concatenate(keep)
    if m.volume < 0:
        m.invert()
    return m.simplify_quadric_decimation(face_count=faces) if len(m.faces) > faces else m


def mix(a, b, t):
    return a + (np.array(b) - a) * np.clip(t, 0, 1)[:, None]


def col_skin(v):
    f, z = flesh(v), v[:, 2]
    c = np.tile(LOWER, (len(v), 1)) * 1.0
    c = mix(c, UPPER, (z - seam_z(v)) / .002)
    c = mix(c, [.62, .27, .22], noise(v, 45, 1) * .35)
    c = mix(c, [.42, .26, .20], (noise(v, 170, 2) - .55) * 1.6)               # freckles
    c = mix(c, [.38, .30, .46], np.exp(-(noise(v, 24, 5) / .06) ** 2) * .38)  # veins
    c = mix(c, [.55, .14, .13], np.exp(-((z - seam_z(v)) / .007) ** 2) * .75)
    c = mix(c, [.45, .10, .12], (z - CUT + .035) / .05)                       # bruised rim
    c = mix(c, [.78, .36, .28], (v[:, 0] - .195) / .03 * .6)
    return mix(c, [.88, .66, .30], np.where(z > CUT - .045, (-f - .0012) / .0015, 0))  # fat layer


def col_muscle(v):
    c = np.tile([.50, .045, .04], (len(v), 1)) * 1.0
    c = mix(c, [.24, .01, .015], noise(v, 130, 3) * .9)
    return mix(c, [.80, .42, .36], np.exp(-(noise(v, 90, 6) / .07) ** 2) * .55)


def col_bone(v):
    c = np.tile([.86, .78, .62], (len(v), 1)) * 1.0
    c = mix(c, [.55, .40, .26], noise(v, 80, 3) * .5)
    c = mix(c, [.48, .05, .04], (CUT + .035 - v[:, 2]) / .03 + noise(v, 120, 2) * .4)
    for (x, y), r, top, hole in BONES:
        rad = np.hypot(v[:, 0] - x, v[:, 1] - y)
        c = mix(c, [.30, .02, .02], (hole + .0012 - rad) / .001)
    return c


def col_sock(v):
    z = v[:, 2]
    c = np.tile([.74, .71, .62], (len(v), 1)) * 1.0
    for s in (.163, .176):
        c = mix(c, [.45, .05, .06], (.0032 - np.abs(z - s - .010 * np.sin(np.arctan2(v[:, 1], v[:, 0]) + .6))) / .001)
    c = mix(c, [.30, .25, .18], (.030 - z) / .035 + noise(v, 35, 2) * .35)
    return mix(c, [.40, .33, .22], (noise(v, 28, 9) - .3) * .9)


def surface_radius(th, z):
    r = np.linspace(.02, .13, 600)
    p = np.stack([-.008 + r * np.cos(th), r * np.sin(th), np.full_like(r, z)], -1)
    i = np.argmin(np.abs(flesh(p)))
    return p[i], np.array([np.cos(th), np.sin(th), 0])


def tube(a, b, r):
    return trimesh.creation.cylinder(radius=r, segment=[a, b], sections=6)


def stitches():
    parts = []
    for i in range(22):
        th = i / 22 * 2 * np.pi + RNG.normal(0, .04)
        lean = RNG.normal(0, .10)
        pts = []
        for dz, lift in ((-.0095, -.0005), (-.004, .0022), (.004, .0022), (.0095, -.0005)):
            t = th + lean * dz / .0095
            p0, _ = surface_radius(t, SEAM)
            p, n = surface_radius(t, seam_z(p0) + dz)
            pts.append(p + n * lift)
        parts += [tube(pts[j], pts[j + 1], .00115) for j in range(3)]
        parts += [trimesh.creation.icosphere(1, .0012).apply_translation(q) for q in pts]
    return trimesh.util.concatenate(parts)


def hairs():
    parts = []
    while len(parts) < HAIR[2] * 2:
        th, z = RNG.uniform(-np.pi, np.pi), RNG.uniform(HAIR[0], HAIR[1])
        p, n = surface_radius(th, z)
        if abs(z - seam_z(p)) < .010 or (z > seam_z(p) and RNG.random() < HAIR[3]):
            continue
        side = np.array([-n[1], n[0], 0]) * RNG.normal(0, .5)
        d = n * .55 + side + np.array([0, 0, -1.0])
        length = RNG.uniform(.007, .014)
        mid = p + n * .0016 + d * length * .4
        parts.append(tube(p - n * .001, mid, .00028))
        parts.append(tube(mid, mid + (d - n * .35) * length * .5, .00018))
    return trimesh.util.concatenate(parts)


def main(out):
    layers = {
        "skin": (build(skin, (-.085, -.075, .13), (.075, .075, .49), .0016, 26000), col_skin, .48),
        "toe": (build(lambda p, f: np.maximum(big_toe(p), .165 - p[..., 0]), (.16, -.05, 0), (.25, .0, .055), .0012, 3000), col_skin, .45),
        "sock": (build(sock, (-.085, -.075, -.02), (.25, .075, .21), .0015, 26000), col_sock, .95),
        "muscle": (build(muscle, (-.085, -.075, .40), (.075, .075, .50), .0013, 9000), col_muscle, .16),
        "bone": (build(bone, (-.05, -.035, .42), (.05, .045, .60), .0011, 9000), col_bone, .38),
        "blood": (build(blood, (-.085, -.075, .24), (.075, .075, .49), .0012, 14000), lambda v: np.tile([.34, .004, .008], (len(v), 1)), .08),
        "nail": (build(nail, (.21, -.04, .028), (.245, -.01, .048), .0007, 800), lambda v: np.tile([.80, .66, .42], (len(v), 1)), .30),
        "stitches": (stitches(), lambda v: np.tile([.025, .02, .025], (len(v), 1)), .7),
        "hair": (hairs(), lambda v: np.tile([.06, .035, .025], (len(v), 1)), .6),
    }
    export(layers, out)


def export(layers, out):
    scene, total = trimesh.Scene(), 0
    turn = trimesh.transformations.rotation_matrix(-np.pi / 2, [1, 0, 0])
    for name, (m, colour, rough) in layers.items():
        rgb = np.clip(colour(np.asarray(m.vertices)), 0, 1)   # glTF vertex colours are linear
        rgb = rgb ** 1.5
        mat = trimesh.visual.material.PBRMaterial(name=name, roughnessFactor=rough, metallicFactor=0.0)
        vis = trimesh.visual.TextureVisuals(material=mat)
        vis.vertex_attributes["color"] = (np.c_[rgb, np.ones(len(rgb))] * 255).astype(np.uint8)
        g = trimesh.Trimesh(m.vertices, m.faces, process=False, visual=vis)
        g.apply_transform(turn)
        _ = g.vertex_normals
        scene.add_geometry(g, geom_name=name, node_name=name)
        total += len(g.faces)
        print(f"{name:9} {len(g.faces):6} tris")
    scene.export(out, include_normals=True)
    print("total", total, "tris")


if __name__ == "__main__":
    main(sys.argv[1])
