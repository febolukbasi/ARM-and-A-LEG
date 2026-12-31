"""Organs, bones and small parts."""
from kit import *


def inner(p, pts, r, n=7):
    return path(p, pts, r, n)


def eye():
    R = .012
    ball = lambda p: smin(ell(p, (0, 0, 0), (R, R, R)), ell(p, (0, -.0046, 0), (.0083,) * 3), .0015)
    pts = [(0, .0105, 0), (.003, .021, -.004), (-.002, .032, -.013), (.005, .041, -.017)]
    back = [[(R * .72 * np.cos(a), .0065, R * .72 * np.sin(a)), (R * .62 * np.cos(a), .014, R * .62 * np.sin(a)),
             (R * .9 * np.cos(a + .3), .021, R * .9 * np.sin(a + .3) - .002)] for a in (.6, 2.1, 3.7, 5.3)]
    return {"eyeball": (mesh(ball, (-.014,) * 3, (.014,) * 3, .00036, 14000), eye_paint(R, OPT.get("iris", (.30, .47, .42))), .04),
            "nerve": (mesh(lambda p: path(p, pts, [.0024, .0020, .0021, .0012]) + N(p, 700) * .0005, (-.01, .006, -.025), (.012, .046, .008), .0005, 4000),
                      paint([.82, .52, .42], ([.55, .06, .06], 260, 1, .9, "blotch")), .2),
            "muscle": (mesh(lambda p: np.min([path(p, b, [.0026, .0021, .0008], squash=(1, 1, 1)) for b in back], axis=0) + N(p, 600) * .0007,
                            (-.018, .002, -.018), (.018, .028, .018), .0005, 6000), paint([.56, .05, .05], ([.86, .5, .4], 500, 2, .6, "vein")), .15)}


def eye_paint(R, iris, c0=(0, 0, 0)):
    def f(v):
        q = (v - A(*c0)) * (.012 / R)
        rho, a = np.hypot(q[:, 0], q[:, 2]), np.arctan2(q[:, 2], q[:, 0])
        c = flat([.93, .90, .84])(v)
        back = np.clip((q[:, 1] + .010) / .016, 0, 1)
        c = mix(c, OPT.get("white", [.93, .90, .84]), np.ones(len(v)) * ("white" in OPT))
        c = mix(c, [.72, .10, .09], np.exp(-(N(q, 330, 4) / .05) ** 2) * np.clip(.15 + back * .8 + OPT.get("bloodshot", 0), 0, 1))
        c = mix(c, [.85, .55, .45], back * .5)
        fr = q[:, 1] < 0
        ring = np.stack([np.cos(a) * 3, np.sin(a) * 3, rho * 90], -1)
        col = mix(flat(iris)(v), A(*iris) * .35, np.clip(N(ring, 2.6, 3) * 3, 0, 1) * .8)
        col = mix(col, [.62, .46, .20], np.clip((.0040 - rho) / .0012, 0, 1) * .7)
        col = mix(col, [.03, .05, .06], np.clip((rho - .0052) / .0008, 0, 1))
        col = mix(col, [.004, .004, .005], np.clip((.0026 - rho) / .0002, 0, 1) * (0 if OPT.get("milky") else 1))
        return mix(c, [0, 0, 0], np.zeros(len(v))) * (1 - w(rho, fr)) + col * w(rho, fr)

    def w(rho, fr):
        return (np.clip((.0063 - rho) / .0005, 0, 1) * fr)[:, None]
    return f


def tooth_at(p, c, half, r, ang):
    f = [[np.cos(ang), np.sin(ang), 0], [-np.sin(ang), np.cos(ang), 0], [0, 0, 1]]
    return rbox(p, c, half, r, f)


def arch(phi, w=.025, d=.036):
    return w * np.sin(phi), -d * np.cos(phi)


def teeth_row(z, up, skip=(), w=.025, d=.036, tilt=0.0, s=1.0):
    rows = []
    g = np.random.default_rng(4 if up else 9)
    for i in range(14):
        if i in skip:
            continue
        t = (i - 6.5) / 6.5
        phi = t * 1.52
        x, y = arch(phi, w, d)
        big = abs(t) > .5
        half = A(.0048 if big else .0040, .0046 if big else .0024, .0062 - abs(t) * .0012) * s
        lean = g.normal(0, .12)
        zz = z + tilt * (-y) + (half[2] * .6 + g.normal(0, .0007)) * (1 if up else -1)
        rows.append((i, (x, y, zz), half, np.arctan2(d * np.sin(phi), w * np.cos(phi)) + lean))
    return rows


TOOTH = paint([.86, .78, .58], ([.48, .33, .14], 160, 2, .75, "blotch"))


def teeth():
    lost = OPT.get("lost", ((9,), (4,)))
    lowrow, uprow = teeth_row(.002, True, lost[0], tilt=0), teeth_row(.036, False, lost[1], tilt=.42)
    gum_l = [(*arch(a), -.004) for a in np.linspace(-1.55, 1.55, 11)]
    gum_u = [(*arch(a), .036 + .42 * -arch(a)[1] + .006) for a in np.linspace(-1.55, 1.55, 11)]
    def gums(p):
        d = np.minimum(path(p, gum_l, [.0062, .0078, .0072, .0078, .0062]), path(p, gum_u, [.0062, .0078, .0072, .0078, .0062]))
        hinge = np.minimum(path(p, [gum_l[0], (-.028, .008, .012), gum_u[0]], .0045), path(p, [gum_l[-1], (.028, .008, .012), gum_u[-1]], .0045))
        d = smin(d, hinge, .004) + N(p, 200) * .0009
        for i, c, h, a in lowrow + uprow:
            d = smin(d, np.linalg.norm(p - (A(*c) - [0, 0, h[2] * (1 if c[2] < .02 else -1)]), axis=-1) - h[0] * 1.02, .002)
        return d
    lo, hi = (-.04, -.05, -.016), (.04, .02, .075)
    isgold = OPT.get("gold", (8,))
    gold = [r for r in uprow if r[0] in isgold] + [r for r in lowrow if r[0] + 100 in isgold]
    rest = [r for r in uprow if r[0] not in isgold] + [r for r in lowrow if r[0] + 100 not in isgold]
    tf = lambda rows: lambda p: np.min([tooth_at(p, c, h, .0017, a) for _, c, h, a in rows], axis=0) + N(p, 260) * .0003
    return {"gums": (mesh(gums, lo, hi, .0009, 16000), paint([.74, .27, .27], ([.45, .06, .08], 140, 1, .8, "blotch"), ([.9, .55, .5], 200, 3, .4, "vein")), .14),
            **({"teeth": (mesh(tf(rest), lo, hi, .0006, 22000), OPT.get("tooth", TOOTH), .16)} if rest else {}),
            **({"gold": (mesh(tf(gold), lo, hi, .0006, 900 * len(gold)), flat([.95, .60, .12]), .12)} if gold else {})}


def tooth():
    def f(p):
        d = rbox(p, (0, 0, .004), (.0052, .0048, .0042), .0022)
        for x, y in ((-.0026, -.0023), (.0026, -.0023), (-.0026, .0023), (.0027, .0024)):
            d = smin(d, np.linalg.norm(p - A(x, y, .0072), axis=-1) - .0023, .0012)
        for a, b in (((-.0026, 0, 0), (-.0040, .0005, -.0125)), ((.0026, -.001, 0), (.0036, -.0015, -.0115)), ((.001, .002, 0), (.0008, .0032, -.0105))):
            d = smin(d, cone(p, a, b, .0026, .0008), .0016)
        return d + N(p, 500) * .0002
    lo, hi = (-.008, -.008, -.016), (.008, .008, .012)
    col = lambda v: mix(mix(TOOTH(v), [.70, .52, .26], (-v[:, 2]) / .003), [.45, .03, .03], np.clip(N(v, 330, 3) * 3, 0, 1) * np.clip((.001 - v[:, 2]) / .003, 0, 1))
    blob = lambda p: smax(f(p) - .0007 - N(p, 380, 6) * .0009, p[..., 2] + .0045 + N(p, 260, 2) * .004, .001)
    return {"tooth": (mesh(f, lo, hi, .00026, 12000), col, .15), "blood": (mesh(blob, lo, hi, .0003, 6000), BLOOD, .08)}


def heart():
    aorta = [(0, .002, .028), (-.004, -.002, .056), (.006, 0, .078), (.025, .006, .077), (.036, .012, .058)]
    pulm = [(-.006, -.016, .022), (.002, -.021, .046), (.018, -.018, .060), (.044, -.012, .060)]
    cava = [(-.030, .004, .030), (-.029, .004, .056), (-.028, .004, .080)]
    ups = [[(.001, 0, .074), (-.004, 0, .098)], [(.011, .002, .076), (.011, .002, .102)], [(.021, .005, .074), (.026, .006, .097)]]
    def core(p):
        d = smin(ell(p, (.008, 0, -.010), (.035, .032, .044)), ell(p, (-.015, -.008, .002), (.030, .027, .036)), .018)
        d = smin(d, cone(p, (.012, -.002, -.030), (.021, -.004, -.056), .024, .010), .016)
        d = smin(d, ell(p, (-.030, .002, .028), (.019, .018, .019)), .006)
        return smin(d, ell(p, (.029, .006, .029), (.017, .016, .014)), .006) + N(p, 55) * .0022
    def tubes(p):
        d = np.minimum.reduce([path(p, aorta, .0115), path(p, pulm, .0098), path(p, cava, .0080)] + [path(p, u, .0044) for u in ups])
        hole = np.minimum.reduce([path(p, aorta[2:] + [(.040, .014, .040)], .0086), path(p, pulm[2:] + [(.062, -.010, .060)], .0072),
                                  path(p, cava[1:] + [(-.027, .004, .096)], .0056)] + [path(p, [u[0], u[1], (A(*u[1]) * 2 - A(*u[0]))], .0028) for u in ups])
        return smax(d + N(p, 80) * .001, -hole, .001)
    lines = [[(-.004, .022), (.003, .004), (.010, -.016), (.016, -.036), (.019, -.052)], [(.005, .0), (.018, -.004), (.027, -.016)], [(.010, -.016), (.0, -.028), (-.004, -.038)],
             [(-.012, .020), (-.026, .010), (-.036, -.004), (-.030, -.018)], [(-.031, .006), (-.020, -.004), (-.016, -.016)], [(.013, -.026), (.024, -.032), (.030, -.040)]]
    vess = [front(core, l) for l in lines]
    lo, hi = (-.058, -.045, -.072), (.060, .045, .106)
    def col(v):
        c = paint([.56, .07, .07], ([.30, .02, .03], 60, 1, .9, "blotch"), ([.75, .30, .25], 80, 4, .35, "vein"))(v)
        fat = np.min([np.min(np.linalg.norm(v[:, None] - curve(l)[None], axis=-1), axis=1) for l in vess[:1] + vess[3:4]], axis=0)
        return mix(c, [.88, .64, .26], (.0075 + N(v, 150, 7) * .012 - fat) / .002)
    return {"heart": (mesh(core, lo, hi, .0012, 22000), col, .13),
            "tubes": (mesh(tubes, lo, hi, .0010, 18000), lambda v: mix(paint([.80, .33, .28], ([.55, .08, .09], 90, 2, .8, "blotch"))(v), [.36, .28, .50], (-.018 - v[:, 0]) / .004), .16),
            "arteries": (mesh(lambda p: np.min([path(p, l, [.0019, .0010]) for l in vess], axis=0), lo, hi, .0007, 9000), flat([.42, .01, .02]), .1)}


def brain():
    def f(p):
        d = np.minimum(ell(p, (-.0315, 0, .008), (.033, .076, .048)), ell(p, (.0315, 0, .008), (.033, .076, .048)))
        q = p + np.stack([N(p, 20, 3), N(p, 20, 4), N(p, 20, 5)], -1) * .012
        d = d + .0050 * np.exp(-(N(q, 92, 1) / .10) ** 2) * OPT.get("folds", 1) - .001
        cer = ell(p, (0, .046, -.038), (.044, .027, .021)) + .0014 * np.sin((p[..., 2] + p[..., 1] * .4) * 1300)
        return smin(np.minimum(d, cer), cone(p, (0, .018, -.028), (0, .032, -.078), .013, .0085), .004)
    def col(v):
        q = v + np.stack([N(v, 20, 3), N(v, 20, 4), N(v, 20, 5)], -1) * .012
        c = paint([.84, .56, .50], ([.68, .36, .34], 40, 2, .6, "blotch"))(v)
        return mix(mix(c, [.42, .09, .10], np.exp(-(N(q, 92, 1) / .08) ** 2) * .85 * OPT.get("folds", 1)), [.60, .05, .06], np.exp(-(N(v, 45, 8) / .018) ** 2) * .8)
    return {"brain": (mesh(f, (-.072, -.084, -.090), (.072, .084, .062), .0013, 60000), col, .13)}


def lungs():
    def f(p):
        x, z = np.abs(p[..., 0]), p[..., 2]
        sh = 1 - .42 * np.clip((z + .02) / .13, 0, 1) ** 1.6
        q = np.stack([(x - .010) / sh + .010, p[..., 1] / (.6 + .4 * sh), z], -1)
        d = ell(q, (.056, 0, -.008), (.050, .046, .108)) * .7
        d = smax(d, .013 - x, .006)
        d = smax(d, -(z + .105 - .10 * (x - .02) - .02 * N(p, 14)), .008)
        side = np.where(p[..., 0] > 0, z + p[..., 1] * .8 - .012 - x * .3, z + p[..., 1] * .8 + .025 - x * .5)
        d = d + .0045 * np.exp(-(side / .0028) ** 2)
        side2 = np.where(p[..., 0] < 0, z - .030 + x * .12, 1)
        return d + .004 * np.exp(-(side2 / .0025) ** 2) + N(p, 130) * .0006
    tr = [(0, 0, .150), (0, 0, .110), (0, .002, .070)]
    def air(p):
        d, s = path(p, tr, .0115, arc=True)
        d = d + .0013 * np.sin(p[..., 2] * 900) * (p[..., 2] > .072)
        d = smin(d, np.minimum(path(p, [(0, .002, .072), (-.022, .002, .050), (-.045, 0, .030)], [.010, .008]), path(p, [(0, .002, .072), (.022, .002, .052), (.045, 0, .034)], [.010, .008])), .004)
        return smax(smax(d, p[..., 2] - .146 + N(p, 90) * .004, .001), -path(p, [(0, 0, .17), (0, 0, .09)], .0080), .001)
    def col(v):
        c = paint([.80, .44, .42], ([.60, .22, .24], 30, 1, .7, "blotch"), ([.60, .20, .25], 60, 5, .45, "vein"))(v)
        return mix(c, [.13, .09, .10], np.clip(N(v, 120, 9) * 3 - .75 + OPT.get("tar", 0), 0, 1) * OPT.get("tar_amount", .7))
    return {"lungs": (mesh(f, (-.112, -.055, -.125), (.112, .055, .105), .0018, 36000), col, .20),
            "windpipe": (mesh(air, (-.06, -.02, .015), (.06, .02, .155), .0011, 16000), paint([.86, .62, .54], ([.62, .16, .16], 80, 2, .7, "blotch")), .18)}


def stomach():
    pts = [(-.014, 0, .112), (-.010, 0, .082), (.012, 0, .062), (.027, 0, .030), (.017, 0, -.010), (-.012, 0, -.032), (-.038, 0, -.022), (-.052, 0, -.002), (-.058, 0, .024)]
    rad = [.0085, .0098, .029, .038, .034, .026, .0165, .0105, .0100]
    def f(p):
        d, s = path(p, pts, rad, squash=(1, 1.18, 1), arc=True)
        return d + N(p, 45) * .0025 + .0010 * np.sin(s * 230 + N(p, 40, 2) * 3)
    hol = lambda p: smax(f(p), -np.minimum(cone(p, (-.015, 0, .125), (-.012, 0, .095), .0058, .0058), cone(p, (-.059, 0, .036), (-.056, 0, .012), .0066, .0066)), .001)
    cut = lambda p: smax(smax(hol(p), p[..., 2] - .108 - N(p, 120) * .004, .001), -(.022 - p[..., 2] + 9 * (p[..., 0] > -.043)) * 0 - 9, .001)
    lines = [[(.050, .060), (.058, .030), (.046, -.008), (.016, -.036), (-.014, -.048)], [(.055, .034), (.036, .034), (.018, .040)], [(.047, -.004), (.030, .002), (.014, .012)],
             [(.020, -.034), (.012, -.018), (.004, -.006)], [(-.004, .060), (-.004, .030), (-.010, .005), (-.030, -.008)], [(-.006, .022), (.006, .018), (.014, .024)]]
    v0 = [onto(f, np.array([(x, -.028, z) for x, z in l]), 25) for l in lines]
    lo, hi = (-.075, -.045, -.065), (.072, .045, .122)
    return {"stomach": (mesh(cut, lo, hi, .0014, 24000), paint([.80, .42, .37], ([.58, .14, .15], 42, 1, .75, "blotch"), ([.90, .62, .45], 70, 4, .5, "blotch")), .12),
            "vessels": (mesh(lambda p: np.min([path(p, l, [.0017, .0008]) for l in v0], axis=0), lo, hi, .0008, 7000), flat([.45, .02, .05]), .12)}


def liver():
    def f(p):
        d = smin(ell(p, (-.036, 0, .002), (.068, .044, .050)), ell(p, (.050, -.004, .016), (.060, .030, .027)), .035)
        under = p[..., 2] + .030 - .30 * p[..., 0] - .25 * (p[..., 1] + .03) + N(p, 22) * .004
        d = smax(d, -under, .010)
        return d + .004 * np.exp(-((p[..., 0] - .020 - p[..., 2] * .2) / .0022) ** 2) * (p[..., 1] < .01) + N(p, 60) * .0008
    gb = lambda p: smin(ell(p, (-.022, -.034, -.026), (.0125, .0125, .024)), path(p, [(-.020, -.032, -.010), (-.010, -.026, .002)], [.006, .0045]), .005)
    lo, hi = (-.112, -.052, -.066), (.116, .052, .060)
    return {"liver": (mesh(f, lo, hi, .0016, 24000), paint([.36, .055, .045], ([.20, .02, .025], 36, 1, .8, "blotch"), ([.55, .14, .10], 180, 3, .5, "blotch")), .10),
            "gallbladder": (mesh(gb, lo, hi, .0010, 7000), paint([.27, .34, .11], ([.14, .20, .05], 90, 2, .8, "blotch"), ([.55, .50, .20], 120, 4, .5, "vein")), .09)}


def kidney():
    pts = [(.014, 0, .032), (-.004, 0, .034), (-.016, 0, .016), (-.018, 0, 0), (-.016, 0, -.016), (-.004, 0, -.034), (.014, 0, -.032)]
    f = lambda p: path(p, pts, [.0170, .0205, .0225, .0225, .0225, .0205, .0170], squash=(1, 1.15, 1)) + N(p, 60) * .0012
    ur = [(.000, .002, -.002), (.016, .003, -.008), (.021, .002, -.034), (.017, .0, -.062), (.022, .0, -.084)]
    art = [(.0, -.003, .008), (.018, -.004, .012), (.038, -.002, .010), (.052, 0, .015)]
    vein = [(.0, .000, .002), (.018, .000, .001), (.038, .003, -.002), (.054, .002, .002)]
    end = lambda p, a, r: smax(path(p, a, r), -path(p, [a[-2], a[-1], tuple(A(*a[-1]) * 1.6 - A(*a[-2]) * .6)], r * .62), .0006)
    lo, hi = (-.046, -.024, -.092), (.060, .024, .060)
    return {"kidney": (mesh(f, lo, hi, .0010, 16000), paint([.44, .10, .08], ([.26, .03, .035], 55, 1, .8, "blotch"), ([.62, .22, .16], 130, 3, .4, "blotch")), .10),
            "ureter": (mesh(lambda p: smin(end(p, ur, .0042), ell(p, (.004, .002, -.004), (.012, .008, .014)), .006), lo, hi, .0008, 6000), paint([.88, .68, .38], ([.7, .3, .2], 150, 2, .6, "blotch")), .18),
            "artery": (mesh(lambda p: end(p, art, .0047), lo, hi, .0008, 5000), flat([.62, .04, .05]), .14),
            "vein": (mesh(lambda p: end(p, vein, .0056), lo, hi, .0008, 5000), flat([.24, .17, .42]), .14)}


def intestine():
    g = np.random.default_rng(8)
    pts = []
    for j in range(6):
        w = [.050, .066, .070, .068, .058, .040][j]
        xs = np.linspace(-w, w, 6) * (1 if j % 2 else -1)
        for i, x in enumerate(xs):
            pts.append((x, .016 * np.sin(i * 2.2 + j * 1.7), .070 - j * .024 + .011 * np.sin(i * 2.6 + j) + g.normal(0, .002)))
    pts += [(.052, -.012, -.074), (.066, -.014, -.092), (.060, -.010, -.115), (.074, -.006, -.132)]
    def f(p):
        d, s = path(p, pts, .0132, n=6, arc=True)
        return d + .0021 - .0034 * np.abs(np.sin(s * 88 + N(p, 30) * 1.2)) ** .6 + N(p, 90) * .0012
    hol = lambda p: smax(f(p), -cone(p, (.072, -.007, -.128), (.092, -.004, -.168), .008, .008), .001)
    return {"intestine": (mesh(hol, (-.095, -.045, -.150), (.100, .045, .100), .0015, 60000),
                          paint([.80, .40, .36], ([.55, .11, .14], 50, 1, .8, "blotch"), ([.42, .10, .22], 65, 5, .7, "vein"), ([.90, .66, .42], 34, 7, .45, "blotch")), .10)}


def vertebra(p, c, yaw, s=1.0):
    q = (p - A(*c)) / s
    ca, sa = np.cos(yaw), np.sin(yaw)
    q = np.stack([q[..., 0], q[..., 1] * ca + q[..., 2] * sa, -q[..., 1] * sa + q[..., 2] * ca], -1)
    r = np.hypot(q[..., 0], q[..., 1] * 1.15)
    d = smax(r - .0165 - .10 * np.abs(q[..., 2]), np.abs(q[..., 2]) - .0105, .003)
    d = smin(d, np.minimum(cone(q, (-.012, .012, .002), (-.010, .027, .002), .0045, .0045), cone(q, (.012, .012, .002), (.010, .027, .002), .0045, .0045)), .003)
    d = smin(d, cone(q, (-.010, .027, .002), (.010, .027, .002), .0048, .0048), .003)
    d = smin(d, cone(q, (0, .028, .001), (0, .052, -.012), .0045, .0038, (1.7, 1, .8)), .004)
    for x in (-1, 1):
        d = smin(d, cone(q, (x * .011, .022, .003), (x * .034, .028, .005), .0042, .0034), .004)
        d = smin(d, cone(q, (x * .011, .026, -.004), (x * .012, .029, .013), .0038, .0032), .003)
    return d * s


def spine():
    zs = np.linspace(-.150, .150, 11)
    cs = [((0, .016 * np.sin(z * 17), z), .27 * np.cos(z * 17), 1.12 - i * .035) for i, z in enumerate(zs)]
    bone = lambda p: np.min([vertebra(p, c, a, s) for c, a, s in cs], axis=0) + N(p, 90) * .0009
    disc = lambda p: np.min([ell(p, (A(*a[0]) + A(*b[0])) / 2, (.0185 * a[2], .0160 * a[2], .0062)) for a, b in zip(cs, cs[1:])], axis=0)
    cord = [(c[0][0], c[0][1] + .020, c[0][2]) for c in cs]
    cord = [(0, cord[0][1] + .004, -.215), (.006, cord[0][1], -.185)] + cord + [(-.004, cord[-1][1] + .002, .178)]
    nerves = [[(0, c[0][1] + .019, c[0][2] - .012), (s * .022, c[0][1] + .016, c[0][2] - .015), (s * .036, c[0][1] + .008, c[0][2] - .026)] for c in cs[:-1] for s in (-1, 1)]
    lo, hi = (-.048, -.05, -.22), (.048, .092, .185)
    return {"bone": (mesh(bone, lo, hi, .0014, 60000), BONE, .36), "discs": (mesh(disc, lo, hi, .0012, 9000), paint([.62, .36, .32], ([.45, .06, .06], 90, 1, .8, "blotch")), .2),
            "nerves": (mesh(lambda p: np.min([path(p, cord, [.0016, .0046, .0046, .0046, .0040])] + [path(p, n, [.0018, .0009], 3) for n in nerves], axis=0), lo, hi, .0010, 14000), paint([.90, .76, .40], ([.6, .1, .1], 120, 2, .7, "blotch")), .2)}


def ribcage():
    ribs, carts = [], []
    for i in range(10):
        t = i / 9
        w, dp, z = .066 + .064 * np.sin(min(t * 1.35, 1) * 1.57), .058 + .034 * t ** .7, .150 - .029 * i
        for s in (-1, 1):
            pts = [(s * .014, .072, z), (s * w * .62, .080 + .008 * t, z - .004), (s * w, .030, z - .022 - .012 * t), (s * w * .90, -dp * .55, z - .048 - .022 * t), (s * w * .55, -dp, z - .056 - .024 * t)]
            ribs.append(pts)
            if i < 9:
                carts.append([pts[-1], (s * w * .30, -dp - .004, z - .050 + .010 * t), (s * .012, -.076 - .010 * t, max(z - .036 + .012 * i * t * .8, -.040))])
    def bone(p):
        d = np.min([path(p, r, [.0062, .0056, .0060, .0066], 5, squash=(1, 1, .72)) for r in ribs], axis=0)
        st = smin(rbox(p, (0, -.076, .100), (.021, .006, .022), .006), rbox(p, (0, -.082, .022), (.013, .0055, .062), .006), .006)
        col = np.min([vertebra(p, (0, .074, .158 - i * .029), 0, 1.0) for i in range(11)], axis=0)
        return np.minimum.reduce([d, smin(st, cone(p, (0, -.084, -.042), (0, -.082, -.068), .006, .002), .006), col]) + N(p, 80) * .001
    lo, hi = (-.150, -.110, -.200), (.150, .140, .185)
    flesh = lambda p: smax(np.min([path(p, r, .0088, 4) for r in ribs], axis=0) - .003 + np.abs(N(p, 55, 4)) * .024, bone(p) - .009, .002)
    return {"bone": (mesh(bone, lo, hi, .0024, 80000), BONE, .36), "cartilage": (mesh(lambda p: np.min([path(p, c, .0050, 4) for c in carts], axis=0), lo, hi, .0020, 14000), flat([.80, .70, .60]), .25),
            "meat": (mesh(flesh, lo, hi, .0026, 30000, 90), MEAT, .15)}


def skull():
    def solid(p):
        d = ell(p, (0, .020, .052), (.068, .088, .066))
        d = smin(d, ell(p, (0, -.040, .000), (.046, .036, .046)), .022)
        d = smin(d, path(p, [(-.047, -.052, .030), (-.024, -.071, .037), (0, -.070, .030), (.024, -.071, .037), (.047, -.052, .030)], .0075), .008)
        ax = np.abs(p[..., 0])
        q = np.stack([ax, p[..., 1], p[..., 2]], -1)
        d = smin(d, path(q, [(.034, -.064, -.006), (.052, -.046, -.004), (.064, -.018, .000), (.063, .012, .004)], [.010, .0085, .0055, .0060]), .006)
        d = smin(d, ell(p, (0, -.056, -.030), (.026, .024, .016)), .010)
        d = smax(d, -ell(q, (.058, -.030, .022), (.014, .026, .024)), .014)
        d = smax(d, -ell(q, (.0265, -.076, .013), (.0175, .030, .0150)), .006)
        d = smax(d, -np.minimum(ell(q, (.0045, -.080, -.012), (.0062, .022, .0110)), ell(q, (.0015, -.080, -.002), (.0050, .022, .0120))), .003)
        d = smin(d, ell(p, (.001, -.066, .006), (.0055, .016, .010)), .004)
        jaw = path(q, [(.054, .004, .000), (.052, .000, -.034), (.046, -.012, -.058), (.026, -.056, -.074), (0, -.070, -.077)], [.0062, .0095, .0105, .0100, .0118])
        crack = .004 * np.exp(-((p[..., 0] - .024 - .012 * np.sin(p[..., 1] * 90) - N(p, 60) * .012) / .0010) ** 2) * (p[..., 2] > .06)
        return np.minimum(d, jaw) + N(p, 70) * .0010 + crack
    rows = [(i, (c[0], c[1] - .031, c[2]), h, a) for i, c, h, a in teeth_row(-.0445, False, (3,), .025, .036, s=.98)] + [(i, (c[0], c[1] - .031, c[2]), h, a) for i, c, h, a in teeth_row(-.0665, True, (10,), .025, .036, s=.95)]
    tf = lambda p: np.min([tooth_at(p, c, h, .0016, a) for _, c, h, a in rows], axis=0)
    lo, hi = (-.080, -.092, -.096), (.080, .115, .126)
    def col(v):
        c = BONE(v)
        ax = np.abs(v[:, 0])
        hole = np.exp(-(((ax - .0265) / .015) ** 2 + ((v[:, 2] - .013) / .013) ** 2)) * np.clip((v[:, 1] + .070) / .012, 0, 1) * (v[:, 1] < -.01)
        return mix(mix(c, [.10, .05, .03], hole * 1.6), [.10, .05, .03], np.exp(-((ax / .009) ** 2 + ((v[:, 2] + .008) / .014) ** 2)) * np.clip((v[:, 1] + .072) / .01, 0, 1) * (v[:, 1] < -.01) * 1.6)
    return {"skull": (mesh(solid, lo, hi, .0014, 46000), col, .38), "teeth": (mesh(tf, lo, hi, .0008, 18000), TOOTH, .18)}


def femur():
    def f(p):
        d = path(p, [(.004, 0, -.170), (-.006, -.004, -.05), (-.004, -.004, .08), (.010, 0, .172)], [.0165, .0118, .0122, .0170])
        d = smin(d, cone(p, (.006, 0, .172), (-.036, 0, .202), .012, .010), .010)
        d = smin(d, np.linalg.norm(p - A(-.042, 0, .206), axis=-1) - .0225, .003)
        d = smin(d, ell(p, (.018, .002, .186), (.014, .013, .021)), .010)
        d = smin(d, np.minimum(ell(p, (-.019, .004, -.196), (.0195, .026, .020)), ell(p, (.021, .004, -.194), (.0195, .026, .020))), .010)
        return d + N(p, 60) * .0010
    lo, hi = (-.070, -.034, -.222), (.046, .036, .234)
    bits = lambda p: smax(f(p) - .0022 + np.abs(N(p, 60, 4)) * .016, np.abs(np.abs(p[..., 2]) - .19) - .04, .003)
    return {"bone": (mesh(f, lo, hi, .0015, 26000), BONE, .34), "meat": (mesh(bits, lo, hi, .0014, 12000, 60), MEAT, .15)}


def kneecap():
    f = lambda p: smin(ell(p, (0, 0, .003), (.0225, .0105, .0205)), ell(p, (0, .001, -.014), (.010, .008, .014)), .010) + N(p, 110) * .0010
    g = np.random.default_rng(2)
    st = []
    for i in range(26):
        x, up = g.uniform(-.013, .013), 1 if i % 2 else -1
        x = x * (1 if up > 0 else .5)
        L = g.uniform(.016, .034)
        st.append([(x, g.uniform(-.005, .003), up * .012), (x * 1.05, -.003, up * (.018 + L * .5)), (x * 1.2 + g.normal(0, .004), g.normal(0, .005), up * (.018 + L))])
    lo, hi = (-.030, -.020, -.060), (.030, .020, .060)
    return {"bone": (mesh(f, lo, hi, .0007, 14000), BONE, .32),
            "tendon": (mesh(lambda p: np.min([path(p, s, [.0026, .0021, .0007], 4) for s in st], axis=0) + N(p, 260) * .0006, lo, hi, .0007, 16000), paint([.82, .60, .52], ([.52, .05, .05], 130, 1, .95, "blotch")), .17)}


ORGANS = dict(eye=(eye, -28), teeth=(teeth, -24), tooth=(tooth, -20), heart=(heart, 0), brain=(brain, -52), lungs=(lungs, 0), stomach=(stomach, 0), liver=(liver, 0), kidney=(kidney, 0),
              intestine=(intestine, 0), spine=(spine, 125), ribcage=(ribcage, -28), skull=(skull, -32), femur=(femur, 0), kneecap=(kneecap, -20))
