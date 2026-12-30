"""Leg variants built on severed_leg.py. Usage: python leg_variants.py full|barefoot|handfoot OUT.glb"""
import sys
import numpy as np
import trimesh
import severed_leg as L
from severed_leg import cone, smin, smax, noise, build, mix

kind, out = sys.argv[1:3]
flat = lambda c: lambda v: np.tile(c, (len(v), 1))
LO, HI = (-.085, -.075), (.085, .075)
base_flesh, base_skin_col = L.flesh, L.col_skin
seam_bump = lambda p: .0028 * np.exp(-((p[..., 2] - L.seam_z(p)) / .0035) ** 2) + noise(p, 38) * .0012


def nails(tips, colour, size=1.0):
    ms = []
    for a, b, r in tips:
        a, b = np.array(a, float), np.array(b, float)
        d = (b - a) / np.linalg.norm(b - a)
        side = np.cross([0, 0, 1.0], d)
        side /= np.linalg.norm(side)
        up = np.cross(d, side)
        m = trimesh.creation.icosphere(3, 1.0).apply_scale([r * .78 * size, r * .68, r * .32])
        t = np.eye(4)
        t[:3, 0], t[:3, 1], t[:3, 2], t[:3, 3] = d, side, up, b + up * r * .80 + d * r * .25
        ms.append(m.apply_transform(t))
    return trimesh.util.concatenate(ms), flat(colour), .18


def shin(p):
    d = cone(p, (0, 0, .085), (-.004, 0, .19), .034, .038)
    d = smin(d, cone(p, (-.004, 0, .19), (-.020, 0, .345), .036, .056), .03)
    d = smin(d, cone(p, (-.020, 0, .345), (-.004, 0, .52), .056, .053), .03)
    return smin(d, cone(p, (.018, 0, .16), (.030, 0, .47), .020, .026), .02)


BIG = ((.128, -.024, .032), (.216, -.033, .023), .0160)
TOES = [((.128, -.002, .031), (.208, -.003, .0165), .0112), ((.126, .015, .029), (.200, .0205, .0160), .0108),
        ((.121, .031, .027), (.187, .0425, .0155), .0103), ((.113, .045, .025), (.168, .0620, .0150), .0098)]


def bare_foot(p):
    d = cone(p, (-.030, 0, .034), (-.012, 0, .085), .033, .029)
    d = smin(d, cone(p, (.005, 0, .075), (.098, .000, .040), .037, .027, .82), .035)
    d = smin(d, cone(p, (-.020, 0, .028), (.112, .008, .026), .027, .025, .52), .025)
    for y in (-.031, .031):
        d = smin(d, cone(p, (.002, y, .092), (.004, y, .094), .011, .011), .014)
    toes = smin(cone(p, BIG[0], BIG[1], .016, .0135), cone(p, (.200, -.031, .024), BIG[1], .0145, BIG[2]), .006)
    for a, b, r in TOES:
        t = cone(p, a, b, r * .95, r * .84)
        toes = smin(toes, smin(t, cone(p, np.array(b) - [.007, 0, -.001], b, r, r), .004), .0012)
    d = smin(d, toes, .007)
    for a, b, r in [BIG] + TOES[:3]:                      # tendons
        d = smin(d, cone(p, (.045, a[1] * .4, .080), np.array(a) + [.002, 0, .016], .003, .003), .008)
    return d + noise(p, 38) * .0010


layers = {}
if kind == "full":
    L.CUT, L.SEAM = .885, .665
    L.LOWER, L.UPPER = [.76, .50, .38], [.50, .31, .21]
    L.HAIR = (.13, .84, 440, .45)
    L.BONES = [((-.012, .0), .0215, .985, .012)]
    L.DRIPS = [(a, w * 1.35, L.CUT - (.465 - e) * 1.35) for a, w, e in L.DRIPS]

    def flesh(p):
        d = shin(p)
        d = smin(d, cone(p, (-.002, 0, .50), (-.006, 0, .60), .052, .059), .03)
        d = smin(d, cone(p, (-.006, 0, .60), (-.012, 0, .95), .059, .097), .04)
        d = smin(d, cone(p, (.030, .018, .62), (.040, .010, .78), .034, .046), .04)     # thigh muscle
        d = smin(d, cone(p, (.036, 0, .500), (.034, 0, .528), .0265, .0255), .012)      # kneecap
        d = np.where(p[..., 2] < .28, smin(d, bare_foot(p), .03), d + seam_bump(p))
        return d - .0022 * np.exp(-((p[..., 2] - .478) / .004) ** 2) * (p[..., 0] > 0) * -1
    L.flesh = flesh
    top = L.CUT
    lo, hi = (-.125, -.115), (.115, .115)
    layers["skin"] = (build(L.skin, (*lo, -.02), (.25, hi[1], top + .03), .0020, 64000), L.col_skin, .46)
    layers["nail"] = nails([BIG] + TOES, [.80, .66, .42])

    def plaster(p, f):                                   # a hopeless sticking plaster on the knee
        q = p - np.array([.03, -.030, .515])
        u, w = q[..., 1] * .75 + q[..., 0] * .65 + q[..., 2] * .25, q[..., 2] - q[..., 0] * .15
        box = np.hypot(np.maximum(np.abs(u) - .026, 0), np.maximum(np.abs(w) - .006, 0)) - .005
        pad = .0010 * (np.maximum(np.abs(u) / .011, np.abs(w) / .008) < 1)
        return np.maximum.reduce([f - .0022 - pad, box, p[..., 1] - .02, -.004 - f])
    layers["plaster"] = (build(plaster, (.0, -.085, .47), (.085, .03, .56), .0009, 6000), flat([.86, .60, .42]), .55)
elif kind == "barefoot":
    L.CUT, L.SEAM = .395, .0
    L.LOWER = L.UPPER = [.40, .25, .17]
    L.HAIR = (.13, .365, 260, 0)
    L.BONES = [((.014, -.006), .0165, .520, .0085), ((-.026, .016), .0085, .405, .004)]
    L.DRIPS = [(a + .5, w, .395 - (.465 - e) * .62) for a, w, e in L.DRIPS]
    TOES = [((.150, .000, .028), (.212, -.001, .017), .0120), ((.146, .019, .027), (.202, .021, .0165), .0112),
            ((.140, .036, .026), (.188, .041, .016), .0105)]
    BIG = ((.150, -.024, .030), (.222, -.029, .024), .0155)

    def flesh(p):
        d = shin(p)
        d = smin(d, cone(p, (-.030, 0, .034), (-.012, 0, .085), .033, .029), .03)
        d = smin(d, cone(p, (.005, 0, .075), (.110, -.004, .040), .037, .029, .85), .035)
        d = smin(d, cone(p, (-.020, 0, .028), (.138, .002, .026), .027, .026, .58), .025)
        for y in (-.031, .031):
            d = smin(d, cone(p, (.002, y, .092), (.004, y, .094), .011, .011), .014)
        toes = smin(cone(p, BIG[0], BIG[1], .018, BIG[2]), cone(p, (.205, -.028, .025), BIG[1], .013, BIG[2]), .006)
        for a, b, r in TOES:
            toes = smin(toes, cone(p, a, b, r * 1.02, r), .0025)
        toes = smin(toes, cone(p, (.130, .047, .024), (.150, .053, .019), .0115, .0110), .003)   # what is left of toe five
        d = smin(d, toes, .009)
        for i, y in enumerate((-.026, 0, .020)):                                                 # tendons
            d = smin(d, cone(p, (.045, y * .4, .082), (.140, y, .050), .003, .003), .008)
        return d + noise(p, 38) * .0012
    L.flesh = flesh

    def col_skin(v):
        c = base_skin_col(v)
        c = mix(c, [.62, .40, .30], (.012 - v[:, 2]) / .012 * .8)
        return mix(c, [.42, .05, .05], (.0135 - np.linalg.norm(v - [.1585, .055, .019], axis=1)) / .004)
    layers["skin"] = (build(L.skin, (-.085, -.075, -.02), (.25, .085, .42), .0016, 42000), col_skin, .45)
    layers["nail"] = nails([BIG] + TOES, [.78, .66, .40])
    layers["toe_stump"] = (build(lambda p, f: np.linalg.norm(p - [.1575, .055, .019], axis=-1) - .0078 - noise(p, 200) * .0012, (.14, .04, 0), (.175, .075, .035), .0007, 1500), L.col_muscle, .15)
    layers["toe_bone"] = (L.tube(np.array([.155, .0545, .019]), np.array([.1705, .059, .0195]), .0032), flat([.86, .78, .62]), .4)

    def tape(p, f):                                      # field repair: duct tape
        z = p[..., 2]
        th = np.arctan2(p[..., 1], p[..., 0] + .008)
        d = np.full(z.shape, 9.0)
        for i, (mid, tilt, w) in enumerate([(.205, .30, .019), (.232, -.22, .020), (.252, .10, .018)]):
            h = np.abs(z - mid - tilt * p[..., 0] - noise(p, 40, i) * .002) - w
            wr = .0009 * np.sin(z * 520 + p[..., 0] * 300 + noise(p, 30, i) * 5) * np.clip(noise(p, 25, 3 + i) + .3, 0, 1)
            d = np.minimum(d, np.maximum(f - .0024 - i * .0011 - wr, h))
        return np.maximum(d, -.004 - f)
    layers["tape"] = (build(tape, (-.09, -.08, .16), (.08, .08, .30), .0012, 18000), lambda v: mix(np.tile([.52, .54, .56], (len(v), 1)) * 1.0, [.28, .24, .22], noise(v, 50, 3) * .7), .30)
    lo, hi, top = LO, HI, L.CUT
else:
    L.CUT, L.SEAM = .465, .150
    L.LOWER, L.UPPER = [.86, .68, .58], [.70, .45, .32]
    L.HAIR = (.17, .44, 330, 0)
    F = [((.080, -.030, .052), (.118, -.040, .058), (.158, -.050, .0125), .0118),
         ((.086, -.010, .056), (.130, -.013, .064), (.182, -.016, .0125), .0120),
         ((.084, .010, .054), (.126, .014, .061), (.174, .019, .0120), .0115),
         ((.076, .029, .048), (.108, .039, .053), (.146, .050, .0110), .0102),
         ((.020, -.034, .060), (.052, -.068, .046), (.092, -.088, .0135), .0128)]

    def flesh(p):
        d = shin(p)
        d = smin(d, cone(p, (0, 0, .15), (.004, 0, .095), .033, .030, .92), .02)
        d = smin(d, cone(p, (.004, 0, .085), (.076, 0, .050), .029, .0215, .56), .022)
        d = smin(d, cone(p, (.000, -.012, .070), (.024, -.036, .056), .022, .017), .018)
        for i, (a, b, c, r) in enumerate(F):
            f = smin(cone(p, a, b, r * 1.12, r), cone(p, b, c, r, r * .86), .004)
            f = smin(f, cone(p, b, np.array(b) + 1e-4, r * 1.10, r * 1.10), .004)               # knuckle
            d = smin(d, f, .007)
            if i < 4:
                d = smin(d, cone(p, (.020, a[1] * .4, .100), np.array(a) + [0, 0, .008], .0028, .0050), .009)
        return d + seam_bump(p)
    L.flesh = flesh
    layers["skin"] = (build(L.skin, (-.085, -.115, -.01), (.21, .085, .49), .0016, 42000), L.col_skin, .45)
    layers["nail"] = nails([(b, c, r * .9) for a, b, c, r in F], [.55, .01, .05], 1.35)
    lo, hi, top = LO, HI, L.CUT

layers["muscle"] = (build(L.muscle, (*lo, top - .065), (*hi, top + .035), .0014, 9000), L.col_muscle, .16)
layers["bone"] = (build(L.bone, (-.05, -.045, top - .045), (.05, .045, top + .15), .0011, 9000), L.col_bone, .38)
layers["blood"] = (build(L.blood, (*lo, top - .30), (*hi, top + .03), .0013, 14000), flat([.34, .004, .008]), .08)
if kind != "barefoot":
    layers["stitches"] = (L.stitches(), flat([.025, .02, .025]), .7)
layers["hair"] = (L.hairs(), flat([.05, .03, .02]), .6)
L.export(layers, out)
