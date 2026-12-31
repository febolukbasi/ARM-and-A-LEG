"""Shared modelling kit for body parts: distance fields, meshing, skin, stumps, hair. Metres, Z up, front is -Y."""
import numpy as np
import trimesh
from scipy.ndimage import map_coordinates, spline_filter
from skimage.measure import marching_cubes
from severed_leg import sample, smin, smax, mix, export  # noqa: F401

# Settings for variants. Every part is built in its own process, so this stays local to one part.
OPT = dict(tone=None, blood=True, quality=1.0)

LAT = spline_filter(np.random.default_rng(11).random((32, 32, 32)) * 2 - 1, order=3, mode="grid-wrap")
A = lambda *v: np.array(v, float)


def N(p, f, o=0.0):
    if np.ndim(p) == 1:
        return N(p[None], f, o)[0]
    c = np.stack([p[..., i] * f + o * (i + 1) * 1.7 + 200 for i in range(3)])
    return map_coordinates(LAT, c, order=3, mode="grid-wrap", prefilter=False)


def ell(p, c, r):
    q = (p - A(*c)) / A(*r)
    k0 = np.sqrt((q ** 2).sum(-1))
    k1 = np.sqrt(((q / A(*r)) ** 2).sum(-1))
    return np.where(k0 < 1e-6, -min(r), k0 * (k0 - 1) / np.maximum(k1, 1e-9))


def cone(p, a, b, ra, rb, squash=(1, 1, 1)):
    a, ab = A(*a), A(*b) - A(*a)
    t = np.clip(((p - a) @ ab) / (ab @ ab), 0, 1)
    return np.sqrt((((p - a - t[..., None] * ab) * A(*squash)) ** 2).sum(-1)) - (ra + (rb - ra) * t)


def curve(pts, n=7):
    p = np.array(pts, float)
    if len(p) < 3:
        return p
    q = np.vstack([2 * p[0] - p[1], p, 2 * p[-1] - p[-2]])
    out = []
    for i in range(1, len(q) - 2):
        a, b, c, d = q[i - 1:i + 3]
        for t in np.linspace(0, 1, n, endpoint=False):
            out.append(.5 * (2 * b + (c - a) * t + (2 * a - 5 * b + 4 * c - d) * t * t + (3 * b - a - 3 * c + d) * t ** 3))
    return np.array(out + [p[-1]])


def path(p, pts, radii, n=7, squash=(1, 1, 1), arc=False):
    """Tube through pts. radii: number or one per point. Returns distance (and arc length)."""
    line = curve(pts, n)
    rad = np.interp(np.linspace(0, 1, len(line)), np.linspace(0, 1, len(np.atleast_1d(radii))), np.atleast_1d(radii))
    seg = np.linalg.norm(np.diff(line, axis=0), axis=1)
    s0 = np.r_[0, np.cumsum(seg)]
    best, pos, sq = np.full(p.shape[:-1], 9.0), np.zeros(p.shape[:-1]), A(*squash)
    for i in range(len(line) - 1):
        a, ab = line[i], line[i + 1] - line[i]
        t = np.clip(((p - a) @ ab) / max(ab @ ab, 1e-12), 0, 1)
        d = np.sqrt((((p - a - t[..., None] * ab) * sq) ** 2).sum(-1)) - (rad[i] + (rad[i + 1] - rad[i]) * t)
        m = d < best
        best = np.where(m, d, best)
        if arc:
            pos = np.where(m, s0[i] + t * seg[i], pos)
    return (best, pos) if arc else best


def rbox(p, c, half, r, frame=None):
    q = p - A(*c)
    if frame is not None:
        q = q @ np.array(frame).T
    q = np.abs(q) - A(*half) + r
    return np.linalg.norm(np.maximum(q, 0), axis=-1) + np.minimum(q.max(-1), 0) - r


def warm(c):
    """The same skin, flushed."""
    return c * A(1.0, .52, .45)


def mesh(fn, lo, hi, step, faces, smallest=40):
    faces = max(int(faces * OPT["quality"]), 300)
    vol = sample(fn, lo, hi, step, 5)
    for side in (vol[0], vol[-1], vol[:, 0], vol[:, -1], vol[:, :, 0], vol[:, :, -1]):
        np.maximum(side, step * .5, out=side)              # shapes that touch the box get a flat end, not a hole
    v, t, _, _ = marching_cubes(vol, 0, spacing=(step,) * 3)
    m = trimesh.Trimesh(v + A(*lo), t[:, ::-1])
    m = trimesh.util.concatenate([c for c in m.split(only_watertight=False) if len(c.faces) > smallest])
    if m.volume < 0:
        m.invert()
    return m.simplify_quadric_decimation(face_count=faces) if len(m.faces) > faces else m


def flat(c):
    return lambda v: np.tile(c, (len(v), 1)) * 1.0


BLOOD = flat([.34, .004, .008])


def paint(base, *spots):
    """spots: (colour, frequency, offset, amount, kind) with kind 'blotch' or 'vein'."""
    def f(v):
        c = flat(base)(v)
        for col, fr, off, amt, kind in spots:
            n = N(v, fr, off)
            c = mix(c, col, np.exp(-(n / .07) ** 2) * amt if kind == "vein" else np.clip(n * 2, 0, 1) * amt)
        return c
    return f


BONE = paint([.87, .79, .62], ([.52, .37, .22], 60, 3, .7, "blotch"), ([.45, .05, .04], 34, 8, .45, "blotch"))
MEAT = paint([.50, .04, .04], ([.22, .01, .015], 130, 3, .9, "blotch"), ([.85, .55, .42], 90, 6, .5, "vein"))


class Cut:
    """A severed end: centre, outward direction, radius, bones [(du, dv, radius, length)], drips [(angle, width, length)]."""

    def __init__(self, c, n, r, bones=(), drips=5, seed=0, length=2.2, local=False, reach=1.9):
        self.reach = reach
        self.c, self.n, self.r, self.k, self.bones, self.local = A(*c), A(*n) / np.linalg.norm(n), r, r / .052, bones, local
        ref = A(0, 1, 0) if abs(self.n[1]) < .9 else A(1, 0, 0)
        self.u = np.cross(ref, self.n)
        self.u /= np.linalg.norm(self.u)
        self.v = np.cross(self.n, self.u)
        g = np.random.default_rng(seed + 5)
        self.drips = [(2 * np.pi * (i + g.uniform(.2, .8)) / max(drips, 1), g.uniform(.11, .22) * r, g.uniform(.45, 1) * length * r) for i in range(drips)]

    def h(self, p):
        q = p - self.c
        return q @ self.n, q @ self.u, q @ self.v

    def near(self, p):
        h, a, b = self.h(p)
        return np.hypot(a, b) - self.r * self.reach if self.local else np.full(h.shape, -1.0)

    def skin(self, d, body, p):
        k, f = self.k, 1 / self.k
        h = self.h(p)[0]
        far = self.near(p)
        rag = N(p, 60 * f, 3) * .012 * k + N(p, 150 * f, 5) * .006 * k
        cutd = np.where(far < 0, h - rag, -.2)
        lip = np.where(far < 0, np.maximum(body + .0065 * k, -.040 * k - h), .2)
        return smax(smax(d, cutd, .003 * k), -lip, .002 * k)

    def meat(self, body, p):
        k, f = self.k, 1 / self.k
        h, a, b = self.h(p)
        bund = np.abs(np.sin(a * 190 * f + N(p, 40 * f, 1) * 4) * np.sin(b * 210 * f + N(p, 40 * f, 2) * 4))
        top = .002 * k + bund * .008 * k + N(p, 70 * f, 8) * .006 * k
        return np.maximum(smax(smax(body + .0068 * k, h - top, .004 * k), -.055 * k - h, .002 * k), self.near(p))

    def bone(self, p):
        k, f = self.k, 1 / self.k
        h, a, b = self.h(p)
        out = np.full(h.shape, .5)
        for u, v, r, L in self.bones:
            q = np.hypot(a - u, b - v)
            jag = L + N(p, 110 * f, 9) * .014 * k + (a - u) * .9
            d = smax(q - r - N(p, 60 * f, 4) * .001 * k, h - jag, .002 * k)
            d = smax(d, -np.maximum(q - r * .5, L - .022 * k - h), .0015 * k)
            out = np.minimum(out, smax(d, -.035 * k - h, .002 * k))
        return out

    def blood(self, body, p):
        k = self.k
        h, a, b = self.h(p)
        th, w = np.arctan2(b, a), np.full(h.shape, -.004 * k)
        for i, (ang, wid, L) in enumerate(self.drips):
            wob = .10 * np.sin(h * 45 / k + i * 2) * np.clip(-h / (.1 * k), 0, 1)
            lat = self.r * np.abs((th - ang - wob + np.pi) % (2 * np.pi) - np.pi)
            bulb = np.exp(-((h + L - .008 * k) / (.010 * k)) ** 2) * .55
            width = wid * (.40 + .75 * np.clip((h + .045 * k) / (.045 * k), 0, 1) + bulb)
            w = np.maximum(w, (.0021 + bulb * .0022) * k * (1 - (lat / width) ** 2 - np.clip((-L - h) / (.006 * k), 0, 3) ** 2))
        if not self.drips:                               # flat wound: a ragged wet rim instead of drips
            w = .0022 * k * np.clip((h + .20 * self.r + N(p, 34 / k, 7) * .32 * self.r) / (.05 * self.r), -2, 1)
        rag = N(p, 60 / k, 3) * .012 * k
        return np.maximum(smax(body - np.clip(w, -.004 * k, .01), h - rag - .001 * k, .002 * k), self.near(p))


def skin_paint(tone, body, cuts, extra=None):
    def f(v):
        c = flat(tone)(v)
        c = mix(c, A(*tone) * [.85, .55, .50], np.clip(N(v, 45, 1) * 2, 0, 1) * .45)
        c = mix(c, A(*tone) * .62, np.clip((N(v, 330, 2) - .42) * 4, 0, 1) * .38)
        c = mix(c, [.38, .30, .46], np.exp(-(N(v, 26, 5) / .035) ** 2) * .30)
        if extra:
            c = extra(v, c)
        b = body(v)
        for q in cuts:
            h, far = q.h(v)[0], q.near(v)
            on = far < 0
            c = mix(c, [.45, .10, .12], np.where(on, (h + .035 * q.k) / (.05 * q.k), 0) * (1 if OPT["blood"] else .45))
            c = mix(c, [.88, .66, .30], np.where(on & (h > -.045 * q.k), (-b - .0012 * q.k) / (.0015 * q.k), 0))
        return c
    return f


def flesh_part(body, cuts, tone, lo, hi, step, faces, extra=None, rough=.46):
    """The usual layers for a severed fleshy part."""
    tone = OPT["tone"] or tone
    def skin(p):
        b = body(p)
        d = b
        for q in cuts:
            d = q.skin(d, b, p)
        return d

    def many(kind):
        def g(p):
            b = body(p)
            d = np.min([getattr(q, kind)(b, p) for q in cuts], axis=0)
            if kind == "blood" and len(cuts) > 1:        # never past another cut, never deep inside
                for q in cuts:
                    rag = N(p, 60 / q.k, 3) * .012 * q.k
                    d = np.maximum(d, np.where(q.near(p) < 0, q.h(p)[0] - rag - .001 * q.k, -1))
                d = np.maximum(d, -b - .014)
            return d
        return g
    pad = max([q.k for q in cuts]) * .1
    lo2, hi2 = A(*lo) - pad, A(*hi) + pad
    # the stump layers only exist close to a cut
    reach = [q.r * 1.9 + max([L for _, _, L in q.drips], default=0) * .6 for q in cuts]
    clo = np.maximum(A(*lo), np.min([q.c - w for q, w in zip(cuts, reach)], axis=0))
    chi = np.minimum(A(*hi), np.max([q.c + w for q, w in zip(cuts, reach)], axis=0))
    out = {"skin": (mesh(skin, lo, hi, step, faces), skin_paint(tone, body, cuts, extra), rough),
           "muscle": (mesh(many("meat"), clo, chi, step * .85, faces // 3), MEAT, .16),
           "blood": (mesh(many("blood"), lo, hi, step * .8, faces // 3), BLOOD, .08)}
    if not OPT["blood"]:
        del out["blood"]
        out["muscle"] = (out["muscle"][0], paint([.66, .22, .19], ([.50, .10, .10], 130, 3, .6, "blotch"), ([.90, .68, .58], 90, 6, .5, "vein")), .34)
    if any(q.bones for q in cuts):
        out["bone"] = (mesh(lambda p: np.min([q.bone(p) for q in cuts], axis=0), np.maximum(lo2, clo - pad), np.minimum(hi2, chi + pad), step * .75, faces // 4), BONE, .38)
    return out


def strand(pts, r0, r1=None, sections=3):
    """A thin tapered tube following pts."""
    pts = np.array(pts, float)
    r = np.linspace(r0, r1 if r1 is not None else r0 * .4, len(pts))
    t = np.gradient(pts, axis=0)
    t /= np.linalg.norm(t, axis=1)[:, None] + 1e-12
    ref = A(0, 0, 1) if abs(t[0][2]) < .8 else A(1, 0, 0)
    u = np.cross(t, ref)
    u /= np.linalg.norm(u, axis=1)[:, None] + 1e-12
    w = np.cross(t, u)
    a = np.arange(sections) / sections * 2 * np.pi
    v = (pts[:, None] + r[:, None, None] * (np.cos(a)[None, :, None] * u[:, None] + np.sin(a)[None, :, None] * w[:, None])).reshape(-1, 3)
    f = []
    for i in range(len(pts) - 1):
        for j in range(sections):
            a0, a1 = i * sections + j, i * sections + (j + 1) % sections
            f += [[a0, a1, a0 + sections], [a1, a1 + sections, a0 + sections]]
    return v, np.array(f)


def join(strands):
    vs, fs, o = [], [], 0
    for v, f in strands:
        vs.append(v)
        fs.append(f + o)
        o += len(v)
    return trimesh.Trimesh(np.vstack(vs), np.vstack(fs), process=False)


def normal(fn, p, e=.0004):
    g = np.stack([fn(p + A(*(e * np.eye(3)[i]))) - fn(p - A(*(e * np.eye(3)[i]))) for i in range(3)], -1)
    return g / (np.linalg.norm(g, axis=-1)[..., None] + 1e-12)


def onto(fn, p, steps=6):
    """Moves points onto the surface of fn."""
    for _ in range(steps):
        p = p - normal(fn, p) * (fn(p) * .8)[..., None]
    return p


def front(fn, xz, y0=-.2, y1=.1):
    """Projects (x, z) points on the front (-Y) surface of fn."""
    ys, out = np.linspace(y0, y1, 600), []
    for x, z in xz:
        q = np.stack([np.full(600, x), ys, np.full(600, z)], -1)
        out.append(q[np.argmax(fn(q) < 0)])
    return np.array(out)


def hairs(fn, pts, direction, length, r, lift=.5, seed=0, bend=.35, sections=3):
    g = np.random.default_rng(seed)
    pts = onto(fn, np.asarray(pts, float))
    n = normal(fn, pts)
    out = []
    for q, m in zip(pts, n):
        d = A(*(direction(q) if callable(direction) else direction)) + g.normal(0, .25, 3)
        d -= m * (d @ m)
        d /= np.linalg.norm(d) + 1e-9
        L = length * g.uniform(.6, 1.2)
        mid = q + (d + m * lift) * L * .5
        end = mid + (d + m * (lift - bend)) * L * .5
        out.append(strand([q - m * r, mid, end], r, r * .3, sections))
    return join(out)


def nail(a, b, r, up, colour=(.82, .66, .50), size=1.0):
    a, b, up = A(*a), A(*b), A(*up)
    d = (b - a) / np.linalg.norm(b - a)
    up = up - d * (up @ d)
    up /= np.linalg.norm(up)
    m = trimesh.creation.icosphere(3, 1.0)
    q = m.vertices.copy()
    q[:, :2] = np.sign(q[:, :2]) * np.abs(q[:, :2]) ** .72
    q[:, 2] -= .55 * q[:, 1] ** 2
    m.vertices = q
    m = m.apply_scale([r * 1.0 * size, r * .78, r * .34])
    t = np.eye(4)
    t[:3, 0], t[:3, 1], t[:3, 2], t[:3, 3] = d, np.cross(up, d), up, b + up * r * .76 - d * r * .05
    return m.apply_transform(t)
