"""Limbs, face parts, head, torso and other fleshy parts."""
from kit import *
from organs import eye_paint

TAN, PALE, BROWN, OLIVE = (.74, .49, .36), (.84, .66, .56), (.42, .26, .18), (.66, .47, .33)
HAIRCOL = flat([.05, .032, .022])

FINGERS = [  # knuckle, middle joint, last joint, tip, radius
    ((-.029, 0, .096), (-.034, .003, .136), (-.036, .008, .159), (-.037, .013, .179), .0094),
    ((-.0095, -.002, .103), (-.011, .002, .147), (-.0115, .007, .173), (-.012, .012, .195), .0097),
    ((.0105, -.001, .099), (.013, .004, .140), (.0145, .011, .164), (.015, .018, .184), .0092),
    ((.0290, .001, .089), (.036, .006, .120), (.040, .012, .137), (.042, .018, .154), .0081)]
THUMB = ((-.019, .004, .026), (-.045, .007, .060), (-.060, .009, .086), (-.068, .012, .111), .0112)


def digit(p, k, m, l, t, r):
    d = smin(cone(p, k, m, r * 1.08, r), cone(p, m, l, r, r * .90), .003)
    d = smin(d, cone(p, l, t, r * .90, r * .82), .002)
    for j, s in ((m, 1.07), (l, .97)):
        d = smin(d, np.linalg.norm(p - A(*j), axis=-1) - r * s, .003)
        ax = A(*t) - A(*k)
        ax /= np.linalg.norm(ax)
        h = (p - A(*j)) @ ax
        near = np.linalg.norm(p - A(*j), axis=-1) < r * 2.2
        d = d + near * .00035 * np.cos(h / .0011) * np.exp(-(h / .0042) ** 2)
    return d


def hand(p, fingers=None, thumb=None):
    fingers, thumb = fingers or OPT.get("fingers", FINGERS), thumb or OPT.get("thumb", THUMB)
    d = cone(p, (0, 0, -.02), (0, 0, .012), .0275, .0265, (1, 1.35, 1))
    for k, m, l, t, r in fingers:
        d = smin(d, cone(p, (k[0] * .45, .002, .012), k, .0150, .0118, (1, 1.05, 1)), .010)
        d = smin(d, cone(p, (k[0] * .35, -.010, .012), (k[0], k[1] - .0085, k[2] - .004), .0018, .0026), .007)
        d = smin(d, np.linalg.norm(p - A(k[0], k[1] - .002, k[2]), axis=-1) - r * 1.16, .005)
    d = smin(d, ell(p, (-.022, .012, .040), (.015, .013, .026)), .010)
    d = smin(d, ell(p, (.022, .010, .034), (.012, .011, .028)), .010)
    f = np.min([digit(p, *g) for g in fingers], axis=0)
    d = smin(d, f, .004)
    d = smin(d, digit(p, *thumb), .008)
    return d + N(p, 60) * .0008


def hand_nails(fingers=None, thumb=None, colour=None):
    fingers, thumb, colour = OPT.get("nailed", fingers or OPT.get("fingers", FINGERS)), thumb or OPT.get("thumb", THUMB), OPT.get("nails", colour)
    ns = [nail(l, t, r * .94, (0, -1, .1), size=.74) for k, m, l, t, r in fingers] + [nail(thumb[2], thumb[3], thumb[4] * .94, (-.35, -1, 0), size=.74)]
    return trimesh.util.concatenate(ns), flat(colour or [.86, .64, .52]), .22


def hand_part():
    cut = Cut((0, 0, -.052), (0, 0, -1), .028, [(-.009, .001, .0072, .030), (.011, 0, .0062, .022)], 6, 1)
    body = lambda p: smin(hand(p), cone(p, (0, 0, -.12), (0, 0, -.01), .029, .0265, (1, 1.3, 1)), .008)
    def red(v, c):
        tip = np.min([np.linalg.norm(v - A(*j), axis=1) for f in list(OPT.get("fingers", FINGERS)) + [THUMB] for j in (f[0], f[1], f[3])], axis=0)
        return mix(c, warm(c), np.exp(-(tip / .010) ** 2) * .60)
    out = flesh_part(body, [cut], TAN, (-.085, -.04, -.10), (.062, .045, .210), .0011, 36000, red)
    out["nails"] = hand_nails()
    g = np.random.default_rng(3)
    pts = np.c_[g.uniform(-.024, .024, 150), np.full(150, -.03), g.uniform(-.040, .075, 150)]
    out["hair"] = (hairs(body, pts, (.6, 0, .7), .010, .00016, seed=1), HAIRCOL, .6)
    return out


def arm():
    off = A(0, 0, .0)
    hp = lambda p: np.stack([-p[..., 0] + .012, p[..., 1] + .020, -p[..., 2] - .270], -1)
    elbow, sh = (.0, .014, .0), (-.016, -.004, .270)
    def body(p):
        d = cone(p, (.012, -.018, -.262), (.006, .002, -.130), .0262, .0375, (1, 1.12, 1))
        d = smin(d, cone(p, (.006, .002, -.130), elbow, .0375, .0395), .02)
        d = smin(d, ell(p, (.018, -.004, -.060), (.034, .034, .070)), .02)
        d = smin(d, cone(p, elbow, sh, .0395, .0500), .02)
        d = smin(d, ell(p, (-.004, -.020, .115), (.040, .038, .072)), .018)
        d = smin(d, ell(p, (-.008, .024, .130), (.038, .030, .080)), .018)
        d = smin(d, ell(p, (.004, .046, .002), (.014, .012, .016)), .012)
        return smin(d, hand(hp(p)), .010) + N(p, 34) * .0012
    cut = Cut((-.012, -.002, .218), (-.05, 0, 1), .050, [(0, .002, .0135, .060)], 8, 3, 2.6)
    out = flesh_part(body, [cut], OLIVE, (-.085, -.075, -.475), (.105, .075, .262), .0021, 56000)
    m, c, r = hand_nails()
    m.vertices = np.stack([-(m.vertices[:, 0] - .012), m.vertices[:, 1] - .020, -(m.vertices[:, 2] + .270)], 1)
    out["nails"] = (m, c, r)
    g = np.random.default_rng(4)
    a, z = g.uniform(0, 6.28, 620), g.uniform(-.25, .06, 620)
    out["hair"] = (hairs(body, np.c_[.05 * np.cos(a), .05 * np.sin(a), z], (.4, .2, -1), .015, .00024, seed=2), HAIRCOL, .6)
    def ink(v):                                          # faded anchor tattoo on the upper arm
        q = np.stack([v[:, 0] + .004, v[:, 2] - .118], 1)
        sh = np.minimum.reduce([np.hypot(q[:, 0], np.abs(q[:, 1] + .002) - np.minimum(np.abs(q[:, 1] + .002), .020)), np.hypot(q[:, 1] - .012, np.maximum(np.abs(q[:, 0]) - .010, 0)),
                                np.abs(np.hypot(q[:, 0], q[:, 1] - .025) - .005), np.where(q[:, 1] < -.008, np.abs(np.hypot(q[:, 0], q[:, 1] + .004) - .019), 1)])
        return np.clip((.0021 - sh) / .0010, 0, 1) * (v[:, 1] < -.01) * OPT.get("ink", 1)
    m, base, r = out["skin"]
    out["skin"] = (m, lambda v: mix(base(v), [.10, .17, .24], ink(v) * .8), r)
    return out


def finger():
    k, m, l, t, r = (0, .001, .0), (0, .0, .036), (.001, .004, .060), (.0015, .010, .081), .0095
    body = lambda p: smin(digit(p, k, m, l, t, r), cone(p, (0, .002, -.05), k, r * 1.05, r * 1.08), .003) + N(p, 130) * .0004
    cut = Cut((0, .001, -.008), (0, 0, -1), .0100, [(0, 0, .0037, .0105)], 5, 2, 1.8)
    out = flesh_part(body, [cut], TAN, (-.014, -.014, -.022), (.016, .024, .094), .0005, 24000, rough=.42)
    out["nail"] = (nail(l, t, r * .94, (0, -1, .2), size=.80), flat(OPT.get("nails") or [.86, .66, .52]), .2)
    if not OPT.get("jewel", True):
        return out
    ring = lambda p: np.hypot(np.hypot(p[..., 0], p[..., 1]) - .0104, p[..., 2] - .012 + .02 * p[..., 0]) - .0013
    out["ring"] = (mesh(ring, (-.014, -.014, .006), (.014, .014, .019), .0004, 4000), flat([.95, .62, .16]), .15)
    return out


def big_toe():
    body = lambda p: smin(smin(cone(p, (0, .002, -.04), (0, 0, .012), .0135, .0128), ell(p, (0, .001, .026), (.0142, .0125, .0165)), .006), cone(p, (0, 0, .01), (0, 0, .02), .012, .012), .006) \
        + N(p, 90) * .0006 + .0004 * np.cos((p[..., 2] - .009) / .0011) * np.exp(-((p[..., 2] - .009) / .004) ** 2)
    cut = Cut((0, .001, -.010), (0, 0, -1), .0133, [(0, 0, .0052, .012)], 5, 6, 1.7)
    out = flesh_part(body, [cut], PALE, (-.019, -.018, -.028), (.019, .020, .046), .0006, 22000, lambda v, c: mix(c, warm(c), (v[:, 2] - .02) / .02 * .5))
    out["nail"] = (nail((0, 0, .012), (0, .0018, .0300), .0128, (0, -1, .10), size=.72), flat(OPT["nails"]) if OPT.get("nails") else paint([.80, .68, .36], ([.48, .36, .12], 260, 1, .8, "blotch")), .35)
    g = np.random.default_rng(1)
    out["hair"] = (hairs(body, np.c_[g.uniform(-.006, .006, 26), np.full(26, -.013), g.uniform(.002, .012, 26)], (.2, 0, 1), .009, .00018, .7), HAIRCOL, .6)
    return out


BIG = ((.128, -.024, .032), (.216, -.033, .023), .0160)
TOES = [((.128, -.002, .031), (.208, -.003, .0165), .0112), ((.126, .015, .029), (.200, .0205, .0160), .0108),
        ((.121, .031, .027), (.187, .0425, .0155), .0103), ((.113, .045, .025), (.168, .0620, .0150), .0098)]


def foot():
    def body(p):
        d = cone(p, (0, 0, .085), (-.004, 0, .24), .034, .040)
        d = smin(d, cone(p, (-.030, 0, .034), (-.012, 0, .085), .033, .029), .03)
        d = smin(d, cone(p, (.005, 0, .075), (.098, 0, .040), .037, .027, (1, .82, 1)), .035)
        d = smin(d, cone(p, (-.020, 0, .028), (.112, .008, .026), .027, .025, (1, .52, 1)), .025)
        for y in (-.031, .031):
            d = smin(d, cone(p, (.002, y, .092), (.004, y, .094), .011, .011), .014)
        toes = smin(cone(p, BIG[0], BIG[1], .016, .0135), cone(p, (.200, -.031, .024), BIG[1], .0145, BIG[2]), .006)
        for a, b, r in TOES:
            if (a, b, r) in OPT.get("no_toes", ()):
                b, r = tuple(A(*a) + (A(*b) - A(*a)) * .42), r * .92
            toes = smin(toes, smin(cone(p, a, b, r * .95, r * .84), cone(p, A(*b) - [.007, 0, -.001], b, r, r), .004), .0012)
        d = smin(d, toes, .007)
        for a, b, r in [BIG] + TOES[:3]:
            d = smin(d, cone(p, (.045, a[1] * .4, .080), A(*a) + [.002, 0, .016], .003, .003), .008)
        return d + N(p, 45) * .0012
    cut = Cut((-.002, 0, .150), (0, 0, 1), .037, [(.012, -.004, .0125, .050), (-.017, .010, .0065, .030)], 7, 4, 1.9)
    def red(v, c):
        tip = np.min([np.linalg.norm(v - A(*b), axis=1) for _, b, _ in [BIG] + TOES], axis=0)
        return mix(mix(c, warm(c), np.exp(-(tip / .016) ** 2) * .5), c * .5 + A(.43, .33, .23), (.012 - v[:, 2]) / .012 * .7)
    out = flesh_part(body, [cut], PALE, (-.078, -.066, -.012), (.250, .085, .182), .0015, 40000, red)
    out["nails"] = (trimesh.util.concatenate([nail(a, b, r * .97, (.1, 0, 1), size=.72) for a, b, r in [BIG] + [t for t in TOES if t not in OPT.get("no_toes", ())]]), flat(OPT.get("nails") or [.82, .68, .42]), .28)
    g = np.random.default_rng(6)
    out["hair"] = (hairs(body, np.r_[np.c_[g.uniform(.03, .11, 60), g.uniform(-.02, .02, 60), np.full(60, .09)], np.c_[g.uniform(-.04, .04, 90), g.choice([-.04, .04], 90), g.uniform(.10, .145, 90)]],
                         lambda q: (1, 0, -.6), .011, .0002), HAIRCOL, .6)
    return out


HELIX = [(-.001, .001), (-.009, .008), (-.0135, .018), (-.009, .029), (.002, .0335), (.013, .029), (.0185, .016), (.0170, .002), (.0120, -.012), (.0045, -.024), (-.004, -.0265)]


def ear_sdf(p):
    x, y, z = p[..., 0], p[..., 1], p[..., 2]
    rr = np.sqrt(((x - .0025) / .0165) ** 2 + ((z - .003) / .031) ** 2)
    y0 = .004 - .007 * np.clip(rr, 0, 1.3) ** 2 + .006 * np.exp(-(((x + .003) / .008) ** 2 + ((z + .003) / .010) ** 2))
    d = smax(np.abs(y - y0) - .0017, (rr - 1) * .0165, .002)
    hx = [(a, -.0035 + (.004 if i == 0 else 0), b) for i, (a, b) in enumerate(HELIX)]
    d = smin(d, path(p, hx, [.0022, .0030, .0034, .0034, .0032, .0030, .0032]), .002)
    d = smin(d, path(p, [(.003, 0, .024), (.0085, -.0015, .014), (.0095, -.002, .003), (.0060, -.002, -.009), (-.0015, -.001, -.0135)], [.0022, .0029, .0030, .0028]), .0025)
    d = smin(d, path(p, [(-.005, .001, .019), (.004, -.0005, .015), (.0085, -.0015, .012)], [.0018, .0024]), .0022)
    d = smin(d, ell(p, (-.0105, -.0020, -.0040), (.0038, .0036, .0055)), .003)
    d = smin(d, ell(p, (-.0005, -.0010, -.0255), (.0088, .0040, .0085)), .003)
    return smax(d, -ell(p, (-.0045, .004, -.0030), (.0032, .010, .0036)), .0015)


def ear():
    root = lambda p: ell(p, (-.0045, .012, .000), (.0105, .016, .0215))
    body = lambda p: smax(smin(ear_sdf(p), root(p), .003), -ell(p, (-.0045, .000, -.0030), (.0032, .0090, .0036)), .0015) + N(p, 170) * .0003
    cut = Cut((-.0045, .0135, 0), (-.25, 1, 0), .0165, (), 0, 2, 1.3)
    out = flesh_part(body, [cut], TAN, (-.022, -.011, -.040), (.026, .030, .042), .00055, 30000,
                     lambda v, c: mix(mix(c, warm(c), np.clip((v[:, 2] - .012) / .03, 0, 1) * .45 + np.clip((v[:, 0] - .010) / .01, 0, 1) * .3), [.10, .03, .03], np.exp(-(((v[:, 0] + .0045) / .0032) ** 2 + ((v[:, 2] + .003) / .0036) ** 2) ** 2) * (v[:, 1] > .003) * (v[:, 1] < .012)))
    if OPT.get("jewel", True) is False:
        return out
    ring = lambda p: np.hypot(np.hypot(p[..., 0] - .0005, p[..., 2] + .0345) - .0052, p[..., 1] + .001) - .0008
    out["earring"] = (mesh(ring, (-.008, -.004, -.043), (.009, .002, -.027), .0003, 3000), flat([.95, .62, .16]), .15)
    g = np.random.default_rng(1)
    out["hair"] = (hairs(body, np.c_[g.normal(-.0055, .002, 26), np.full(26, -.001), g.normal(-.003, .003, 26)], (-.5, -1, .1), .009, .00011, 1.0, bend=.2), HAIRCOL, .6)
    return out


def nose_shape(p):
    """The severed nose, reshaped by the variant settings: size, bend, droop, hump, upturn."""
    s = A(*OPT.get("nose", (1, 1, 1)))
    q = p.copy()
    t = np.clip(-p[..., 1] / .034, 0, 1.6)
    q[..., 2] = q[..., 2] + OPT.get("droop", 0) * t ** 2
    q[..., 0] = q[..., 0] - OPT.get("bend", 0) * np.sin(np.clip((p[..., 2] + .005) / .05, 0, 1) * np.pi)
    d = nose_sdf(q / s) * s.min()
    if OPT.get("hump"):
        d = smin(d, ell(q / s, (.001, -.016, .031), A(.0062, .0085, .0095) * OPT["hump"]) * s.min(), .006)
    return d * .9


def nose_sdf(p):
    d = path(p, [(-.001, -.004, .046), (.0035, -.012, .032), (.0025, -.020, .018), (-.001, -.0285, .0075)], [.0060, .0082, .0082, .0112])
    d = smin(d, np.minimum(ell(p, (-.0135, -.014, .0045), (.0088, .0115, .0088)), ell(p, (.0135, -.014, .0055), (.0088, .0115, .0088))), .004)
    d = smin(d, cone(p, (0, -.026, .000), (0, -.010, -.0035), .0032, .0040), .003)
    return smax(d, -np.minimum(ell(p, (-.0080, -.0185, -.0035), (.0048, .0085, .0085)), ell(p, (.0080, -.0185, -.0030), (.0048, .0085, .0085))), .0025)


def nose():
    body = lambda p: smin(nose_shape(p), ell(p, (0, .008, .018), (.0235, .0135, .036)), .010) + N(p, 130) * .0005
    cut = Cut((0, .0045, .016), (0, 1, .05), .024, (), 0, 3, .9)
    out = flesh_part(body, [cut], TAN, (-.036, -.070, -.036), (.036, .022, .070), .0007, 30000,
                     lambda v, c: mix(mix(c, warm(c), np.exp(-(np.linalg.norm(v - A(0, -.036, .006), axis=1) / .014) ** 2) * OPT.get("flush", .7)), [.10, .02, .02], np.clip((np.exp(-(((np.abs(v[:, 0] / OPT.get("nose", (1, 1, 1))[0]) - .008) / .0040) ** 2 + ((v[:, 1] + .0185) / .0075) ** 2)) - .35) * 3, 0, 1) * (v[:, 2] < .004)))
    g = np.random.default_rng(1)
    s = g.choice([-1, 1], 36)
    ns = A(*OPT.get("nose", (1, 1, 1)))
    base = np.c_[s * .008 + g.normal(0, .002, 36), -.0185 + g.normal(0, .003, 36), np.full(36, .001)] * ns
    base[:, 2] -= OPT.get("droop", 0) * .3
    out["hair"] = (join([strand([q, q + [0, -.001, -.004], q + [g.normal(0, .002), -.003, -g.uniform(.007, .012)]], .00016) for q in base]), HAIRCOL, .6)
    return out


def tongue():
    def body(p):
        x, z = p[..., 0], p[..., 2]
        t = np.clip((z + .02) / .095, 0, 1)
        yc = -.026 * np.clip((z - .018) / .056, 0, 1.2) ** 2
        w = .0265 - .004 * t
        th = .0125 - .0055 * t
        tip = np.clip((z - .030) / .0450, 0, 1)
        w = w * np.sqrt(np.clip(1 - tip ** 2, .0, 1)) + 1e-4
        q = np.sqrt((x / w) ** 2 + ((p[..., 1] - yc) / th) ** 2)
        d = np.maximum((q - 1) * np.minimum(w, th) * .8, z - .0758)
        frontside = p[..., 1] < yc
        d = d + frontside * (.0022 * np.exp(-(x / .0022) ** 2) * np.clip((.062 - z) / .02, 0, 1) + N(p, 560) * .00022)
        return d + N(p, 60) * .0010
    cut = Cut((0, 0, -.022), (0, 0, -1), .0225, (), 7, 5, 1.5)
    out = flesh_part(body, [cut], OPT.get("flesh", (.80, .33, .33)), (-.032, -.044, -.044), (.032, .020, .080), .0007, 34000,
                     lambda v, c: mix(mix(c, [.90, .62, .56], np.clip(N(v, 560, 1) * 4, 0, 1) * .5 * (v[:, 1] < 0)), [.52, .10, .12], np.exp(-(v[:, 0] / .002) ** 2) * .5 * (v[:, 1] < 0)), .14)
    return out


# ---- head and face ----
EYES = [(-.0315, -.0700, .0160), (.0315, -.0695, .0125)]
MOUTH = [(-.029, -.079, -.0475), (-.013, -.0905, -.0425), (0, -.0935, -.0435), (.013, -.0905, -.0420), (.027, -.080, -.0445)]


def head_sdf(p, lids=True):
    q = np.stack([np.abs(p[..., 0]), p[..., 1], p[..., 2]], -1)
    d = ell(p, (0, .018, .062), (.0755, .094, .076))
    d = smin(d, ell(p, (0, -.028, .002), (.058, .058, .082)), .030)
    d = smin(d, path(q, [(.062, .010, -.010), (.058, .000, -.046), (.036, -.044, -.076), (0, -.066, -.086)], [.016, .017, .016, .017]), .022)
    d = smin(d, ell(p, (.003, -.074, -.080), (.021, .016, .015)), .010)
    d = smin(d, ell(q, (.046, -.056, -.004), (.019, .017, .013)), .014)
    d = smin(d, path(p, [(-.052, -.060, .034), (-.030, -.078, .038), (0, -.080, .032), (.030, -.079, .035), (.052, -.060, .030)], [.008, .0105, .0085, .0105, .008]), .010)
    for c in EYES:
        d = smax(d, -ell(p, (c[0], c[1] - .016, c[2] - .001), (.0185, .018, .0130)), .010)
    d = smax(d, -ell(q, (.050, -.078, -.040), (.016, .018, .024)), .018)
    nq = np.stack([p[..., 0] - .002, p[..., 1] + .076, p[..., 2] + .0195], -1) / 1.06
    d = smin(d, nose_sdf(nq) * 1.06, .006)
    d = smin(d, ell(p, (0, -.074, -.048), (.030, .016, .018)), .010)
    lip = smin(path(p, MOUTH, [.0022, .0046, .0040, .0046, .0022]), path(p, [(a, b + .001, c - .0082 + abs(a) * .22) for a, b, c in MOUTH], [.0020, .0050, .0056, .0050, .0020]), .0015)
    d = smin(d, lip, .003)
    d = smax(d, -path(p, [(a * 1.04, b - .001, c - .0045 + abs(a) * .10) for a, b, c in MOUTH], .0011), .0016)
    fold = path(q, [(.017, -.094, -.014), (.028, -.086, -.030), (.034, -.078, -.052)], [.0010, .0018, .0008])
    d = smax(d, -fold, .005)
    bag = np.min([path(p, [(c[0] - .015, c[1] - .006, c[2] - .014), (c[0], c[1] - .012, c[2] - .0195), (c[0] + .015, c[1] - .006, c[2] - .014)], .0011) for c in EYES], axis=0)
    d = smax(d, -bag, .004)
    fr = np.clip((p[..., 2] - .050) / .008, 0, 1) * np.clip((.088 - p[..., 2]) / .008, 0, 1) * (p[..., 1] < -.02) * np.clip((.045 - q[..., 0]) / .02, 0, 1)
    d = d + fr * .0011 * np.sin(p[..., 2] * 640 + N(p, 22, 3) * 3)
    d = smax(d, -path(p, [(-.004, -.092, .036), (-.005, -.090, .048)], .0010), .004)
    for s, c in ((-1, (-.0745, .014, .004)), (1, (.0745, .014, -.005))):
        e = np.stack([p[..., 1] - c[1], -s * (p[..., 0] - c[0]) + .0, p[..., 2] - c[2]], -1)
        ca = .86
        e = np.stack([e[..., 0] * ca - e[..., 1] * .5, e[..., 1] * ca + e[..., 0] * .5, e[..., 2]], -1) / 1.08
        d = smin(d, smin(ear_sdf(e), ell(e, (-.006, .010, 0), (.009, .013, .019)), .003) * 1.08, .005)
    if lids:
        for (cx, cy, cz), up, lo in ((EYES[0], .0052, .0052), (EYES[1], .0035, .0056)):
            r = p - A(cx, cy, cz)
            w = np.clip(1 - (r[..., 0] / .0150) ** 2, 0, 1)
            slit = np.maximum(r[..., 2] - up * w, -lo * w - r[..., 2])
            lid = smax(np.linalg.norm(r, axis=-1) - .0152, -np.maximum(slit, r[..., 1]), .0012)
            d = smin(d, lid, .004)
            d = smax(d, -np.maximum(np.linalg.norm(r, axis=-1) - .0136, -9.0), .0006)
    return d + N(p, 60) * .0009


def head_extra(v, c):
    q = np.abs(v[:, 0])
    c = mix(c, [.80, .30, .24], np.exp(-(np.linalg.norm(v - A(.002, -.108, -.013), axis=1) / .014) ** 2) * .6)
    c = mix(c, [.78, .34, .27], np.exp(-(((q - .047) / .014) ** 2 + ((v[:, 2] + .006) / .012) ** 2)) * (v[:, 1] < -.03) * .45)
    for e in EYES:
        c = mix(c, [.46, .22, .28], np.exp(-(np.linalg.norm((v - A(e[0], e[1] - .010, e[2] - .006)) / A(.019, .02, .014), axis=1)) ** 2) * .55)
    stub = np.clip((-.022 - v[:, 2]) / .012, 0, 1) * np.clip((.004 - v[:, 1]) / .02, 0, 1) * (v[:, 2] > -.105)
    c = mix(c, A(.36, .29, .27), stub * .42)
    lipd = np.minimum(path(v, MOUTH, [.0020, .0040, .0036, .0040, .0020]), path(v, [(a, b + .001, z - .0082 + abs(a) * .22) for a, b, z in MOUTH], [.0018, .0044, .0050, .0044, .0018]))
    c = mix(c, [.62, .24, .23], (.0016 - lipd) / .0014)
    return mix(c, [.78, .30, .25], np.clip((q - .080) / .01, 0, 1) * .4)


def brow_hair(fn, col_seed=1):
    g = np.random.default_rng(col_seed)
    s = []
    for side, rise in ((-1, .004), (1, -.001)):
        t = g.uniform(0, 1, 170)
        x = side * (.010 + .040 * t)
        z = .041 + rise + .007 * np.sin(t * 2.4) - .007 * t + g.normal(0, .0021, 170) * (1.15 - t * .7)
        s.append(hairs(fn, np.c_[x, np.full(170, -.095), z], (side * 1.0, 0, .35), .0088, .00030, .22, col_seed + side, .3))
    return trimesh.util.concatenate(s)


def head():
    cut = Cut((0, .024, -.128), (0, .12, -1), .050, [(0, .008, .0150, .030)], 9, 7, 1.1, local=True)
    body = lambda p: smin(head_sdf(p), smin(cone(p, (0, .020, -.04), (0, .036, -.22), .046, .052), cone(p, (0, -.014, -.10), (0, -.012, -.105), .013, .013), .012), .020)
    lo, hi = (-.108, -.125, -.165), (.108, .118, .142)
    out = flesh_part(body, [cut], OLIVE, lo, hi, .0017, 80000, head_extra, .44)
    ball = lambda c: lambda p: np.linalg.norm(p - A(*c), axis=-1) - .0132
    for i, (c, iris) in enumerate(zip(EYES, ((.24, .15, .07), (.30, .44, .46)))):
        q = tuple(A(*c) + (0, .0, 0))
        out[f"eye_{i}"] = (mesh(ball(q), A(*q) - .0145, A(*q) + .0145, .0005, 8000), eye_paint(.0132, iris, q), .05)
    out["brows"] = (brow_hair(body), HAIRCOL, .6)
    g = np.random.default_rng(9)
    n = 2600                                             # what is left of his hair: a tired ring around the back
    a = g.uniform(-2.15, 2.15, n)
    z = g.uniform(-.020, .066, n) + .012 * np.cos(a)
    pts = np.c_[np.sin(a) * .1, .018 + np.cos(a) * .115, z]
    keep = ~((np.abs(np.abs(pts[:, 0]) - .085) < .03) & (np.abs(pts[:, 1] - .014) < .024) & (pts[:, 2] < .040))
    clump = lambda q: (np.sin(q[2] * 260 + q[1] * 90) * .5, .35, -1.0)
    out["hair"] = (hairs(body, pts[keep], clump, .030, .00052, .26, 3, .30), paint([.10, .075, .06], ([.34, .31, .29], 90, 2, .8, "blotch")), .5)
    n = 520
    pts = np.c_[g.uniform(-.055, .055, n), np.full(n, -.09), g.uniform(-.098, -.024, n)]
    out["stubble"] = (hairs(body, pts, (0, 0, -1), .0024, .00016, .8, 5), HAIRCOL, .6)
    return out


def face():
    def droop(p):                                        # hangs a little, like washing
        q = p.copy()
        q[..., 2] = p[..., 2] * .95 + .004 * np.sin(p[..., 0] * 40)
        return q
    def fn(p):
        q = droop(p)
        h = head_sdf(q)
        d = np.abs(h + .0021) - .0021
        rad = np.sqrt((q[..., 0] / .070) ** 2 + ((q[..., 2] + .008) / .094) ** 2) - 1 + N(p, 45, 3) * .10 + N(p, 120, 4) * .04
        d = smax(d, rad * .068, .002)
        d = np.maximum(d, q[..., 1] - .004)
        for c in EYES:
            r = q - A(*c)
            d = smax(d, -(np.maximum(np.linalg.norm(r, axis=-1) - .0150, r[..., 1] + .000) if False else ell(q, (c[0], c[1] - .012, c[2]), (.0130, .022, .0058))), .0010)
        d = smax(d, -ell(q, (0, -.080, -.0480), (.022, .024, .0045)), .0012)
        return d
    lo, hi = (-.086, -.125, -.118), (.086, .016, .102)
    h2 = lambda v: head_sdf(droop(v))
    def col(v):
        c = skin_paint(OPT["tone"] or PALE, h2, [], head_extra)(droop(v))
        return mix(c, MEAT(v), (-h2(v) - .0020) / .0010)
    out = {"skin": (mesh(fn, lo, hi, .0014, 60000), col, .42)}
    def drip(p):
        d = np.full(p.shape[:-1], 9.0)
        g = np.random.default_rng(3)
        for x, L in ((-.036, .020), (-.012, .034), (.010, .016), (.030, .026)):
            z0 = -.096 + abs(x) * .5
            d = np.minimum(d, path(p, [(x, -.052, z0 + .010), (x, -.056, z0 - L * .5), (x, -.055, z0 - L)], [.0030, .0014, .0026]))
        return d
    out["blood"] = (mesh(drip, (-.05, -.075, -.142), (.05, -.03, -.060), .0008, 6000), BLOOD, .08)
    out["brows"] = (brow_hair(lambda p: h2(p)), HAIRCOL, .6)
    return out


def lips():
    up = [(-.031, .006, -.002), (-.016, -.005, .0065), (0, -.0085, .0045), (.016, -.005, .0070), (.031, .006, .001)]
    dn = [(-.029, .005, -.004), (-.014, -.007, -.0100), (0, -.0095, -.0120), (.014, -.007, -.0095), (.029, .005, -.002)]
    red = lambda p: smin(path(p, up, [.0022, .0060, .0052, .0060, .0022]), path(p, dn, [.0022, .0066, .0076, .0066, .0022]), .0012) + N(p, 90) * .0004 + .00013 * np.sin(p[..., 0] * 1900 + N(p, 120) * 4)
    def body(p):
        pad = ell(p, (0, .008, .001), (.043, .0135, .029))
        return smax(smin(pad, red(p), .003), -path(p, [(a * 1.05, b - .006, c - .0070 + abs(a) * .13) for a, b, c in up], .0011), .001)
    cut = Cut((0, .0065, 0), (0, 1, 0), .030, (), 0, 4, .75)
    def paintlips(v, c):
        return mix(c, OPT.get("lipstick") or [.70, .05, .11], (.0010 - red(v)) / .0006 * OPT.get("lip_amount", 1))
    out = flesh_part(body, [cut], PALE, (-.048, -.024, -.034), (.048, .024, .030), .0007, 32000, paintlips, .26)
    if not OPT.get("moustache", True):
        return out
    g = np.random.default_rng(4)
    out["moustache"] = (hairs(body, np.c_[g.uniform(-.027, .027, 520), np.full(520, -.012), g.uniform(.0165, .0225, 520)], lambda q: (q[0] * 38, 0, -.75), .0085, .00026, .35, 2), HAIRCOL, .6)
    return out


HEARTS = lambda u, w: (u ** 2 + w ** 2 - 1) ** 3 - u ** 2 * w ** 3


def buttocks():
    def body(p):
        ax = np.stack([np.abs(p[..., 0]), p[..., 1], p[..., 2]], -1)
        d = ell(ax, (.062, .030, -.012), (.078, .082, .082))
        d = smin(d, ell(p, (0, -.020, .050), (.125, .078, .085)), .040)
        d = smin(d, cone(ax, (.072, .000, -.040), (.080, -.004, -.20), .076, .064), .030)
        return d + N(p, 24) * .002
    cuts = [Cut((0, -.018, .098), (0, 0, 1), .100, [(0, .030, .019, .040)], 9, 1, .5),
            Cut((-.078, -.004, -.128), (0, 0, -1), .066, [(0, 0, .016, .050)], 5, 2, .5, local=True), Cut((.078, -.004, -.128), (0, 0, -1), .066, [(0, 0, .016, .038)], 5, 3, .5, local=True)]
    out = flesh_part(body, cuts, PALE, (-.170, -.125, -.165), (.170, .135, .135), .0028, 40000)
    def shorts(p):
        z = p[..., 2]
        band = np.clip((z - .044) / .004, 0, 1)
        fold = .0020 * np.sin(z * 170 + p[..., 0] * 70 + N(p, 16) * 6) * np.clip((-.02 - z) / .05, 0, 1) + N(p, 26, 4) * .0025
        d = body(p) - .0060 - band * (.0022 + .0010 * np.sin(np.arctan2(p[..., 1], p[..., 0]) * 90)) - np.maximum(fold, -.0022) * (1 - band)
        leg = np.clip((-z - .055) / .045, 0, 1) * .0055
        return smax(smax(d - leg, z - .062 - N(p, 14) * .003, .003), np.maximum(-.103 + N(p, 12, 2) * .006 - z, -9), .003)
    inner_ = lambda p: smax(shorts(p), -(body(p) + .0040), .001)
    def hearts(v):
        if OPT.get("cloth"):
            return OPT["cloth"](v)
        c = flat([.90, .87, .80])(v)
        g = .044
        u, z = v[:, 0] + .022 * (np.round(v[:, 2] / g) % 2), v[:, 2]
        q, w = (u - np.round(u / g) * g) / .0115, (z - np.round(z / g) * g) / .0115
        c = mix(c, [.72, .03, .06], np.where((HEARTS(q, w) < 0) & (z < .040), 1, 0))
        c = mix(c, [.62, .55, .40], np.clip(N(v, 30, 7) * 2 - .4, 0, 1) * .3)
        return mix(c, [.70, .04, .07], np.where((z > .050) & (z < .054), 1, 0))
    out["boxers"] = (mesh(inner_, (-.180, -.135, -.125), (.180, .145, .080), .0019, 90000), hearts, .9)
    return out


def torso():
    def body(p):
        ax = np.stack([np.abs(p[..., 0]), p[..., 1], p[..., 2]], -1)
        d = smin(ell(p, (0, .004, .120), (.155, .098, .170)), ell(p, (0, -.022, -.070), (.140, .116, .150)), .06)
        d = smin(d, path(ax, [(.05, .010, .262), (.120, .008, .238), (.180, .004, .200), (.262, .004, .172)], [.050, .054, .058, .050]), .040)
        d = smin(d, cone(p, (0, .012, .22), (0, .006, .42), .062, .052), .040)
        d = smin(d, ell(ax, (.066, -.062, .150), (.062, .034, .050)), .030)
        d = smin(d, path(ax, [(.012, -.050, .262), (.090, -.038, .272), (.150, -.012, .262)], [.007, .006, .005]), .016)
        return d + N(p, 18) * .003
    cuts = [Cut((0, .010, .330), (0, 0, 1), .053, [(0, .012, .0155, .034)], 7, 1, 1.0, local=True),
            Cut((-.214, .004, .186), (-1, 0, -.32), .054, [(0, 0, .0140, .036)], 6, 2, 1.0, local=True), Cut((.214, .004, .186), (1, 0, -.32), .054, [(0, 0, .0140, .036)], 6, 3, 1.0, local=True),
            Cut((0, -.010, -.158), (0, 0, -1), .118, [(0, .055, .020, .030)], 9, 4, .35)]
    out = flesh_part(body, cuts, OLIVE, (-.262, -.150, -.205), (.262, .130, .385), .0040, 60000)
    def vest(p):
        x, z = np.abs(p[..., 0]), p[..., 2]
        fold = .0030 * np.sin(z * 75 + N(p, 9) * 9 + p[..., 0] * 16) * np.exp(-((z - .03) / .08) ** 2) + N(p, 20, 4) * .0028
        d = body(p) - .0058 - np.maximum(fold, -.0022)
        neck = ell(np.stack([x, np.zeros_like(x), z], -1), (0, 0, .345), (.082, 1, .142))
        arm_ = ell(np.stack([x, np.zeros_like(x), z], -1), (.228, 0, .220), (.094, 1, .148))
        hem = np.minimum(np.abs(neck), np.abs(arm_)) - .0045
        d = d - np.clip(-hem / .003, 0, 1) * .0018
        d = smax(smax(d, -neck, .002), -arm_, .002)
        return smax(d, -.118 + N(p, 14, 2) * .010 - z, .002)
    shell = lambda p: smax(vest(p), -(body(p) + .0040), .001)
    out["vest"] = (mesh(shell, (-.180, -.155, -.150), (.180, .135, .330), .0030, 80000),
                   OPT.get("cloth") or paint([.86, .83, .74], ([.60, .47, .24], 13, 4, .75, "blotch"), ([.50, .10, .07], 26, 9, .35, "blotch")), .92)
    g = np.random.default_rng(5)
    n = 420
    out["hair"] = (hairs(body, np.c_[g.normal(0, .045, n), np.full(n, -.13), g.uniform(.150, .252, n)], lambda q: (np.sign(q[0]) * -.6, 0, -.5), .022, .00042, .5, 3, .5), HAIRCOL, .6)
    return out


def skin():
    """A whole flat skin, fresh from the laundry, on a wire hanger."""
    def sheet(p):
        x, z = np.abs(p[..., 0]), p[..., 2]
        q = np.stack([x, z], -1)
        c2 = lambda a, b, ra, rb: cone(np.stack([q[..., 0], np.zeros_like(x), q[..., 1]], -1), (a[0], 0, a[1]), (b[0], 0, b[1]), ra, rb)
        d = smin(c2((.0, -.060), (.0, -.300), .098, .088), c2((.055, -.030), (.115, -.058), .030, .030), .02)
        d = smin(d, c2((.120, -.062), (.150, -.265), .030, .021), .012)
        for i, dx in enumerate((-.018, -.006, .006, .018)):
            d = smin(d, c2((.152 + dx * .8, -.285), (.155 + dx * 1.5, -.345 - .010 * (i in (1, 2))), .0062, .0052), .004)
        d = smin(d, c2((.138, -.270), (.122, -.306), .0070, .0055), .006)
        d = smin(d, c2((.044, -.330), (.052, -.560), .044, .030), .022)
        d = smin(d, c2((.054, -.565), (.066, -.590), .026, .022), .01)
        d = smax(d, -c2((0, .0), (0, -.020), .030, .026), .008)
        return d + N(p * [1, 0, 1], 40, 2) * .006
    fold = lambda p: .011 * np.sin(p[..., 0] * 52 + p[..., 2] * 7 + N(p * [1, 0, 1], 9) * 6) * np.clip(-(p[..., 2] + .03) / .10, 0, 1) + N(p * [1, 0, 1], 14, 5) * .012
    fn = lambda p: smax((np.abs(p[..., 1] - fold(p)) - .0019) * .72, sheet(p) * .9, .0015)
    lo, hi = (-.205, -.030, -.625), (.205, .030, .012)
    def col(v):
        c = skin_paint(OPT["tone"] or PALE, lambda q: np.ones(len(q)), [])(v)
        c = mix(c, warm(c), np.clip((sheet(v) + .010) / .010, 0, 1) * .6)
        c = mix(c, [.40, .16, .13], np.exp(-(np.hypot(v[:, 0], (v[:, 2] + .262) * .8) / .0052) ** 2))
        u, w = (v[:, 0] - .040) / .024, (v[:, 2] + .110) / .024
        heart_ = HEARTS(u, w) < 0
        band = (np.abs(v[:, 2] + .112 - (v[:, 0] - .040) * .15) < .0062) & (np.abs(v[:, 0] - .040) < .031)
        c = mix(c, [.62, .07, .10], heart_ * .85 * OPT.get("ink", 1))
        c = mix(c, [.80, .74, .58], band * .9 * OPT.get("ink", 1))
        return mix(c, [.16, .20, .26], (np.abs(np.abs(v[:, 2] + .112 - (v[:, 0] - .040) * .15) - .0062) < .0010) & (np.abs(v[:, 0] - .040) < .031) * OPT.get("ink", 1))
    wire = lambda p: np.minimum(path(p, [(.0, 0, -.006), (.001, 0, .022), (.016, 0, .040), (.004, 0, .058), (-.012, 0, .046)], .0020),
                                np.minimum(path(p, [(-.128, 0, -.056), (0, 0, -.004), (.128, 0, -.056)], .0022, 1), path(p, [(-.128, 0, -.056), (.128, 0, -.056)], .0022)))
    out = {"skin": (mesh(fn, lo, hi, .0021, 80000), col, .42), "hanger": (mesh(wire, (-.135, -.006, -.062), (.135, .006, .064), .0011, 9000), flat([.42, .43, .45]), .3)}
    g = np.random.default_rng(5)
    out["hair"] = (join([strand([(x, fold(A(x, 0, z)) - .0018, z), (x + dx * .5, fold(A(x, 0, z)) - .005, z - .004), (x + dx, fold(A(x, 0, z)) - .005, z - .011)], .00032)
                         for x, z, dx in zip(g.normal(0, .030, 240), g.uniform(-.17, -.055, 240), g.normal(0, .006, 240)) if not (x > .010 and z > -.145)]), HAIRCOL, .6)
    return out


LIMBS = dict(head=(head, -24), face=(face, -20), ear=(ear, 0), nose=(nose, -38), lips=(lips, -14), tongue=(tongue, -22), hand=(hand_part, 0), arm=(arm, 0), finger=(finger, -20), big_toe=(big_toe, -22),
             foot=(foot, -62), torso=(torso, -16), buttocks=(buttocks, 160), skin=(skin, -12))
