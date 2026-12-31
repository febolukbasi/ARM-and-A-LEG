"""Jointed body pieces with clothes. Every piece hangs from its own joint at the origin, front is -Y, left side at +X.
Both ends hide raw meat and bone, so a piece can come off at any joint. Add an outfit by adding a line to OUTFITS."""
from kit import *
from limbs import FINGERS, THUMB, OLIVE, digit

SHOULDER, NECK, HIP = A(.198, .004, .395), A(0, .020, .455), A(.098, .004, -.095)
UPPER, FORE, THIGH, SHIN = .285, .250, .420, .400
JOINT = MEAT


def folds(p, z0, w, amp, seed=0, freq=150):
    """Cloth bunching round a height."""
    return amp * np.exp(-((p[..., 2] - z0) / w) ** 2) * np.sin(p[..., 2] * freq + np.arctan2(p[..., 1], p[..., 0]) * 2 + N(p, 16, seed) * 5)


def stump(c, r, n, long=.030):
    """Meat and bone for one joint."""
    c, n = A(*c), A(*n)
    return (lambda p: ell(p, c, (r, r, r)) + N(p, 90, 3) * .004), (lambda p: cone(p, c, c + n * (r + long), r * .30, r * .27) + N(p, 90, 5) * .002)


def with_joints(L, joints, lo, hi):
    ms = [stump(*j) for j in joints]
    L["meat"] = (mesh(lambda p: np.min([m(p) for m, _ in ms], axis=0), lo, hi, .0030, 4000), MEAT, .18)
    L["bone"] = (mesh(lambda p: np.min([b(p) for _, b in ms], axis=0), lo, hi, .0025, 2500), BONE, .4)
    return L


def fibre(along=2, seed=0):
    """Colour of bare muscle, with strands running down the limb and pale tendons."""
    def f(v):
        q = v * np.where(np.arange(3) == along, .10, 1.0)
        s = np.sin(N(q, 34, seed) * 22 + N(v, 30, seed + 2) * 1.5)
        c = mix(flat([.58, .080, .070])(v), [.28, .02, .025], np.clip(-s, 0, 1) * .75)
        c = mix(c, [.86, .42, .36], np.clip(s - .4, 0, 1) * .8)
        return mix(c, [.88, .76, .58], np.clip((N(v * [1, 1, .4], 24, seed + 7) - .26) * 6, 0, 1) * .5)
    return f


def leather(col):
    return paint(col, (tuple(x * .45 for x in col), 55, 3, .7, "blotch"), (tuple(min(x * 2.0, 1) for x in col), 130, 5, .30, "vein"))


def cotton(col, dirt=.35):
    return paint(col, (tuple(x * .72 for x in col), 14, 4, dirt, "blotch"), (tuple(x * .85 for x in col), 300, 2, .25, "blotch"))


def tartan(a, b, c_):
    def f(v):
        s, t = v[:, 0] + v[:, 1] * .7, v[:, 2] + v[:, 1] * .3
        c = flat(a)(v)
        c = mix(c, b, (np.sin(s * 2 * np.pi / .034) > .3) * .55)
        c = mix(c, b, (np.sin(t * 2 * np.pi / .034) > .3) * .55)
        return mix(c, c_, np.maximum(np.sin(s * 2 * np.pi / .034 + 2.2) > .96, np.sin(t * 2 * np.pi / .034 + 2.2) > .96) * .9)
    return f


# ---------------------------------------------------------------- bare shapes
def torso_shape(o):
    b, raw = o.get("bulk", 1.0), o.get("raw", False)
    def f(p):
        ax = np.stack([np.abs(p[..., 0]), p[..., 1], p[..., 2]], -1)
        d = smin(ell(p, (0, .006, .270), (.150, .098, .170)), ell(p, (0, -.004 - .030 * (b - 1), .060), (.128 * b, .100 * b, .150)), .06)
        d = smin(d, path(ax, [(.05, .012, .405), (.120, .008, .398), (.172, .004, .380)], [.050, .056, .060]), .040)
        d = smin(d, cone(p, (0, .016, .38), (0, .018, .480), .060, .050), .035)
        d = smin(d, ell(ax, (.064, -.062, .310), (.060, .032, .048)), .028)
        if raw:
            d = smax(d, -path(p, [(0, -.112, .36), (0, -.112, .02)], .003), .012)
            for i in range(3):
                d = smin(d, ell(ax, (.032, -.088, .175 - i * .058), (.027, .017, .023)), .008)
            for i in range(4):
                d = smax(d, -path(ax, [(.075, -.090, .235 - i * .030), (.125, -.045, .245 - i * .032)], .0025), .008)
        return d + N(p, 18) * .0025
    return f


def limb(a, b, ra, rb, swell=(), wob=.0012):
    def f(p):
        d = cone(p, a, b, ra, rb)
        for c, r in swell:
            d = smin(d, ell(p, c, r), .02)
        return d + N(p, 34) * wob
    return f


# ---------------------------------------------------------------- pieces
def torso(o):
    body, kind = torso_shape(o), o["torso"]
    lo, hi = (-.275, -.200, -.075), (.275, .170, .560)
    absx = lambda p: np.abs(p[..., 0])
    L = {}
    arms = lambda p: np.min([cone(p, (s * .205, .004, .380), (s * .30, .004, .33), .049, .050) for s in (-1, 1)], axis=0)
    joints = [((s * .188, .004, .388), .046, (s, 0, -.25), .012) for s in (-1, 1)] + [((0, .018, .462), .044, (0, 0, 1), .012), ((0, .004, -.02), .070, (0, 0, -1), .0)]
    if kind == "raw":
        L["skin"] = (mesh(lambda p: smax(body(p), -.030 - p[..., 2], .01), lo, hi, .0034, 60000), fibre(2, 3), .2)
        if o.get("scarf"):
            def scarf(p):
                ring = path(p, [(-.082, .022, .462), (0, -.075, .432), (.084, .020, .466), (0, .095, .480), (-.082, .022, .462)], .030) + N(p, 30, 2) * .008
                tail = smax(smax(np.abs(body(p) - .014 - N(p, 22, 5) * .006) - .0085, np.abs(p[..., 0] - .048 - .010 * np.sin(p[..., 2] * 14)) - .036, .006), smax(.175 - p[..., 2], p[..., 2] - .44, .004), .006) + (p[..., 1] > 0) * .1
                d = smin(ring, tail, .015)
                return d + .0016 * np.sin(p[..., 2] * 700) * np.cos(p[..., 0] * 700)
            L["scarf"] = (mesh(scarf, (-.14, -.17, .15), (.14, .15, .53), .0028, 26000), tartan(*o["scarf"]), .95)
        return with_joints(L, joints, lo, hi)
    fit = .010
    if kind == "jacket":
        # roll-neck jumper underneath
        knit = lambda p: .0009 * np.sin(np.arctan2(p[..., 0], p[..., 1] - .018) * 60)
        def jumper(p):
            d = body(p) - .007 - knit(p)
            roll = path(p, [(-.054, .018, .474), (0, -.044, .462), (.054, .018, .474), (0, .076, .484), (-.054, .018, .474)], .0150) - knit(p) * 1.4
            return smax(smin(d, roll, .010), arms(p) * -1 + .004, .003)
        L["jumper"] = (mesh(lambda p: smax(jumper(p), -.01 - p[..., 2], .003), lo, hi, .0034, 40000), cotton(o["under"]), .95)
        gap = lambda p: absx(p) - .016 - .085 * np.clip((p[..., 2] - .06) / .36, 0, 1) ** 1.2
        def jacket(p):
            z, x = p[..., 2], absx(p)
            fold = folds(p, .02, .06, .0040, 3, 110) + N(p, 15, 6) * .0055 + .004 * np.exp(-((x - .15) / .04) ** 2) * np.sin(z * 60 + N(p, 10) * 5)
            d = body(p) - .0185 - np.maximum(fold, -.004)
            g = gap(p)
            lapel = np.exp(-((g - .017) / .013) ** 2) * (p[..., 1] < 0) * np.clip((z - .16) / .05, 0, 1)
            d = d - lapel * .006 + .0045 * np.exp(-((g - .036) / .0028) ** 2) * (p[..., 1] < 0) * np.clip((z - .18) / .04, 0, 1)
            d = d - .0030 * (np.abs(z + .040) < .012)
            open_ = np.where(p[..., 1] < .0, g, .2)
            d = smax(smax(d, -open_, .004), -(body(p) + .0095), .002)
            d = smax(d, -.055 - z, .004)
            hole = np.hypot(np.hypot(p[..., 0], p[..., 1] - .016) - .0, 0) - .070
            return smax(smax(d, np.where(z > .40, -hole, -1), .004), -arms(p) + .001, .003)
        L["jacket"] = (mesh(jacket, lo, hi, .0032, 90000), leather(o["main"]), .42)
        zip_ = lambda p: np.where(p[..., 1] < 0, np.maximum(np.abs(np.abs(gap(p)) - .003) - .0028, np.abs(body(p) - .0195) - .0025), .2)
        L["zip"] = (mesh(lambda p: np.maximum(zip_(p) + .0010 * np.sin(p[..., 2] * 900), np.maximum(p[..., 2] - .40, -.05 - p[..., 2])), lo, hi, .0026, 9000), flat([.62, .58, .48]), .25)
    elif kind in ("waistcoat", "shirt", "tee", "cardigan", "suit"):
        def shirt(p):
            fold = folds(p, .03, .07, .0030, 4, 100) + N(p, 17, 5) * .0040
            d = body(p) - .0085 - np.clip(fold, -.003, .0035)
            z = p[..., 2]
            if kind != "tee":
                col = path(p, [(-.050, .010, .478), (-.012, -.058, .440), (0, -.064, .430)], .0085, squash=(1, 1, .62))
                col = np.minimum(col, path(p, [(.050, .010, .478), (.012, -.058, .440), (0, -.064, .430)], .0085, squash=(1, 1, .62)))
                col = np.minimum(col, path(p, [(-.050, .010, .478), (0, .070, .490), (.050, .010, .478)], .0095, squash=(1, 1, .62)))
                d = smin(d, col, .003)
                d = d - .0012 * (absx(p) < .011) * (p[..., 1] < 0)
            d = smax(d, np.where(z > .42, -(np.hypot(p[..., 0], (p[..., 1] - .014) * .9) - .047), -1), .003)
            return smax(smax(d, -arms(p) + .002, .003), -.040 - z, .003)
        L["shirt"] = (mesh(shirt, lo, hi, .0034, 60000), o.get("print") or cotton(o["under"], .25), .9)
        if kind in ("waistcoat", "cardigan", "suit"):
            deep, thick = {"waistcoat": (.17, .0185), "cardigan": (.10, .018), "suit": (.13, .019)}[kind]
            g = lambda p: absx(p) - .0015 - .100 * np.clip((p[..., 2] - deep) / .30, 0, 1)
            def over(p):
                z = p[..., 2]
                fold = folds(p, .03, .05, .0028, 6, 95) + N(p, 16, 8) * .0036
                d = body(p) - thick - np.maximum(fold, -.003)
                if kind == "suit":
                    q = g(p)
                    d = d - np.exp(-((q - .018) / .014) ** 2) * (p[..., 1] < 0) * np.clip((z - deep) / .05, 0, 1) * .006
                    d = d + .004 * np.exp(-((q - .038) / .003) ** 2) * (p[..., 1] < 0) * np.clip((z - deep - .03) / .04, 0, 1)
                d = smax(d, np.where(p[..., 1] < 0, -g(p), -1), .003)
                d = smax(d, .0085 - body(p), .002)
                hem = -.045 - .03 * np.exp(-((absx(p) - .035) / .03) ** 2) * (p[..., 1] < 0) if kind == "waistcoat" else -.065
                d = smax(d, hem - z, .003)
                d = smax(d, np.where(z > .40, -(np.hypot(p[..., 0], p[..., 1] - .016) - .066), -1), .003)
                if kind == "waistcoat":
                    return smax(d, -ell(np.stack([absx(p), p[..., 1] * .5, z], -1), (.232, 0, .345), (.090, .3, .120)), .003)
                return smax(d, -arms(p) + .001, .003)
            L["over"] = (mesh(over, (lo[0], lo[1], -.09), hi, .0032, 70000), o.get("over") or cotton(o["main"], .3), .8 if kind == "cardigan" else .6)
            y = lambda x, z: front(lambda q: body(q) - thick - .001, [(x, z)])[0]
            bs = [y(.012, z) for z in np.linspace(-.01, deep - .015, 4)]
            L["buttons"] = (mesh(lambda p: np.min([ell(p, b, (.0072, .0034, .0072)) for b in bs], axis=0), (-.01, -.2, -.05), (.04, 0, .2), .0010, 2400), flat(o.get("button", (.82, .62, .22))), .25)
        if o.get("bow"):
            bow = lambda p: smin(np.min([ell(p, (s * .030, -.076, .428), (.026, .011, .017)) + .0012 * np.sin(p[..., 1] * 500) for s in (-1, 1)], axis=0), ell(p, (0, -.079, .428), (.0095, .012, .0105)), .002)
            L["bow"] = (mesh(bow, (-.07, -.10, .39), (.07, -.05, .46), .0014, 5000), cotton(o["bow"], .2), .45)
        if o.get("tie"):
            def tie(p):
                z = p[..., 2]
                w = np.interp(z, [.14, .165, .40, .415, .432], [.002, .028, .014, .017, .014])
                return np.maximum(np.maximum(np.abs(p[..., 0]) - w, np.abs(body(p) - .0165) - .0045), np.maximum(z - .434, .14 - z)) * np.where(p[..., 1] < 0, 1, 0) + np.where(p[..., 1] < 0, 0, .2)
            L["tie"] = (mesh(tie, (-.05, -.2, .12), (.05, -.02, .45), .0018, 9000), cotton(o["tie"], .3), .5)
    # throat, visible in open collars
    L["skin"] = (mesh(lambda p: smax(smax(body(p) if kind != "jacket" else body(p) + .002, .36 - p[..., 2], .004), -arms(p) + .004, .003), (-.2, -.13, .34), (.2, .14, .52), .0034, 9000), skin_paint(o["tone"], body, []), .46)
    return with_joints(L, joints, lo, hi)


def pelvis(o):
    lo, hi = (-.215, -.165, -.235), (.215, .175, .075)
    b = o.get("bulk", 1.0)
    def base(p):
        ax = np.stack([np.abs(p[..., 0]), p[..., 1], p[..., 2]], -1)
        d = smin(ell(p, (0, .004, -.020), (.132 * b, .102 * b, .082)), ell(ax, (.058, .040, -.078), (.072, .076, .072)), .03)
        return smin(d, cone(ax, HIP - [.006, 0, 0], HIP + [.0, 0, -.055], .077, .079), .022)
    L = {}
    def pants(p):
        ax = np.stack([np.abs(p[..., 0]), p[..., 1], p[..., 2]], -1)
        d = base(p) - .008 - folds(ax, -.12, .035, .0035, 5, 160) - N(p, 20, 3) * .003
        d = smax(d, p[..., 2] - .045, .004)
        return smax(d, -.170 - p[..., 2], .006)
    L["pants"] = (mesh(pants, lo, hi, .0034, 40000), o.get("shorts") or cotton(o["legs"], .4), .85)
    if o.get("belt"):
        band = lambda p: np.maximum(np.abs(base(p) - .0125) - .003, np.abs(p[..., 2] - .024) - .014)
        L["belt"] = (mesh(band, lo, hi, .0028, 9000), leather((.10, .06, .035)), .4)
        y = front(lambda q: base(q) - .015, [(0, .024)])[0]
        L["buckle"] = (mesh(lambda p: np.maximum(rbox(p, y, (.020, .004, .015), .003), -rbox(p, y, (.013, .02, .009), .002)), y - .03, y + .03, .0012, 2000), flat([.80, .64, .28]), .22)
    return with_joints(L, [((s * .098, .004, -.120), .062, (0, 0, -1), .0) for s in (-1, 1)] + [((0, .004, .010), .062, (0, 0, 1), .0)], lo, hi)


def sleeve(o, fore):
    kind, raw = o.get("sleeve", "long"), o.get("raw")
    if not fore:
        body = limb((0, 0, 0), (0, .003, -UPPER), .050, .0405, [((-.002, -.016, -.135), (.040, .036, .075)), ((0, .018, -.120), (.038, .032, .080))] + ([((.006, 0, -.020), (.052, .052, .060))]))
        lo, hi, end = (-.080, -.085, -UPPER - .06), (.085, .085, .075), -UPPER
    else:
        body = limb((0, 0, 0), (0, -.002, -FORE), .0415, .0275, [((.006, -.002, -.070), (.040, .040, .075))])
        lo, hi, end = (-.075, -.080, -FORE - .05), (.075, .080, .06), -FORE
    L = {}
    skin = fibre(2, 5 + fore) if raw else skin_paint(o["tone"], body, [])
    if raw or (kind == "short" and fore) or kind == "none":
        L["skin"] = (mesh(body, lo, hi, .0026, 24000), skin, .2 if raw else .46)
    else:
        thick = o.get("thick", .008)
        def cloth(p):
            z = p[..., 2]
            f = folds(p, end if not fore else 0, .050, .0045 if thick > .01 else .0030, 2 + fore, 170) + folds(p, end * .55, .05, .0020, 7, 120) + N(p, 24, 4) * .0035
            if fore:
                f = f + folds(p, end + .035, .025, .0030, 9, 220) - .004 * np.clip((end + .030 - z) / .02, 0, 1) * (thick < .01)
            d = body(p) - thick - np.maximum(f, -.0025)
            if fore:
                d = smax(d, end + .002 - z, .003)
            elif kind == "short":
                d = smax(d, -.130 - z, .003)
            return d
        L["sleeve"] = (mesh(cloth, lo, hi, .0026, 30000), o["cloth"], .42 if thick > .01 else .88)
        if kind == "short":
            L["skin"] = (mesh(body, lo, hi, .0026, 16000), skin, .46)
        if fore and o.get("cuff"):
            ring = lambda p: np.maximum(np.abs(np.hypot(p[..., 0], p[..., 1] + .002) - .0365) - .0045, np.abs(p[..., 2] - end - .004) - .016)
            L["cuff"] = (mesh(ring, (-.06, -.06, end - .03), (.06, .06, end + .04), .0016, 5000), cotton(o["cuff"], .2), .85)
    js = [((-.016, 0, .002), .042, (-1, 0, .1), -.002), ((0, .003, end - .008), .034, (0, 0, -1), .0)] if not fore else [((0, 0, .008), .034, (0, 0, 1), .010), ((0, -.002, end + .004), .0235, (0, 0, -1), .008)]
    return with_joints(L, js, lo, hi)


def curl(f, bend, spread=0.0):
    """Bends a finger towards the palm, a bit more at every joint."""
    pts, out, a = [A(*q) for q in f[:4]], [A(*f[0])], 0.0
    for i in range(3):
        a += bend * (.7, 1.0, .8)[i]
        d = pts[i + 1] - pts[i]
        c, s = np.cos(a), np.sin(a)
        out.append(out[-1] + A(d[0] + spread * d[2], d[1] * c + d[2] * s, d[2] * c - d[1] * s))
    return tuple(map(tuple, out)) + (f[4],)


def hand_piece(o):
    keep = o.get("fingers", (1, 1, 1, 1))
    fs, nailed = [], []
    for i, (f, k) in enumerate(zip(FINGERS, keep)):
        g = curl(f, .26 + .07 * i)
        if not k:
            a, m = A(*g[0]), A(*g[1])
            e = a + (m - a) * .42
            g = (tuple(a), tuple(a + (e - a) * .5), tuple(a + (e - a) * .8), tuple(e), g[4] * .97)
        else:
            nailed.append(g)
        fs.append(g)
    thumb = curl(THUMB, .16)
    turn = lambda p: np.stack([p[..., 1], -p[..., 0], -p[..., 2]], -1)       # hanging hand to the flat model hand
    from limbs import hand
    flat_ = lambda q: smin(hand(q, fs, thumb), cone(q, (0, 0, -.030), (0, 0, .012), .0255, .0262, (1, 1.25, 1)), .008)
    body = lambda p: flat_(turn(p))
    lo, hi = (-.125, -.095, -.230), (.055, .075, .070)
    skin = fibre(2, 9) if o.get("raw") else skin_paint(o["tone"], body, [], lambda v, c: mix(c, warm(c), np.exp(-(np.min([np.linalg.norm(turn(v) - A(*j), axis=1) for f in fs + [thumb] for j in (f[0], f[1], f[3])], axis=0) / .010) ** 2) * .55))
    L = {"skin": (mesh(body, lo, hi, .0014, 40000), skin, .2 if o.get("raw") else .46)}
    ns = trimesh.util.concatenate([nail(l, t, r_ * .94, np.cross(A(1, 0, 0), A(*t) - A(*l)) / np.linalg.norm(A(*t) - A(*l)) * 1.0, size=.74) for k, m, l, t, r_ in nailed] + [nail(thumb[2], thumb[3], thumb[4] * .94, (-.35, -1, .3), size=.74)])
    v = np.asarray(ns.vertices)
    L["nails"] = (trimesh.Trimesh(np.c_[-v[:, 1], v[:, 0], -v[:, 2]] * [-1, 1, 1] * [-1, 1, 1], np.asarray(ns.faces)[:, ::-1], process=False), flat(o.get("nails", (.84, .62, .50))), .22)
    ring = o.get("ring")
    if ring:
        f = nailed[-1]
        c, d = turn_back(A(*f[0]) * .45 + A(*f[1]) * .55), turn_back(A(*f[1]) - A(*f[0]))
        d /= np.linalg.norm(d)
        fn = lambda p: np.hypot(np.linalg.norm(np.cross(p - c, d), axis=-1) - f[4] * 1.02, (p - c) @ d) - .0022
        L["ring"] = (mesh(fn, c - .02, c + .02, .0007, 2500), flat([.95, .62, .16]), .15)
    return with_joints(L, [((0, 0, .012), .0225, (0, 0, 1), .012)], lo, hi)


turn_back = lambda q: A(-q[1], q[0], -q[2])


def leg(o, low):
    raw, bare = o.get("raw"), o.get("shorts") is not None
    if not low:
        body = limb((0, 0, 0), (0, 0, -THIGH), .078, .053, [((.004, -.020, -.150), (.062, .058, .130)), ((-.006, .022, -.140), (.058, .050, .130))])
        lo, hi, end = (-.115, -.115, -THIGH - .075), (.115, .115, .095), -THIGH
    else:
        body = limb((0, 0, 0), (0, .006, -SHIN), .0530, .0345, [((0, .026, -.110), (.046, .040, .090)), ((0, -.018, .0), (.034, .030, .036))])
        lo, hi, end = (-.100, -.100, -SHIN - .05), (.100, .100, .075), -SHIN
    L = {}
    if bare:
        L["skin"] = (mesh(body, lo, hi, .0030, 26000), fibre(2, 11 + low) if raw else skin_paint(o["tone"], body, []), .2 if raw else .46)
        if not low:
            def short(p):
                fl = .012 * np.clip(-p[..., 2] / .16, 0, 1)
                d = body(p) - .010 - fl - N(p, 22, 3) * .005 - .004 * np.sin(np.arctan2(p[..., 1], p[..., 0]) * 7) * np.clip(-p[..., 2] / .15, 0, 1)
                return smax(smax(d, -.165 - p[..., 2], .003), -(body(p) + .0) - .003, .001)
            L["shorts"] = (mesh(short, lo, hi, .0030, 24000), o["shorts"], .9)
        elif o.get("sock"):
            sock = lambda p: smax(body(p) - .007 - folds(p, -.27, .05, .0040, 3, 200) - .0012 * np.sin(np.arctan2(p[..., 1], p[..., 0]) * 40) - .003 * (np.abs(p[..., 2] + .215) < .012), p[..., 2] + .200, .004)
            L["sock"] = (mesh(sock, lo, hi, .0026, 20000), o["sock"], .95)
    else:
        def trouser(p):
            z = p[..., 2]
            f = folds(p, end if not low else 0, .06, .0050, 3 + low, 120) + N(p, 20, 6) * .0045
            crease = .0040 * np.exp(-(p[..., 0] / .008) ** 2) * (p[..., 1] < 0) * o.get("crease", 0)
            d = body(p) - .0105 - np.maximum(f, -.003) - crease
            if low:
                d = np.minimum(d, 9)
                d = d - .014 * np.clip((-.10 - z) / .28, 0, 1) - folds(p, end + .035, .035, .0055, 8, 130)
                d = smax(d, end - .012 - z, .003)
            return d
        L["trouser"] = (mesh(trouser, lo, hi, .0030, 32000), cotton(o["legs"], .4), .86)
    js = [((0, 0, .015), .058, (0, 0, 1), .010), ((0, 0, end - .006), .044, (0, 0, -1), .0)] if not low else [((0, 0, .006), .042, (0, 0, 1), .008), ((0, .006, end + .006), .029, (0, 0, -1), .010)]
    return with_joints(L, js, lo, hi)


def foot(o):
    """Ankle at the origin, sole at -.085."""
    kind = o.get("shoe", "shoe")
    lo, hi = (-.085, -.225, -.100), (.085, .105, .070)
    bend = lambda p: np.stack([p[..., 0] - .010 * np.sin(np.clip((-p[..., 1]) / .19, 0, 1) * np.pi), p[..., 1], p[..., 2]], -1)
    def upper(p):
        p = bend(p)
        d = cone(p, (0, .008, .02), (0, .010, -.030), .037, .040)
        d = smin(d, ell(p, (0, .022, -.048), (.038, .052, .042)), .02)
        d = smin(d, cone(p, (0, -.010, -.034), (0, -.120, -.056), .040, .033, (1, 1, 1.15)), .025)
        d = smin(d, ell(p, (.002, -.140, -.058), (.044, .056, .031)), .02)
        return smax(d, -.074 - p[..., 2], .004)
    def sole(p):
        q = bend(p)
        w = np.interp(q[..., 1], [-.20, -.15, -.07, .02, .075], [.034, .047, .036, .036, .034])
        inside = np.maximum(np.maximum(np.abs(q[..., 0]) - w, -.198 - q[..., 1]), q[..., 1] - .078)
        inside = smax(inside, np.hypot(q[..., 0], np.minimum(q[..., 1] + .150, 0)) - .050, .01)
        return smax(inside, np.abs(p[..., 2] + .0775) - np.where(q[..., 1] > .015, .0095, .0060) - .002, .003)
    L = {}
    if kind == "slipper":
        fluff = lambda p: upper(p) - .008 - N(p, 120, 3) * .004
        L["slipper"] = (mesh(lambda p: smax(fluff(p), np.where(p[..., 1] > -.055, p[..., 2] + .030 + .10 * np.clip(-.0 - p[..., 1], 0, .1), -1), .004), lo, hi, .0024, 24000), o["slip"], .95)
        L["trim"] = (mesh(lambda p: path(bend(p), [(-.046, .010, -.030), (-.040, -.050, -.022), (0, -.072, -.014), (.040, -.050, -.022), (.046, .010, -.030), (0, .076, -.028), (-.046, .010, -.030)], .010) + N(p, 170, 5) * .006, lo, hi, .0022, 14000), cotton((.88, .84, .74)), .98)
        L["sock"] = (mesh(upper, lo, hi, .0026, 14000), o["sock"], .95)
    elif kind == "bare":
        L["skin"] = (mesh(upper, lo, hi, .0024, 16000), skin_paint(o["tone"], upper, []), .46)
    else:
        def shoe(p):
            d = upper(p) - .0035 - folds(p @ A([1, 0, 0], [0, 0, 1], [0, 1, 0]).reshape(3, 3).T, -.095, .02, .0022, 4, 330) * (p[..., 2] > -.06)
            seam = np.abs(p[..., 1] + .105 + .02 * np.cos(p[..., 0] * 40))
            return d + .0016 * np.exp(-(seam / .0016) ** 2)
        L["shoe"] = (mesh(shoe, lo, hi, .0022, 26000), leather(o["shoes"]), .28)
        laces = [front_top(upper, x0, y) for y in np.linspace(-.050, -.090, 4) for x0 in (0,)]
        lf = lambda p: np.min([path(p, [(-.020, c[1] + .004, c[2] - .004), (0, c[1], c[2] + .0035), (.022, c[1] - .004, c[2] - .004)], .0021) for c in laces], axis=0)
        L["laces"] = (mesh(lf, (-.04, -.12, -.06), (.05, -.02, .05), .0012, 5000), cotton((.09, .07, .06)), .9)
    L["sole"] = (mesh(sole, lo, hi, .0022, 9000), flat([.045, .035, .03]), .7)
    return with_joints(L, [((0, .006, .012), .028, (0, 0, 1), .010)], lo, hi)


def front_top(fn, x, y):
    zs = np.linspace(.06, -.08, 300)
    q = np.stack([np.full(300, x), np.full(300, y), zs], -1)
    return A(x, y, zs[np.argmax(fn(q) < 0)])


LENNY, TONY = (.72, .50, .38), (.70, .48, .34)
WOOL = tartan((.52, .08, .07), (.10, .16, .12), (.92, .84, .40))
def pattern(fn, dirt=.2):
    """Cloth with a print: fn(points) gives a colour per point, cotton() adds the wear."""
    def f(v):
        plain = np.asarray(cotton((1, 1, 1), dirt)(v))
        return np.clip(plain * fn(v), 0, 1)
    return f


def stripes(a, b, n, axis=2):
    return pattern(lambda v: np.where((np.sin(v[:, axis] * n) > 0)[:, None], A(*a), A(*b)))


def flowers(base, petal, heart):
    def fn(v):
        q = v * [1, .7, 1] / .052
        cell = np.floor(q[:, [0, 2]])
        r = q[:, [0, 2]] - cell - .5 + .18 * np.sin(cell[:, ::-1] * 7.3)
        d, a = np.hypot(r[:, 0], r[:, 1]), np.arctan2(r[:, 1], r[:, 0])
        c = np.where((d < .26 + .13 * np.cos(a * 5))[:, None], A(*petal), A(*base))
        return np.where((d < .10)[:, None], A(*heart), c)
    return pattern(fn)


def checks(a, b, line):
    def fn(v):
        x, z = np.sin(v[:, 0] * 130) > 0, np.sin(v[:, 2] * 130) > 0
        c = np.where((x ^ z)[:, None], A(*a), A(*b))
        thin = (np.abs(np.sin(v[:, 0] * 32)) < .07) | (np.abs(np.sin(v[:, 2] * 32)) < .07)
        return np.where(thin[:, None], A(*line), c)
    return pattern(fn)


SALES, SHIRTY, NAVY, NURSE = checks((.62, .48, .22), (.50, .34, .14), (.45, .08, .06)), flowers((.06, .30, .34), (.94, .52, .34), (.96, .86, .40)), stripes((.86, .84, .78), (.10, .14, .28), 150), cotton((.86, .88, .86), .25)

OUTFITS = dict(
    lenny=dict(tone=LENNY, torso="jacket", bulk=1.12, main=(.20, .115, .065), under=(.80, .74, .60), cloth=leather((.20, .115, .065)), thick=.0135, legs=(.16, .17, .20), belt=True, shoes=(.13, .075, .045)),
    tony=dict(tone=TONY, torso="waistcoat", bulk=.92, main=(.30, .035, .055), under=(.90, .88, .82), bow=(.035, .03, .035), cloth=cotton((.90, .88, .82), .2), cuff=(.93, .91, .86), legs=(.055, .052, .060), crease=1, shoes=(.03, .025, .025), fingers=(1, 0, 1, 0), ring=True),
    barry=dict(tone=(.6, .1, .1), raw=True, torso="raw", bulk=1.0, scarf=((.52, .08, .07), (.10, .16, .12), (.92, .84, .40)), shorts=cotton((.36, .44, .60), .3), legs=(.36, .44, .60), sock=cotton((.70, .66, .56), .5), shoe="slipper", slip=WOOL, nails=(.90, .72, .60)),
    whole=dict(tone=(.80, .60, .50), torso="suit", bulk=1.0, main=(.27, .29, .33), under=(.88, .87, .84), tie=(.10, .14, .24), cloth=cotton((.27, .29, .33), .15), legs=(.25, .27, .31), crease=1, shoes=(.05, .04, .035)),
    collector=dict(tone=(.74, .54, .42), torso="suit", bulk=1.18, main=(.045, .042, .055), under=(.50, .055, .09), tie=(.86, .83, .78), cloth=cotton((.045, .042, .055), .1), legs=(.045, .042, .055), crease=1, shoes=(.20, .05, .05), ring=True),
    dave=dict(tone=(.86, .62, .50), torso="shirt", bulk=1.10, main=(.55, .66, .76), under=(.55, .66, .76), tie=(.45, .10, .08), cloth=cotton((.55, .66, .76), .2), cuff=(.55, .66, .76), legs=(.36, .30, .20), belt=True, shoes=(.10, .07, .05)),
    ferris=dict(tone=(.78, .66, .54), torso="tee", bulk=.84, main=(.34, .38, .26), under=(.34, .38, .26), sleeve="short", cloth=cotton((.34, .38, .26), .9), legs=(.17, .20, .27), shoes=(.30, .27, .24)),
    rosa=dict(tone=(.60, .40, .28), torso="cardigan", bulk=1.06, main=(.42, .17, .24), under=(.70, .62, .42), cloth=cotton((.42, .17, .24), .6), legs=(.20, .16, .14), sock=cotton((.55, .50, .30), .5), shoe="slipper", slip=WOOL),
    barryskin=dict(tone=(.90, .70, .58), torso="cardigan", bulk=1.08, main=(.16, .30, .30), under=(.86, .80, .66), bow=(.50, .08, .08), cloth=cotton((.16, .30, .30), .3), legs=(.30, .24, .18), crease=1, shoes=(.12, .07, .04)),
    salesman=dict(tone=(.86, .60, .47), torso="suit", bulk=1.10, main=(.56, .41, .18), over=SALES, under=(.92, .84, .70), tie=(.10, .36, .30), cloth=SALES, legs=(.40, .28, .13), crease=1, shoes=(.62, .60, .56), ring=True),
    doctor=dict(tone=(.52, .33, .23), torso="suit", bulk=.98, main=(.86, .88, .86), under=(.30, .56, .52), cloth=NURSE, legs=(.30, .56, .52), shoes=(.80, .80, .78), button=(.75, .75, .72)),
    holiday=dict(tone=(.90, .68, .58), torso="shirt", bulk=1.16, main=(.06, .30, .34), under=(.06, .30, .34), print=SHIRTY, sleeve="short", cloth=SHIRTY, legs=(.74, .66, .50), belt=True, shoes=(.36, .22, .12)),
    sailor=dict(tone=(.32, .19, .13), torso="tee", bulk=1.08, main=(.86, .84, .78), under=(.86, .84, .78), print=NAVY, cloth=NAVY, legs=(.08, .10, .18), belt=True, shoes=(.05, .04, .04)),
    gym=dict(tone=(.70, .43, .28), torso="tee", bulk=1.34, main=(.60, .08, .07), under=(.60, .08, .07), sleeve="short", cloth=cotton((.60, .08, .07), .5), legs=(.30, .31, .33), shoes=(.85, .84, .80)),
    widow=dict(tone=(.90, .76, .69), torso="cardigan", bulk=.88, main=(.035, .033, .040), under=(.16, .13, .17), cloth=cotton((.035, .033, .040), .2), button=(.70, .70, .72), legs=(.05, .045, .055), shoes=(.03, .025, .03), nails=(.25, .02, .05), ring=True),
    glamour=dict(tone=(.88, .66, .54), torso="waistcoat", bulk=.94, main=(.75, .16, .36), under=(.95, .80, .74), bow=(.92, .70, .30), cloth=cotton((.95, .80, .74), .1), cuff=(.92, .70, .30), legs=(.30, .06, .16), crease=1, shoes=(.75, .16, .36), nails=(.80, .04, .16), ring=True),
    sunny=dict(tone=(.40, .25, .17), torso="cardigan", bulk=1.04, main=(.80, .56, .12), under=(.30, .16, .10), cloth=cotton((.80, .56, .12), .4), legs=(.26, .30, .20), shoes=(.36, .18, .08), nails=(.52, .30, .26)),
    tuxedo=dict(tone=(.34, .20, .14), torso="suit", bulk=1.06, main=(.03, .03, .04), under=(.94, .93, .90), bow=(.60, .03, .06), cloth=cotton((.03, .03, .04), .05), legs=(.03, .03, .04), crease=1, shoes=(.02, .02, .02), nails=(.50, .30, .26)),
    knit=dict(tone=(.74, .53, .37), torso="tee", bulk=.88, main=(.26, .42, .30), under=(.26, .42, .30), print=stripes((.26, .42, .30), (.62, .28, .10), 80), cloth=stripes((.26, .42, .30), (.62, .28, .10), 80), legs=(.24, .19, .14), shoes=(.42, .08, .08)),
    biker=dict(tone=(.86, .66, .55), torso="jacket", bulk=.94, main=(.035, .033, .036), under=(.34, .05, .07), cloth=leather((.035, .033, .036)), thick=.0135, legs=(.10, .12, .17), belt=True, shoes=(.04, .035, .035), nails=(.05, .05, .06)),
    workman=dict(tone=(.62, .42, .30), torso="shirt", bulk=1.18, main=(.42, .30, .16), under=(.42, .30, .16), print=tartan((.42, .10, .07), (.08, .07, .07), (.74, .60, .30)), cloth=tartan((.42, .10, .07), (.08, .07, .07), (.74, .60, .30)), legs=(.18, .22, .32), belt=True, shoes=(.30, .20, .09)),
    palm=dict(tone=(.93, .75, .66), torso="suit", main=(.03, .03, .04), under=(.94, .93, .90), cloth=cotton((.03, .03, .04), .05), legs=(.03, .03, .04), shoes=(.02, .02, .02), fingers=(0, 0, 0, 0)),
)
PIECES = dict(torso=torso, pelvis=pelvis, arm_upper=lambda o: sleeve(o, 0), arm_lower=lambda o: sleeve(o, 1), hand=hand_piece, leg_upper=lambda o: leg(o, 0), leg_lower=lambda o: leg(o, 1), foot=foot)
BODIES = {f"{who}_{part}": ((lambda f=f, o=o: f(o)), 0) for who, o in OUTFITS.items() for part, f in PIECES.items()}
