"""Variants of every part. Real human variation only: no fantasy creatures, no impossible colours. Each line: name: (base part, display turn, settings).
Settings: tone, blood, quality, shape (x, y, z scale), warp (function), tint {layer: function}, drop [layers], plus per-part options."""
import runpy
import sys
import kit
from kit import *
from limbs import FINGERS, THUMB, TOES, LIMBS, hairs, HAIRCOL
from organs import ORGANS

S = dict(porcelain=(.93, .80, .74), rosy=(.88, .64, .55), olive=(.68, .49, .34), tan=(.70, .44, .29), honey=(.80, .59, .40), brown=(.46, .285, .19), dark=(.27, .165, .115), deep=(.17, .105, .08), grey=(.60, .60, .56), sunburn=(.88, .38, .31))
RED, BLACK, PINK, TEAL, GOLD, WHITE = (.62, .015, .035), (.02, .018, .022), (.90, .28, .50), (.05, .45, .45), (.95, .62, .16), (.93, .92, .90)
QUALITY = .42


def hue(mult, add=(0, 0, 0)):
    return lambda v, c: c * A(*mult) + A(*add)


def spots(col, freq, amt, seed=3, edge=.1):
    return lambda v, c: mix(c, col, np.clip((N(v, freq, seed) - edge) * 6, 0, 1) * amt)


def short(f, keep=.40):
    """A finger that ended early and healed."""
    k, m, l, t, r = f
    k, m = A(*k), A(*m)
    e = k + (m - k) * keep
    return tuple(k), tuple(k + (e - k) * .5), tuple(k + (e - k) * .8), tuple(e), r * .97


I, M, R, P = FINGERS
EXTRA = ((.0400, .004, .070), (.056, .009, .094), (.062, .014, .110), (.066, .019, .124), .0076)
stripes = lambda a, b, w, ax=2: lambda v: mix(flat(a)(v), b, np.where(np.sin(v[:, ax] / w * 2 * np.pi) > 0, 1, 0))
dots = lambda a, b, g, r: lambda v: mix(flat(a)(v), b, np.where(np.hypot((v[:, 0] + g / 2 * (np.round(v[:, 2] / g) % 2)) - np.round((v[:, 0] + g / 2 * (np.round(v[:, 2] / g) % 2)) / g) * g, v[:, 2] - np.round(v[:, 2] / g) * g) < r, 1, 0))


def flowers(v):
    c = flat([.10, .30, .33])(v)
    for col, g, off in (([.90, .40, .42], .050, 0), ([.93, .72, .28], .050, .025)):
        a, b = v[:, 0] + off, v[:, 2] + off
        a, b = a - np.round(a / g) * g, b - np.round(b / g) * g
        r, t = np.hypot(a, b), np.arctan2(b, a)
        c = mix(c, col, np.where(r < .0085 + .0045 * np.cos(5 * t), 1, 0))
        c = mix(c, [.95, .90, .75], np.where(r < .0030, 1, 0))
    return c


def belly(v):                                            # heavier torso
    f = np.exp(-((v[:, 2] + .045) / .13) ** 2)
    return np.c_[v[:, 0] * (1.08 + .30 * f), v[:, 1] * (1.06 + .20 * f) - .055 * f * np.clip(-v[:, 1] / .1, 0, 1), v[:, 2]]


def vee(v):                                              # muscles, wide shoulders and a narrow waist
    f = np.clip((v[:, 2] + .15) / .35, 0, 1)
    return np.c_[v[:, 0] * (.92 + .30 * f), v[:, 1] * (.90 + .26 * f), v[:, 2]]


def crooked(v):                                          # a spine that has carried too much
    return np.c_[v[:, 0] + .026 * np.sin(v[:, 2] * 24), v[:, 1], v[:, 2]]


def pointy(v):
    f = np.clip((v[:, 2] - .012) / .022, 0, 1) ** 1.5
    return np.c_[v[:, 0] * (1 - .22 * f) + .003 * f, v[:, 1], v[:, 2] + .006 * f]


def long_lobe(v):
    f = np.clip((-.014 - v[:, 2]) / .02, 0, 1.6)
    return np.c_[v[:, 0], v[:, 1], v[:, 2] - .020 * f ** 1.5]


def lumpy(v):
    return v + np.stack([N(v, 95, 2), N(v, 95, 3), N(v, 95, 4)], -1) * .0032


VARIANTS = dict(
    # eyes
    eye_blue=("eye", -28, dict(iris=(.20, .45, .78))), eye_brown=("eye", -28, dict(iris=(.27, .14, .06))), eye_hazel=("eye", -28, dict(iris=(.45, .34, .12))), eye_grey=("eye", -28, dict(iris=(.50, .54, .58), blood=False)),
    eye_amber=("eye", -28, dict(iris=(.80, .44, .06))), 
    eye_blind=("eye", -28, dict(iris=(.72, .76, .77), milky=True)), eye_jaundice=("eye", -28, dict(iris=(.30, .20, .08), white=[.90, .78, .36], bloodshot=.3)), eye_glass=("eye", -28, dict(iris=(.08, .55, .60), white=[.96, .96, .95], bloodshot=-1, blood=False, drop=["nerve", "muscle"])),
    eye_green=("eye", -28, dict(iris=(.24, .50, .28))), eye_tired=("eye", -28, dict(iris=(.27, .14, .06), bloodshot=.6)),
    # hands
    hand_four=("hand", 0, dict(fingers=[I, M, short(R), P], nailed=[I, M, P], tone=S["rosy"])), hand_tony=("hand", 0, dict(fingers=[I, short(M), R, short(P)], nailed=[I, R], tone=S["olive"], blood=False)),
    hand_three=("hand", 0, dict(fingers=[I, short(M, .3), short(R, .45), P], nailed=[I, P], tone=S["brown"])), hand_six=("hand", 0, dict(fingers=[I, M, R, P, EXTRA], tone=S["porcelain"])), hand_palm=("hand", 0, dict(fingers=[short(f, .22) for f in FINGERS], thumb=short(THUMB, .8), nailed=[], drop=["nails"], tone=S["honey"], blood=False)),
    hand_painted=("hand", 0, dict(tone=S["brown"], nails=RED, shape=(.88, .90, 1.04), drop=["hair"], blood=False)), hand_big=("hand", 0, dict(tone=S["sunburn"], shape=(1.28, 1.35, 1.02))), hand_old=("hand", 0, dict(tone=S["porcelain"], shape=(.86, .82, 1.03), tint={"skin": spots([.42, .24, .15], 95, .55, 5, .2)})),
    hand_dark=("hand", 0, dict(tone=S["dark"])), 
    hand_bruised=("hand", 0, dict(tone=S["rosy"], tint={"skin": spots([.40, .22, .36], 42, .6, 6, .12)})),
    # noses
    nose_hook=("nose", -50, dict(nose=(.92, 1.30, 1.10), hump=1.25, droop=.011, tone=S["olive"])), nose_button=("nose", -38, dict(nose=(.86, .72, .78), droop=-.005, tone=S["rosy"], blood=False, drop=["hair"])), nose_broken=("nose", -20, dict(bend=.0085, hump=1.3, tone=S["porcelain"], flush=1.0)),
    nose_wide=("nose", -30, dict(nose=(1.36, .92, .92), tone=S["dark"])), nose_long=("nose", -50, dict(nose=(.80, 1.62, 1.0), droop=.004, tone=S["porcelain"])), nose_piggy=("nose", -30, dict(nose=(1.16, .84, .90), droop=-.013, tone=S["sunburn"], drop=["hair"])),
    nose_drinker=("nose", -38, dict(nose=(1.20, 1.10, 1.0), flush=1.8, tone=S["rosy"], warp=lumpy)), nose_brown=("nose", -38, dict(tone=S["brown"], nose=(1.05, 1.0, 1.05), blood=False)),
    # ears
    ear_brown=("ear", 0, dict(tone=S["brown"])), ear_pale=("ear", 0, dict(tone=S["porcelain"], blood=False, jewel=False)), ear_dark=("ear", 0, dict(tone=S["dark"], jewel=False)), 
    ear_boxer=("ear", 0, dict(tone=S["sunburn"], warp=lumpy, jewel=False)), ear_long=("ear", 0, dict(tone=S["honey"], warp=long_lobe, jewel=False, blood=False)),
    ear_pointy=("ear", 0, dict(tone=S["rosy"], warp=pointy, jewel=False)),
    # mouths
    lips_dark=("lips", -14, dict(tone=S["dark"], lipstick=(.34, .10, .10), moustache=False)), lips_plum=("lips", -14, dict(tone=S["brown"], lipstick=(.25, .02, .16), moustache=False, blood=False)), lips_bare=("lips", -14, dict(tone=S["rosy"], lipstick=(.72, .36, .33), moustache=False, blood=False)),
    lips_thin=("lips", -14, dict(tone=S["porcelain"], lipstick=(.70, .40, .38), shape=(1.0, .8, .70))), lips_black=("lips", -14, dict(tone=S["grey"], lipstick=BLACK, moustache=False)), lips_pink=("lips", -14, dict(tone=S["honey"], lipstick=PINK, moustache=False, shape=(.92, 1.2, 1.12))),
    teeth_perfect=("teeth", -24, dict(lost=((), ()), gold=(), tooth=flat([.96, .95, .92]))), teeth_gold=("teeth", -24, dict(lost=((), ()), gold=tuple(range(14)) + tuple(range(100, 114)))), teeth_gappy=("teeth", -24, dict(lost=((1, 3, 4, 6, 9, 11, 12), (0, 2, 4, 5, 8, 10, 13)), gold=())),
    teeth_rotten=("teeth", -24, dict(lost=((2, 7, 8), (5, 11)), gold=(3,), tooth=paint([.42, .33, .14], ([.09, .05, .03], 130, 2, .95, "blotch")))),
    tongue_clean=("tongue", -22, dict(blood=False)), tongue_grey=("tongue", -22, dict(flesh=(.62, .56, .50), blood=False)), tongue_long=("tongue", -22, dict(shape=(.82, .9, 1.75))),
    finger_bruised=("finger", -10, dict(tone=S["rosy"], nails=(.24, .10, .16), jewel=False, tint={"skin": spots([.40, .22, .36], 60, .55, 6, .10)})),
    # arms, fingers, toes, feet
    arm_pale=("arm", 0, dict(tone=S["porcelain"], ink=0, shape=(.80, .80, 1.0), drop=["hair"], blood=False)), arm_brown=("arm", 0, dict(tone=S["brown"], ink=0)), arm_dark=("arm", 0, dict(tone=S["dark"], ink=0, shape=(1.22, 1.2, 1.0))), arm_sunburn=("arm", 0, dict(tone=S["sunburn"], shape=(1.38, 1.30, .98))),
    finger_dark=("finger", -10, dict(tone=S["dark"])), finger_painted=("finger", -10, dict(tone=S["honey"], nails=PINK, shape=(.85, .88, 1.05), blood=False)), finger_pale=("finger", -10, dict(tone=S["porcelain"], nails=BLACK, jewel=False)), 
    big_toe_brown=("big_toe", -22, dict(tone=S["brown"])), big_toe_painted=("big_toe", -22, dict(tone=S["rosy"], nails=TEAL, drop=["hair"], blood=False)), big_toe_dark=("big_toe", -22, dict(tone=S["dark"], nails=(.70, .55, .42))),
    foot_brown=("foot", -62, dict(tone=S["brown"])), foot_dark=("foot", -62, dict(tone=S["dark"], nails=(.72, .56, .44), blood=False)), foot_painted=("foot", -62, dict(tone=S["honey"], nails=RED, drop=["hair"], shape=(.92, .88, .96), blood=False)),
    foot_three=("foot", -62, dict(tone=S["rosy"], no_toes=[TOES[1], TOES[3]])), foot_huge=("foot", -62, dict(tone=S["sunburn"], shape=(1.30, 1.42, .92))),
    # bodies
    torso_big=("torso", -16, dict(tone=S["rosy"], warp=belly)), torso_slim=("torso", -16, dict(tone=S["dark"], shape=(.82, .80, 1.0), cloth=stripes([.88, .86, .80], [.10, .14, .30], .040), blood=False)), torso_strong=("torso", -16, dict(tone=S["brown"], warp=vee, cloth=flat([.05, .05, .055]))),
    torso_flowers=("torso", -16, dict(tone=S["honey"], shape=(.88, .90, .96), cloth=flowers, drop=["hair"], blood=False)),
    buttocks_dots=("buttocks", 160, dict(tone=S["brown"], cloth=dots([.12, .22, .46], [.93, .90, .84], .036, .0095))), buttocks_stripes=("buttocks", 160, dict(tone=S["olive"], cloth=stripes([.86, .84, .78], [.55, .06, .08], .026, 0), blood=False, shape=(.86, .82, 1.0))), buttocks_leopard=("buttocks", 160, dict(tone=S["dark"], cloth=lambda v: spots([.10, .05, .03], 60, 1, 4, .16)(v, flat([.80, .52, .20])(v)))),
    skin_brown=("skin", -12, dict(tone=S["brown"], ink=0)), skin_dark=("skin", -12, dict(tone=S["dark"], ink=0, drop=["hair"])), skin_sunburn=("skin", -12, dict(tone=S["sunburn"], shape=(1.25, 1, 1))), face_brown=("face", -20, dict(tone=S["brown"])), face_dark=("face", -20, dict(tone=S["dark"], blood=False)),
    # organs
    heart_small=("heart", 0, dict(shape=(.62, .62, .66), tint={"heart": hue((1.25, 1.6, 1.6))})),
    brain_smooth=("brain", -52, dict(folds=.06)), brain_grey=("brain", -52, dict(tint={"brain": hue((.66, .86, .92))})), brain_tiny=("brain", -52, dict(shape=(.42, .42, .42))),
    lungs_clean=("lungs", 0, dict(tar_amount=0)), lungs_smoker=("lungs", 0, dict(tar=1.05, tar_amount=.95, tint={"windpipe": hue((.60, .52, .45))})), liver_fatty=("liver", 0, dict(shape=(1.12, 1.2, 1.16), tint={"liver": lambda v, c: mix(c, [.78, .52, .20], np.clip(N(v, 50, 6) * 2 + .55, 0, 1) * .85)})), 
    kidney_pale=("kidney", 0, dict(tint={"kidney": hue((1.55, 3.6, 3.8))})), kidney_stone=("kidney", 0, dict(tint={"kidney": spots([.72, .66, .52], 90, .95, 2, .16)})), stomach_ulcer=("stomach", 0, dict(tint={"stomach": spots([.30, .03, .04], 48, .9, 8, .22)})), 
    # bones
    skull_old=("skull", -32, dict(tint={"skull": hue((.62, .48, .34)), "teeth": hue((.72, .60, .42))})), skull_clean=("skull", -32, dict(tint={"skull": lambda v, c: mix(c, [.90, .87, .80], np.where(c[:, 0] > .4, .8, 0))})), 
    femur_clean=("femur", 0, dict(drop=["meat"])), kneecap_clean=("kneecap", -20, dict(drop=["tendon"])), ribcage_clean=("ribcage", -28, dict(drop=["meat"])), spine_clean=("spine", 125, dict(drop=["nerves"])), spine_crooked=("spine", 100, dict(warp=crooked)),
    tooth_gold=("tooth", -20, dict(tint={"tooth": lambda v, c: flat([.95, .60, .12])(v)})), tooth_rotten=("tooth", -20, dict(tint={"tooth": spots([.08, .045, .03], 330, .95, 4, .02)})), tooth_clean=("tooth", -20, dict(drop=["blood"], tint={"tooth": lambda v, c: flat([.95, .94, .90])(v)})),
    # legs
    leg_short_brown=("LEG", -20, dict(lower=S["brown"], upper=S["dark"], sock=(.35, .55, .95))), leg_short_clean=("LEG", -20, dict(lower=S["olive"], upper=S["olive"], drop=["blood", "stitches"], sock=(1.0, .55, .62))),
    leg_long_dark=("full", -20, dict(lower=S["dark"], upper=S["dark"], drop=["stitches"])), leg_long_clean=("full", -20, dict(lower=S["porcelain"], upper=S["porcelain"], drop=["blood", "stitches", "hair", "plaster"], sock=(.25, .25, .28))), leg_long_mixed=("full", -20, dict(lower=S["honey"], upper=S["deep"], sock=(.55, .85, .60))),
    leg_taped_pale=("barefoot", -40, dict(lower=S["porcelain"], upper=S["porcelain"])), leg_taped_dark=("barefoot", -40, dict(lower=S["deep"], upper=S["deep"], drop=["blood"])), leg_handfoot_dark=("handfoot", -30, dict(lower=S["porcelain"], upper=S["dark"], nail=GOLD)), leg_handfoot_black=("handfoot", -30, dict(lower=S["brown"], upper=S["rosy"], nail=BLACK, drop=["blood"])),
)


def finish(layers, o):
    """Colours first, on the original shape; then resize, warp and hide layers."""
    out = {}
    for n, (m, col, rough) in layers.items():
        if n in o.get("drop", ()) or (n == "blood" and not o.get("blood", True)):
            continue
        v = np.asarray(m.vertices, float).copy()
        c = np.asarray(col(v), float)
        if n in o.get("tint", {}):
            c = np.clip(o["tint"][n](v, c), 0, 1)
        if o.get("warp"):
            v = o["warp"](v)
        v = v * A(*o.get("shape", (1, 1, 1)))
        out[n] = (trimesh.Trimesh(v, m.faces, process=False), lambda _, c=c: c, rough)
    return out


def make_leg(base, o):
    """The leg scripts take their settings from the severed_leg module."""
    import severed_leg as L
    got = {}

    def grab(layers, out):
        L.LOWER, L.UPPER = list(o["lower"]), list(o["upper"])
        for n, (m, col, rough) in layers.items():
            f = {"sock": hue(o["sock"]) if "sock" in o else None, "nail": (lambda v, c: flat(o["nail"])(v)) if "nail" in o else None}.get(n)
            got[n] = (m, (lambda v, col=col, f=f: np.clip(f(v, col(v)), 0, 1)) if f else col, rough)
        got.update({n: (m, (lambda c: lambda _: c)(np.asarray(col(np.asarray(m.vertices)), float)), rough) for n, (m, col, rough) in got.items()})
    L.export = grab
    if base == "LEG":
        L.main("-")
    else:
        argv, sys.argv = sys.argv, ["leg_variants.py", base, "-"]
        runpy.run_path(__file__.replace("variants.py", "leg_variants.py"))
        sys.argv = argv
    out = {}
    for n, (m, col, rough) in got.items():
        c = col(None)
        m.visual = trimesh.visual.ColorVisuals(m, vertex_colors=(np.c_[np.clip(c, 0, 1), np.ones(len(c))] * 255).astype(np.uint8))
        out[n] = (m, col, rough)
    return finish(out, {k: v for k, v in o.items() if k in ("drop", "shape")})


def make(name):
    base, _, o = VARIANTS[name]
    if base in ("LEG", "full", "barefoot", "handfoot"):
        return make_leg(base, o)
    kit.OPT.update({"quality": QUALITY, **{k: v for k, v in o.items() if k not in ("shape", "warp", "tint", "drop")}})
    return finish({**ORGANS, **LIMBS}[base][0](), o)


TABLE = {n: ((lambda n=n: make(n)), t) for n, (_, t, _) in VARIANTS.items()}
