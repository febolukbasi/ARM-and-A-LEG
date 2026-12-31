"""Ordinary animals with a hard life: a scruffy dog, a fat cat, a pigeon. Moving pieces have their joint at the origin. Front is -Y."""
from kit import *

FUR = paint([.36, .24, .13], ([.10, .07, .05], 9, 2, .8, "blotch"), ([.62, .50, .36], 14, 5, .55, "blotch"), ([.20, .13, .08], 60, 7, .5, "blotch"))
TABBY = paint([.42, .27, .13], ([.80, .72, .60], 8, 3, .7, "blotch"), ([.16, .09, .05], 40, 1, .5, "blotch"))
DARK = flat([.025, .02, .02])


def shag(p, big=.010, f=26):
    q = p * A(1.0, .45, 1.0)
    return N(q, f, 3) * big + N(q, f * 2.6, 5) * big * .45


def eyes(at, r, iris):
    return trimesh.util.concatenate([mesh(lambda p, s=s: ell(p, (s * at[0], at[1], at[2]), (r,) * 3), (s * at[0] - r * 1.4, at[1] - r * 1.4, at[2] - r * 1.4), (s * at[0] + r * 1.4, at[1] + r * 1.4, at[2] + r * 1.4), r / 7, 700, 1) for s in (-1, 1)])


def eye_colour(at, r, iris):
    def f(v):
        c = flat(iris)(v)
        d = np.hypot(np.abs(v[:, 0]) - at[0] - r * .15, v[:, 2] - at[2])
        return mix(c, [.01, .01, .01], (np.clip((r * .55 - d) / (r * .15), 0, 1)) * (v[:, 1] < at[1]))
    return f


def dog_body():
    def f(p):
        d = ell(p, (0, -.16, .50), (.115, .20, .135))
        d = smin(d, ell(p, (0, .10, .50), (.095, .22, .110)), .06)
        d = smin(d, ell(p, (0, .24, .50), (.100, .12, .115)), .05)
        d = smin(d, cone(p, (0, -.28, .56), (0, -.36, .68), .085, .065), .06)
        return d + shag(p)
    collar = lambda p: np.maximum(np.abs((p - A(0, -.33, .63)) @ (A(0, -.55, .83))) - .013, np.abs(cone(p, (0, -.28, .56), (0, -.36, .68), .092, .076)) - .006)
    return {"fur": (mesh(f, (-.17, -.48, .32), (.17, .42, .80), .008, 5200), FUR, .95),
            "collar": (mesh(collar, (-.13, -.45, .52), (.13, -.22, .75), .004, 700), flat([.55, .05, .06]), .5)}


def dog_head():
    E, r = (.034, -.062, .045), .0125

    def f(p):
        s = np.stack([np.abs(p[..., 0]), p[..., 1], p[..., 2]], -1)
        d = ell(p, (0, 0, .03), (.070, .085, .066))
        d = smin(d, cone(p, (0, -.06, .012), (0, -.165, -.004), .040, .028), .03)
        d = smin(d, cone(p, (0, -.05, -.02), (0, -.140, -.036), .025, .016), .012)
        d = smin(d, ell(s, (.026, -.062, .070), (.020, .014, .010)), .012)        # eyebrows. He has opinions.
        d = np.minimum(d, path(s, [(.050, .015, .075), (.082, .012, .092), (.098, -.004, .050), (.094, -.010, .015)], [.018, .022, .020, .008], squash=(1, 2.0, 1)))
        d = smax(d, -ell(s, (.034, -.070, .045), (.015, .016, .012)), .006)
        return d + shag(p, .0055, 40)
    nose = lambda p: ell(p, (0, -.193, .012), (.019, .014, .013))
    tongue = lambda p: path(p, [(.012, -.11, -.030), (.018, -.150, -.036), (.028, -.172, -.062), (.030, -.170, -.085)], [.012, .014, .015, .010], squash=(1, 2.6, 1))
    return {"fur": (mesh(f, (-.13, -.22, -.08), (.13, .11, .14), .005, 5200), FUR, .95), "nose": (mesh(nose, (-.03, -.22, -.01), (.03, -.17, .035), .002, 500), DARK, .15),
            "tongue": (mesh(tongue, (-.02, -.20, -.11), (.06, -.09, -.01), .003, 600), flat([.75, .20, .22]), .25), "eyes": (eyes(E, r, None), eye_colour(E, r, [.30, .15, .05]), .06)}


def dog_leg(back=False):
    k = .035 if back else 0
    f = lambda p: smin(path(p, [(0, 0, 0), (0, k, -.17), (0, k * .6 + .012, -.30), (0, 0, -.42)], [.058 if back else .048, .034, .023, .022]), ell(p, (0, -.022, -.435), (.030, .046, .022)), .016) + shag(p, .006, 34)
    return {"fur": (mesh(f, (-.09, -.10, -.48), (.09, .12, .07), .006, 1800), FUR, .95)}


def dog_tail():
    f = lambda p: path(p, [(0, 0, 0), (0, .10, .07), (0, .17, .18), (0, .14, .29)], [.024, .026, .024, .008]) + shag(p, .010, 40)
    return {"fur": (mesh(f, (-.06, -.05, -.05), (.06, .24, .35), .006, 1300), FUR, .95)}


def cat_body():
    def f(p):                                                                  # a loaf
        s = np.stack([np.abs(p[..., 0]), p[..., 1], p[..., 2]], -1)
        d = ell(p, (0, .06, .115), (.130, .20, .118))
        d = smin(d, ell(p, (0, -.10, .125), (.095, .10, .110)), .05)
        d = smin(d, ell(s, (.105, .13, .070), (.045, .085, .072)), .025)
        d = smin(d, cone(s, (.045, -.13, .030), (.040, -.20, .024), .028, .024), .02)
        return smax(d, -p[..., 2] + .004, .01) + shag(p, .004, 44)
    return {"fur": (mesh(f, (-.19, -.27, -.01), (.19, .30, .27), .006, 4200), TABBY, .95)}


def cat_head():
    E, r = (.027, -.050, .012), .0125

    def f(p):
        s = np.stack([np.abs(p[..., 0]), p[..., 1], p[..., 2]], -1)
        d = ell(p, (0, 0, 0), (.066, .060, .055))
        d = smin(d, ell(s, (.017, -.050, -.018), (.021, .018, .016)), .010)
        d = smin(d, ell(s, (.045, -.020, -.020), (.030, .030, .026)), .015)
        ear = cone(s, (.038, .004, .035), (.055, .006, .083), .023, .004, (1, 2.2, 1))
        d = smin(d, ear, .010)
        d = smax(d, -ell(s, (.027, -.058, .012), (.015, .014, .009)), .004)
        return d + shag(p, .0025, 60)
    nose = lambda p: ell(p, (0, -.068, -.008), (.0065, .005, .0045))
    whisk = trimesh.util.concatenate([mesh(lambda p, a=a, s=s: path(p, [(s * .025, -.062, -.018), (s * .07, -.066, -.016 + a), (s * .115, -.055, -.022 + a * 2)], [.0011, .0010, .0008]), (min(s * .02, s * .12), -.075, -.055), (max(s * .02, s * .12), -.045, .03), .0009, 220, 1) for s in (-1, 1) for a in (-.010, .002, .013)])
    return {"fur": (mesh(f, (-.10, -.09, -.07), (.10, .08, .10), .0035, 4200), TABBY, .95), "nose": (mesh(nose, (-.01, -.08, -.016), (.01, -.06, .0), .001, 300), flat([.75, .35, .36]), .3),
            "whiskers": (whisk, flat([.85, .83, .78]), .5), "eyes": (eyes(E, r, None), eye_colour(E, r, [.62, .60, .08]), .05)}


def cat_tail():
    f = lambda p: path(p, [(0, 0, 0), (.10, .05, -.005), (.17, -.04, -.01), (.16, -.15, -.01)], [.024, .026, .025, .016]) + shag(p, .004, 44)
    return {"fur": (mesh(f, (-.04, -.20, -.05), (.23, .11, .05), .005, 1300), TABBY, .95)}


def pigeon_body():
    def f(p):
        d = ell(p @ np.array([[1, 0, 0], [0, .92, -.39], [0, .39, .92]]).T, (0, .01, .105), (.050, .095, .052))
        d = smin(d, cone(p, (0, -.055, .15), (0, -.080, .200), .032, .021), .03)
        d = smin(d, ell(p, (0, -.090, .218), (.021, .026, .021)), .012)
        d = smin(d, cone(p, (0, .08, .085), (0, .175, .055), .030, .026, (1, 1, 3.2)), .02)
        return d + shag(p, .0018, 90)

    def colour(v):
        c = paint([.30, .32, .37], ([.18, .19, .23], 60, 2, .6, "blotch"))(v)
        neck = np.exp(-((v[:, 2] - .175) / .022) ** 2) * (v[:, 1] < -.02)
        c = mix(c, [.10, .30, .20], neck * .8)
        return mix(c, [.35, .16, .34], np.exp(-((v[:, 2] - .155) / .013) ** 2) * (v[:, 1] < -.02) * .7)
    beak = lambda p: cone(p, (0, -.110, .216), (0, -.138, .206), .007, .0025)
    leg = lambda p: np.minimum(cone(np.stack([np.abs(p[..., 0]), p[..., 1], p[..., 2]], -1), (.018, 0, .065), (.020, -.005, .006), .005, .004),
                               np.min([cone(np.stack([np.abs(p[..., 0]), p[..., 1], p[..., 2]], -1), (.020, -.005, .005), (.020 + a, b, .004), .0042, .003) for a, b in ((-.014, -.030), (0, -.036), (.014, -.030), (0, .018))], axis=0))
    E, r = (.0175, -.097, .222), .0052
    return {"feathers": (mesh(f, (-.07, -.13, .03), (.07, .20, .25), .004, 2600), colour, .7), "beak": (mesh(beak, (-.012, -.145, .195), (.012, -.10, .23), .0015, 260), flat([.20, .17, .16]), .4),
            "legs": (mesh(leg, (-.045, -.05, -.002), (.045, .03, .07), .002, 700), flat([.65, .22, .20]), .6), "eyes": (eyes(E, r, None), eye_colour(E, r, [.85, .32, .05]), .05)}


def pigeon_wing():
    f = lambda p: np.maximum(ell(p, (.055, .025, 0), (.080, .055, .010)), -p[..., 0] - .004) + shag(p, .001, 120)
    bars = lambda v: mix(paint([.36, .38, .43], ([.2, .21, .25], 80, 2, .5, "blotch"))(v), [.06, .06, .08], np.clip(np.sin(v[:, 1] * 190) * 3 - 1.4, 0, 1) * (v[:, 1] > .02))
    return {"feathers": (mesh(f, (-.01, -.04, -.015), (.145, .09, .015), .0028, 900), bars, .7)}


ANIMALS = {f.__name__: (f,) for f in (dog_body, dog_head, dog_tail, cat_body, cat_head, cat_tail, pigeon_body, pigeon_wing)}
ANIMALS["dog_leg_front"] = (dog_leg,)
ANIMALS["dog_leg_back"] = (lambda: dog_leg(True),)
