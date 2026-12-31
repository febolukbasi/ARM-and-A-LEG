"""Different people from one parametric head. Add a person by adding a line to PEOPLE."""
from kit import *
from limbs import ear_sdf, nose_sdf
from organs import eye_paint

BASE = dict(
    width=(1.0, 1.0, 1.0, 1.0, 1.0),     # at chin, mouth, cheekbones, brow, crown
    tall=1.0, deep=1.0, lean=0.0,        # lean: how far the chin drifts sideways
    jaw=.016, chin=(.021, .016, .015), chin_out=0.0, cheek=1.0, hollow=1.0, brow=1.0, jowl=0.0, double_chin=0.0,
    eyes=((-.0315, .0160), (.0315, .0145)), eye_r=.0132, lids=((.0052, .0052), (.0046, .0054)), slant=0.0, bags=1.0,
    nose=(1.0, 1.0, 1.0), bend=0.0, mouth=1.0, lips=1.0, curve=0.0, grin=0.0, wrinkle=0.0, forehead=1.0,
    ears=(1.0, 1.0), neck=.046, tone=(.72, .49, .37), tone2=None, blush=.5, freckles=0.0, shadow=0.0, lipstick=None, eyeshadow=None, mole=None, scar=False,
    iris=((.24, .15, .07), (.24, .15, .07)), blind=None, patch=False,
    hair="bald", hair_col=(.09, .06, .045), streak=None, brows=(1.0, 1.0, .0), brow_col=None, beard=None, lashes=0.0,
    glasses=False, earrings=False, nose_ring=False, raw=False, seed=1)

PEOPLE = dict(
    granny=dict(width=(.86, .92, .98, .96, .98), tall=.95, jowl=.9, wrinkle=1.0, forehead=1.5, bags=1.6, lids=((.0036, .0046), (.0026, .0046)), slant=-.10, nose=(1.0, 1.12, 1.08), lips=.62, curve=-.003,
                ears=(1.22, 1.18), tone=(.86, .69, .60), blush=.9, lipstick=(.80, .16, .34), eyeshadow=(.45, .62, .80), iris=((.42, .56, .66), (.42, .56, .66)),
                hair="perm", hair_col=(.80, .78, .80), brows=(.4, .8, .003), glasses=True, earrings=True, neck=.038, seed=2),
    boss=dict(width=(.98, 1.02, 1.03, .98, 1.0), jaw=.0140, chin_out=.002, cheek=.55, hollow=.9, brow=.35, lids=((.0030, .0050), (.0030, .0050)), slant=.16, bags=.7, nose=(.86, 1.05, 1.0), lips=1.12, curve=-.002, forehead=.3,
              ears=(.90, .90), tone=(.72, .50, .37), lipstick=(.55, .015, .035), eyeshadow=(.30, .10, .30), mole=(.024, -.036), iris=((.16, .40, .20), (.16, .40, .20)),
              hair="bun", hair_col=(.030, .022, .024), streak=(.86, .84, .82), brows=(.55, .8, .006), lashes=1.0, earrings=True, neck=.038, seed=3),
    scarface=dict(width=(.98, 1.04, 1.02, 1.0, .97), brow=1.15, nose=(1.28, .92, .95), lips=1.45, lids=((.0048, .0052), (.0030, .0036)), bags=.6, forehead=.3, tone=(.36, .215, .15), blush=.2,
                  iris=((.13, .07, .035), (.13, .07, .035)), blind=1, scar=True, eyes=((-.0315, .0160), (.0315, .0145)), hair="afro", hair_col=(.028, .020, .018), brows=(1.1, 1.0, .0), beard=("goatee", .012), neck=.049, ears=(.92, .92), seed=4),
    nervous=dict(width=(.76, .80, .88, .90, .92), tall=1.10, deep=.96, lean=.006, jaw=.013, chin=(.014, .012, .015), hollow=1.7, cheek=.8, brow=.6, eyes=((-.0300, .0165), (.0305, .0155)), eye_r=.0146, lids=((.0082, .0078), (.0086, .0080)),
                 nose=(.80, 1.14, 1.16), bend=.003, mouth=.80, lips=.75, curve=-.004, forehead=1.6, ears=(1.30, 1.24), tone=(.90, .70, .60), freckles=1.0, blush=.8, iris=((.25, .47, .70), (.25, .47, .70)),
                 hair="messy", hair_col=(.62, .22, .055), brows=(.7, .7, .009), neck=.034, seed=5),
    giggler=dict(width=(.90, 1.02, 1.05, .98, .95), tall=1.04, cheek=1.5, hollow=1.35, chin_out=.006, chin=(.015, .016, .015), lids=((.0072, .0046), (.0078, .0046)), slant=.12, nose=(.82, 1.06, 1.10), mouth=1.24, lips=.75, curve=.013, grin=1.0, forehead=1.0,
                 tone=(.80, .64, .55), blush=.7, iris=((.55, .50, .12), (.55, .50, .12)), hair="slick", hair_col=(.030, .026, .030), brows=(.8, .9, .013), shadow=.25, neck=.041, seed=6),
    driver=dict(width=(.92, 1.0, 1.07, 1.01, 1.0), tall=.95, jaw=.0135, cheek=.45, hollow=.2, brow=.15, eyes=((-.0320, .0140), (.0320, .0140)), lids=((.0030, .0040), (.0030, .0040)), slant=.14, bags=1.0, nose=(.98, .72, .86), lips=.95, curve=-.004, forehead=.4,
                ears=(.9, .9), tone=(.82, .63, .48), iris=((.085, .05, .03), (.085, .05, .03)), hair="bob", hair_col=(.022, .018, .020), brows=(.6, .7, .002), lashes=.5, neck=.038, seed=7),
    bruiser=dict(width=(1.24, 1.26, 1.16, 1.04, .98), tall=.98, deep=1.04, jaw=.022, jowl=1.4, double_chin=1.0, hollow=.0, cheek=1.0, brow=1.45, eyes=((-.0290, .0150), (.0295, .0135)), eye_r=.0116, lids=((.0032, .0040), (.0026, .0040)), slant=-.08,
                 nose=(1.30, .98, .95), bend=.008, mouth=.95, lips=.8, curve=-.005, forehead=1.3, ears=(.98, .80), tone=(.86, .60, .52), blush=1.0, shadow=.5, iris=((.16, .26, .46), (.16, .26, .46)),
                 hair="buzz", hair_col=(.20, .13, .08), brows=(1.4, 1.3, -.002), beard=("moustache", .017), neck=.060, seed=8),
    gary=dict(eyes=((-.0315, .0150), (.0315, .0150)), lids=((.0052, .0052), (.0052, .0052)), brow=.6, hollow=.4, cheek=.7, bags=.3, forehead=.15, nose=(.88, .92, .95), lips=.95, curve=.0035, ears=(.95, .95), tone=(.84, .64, .53), blush=.5,
              iris=((.34, .27, .12), (.34, .27, .12)), hair="parting", hair_col=(.20, .115, .06), brows=(.8, .9, .003), neck=.045, seed=9),
    punk=dict(width=(.86, .93, 1.0, .97, .97), jaw=.0135, cheek=.45, hollow=.7, brow=.25, lids=((.0046, .0048), (.0040, .0048)), slant=.08, bags=.5, nose=(1.05, .90, .92), lips=1.32, forehead=.2, ears=(.95, .95), tone=(.46, .29, .205), tone2=(.86, .67, .57),
              eyeshadow=(.05, .03, .06), lipstick=(.16, .03, .12), iris=((.72, .40, .06), (.22, .52, .78)), hair="mohawk", hair_col=(.88, .07, .36), brows=(.7, .8, .006), brow_col=(.03, .02, .02), lashes=.8, nose_ring=True, earrings=True, neck=.039, seed=10),
    elder=dict(width=(.92, .96, 1.0, .98, 1.02), tall=1.04, hollow=1.5, brow=1.3, jowl=.4, wrinkle=.8, forehead=1.9, bags=1.8, lids=((.0038, .0048), (.0044, .0048)), slant=-.08, nose=(1.12, 1.26, 1.18), lips=.8, ears=(1.28, 1.24), tone=(.50, .325, .22),
               iris=((.52, .29, .07), (.52, .29, .07)), hair="ring", hair_col=(.84, .83, .80), brows=(1.9, 1.7, .003), beard=("full", .062), neck=.041, seed=11),
    pirate=dict(width=(1.12, 1.12, 1.04, 1.0, .98), jaw=.020, chin=(.026, .018, .017), chin_out=.004, brow=1.3, lids=((.0040, .0048), (.0044, .0050)), nose=(1.05, 1.02, 1.0), bend=-.007, lips=.85, curve=.003, forehead=.8, tone=(.80, .52, .39), blush=.9, shadow=.4,
                iris=((.20, .50, .48), (.20, .50, .48)), patch=True, hair="mullet", hair_col=(.72, .53, .25), brows=(1.2, 1.1, .0), beard=("moustache", .024), neck=.053, earrings=True, seed=12),
    dreamer=dict(width=(1.02, 1.10, 1.10, 1.0, .98), tall=.96, jaw=.0150, jowl=.1, double_chin=.5, hollow=.0, cheek=.4, brow=.05, eye_r=.0140, lids=((.0062, .0056), (.0044, .0056)), slant=.03, bags=.6, nose=(.90, .82, .84), lips=1.20, curve=.004, forehead=0, ears=(.88, .88),
                 tone=(.88, .67, .57), freckles=.7, blush=1.1, lipstick=(.72, .22, .22), iris=((.40, .24, .62), (.40, .24, .62)), hair="long", hair_col=(.34, .085, .035), brows=(.6, .8, .005), lashes=1.0, neck=.043, seed=13))

# the first three full characters
PEOPLE.update(
    lenny=dict(width=(1.08, 1.06, 1.02, 1.02, .96), tall=1.05, lean=-.005, jaw=.0185, chin=(.024, .017, .017), jowl=.45, hollow=.9, cheek=1.25, brow=1.35, bags=1.7, forehead=1.3, wrinkle=.35, lids=((.0040, .0050), (.0052, .0052)), slant=-.05,
               nose=(1.05, 1.16, 1.10), bend=.0085, mouth=1.02, lips=.72, curve=-.004, ears=(1.0, 1.34), tone=(.72, .50, .38), blush=.7, shadow=.45, iris=((.24, .15, .07), (.38, .46, .40)),
               hair="mullet", hair_col=(.115, .075, .055), brows=(1.35, 1.1, .002), neck=.048, seed=21),
    tony=dict(width=(.86, .92, .98, .96, .94), tall=1.07, jaw=.0140, chin=(.017, .014, .015), chin_out=.005, hollow=1.35, cheek=1.35, brow=.8, bags=1.1, forehead=.7, lids=((.0034, .0046), (.0030, .0046)), slant=.05,
              nose=(.86, 1.24, 1.12), bend=-.003, mouth=.96, lips=.8, curve=.003, ears=(1.06, 1.06), tone=(.70, .48, .34), blush=.4, shadow=.3, iris=((.16, .10, .05), (.16, .10, .05)),
              hair="slick", hair_col=(.028, .024, .024), brows=(.9, 1.0, .007), beard=("moustache", .010), neck=.040, seed=22),
    barry=dict(width=(.98, 1.02, 1.02, .98, .97), tall=.98, jaw=.0165, cheek=1.35, hollow=1.2, brow=.7, bags=.6, forehead=0, lids=((.0066, .0058), (.0066, .0058)), slant=-.06, nose=(.92, .70, .84), mouth=1.06, lips=.42, curve=.007, grin=.55, ears=(.62, .60),
               tone=(.62, .10, .09), blush=0, iris=((.30, .52, .66), (.30, .52, .66)), raw=True, brows=None, neck=.044, seed=23),
    whole=dict(width=(.94, .96, .97, .96, .97), tall=1.08, jaw=.0165, chin=(.020, .017, .017), chin_out=.004, hollow=1.0, cheek=.95, brow=1.1, bags=.9, forehead=1.0, wrinkle=.35, lids=((.0034, .0046), (.0034, .0046)), slant=.0, nose=(.92, 1.10, 1.06),
               mouth=.94, lips=.62, curve=.0005, ears=(1.0, 1.0), tone=(.80, .60, .50), blush=.3, iris=((.32, .42, .50), (.32, .42, .50)), hair="parting", hair_col=(.38, .37, .36), brows=(1.1, 1.2, .001), beard=("moustache", .013), neck=.043, seed=31),
    dave=dict(width=(1.0, 1.04, 1.04, 1.03, .98), tall=.97, jaw=.0185, chin=(.024, .017, .015), jowl=.25, hollow=.3, cheek=.6, brow=.8, bags=.5, forehead=.4, lids=((.0062, .0050), (.0062, .0050)), nose=(1.02, .90, .94), mouth=1.02, lips=.8, curve=.005,
              ears=(.90, .90), tone=(.86, .62, .50), blush=1.0, iris=((.28, .20, .10), (.28, .20, .10)), hair="buzz", hair_col=(.22, .13, .07), brows=(.8, .8, .006), neck=.050, seed=32),
    ferris=dict(width=(.82, .84, .94, .88, .92), tall=1.09, deep=.97, lean=-.006, jaw=.0125, chin=(.015, .014, .016), hollow=2.1, cheek=1.5, brow=1.0, bags=2.4, forehead=1.3, wrinkle=.45, eyes=((-.0310, .0150), (.0300, .0142)), lids=((.0036, .0052), (.0062, .0060)),
                nose=(.88, 1.20, 1.14), bend=.006, mouth=1.05, lips=.6, curve=.004, ears=(.80, 1.30), tone=(.78, .66, .54), shadow=.6, iris=((.40, .44, .30), (.40, .44, .30)), hair="mullet", hair_col=(.30, .24, .16), brows=(.7, .8, .008), neck=.034, seed=33),
    rosa=dict(width=(.92, .98, 1.04, 1.0, 1.0), tall=.96, jowl=.7, wrinkle=.75, forehead=1.0, hollow=.7, cheek=1.0, bags=1.3, lids=((.0044, .0048), (.0056, .0050)), slant=-.03, nose=(1.14, 1.06, 1.12), bend=-.004, lips=.95, curve=.006, ears=(1.05, 1.1),
              tone=(.60, .40, .28), blush=.7, mole=(-.020, -.040), iris=((.30, .20, .08), (.30, .20, .08)), hair="messy", hair_col=(.42, .40, .38), brows=(1.0, 1.0, .004), earrings=True, neck=.041, seed=34),
    barryskin=dict(width=(.98, 1.02, 1.02, .98, .97), tall=.98, jaw=.0165, jowl=.8, cheek=1.35, hollow=.5, brow=.7, bags=1.9, wrinkle=.6, forehead=1.6, lids=((.0066, .0058), (.0066, .0058)), slant=-.06, nose=(.92, .82, .90), mouth=1.06, lips=.8, curve=.009,
                   ears=(.62, .60), tone=(.90, .70, .58), tone2=(.52, .34, .24), blush=.8, iris=((.30, .52, .66), (.30, .52, .66)), hair="bald", brows=(.5, .6, .008), neck=.044, seed=35))


# the citizens: one line each
def same(c):
    return (c, c)


BROWN, BLUE, GREEN, GREY, HAZEL, BLACK = same((.20, .12, .06)), same((.25, .44, .66)), same((.20, .42, .22)), same((.42, .46, .48)), same((.36, .28, .12)), same((.07, .045, .03))
SHUT = ((-.0005, -.0005), (-.0005, -.0005))
PEOPLE.update(
    denise=dict(width=(.90, .98, 1.06, 1.0, .97), tall=1.02, jaw=.0140, cheek=1.3, hollow=.6, brow=.4, bags=.7, lids=((.0050, .0050), (.0040, .0050)), slant=.10, nose=(.95, 1.16, .96), bend=.004, lips=1.25, curve=.006, forehead=.5, ears=(1.0, 1.05),
                tone=(.55, .35, .25), blush=.5, lipstick=(.80, .20, .10), eyeshadow=(.15, .50, .42), iris=HAZEL, hair="afro", hair_col=(.30, .12, .04), brows=(.6, .8, .006), lashes=.8, earrings=True, neck=.040, seed=41),
    vince=dict(width=(1.0, 1.02, .98, .98, 1.0), tall=1.03, jaw=.0175, hollow=1.3, cheek=1.0, brow=1.2, bags=.4, lids=SHUT, nose=(1.10, 1.10, 1.16), bend=-.006, lips=.8, curve=.004, forehead=1.2, wrinkle=.3, ears=(.40, .40), tone=(.76, .56, .45), shadow=.5,
               hair="slick", hair_col=(.52, .50, .48), brows=(1.3, 1.1, .001), neck=.046, seed=42),
    palm=dict(width=(.84, .88, .95, 1.0, 1.06), tall=1.08, jaw=.0130, hollow=1.0, cheek=.7, brow=.4, bags=.9, eye_r=.0140, lids=((.0064, .0060), (.0064, .0060)), slant=-.12, nose=(.78, 1.10, 1.20), lips=.75, curve=.007, forehead=1.0, ears=(1.12, 1.12),
              tone=(.93, .75, .66), blush=.9, iris=BLUE, hair="ring", hair_col=(.55, .36, .16), brows=(.6, .7, .009), beard=("moustache", .008), neck=.036, seed=43),
    phil=dict(width=(1.06, 1.08, 1.04, .98, .94), tall=.99, lean=.012, jaw=.0180, jowl=.6, hollow=.3, cheek=1.1, brow=.9, lids=((.0050, .0050), (.0022, .0040)), slant=.06, bags=1.4, nose=(1.15, 1.0, .98), bend=.010, mouth=1.12, lips=.7, curve=.010, grin=.7, forehead=.9,
              ears=(1.0, .7), tone=(.86, .60, .47), blush=1.0, shadow=.2, iris=GREEN, hair="slick", hair_col=(.42, .20, .06), brows=(1.0, 1.0, .010), beard=("moustache", .009), neck=.049, seed=44),
    oops=dict(width=(.88, .90, .94, .98, 1.02), tall=1.10, jaw=.0140, chin=(.014, .015, .018), hollow=1.4, brow=1.1, bags=2.2, eye_r=.0142, lids=((.0078, .0070), (.0048, .0056)), nose=(.90, 1.18, 1.22), lips=.6, curve=-.003, forehead=1.7, wrinkle=.3, ears=(1.18, 1.10),
              tone=(.80, .61, .50), iris=GREY, hair="messy", hair_col=(.70, .69, .66), brows=(1.8, 1.8, .006), glasses=True, neck=.038, seed=45),
    mike=dict(width=(1.10, 1.08, 1.02, .98, .97), tall=.97, jaw=.0200, chin=(.025, .018, .016), hollow=.2, cheek=.7, brow=1.25, bags=.6, lids=((.0036, .0044), (.0040, .0044)), slant=-.08, nose=(1.16, .92, .92), bend=-.005, lips=.85, curve=-.007, forehead=.9, ears=(1.0, .95),
              tone=(.84, .58, .46), blush=.9, shadow=.6, iris=BLUE, hair="buzz", hair_col=(.40, .25, .11), brows=(1.2, 1.1, -.001), neck=.052, seed=46),
    linda=dict(width=(.90, .95, 1.02, 1.0, .98), tall=.98, jaw=.0140, cheek=.9, hollow=.6, brow=.2, bags=.5, eye_r=.0138, lids=((.0062, .0054), (.0062, .0054)), slant=.08, nose=(.86, .96, .90), lips=1.15, curve=.005, forehead=.2, ears=(.92, .92),
               tone=(.88, .67, .55), blush=.6, freckles=.5, lipstick=(.72, .10, .16), iris=GREEN, hair="bob", hair_col=(.76, .56, .24), brows=(.6, .8, .006), lashes=1.0, neck=.038, seed=47),
    oliver=dict(width=(.86, .88, .97, .96, .96), tall=1.07, jaw=.0150, hollow=2.0, cheek=1.4, brow=1.0, bags=.9, lids=((.0050, .0050), (.0050, .0050)), nose=(.90, 1.04, 1.0), bend=.003, lips=.9, curve=.008, forehead=.6, ears=(1.04, 1.04), tone=(.42, .27, .19), blush=.2,
                iris=BLACK, hair="buzz", hair_col=(.04, .03, .03), brows=(.9, 1.0, .004), beard=("goatee", .014), neck=.036, seed=48),
    henderson=dict(width=(1.06, 1.12, 1.08, .99, .97), tall=.95, jaw=.0160, jowl=.9, double_chin=.9, hollow=0, cheek=.8, brow=.3, bags=.8, lids=((.0040, .0046), (.0040, .0046)), slant=.04, nose=(.96, .90, .94), lips=1.0, curve=-.006, forehead=.7, ears=(.90, .90),
                   tone=(.90, .68, .58), blush=1.2, lipstick=(.84, .34, .40), eyeshadow=(.55, .42, .62), iris=BLUE, hair="perm", hair_col=(.50, .22, .10), brows=(.4, .7, .010), earrings=True, neck=.044, seed=49),
    collective=dict(width=(1.22, 1.20, 1.08, 1.0, .92), tall=.96, jaw=.0230, chin=(.028, .019, .018), chin_out=.005, hollow=.8, cheek=1.2, brow=1.6, bags=.4, eye_r=.0118, lids=((.0034, .0040), (.0034, .0040)), nose=(1.18, .90, .90), bend=.006, lips=.9, curve=.002, forehead=1.0,
                    ears=(.78, .92), tone=(.70, .43, .28), tone2=(.93, .74, .62), iris=((.20, .12, .06), (.25, .44, .66)), hair="mohawk", hair_col=(.10, .07, .05), brows=(1.3, 1.2, .0), neck=.070, seed=50),
    ruth=dict(width=(.94, .98, 1.02, 1.0, 1.03), tall=.97, jowl=.6, wrinkle=.6, hollow=.5, cheek=.8, brow=.3, bags=1.2, eye_r=.0142, lids=((.0070, .0058), (.0052, .0058)), slant=-.10, nose=(1.02, .98, 1.0), lips=.9, curve=.004, forehead=1.3, ears=(1.05, 1.05),
              tone=(.50, .33, .23), blush=.6, lipstick=(.62, .12, .22), iris=BROWN, hair="bun", hair_col=(.62, .60, .58), brows=(.7, .8, .010), glasses=True, neck=.039, seed=51),
    pim=dict(width=(.84, .88, .92, .98, 1.02), tall=1.04, jowl=.7, wrinkle=1.0, hollow=1.6, cheek=.9, brow=.9, bags=2.4, lids=((.0032, .0050), (.0032, .0050)), slant=-.14, nose=(1.20, 1.30, 1.22), lips=.6, curve=.009, forehead=1.8, ears=(1.35, 1.30), tone=(.84, .64, .50),
             blush=1.3, iris=HAZEL, hair="ring", hair_col=(.88, .87, .84), brows=(1.8, 1.8, .003), beard=("goatee", .030), neck=.035, seed=52),
    clive=dict(width=(1.02, 1.06, 1.03, .98, .96), tall=1.0, jaw=.0165, hollow=.4, cheek=1.2, brow=.7, bags=1.6, eye_r=.0144, lids=((.0076, .0064), (.0076, .0064)), slant=.02, nose=(1.0, 1.08, 1.02), mouth=1.10, lips=.8, curve=.012, grin=.6, forehead=1.3, ears=(1.08, 1.0),
               tone=(.88, .62, .50), blush=1.3, iris=BLUE, hair="parting", hair_col=(.24, .13, .06), brows=(1.0, 1.0, .013), beard=("moustache", .012), neck=.045, seed=53),
    magician=dict(width=(.80, .86, .95, .97, .96), tall=1.12, jaw=.0130, chin=(.013, .015, .017), chin_out=.007, hollow=1.6, cheek=1.6, brow=1.1, bags=1.0, lids=((.0052, .0044), (.0034, .0044)), slant=.16, nose=(.82, 1.28, 1.14), lips=.7, curve=.005, forehead=.6, ears=(1.05, 1.05),
                  tone=(.78, .60, .50), eyeshadow=(.10, .08, .14), iris=GREEN, hair="slick", hair_col=(.02, .02, .025), brows=(1.0, 1.1, .015), beard=("goatee", .024), neck=.037, seed=54),
    baker=dict(width=(1.14, 1.20, 1.12, 1.02, .98), tall=.94, jaw=.0170, jowl=1.0, double_chin=1.1, hollow=0, cheek=1.2, brow=.5, bags=.4, eye_r=.0122, lids=((.0046, .0044), (.0046, .0044)), slant=-.04, nose=(1.10, .86, .88), lips=1.0, curve=.009, forehead=.4, ears=(.90, .90),
               tone=(.40, .25, .17), blush=.5, iris=BLACK, hair="buzz", hair_col=(.03, .025, .025), brows=(.9, .9, .006), beard=("full", .016), neck=.058, seed=55),
    widow=dict(width=(.80, .84, .95, .95, .97), tall=1.10, jaw=.0125, hollow=1.8, cheek=1.6, brow=.5, bags=1.5, lids=((.0028, .0046), (.0028, .0046)), slant=.10, nose=(.80, 1.20, 1.10), lips=.9, curve=-.007, forehead=.8, wrinkle=.35, ears=(1.0, 1.0),
               tone=(.90, .76, .69), blush=.1, lipstick=(.28, .02, .06), eyeshadow=(.22, .16, .24), iris=GREY, hair="long", hair_col=(.10, .09, .10), streak=(.80, .78, .78), brows=(.45, .7, .011), lashes=1.0, earrings=True, neck=.033, seed=56),
    twin=dict(width=(.88, .90, .96, .97, 1.0), tall=1.03, jaw=.0140, hollow=.9, cheek=.8, brow=.5, bags=.3, eyes=((-.0290, .0150), (.0290, .0150)), lids=((.0056, .0050), (.0056, .0050)), slant=.12, nose=(1.0, .88, .92), lips=1.05, curve=.004, forehead=.2, ears=(1.10, 1.10),
              tone=(.74, .53, .37), iris=BROWN, hair="messy", hair_col=(.03, .025, .03), brows=(1.0, 1.0, .004), neck=.038, seed=57),
    sailor=dict(width=(1.04, 1.02, 1.02, 1.0, .96), tall=1.0, jaw=.0190, hollow=.8, cheek=1.0, brow=1.0, bags=1.0, lids=((.0036, .0048), (.0036, .0048)), slant=-.02, nose=(1.28, 1.04, .96), bend=.007, lips=1.1, curve=.003, forehead=1.1, ears=(1.0, 1.1),
                tone=(.32, .19, .13), blush=.1, scar=True, iris=BROWN, hair="ring", hair_col=(.60, .58, .56), brows=(1.3, 1.2, .001), beard=("full", .034), earrings=True, neck=.051, seed=58),
    model=dict(width=(.84, .90, 1.03, 1.0, .98), tall=1.05, jaw=.0140, hollow=1.5, cheek=1.7, brow=.2, bags=.2, lids=((.0044, .0050), (.0044, .0050)), slant=.18, nose=(.78, .94, .92), lips=1.45, curve=-.002, forehead=0, ears=(.95, .95), tone=(.38, .23, .16), blush=.3,
               lipstick=(.55, .10, .16), eyeshadow=(.72, .52, .18), iris=HAZEL, hair="buzz", hair_col=(.80, .72, .50), brow_col=(.05, .035, .03), brows=(.6, .9, .009), lashes=1.0, earrings=True, nose_ring=True, neck=.036, seed=59),
    clerk=dict(width=(.96, 1.02, 1.04, 1.02, 1.0), tall=.96, jaw=.0150, chin=(.013, .012, .012), hollow=.1, cheek=.3, brow=.3, bags=1.7, eye_r=.0124, lids=((.0030, .0046), (.0030, .0046)), slant=-.10, nose=(.94, .84, .90), lips=.7, curve=-.008, forehead=.8, ears=(1.0, 1.0),
               tone=(.80, .62, .45), iris=BLACK, hair="parting", hair_col=(.04, .035, .04), brows=(.7, .7, .004), glasses=True, neck=.041, seed=60),
    singer=dict(width=(1.0, 1.08, 1.08, 1.0, .98), tall=.98, jaw=.0155, jowl=.3, double_chin=.5, hollow=.1, cheek=1.0, brow=.3, bags=.4, eye_r=.0138, lids=((.0050, .0050), (.0050, .0050)), slant=.12, nose=(1.08, .88, .90), mouth=1.15, lips=1.40, curve=.006, forehead=.2, ears=(.9, .9),
                tone=(.34, .20, .14), blush=.3, lipstick=(.75, .04, .10), eyeshadow=(.55, .20, .55), iris=BROWN, hair="long", hair_col=(.05, .03, .03), brows=(.6, .9, .010), lashes=1.0, earrings=True, neck=.045, seed=61),
    hippie=dict(width=(.86, .90, .97, .97, .98), tall=1.05, jaw=.0140, hollow=1.0, cheek=.9, brow=.6, bags=1.4, lids=((.0026, .0052), (.0026, .0052)), slant=-.06, nose=(.95, 1.10, 1.06), lips=.9, curve=.008, forehead=.5, ears=(1.0, 1.0), tone=(.85, .62, .48), blush=.8,
                freckles=.6, iris=GREEN, hair="long", hair_col=(.38, .24, .12), brows=(1.0, 1.0, .006), beard=("full", .045), neck=.039, seed=62),
    heiress=dict(width=(1.00, 1.04, 1.02, .98, .98), tall=1.0, jaw=.0150, jowl=.8, wrinkle=.25, double_chin=.6, hollow=.4, cheek=1.7, brow=.1, bags=.2, lids=((.0030, .0036), (.0030, .0036)), slant=.24, nose=(.70, .90, .84), mouth=1.10, lips=1.60, curve=.001, forehead=0, ears=(.88, .88),
                 tone=(.90, .68, .56), blush=.7, lipstick=(.85, .10, .30), eyeshadow=(.30, .55, .72), iris=same((.30, .55, .62)), hair="bun", hair_col=(.88, .76, .50), brows=(.5, .8, .016), lashes=1.0, earrings=True, neck=.042, seed=63),
    teen=dict(width=(.86, .90, .96, .98, 1.0), tall=1.0, jaw=.0140, hollow=.5, cheek=.6, brow=.5, bags=1.1, lids=((.0034, .0048), (.0034, .0048)), slant=0, nose=(.98, 1.02, 1.0), bend=-.003, lips=1.0, curve=-.006, forehead=.3, ears=(1.12, 1.18), tone=(.86, .66, .55), blush=1.2,
              freckles=.8, iris=BLUE, hair="mullet", hair_col=(.10, .07, .06), brows=(.8, .9, .002), beard=("moustache", .004), nose_ring=True, neck=.035, seed=64),
    hatter=dict(width=(1.10, 1.04, .94, .88, .90), tall=1.12, jaw=.0125, hollow=1.6, cheek=1.2, brow=.7, bags=1.8, eyes=((-.0300, .0165), (.0290, .0140)), lids=((.0052, .0050), (.0030, .0046)), slant=.06, nose=(1.0, 1.35, 1.18), bend=-.006, lips=.7, curve=.010, forehead=1.0, wrinkle=.35, ears=(1.25, 1.1),
                tone=(.88, .72, .62), blush=.9, iris=GREEN, hair="messy", hair_col=(.55, .20, .06), brows=(1.3, 1.4, .010), beard=("goatee", .020), neck=.033, seed=65),
    suds=dict(width=(1.04, 1.12, 1.12, 1.06, 1.02), tall=.98, jaw=.0165, jowl=.9, double_chin=.8, hollow=0, cheek=1.0, brow=.2, bags=.6, eye_r=.0128, lids=((.0022, .0030), (.0022, .0030)), slant=.02, nose=(1.05, .84, .92), mouth=1.05, lips=1.25, curve=.007, forehead=.2, ears=(1.0, 1.0),
              tone=(.56, .37, .25), blush=.5, eyeshadow=(.20, .50, .48), iris=BROWN, hair="bun", hair_col=(.06, .045, .05), brows=(.5, .7, .012), lashes=1.0, earrings=True, neck=.047, seed=66))


def near(fn, p, c, r):
    """Evaluates fn only close to c; elsewhere returns a safe positive distance."""
    q = np.linalg.norm(p - A(*c), axis=-1)
    out = q - r * .75
    m = q < r
    if m.any():
        out[m] = fn(p[m])
    return out


def tubes(P, r, sections=3, taper=.25):
    """Many strands at once. P: (strands, points, 3), r: radius per strand."""
    n, k, _ = P.shape
    t = np.gradient(P, axis=1)
    t /= np.linalg.norm(t, axis=2, keepdims=True) + 1e-12
    ref = np.where(np.abs(t[:, :1, 2:3]) < .8, A(0, 0, 1), A(1, 0, 0))
    u = np.cross(t, np.broadcast_to(ref, t.shape))
    u /= np.linalg.norm(u, axis=2, keepdims=True) + 1e-12
    w = np.cross(t, u)
    prof = np.interp(np.linspace(0, 1, k), [0, .15, .6, 1], [.7, 1, .9, taper])
    a = np.arange(sections) / sections * 2 * np.pi
    R = (np.broadcast_to(r, n)[:, None] * prof)[:, :, None, None]
    V = P[:, :, None] + R * (np.cos(a)[:, None] * u[:, :, None] + np.sin(a)[:, None] * w[:, :, None])
    i, j = np.meshgrid(np.arange(k - 1), np.arange(sections), indexing="ij")
    a0, a1 = (i * sections + j).ravel(), (i * sections + (j + 1) % sections).ravel()
    f = np.r_[np.c_[a0, a1, a0 + sections], np.c_[a1, a1 + sections, a0 + sections]]
    F = (f[None] + np.arange(n)[:, None, None] * k * sections).reshape(-1, 3)
    return trimesh.Trimesh(V.reshape(-1, 3), F, process=False), k * sections


class Person:
    def __init__(self, **kw):
        self.o = o = {**BASE, **kw}
        self.g = np.random.default_rng(o["seed"])
        self.zk = A(-.095, -.045, 0, .040, .110) * o["tall"]
        self.eye = [self.out((x, -.0700, z)) for x, z in o["eyes"]]
        m = o["mouth"]
        c = o["curve"]
        s = .55 + .45 * o["lips"]
        self.up = [(-.029 * m, -.079, -.0465 + c), (-.013 * m, -.0905, -.0425 + c * .1), (0, -.0935, -.0435 - c * .15), (.013 * m, -.0905, -.0420 + c * .1), (.028 * m, -.080, -.0455 + c * .85)]
        self.dn = [(a, b + .001, z - .0082 * s + abs(a) * .22 / m - (.008 * o["grin"] * (1 - (a / (.030 * m)) ** 2))) for a, b, z in self.up]
        self.gap = [(a * 1.03, b, (z + w) / 2) for (a, b, z), (_, _, w) in zip(self.up, self.dn)]

    def w(self, z):
        return np.interp(z, self.zk, self.o["width"])

    def shift(self, z):
        return self.o["lean"] * np.clip(-z / .09, 0, 1.2) ** 2

    def out(self, q):                                    # neutral head to this head
        z = q[2] * self.o["tall"]
        return A(q[0] * self.w(z) + self.shift(z), q[1] * self.o["deep"], z)

    def back(self, p):
        z = p[..., 2]
        return np.stack([(p[..., 0] - self.shift(z)) / self.w(z), p[..., 1] / self.o["deep"], z / self.o["tall"]], -1)

    def lip(self, p, grow=0.0):
        L = self.o["lips"]
        return np.minimum(path(p, self.up, A(.0022, .0046 * L, .0040 * L, .0046 * L, .0022) + grow, 5), path(p, self.dn, A(.0020, .0050 * L, .0056 * L, .0050 * L, .0020) + grow, 5))

    def sdf(self, P):
        o, p = self.o, self.back(P)
        q = np.stack([np.abs(p[..., 0]), p[..., 1], p[..., 2]], -1)
        d = ell(p, (0, .018, .062), (.0755, .094, .076))
        d = smin(d, ell(p, (0, -.028, .002), (.058, .058, .082)), .030)
        d = smin(d, path(q, [(.062, .010, -.010), (.058, 0, -.046), (.036, -.044, -.076), (0, -.066, -.086)], [o["jaw"], o["jaw"] + .001, o["jaw"], o["jaw"] + .001], 4), .022)
        d = smin(d, ell(p, (.002, -.074 - o["chin_out"], -.080), o["chin"]), .010)
        d = smin(d, ell(q, (.046, -.056, -.004), A(.019, .017, .013) * (.6 + .4 * o["cheek"])), .014)
        b = o["brow"]
        d = smin(d, path(p, [(-.052, -.060, .034), (-.030, -.078, .038), (0, -.080, .032), (.030, -.079, .036), (.052, -.060, .031)], A(.008, .0105, .0085, .0105, .008) * (.55 + .45 * b), 4), .010)
        for x, z in o["eyes"]:
            d = smax(d, -ell(p, (x, -.0865, z - .001), (.0185, .018, .0130)), .010)
        if o["hollow"]:
            d = smax(d, -ell(q, (.051, -.080 + .004 * (1 - o["hollow"]), -.040), (.016, .018, .024)), .018)
        if o["jowl"]:
            d = smin(d, ell(q, (.046, -.042, -.074), A(.020, .022, .022) * (.6 + .4 * o["jowl"])), .016)
        if o["double_chin"]:
            d = smin(d, ell(p, (0, -.034, -.100), A(.048, .036, .020) * (.7 + .3 * o["double_chin"])), .016)
        sx, sy, sz = o["nose"]
        def nose(r):
            n = np.stack([(r[..., 0] - .001 - o["bend"] * np.sin(np.clip((r[..., 2] + .020) / .05, 0, 1) * np.pi)) / sx, (r[..., 1] + .074) / sy, (r[..., 2] - .031 + .0505 * sz) / sz], -1) / 1.05
            return nose_sdf(n) * 1.05 * min(sx, sy, sz)
        d = smin(d, near(nose, p, (0, -.090, .004), .058), .006)
        d = smin(d, ell(p, (0, -.074, -.048), (.030 * o["mouth"], .016, .018)), .010)
        d = smin(d, near(self.lip, p, (0, -.084, -.048), .054), .003)
        slot = .0011 + .0058 * o["grin"]
        d = smax(d, -near(lambda r: path(r, self.gap, [.0009, slot, slot * 1.1, slot, .0009], 5), p, (0, -.084, -.048), .054), .0016)
        fold = near(lambda r: path(r, [(.017, -.094, -.014), (.028 * (.5 + .5 * o["mouth"]), -.086, -.030), (.036 * (.5 + .5 * o["mouth"]), -.078, -.052)], [.0010, .0018, .0008], 4), q, (.026, -.086, -.030), .040)
        d = smax(d, -fold - .0012 * (1 - min(o["forehead"] + o["wrinkle"] + o["grin"], 1.2)), .005)
        for x, z in o["eyes"]:
            bag = near(lambda r: path(r, [(x - .015, -.0755, z - .0135), (x, -.082, z - .0190), (x + .015, -.0755, z - .0135)], .0010 * o["bags"], 4), p, (x, -.078, z - .016), .032)
            d = smax(d, -bag, .004)
        fr = np.clip((p[..., 2] - .050) / .008, 0, 1) * np.clip((.090 - p[..., 2]) / .008, 0, 1) * (p[..., 1] < -.02) * np.clip((.048 - q[..., 0]) / .02, 0, 1)
        d = d + fr * .0011 * o["forehead"] * np.sin(p[..., 2] * 640 + N(p, 22, o["seed"]) * 3)
        if o["wrinkle"]:
            r = p * [1, 1, 1.7]
            d = d + o["wrinkle"] * .0016 * np.exp(-(N(r, 46, 3) / .07) ** 2) * (p[..., 1] < .0) * np.clip((.05 - p[..., 2]) / .02, 0, 1)
        if o["scar"]:
            d = smax(d, -near(lambda r: path(r, [(.020, -.095, .062), (.030, -.092, .030), (.037, -.085, -.008), (.034, -.090, -.034)], .0016, 5), p, (.031, -.090, .014), .062), .003)
        d = d * .92
        for s, k, dz in ((-1, o["ears"][0], .004), (1, o["ears"][1], -.003)):
            c = self.out((s * .0745, .014, dz))
            def earf(r):
                e = np.stack([r[..., 1] - c[1], -s * (r[..., 0] - c[0]), r[..., 2] - c[2]], -1)
                e = np.stack([e[..., 0] * .86 - e[..., 1] * .5, e[..., 1] * .86 + e[..., 0] * .5, e[..., 2]], -1) / (1.06 * k)
                return smin(ear_sdf(e), ell(e, (-.006, .010, 0), (.009, .013, .019)), .003) * 1.06 * k
            d = smin(d, near(earf, P, c, .058 * k), .005)
        R = o["eye_r"]
        for i, (c, (u, l)) in enumerate(zip(self.eye, o["lids"])):
            if o["patch"] and i == 1:
                u, l = -.0005, -.0005
            sl = o["slant"] * (1 if c[0] > 0 else -1)
            def lidf(r):
                r = r - c
                w = np.clip(1 - (r[..., 0] / (R * 1.12)) ** 2, 0, 1)
                zz = r[..., 2] - r[..., 0] * sl
                slit = np.maximum(np.maximum(zz - u * w, -l * w - zz), r[..., 1])
                crease = .0007 * np.exp(-((zz - u * w - .0036) / .0009) ** 2)
                return smax(np.linalg.norm(r, axis=-1) - R - .0021 + crease, -slit, .0012)
            d = smin(d, near(lidf, P, c, R * 2.0), .004)
            d = smax(d, -(np.linalg.norm(P - c, axis=-1) - R - .0004), .0006)
        nk = o["neck"]
        n = smin(cone(P, (0, .020, -.04), (0, .036, -.22), nk, nk * 1.1), cone(P, (0, -.010, -.10), (0, -.008, -.105), .012, .012), .012)
        return smin(d, n, .020) + N(P, 60, o["seed"]) * .0009

    # ---- colour ----
    def scalp(self, v):
        """1 where hair grows. A soft, natural hairline that dips at the temples."""
        p = self.back(v)
        a = np.abs(np.arctan2(p[:, 0], -(p[:, 1] - .018)))
        style = self.o["hair"]
        line = np.interp(a, [0, .45, .85, 1.25, 1.50, 1.75, 2.1, 3.15], [.097, .101, .083, .040, .020, .040, -.024, -.034])
        if style == "ring":
            line = np.interp(a, [0, 1.35, 1.6, 1.9, 3.15], [.30, .30, .02, .03, -.024])
        if style == "mohawk":
            line = np.where(np.abs(p[:, 0]) < .017, np.interp(a, [0, .5, 2.6, 3.15], [.092, .092, -.03, -.034]), .30)
        s = np.clip((p[:, 2] - line + N(p, 70, 4) * .008) / .010, 0, 1)
        return s * ((style != "ring") | (p[:, 2] < .072))

    def extra(self, v, c):
        o, p = self.o, self.back(v)
        q = np.abs(p[:, 0])
        tone = A(*o["tone"])
        if o["tone2"]:
            edge = p[:, 0] - .010 - .012 * np.sin(p[:, 2] * 38)
            c = mix(c, c * (A(*o["tone2"]) / tone), (edge / .0010))
            c = mix(c, [.50, .13, .13], np.exp(-(edge / .0024) ** 2) * .8)
        red = tone * [1.0, .52, .46]
        c = mix(c, red, np.exp(-(np.linalg.norm(p - A(.001, -.106, -.013), axis=1) / .014) ** 2) * o["blush"] * .8)
        c = mix(c, red, np.exp(-(((q - .047) / .015) ** 2 + ((p[:, 2] + .008) / .014) ** 2)) * (p[:, 1] < -.03) * o["blush"] * .6)
        c = mix(c, red, np.clip((q - .080) / .01, 0, 1) * .35)
        for e in self.eye:
            r = (v - e + [0, .010, 0])
            c = mix(c, tone * [.60, .42, .48], np.exp(-np.linalg.norm((r + [0, 0, .006]) / A(.019, .020, .014), axis=1) ** 2) * .28 * (.5 + .5 * o["bags"]))
            if o["eyeshadow"]:
                c = mix(c, o["eyeshadow"], np.exp(-np.linalg.norm((r - [0, 0, .0095]) / A(.0165, .020, .0072), axis=1) ** 4) * .72)
        if o["shadow"]:
            stub = np.clip((-.020 - p[:, 2]) / .012, 0, 1) * np.clip((.004 - p[:, 1]) / .02, 0, 1) * (p[:, 2] > -.108)
            c = mix(c, tone * .45, stub * o["shadow"])
        if o["freckles"]:
            m = (p[:, 1] < -.03) * np.clip((.055 - p[:, 2]) / .02, 0, 1) * np.clip((p[:, 2] + .045) / .02, 0, 1)
            c = mix(c, tone * [.66, .46, .34], np.clip((N(v, 260, 6) - .22) * 7, 0, 1) * m * o["freckles"] * .75)
        if o["raw"]:                                     # muscle fibres: rings round eyes and mouth, strands elsewhere
            rings = [np.linalg.norm((v - e)[:, [0, 2]], axis=1) for e in self.eye] + [np.hypot(p[:, 0], (p[:, 2] + .046) * 1.5)]
            reach = (.030, .030, .042)
            w = np.stack([np.clip(1.4 - q_ / k, 0, 1) * (p[:, 1] < -.03) for q_, k in zip(rings, reach)])
            f = np.sin(np.stack(rings) * 2 * np.pi / .0032 + N(v, 40, 3) * 2)
            up = np.sin((np.arctan2(p[:, 0], -(p[:, 1] - .02)) * .085 + .012 * N(v, 14, 2)) * 2 * np.pi / .0036 + N(v, 40, 5) * 1.5)
            t = np.clip(w.sum(0), 0, 1)
            fib = (f * w).sum(0) / np.maximum(w.sum(0), 1e-6) * t + up * (1 - t)
            c = mix(flat([.60, .085, .075])(v), [.30, .02, .025], np.clip(-fib, 0, 1) * .75)
            c = mix(c, [.86, .42, .36], np.clip(fib - .45, 0, 1) * .8)
            c = mix(c, [.90, .80, .62], np.clip((N(v, 26, 9) - .16) * 5, 0, 1) * .55)
            c = mix(c, [.88, .78, .70], np.clip((p[:, 2] - .088) / .02, 0, 1) * .75)
        lipd = self.lip(p, -.0004)
        c = c if o["raw"] else mix(c, o["lipstick"] or tone * [.84, .46, .46], (.0014 - lipd) / .0010 * (1 if o["lipstick"] else .75))
        if o["scar"]:
            sc = path(p, [(.020, -.095, .062), (.030, -.092, .030), (.037, -.085, -.008), (.034, -.090, -.034)], .0016, 5)
            c = mix(c, [.62, .36, .32], (.0020 - sc) / .002)
        if o["mole"]:
            x, z = o["mole"]
            c = mix(c, [.07, .03, .025], np.where((np.hypot(p[:, 0] - x, p[:, 2] - z) < .0017) & (p[:, 1] < -.03), 1, 0))
        if o["hair"] != "bald":
            c = mix(c, A(*o["hair_col"]) * .75 + tone * .08, self.scalp(v) * (.8 if o["hair"] != "buzz" else .55))
        if o["hair"] == "mohawk":
            side = np.clip((p[:, 2] - np.interp(np.abs(np.arctan2(p[:, 0], -(p[:, 1] - .018))), [0, .45, .85, 1.25, 1.5, 1.75, 2.1, 3.15], [.097, .101, .083, .04, .02, .04, -.024, -.034])) / .01, 0, 1)
            c = mix(c, tone * .55, side * .45)
        return c

    # ---- hair ----
    def roots(self, n, body):
        g = self.g
        out = []
        while sum(map(len, out)) < n:
            d = g.normal(0, 1, (n * 3, 3))
            d /= np.linalg.norm(d, axis=1)[:, None]
            p = A(0, .018, .045) + d * A(.078, .096, .096)
            p = np.c_[p[:, 0] * self.w(p[:, 2] * self.o["tall"]), p[:, 1] * self.o["deep"], p[:, 2] * self.o["tall"]]
            out.append(p[g.random(len(p)) < self.scalp(p) ** 1.5])
        return onto(body, np.vstack(out)[:n], 8)

    def grow(self, body, roots, flow, length, segs, off, gravity=0.0, clumps=150, pull=.6, curl=0.0, turns=3.0, hug=0.0):
        g, n = self.g, len(roots)
        nr = normal(body, roots)
        L = length(roots) if callable(length) else np.full(n, length)
        L = L * g.uniform(.75, 1.12, n)
        ci = g.choice(n, min(clumps, n), replace=False)
        own = ci[np.argmin(np.linalg.norm(roots[:, None] - roots[ci][None], axis=2), axis=1)]
        L = L * .35 + L[own] * .65
        layer = g.uniform(.15, 1, n) * off
        pos, vel, pts = roots - nr * .001, nr * .4 + flow(roots, roots, 0.0), [roots - nr * .001]
        for s in range(segs):
            t = (s + 1) / segs
            f = flow(pos, roots, t)
            vel = vel * .45 + f / (np.linalg.norm(f, axis=1)[:, None] + 1e-9) * .75 + A(0, 0, -gravity * t)
            vel /= np.linalg.norm(vel, axis=1)[:, None] + 1e-9
            pos = pos + vel * (L / segs)[:, None]
            h = body(pos)
            need = np.minimum(layer, .004 + layer * t * 2) - h
            pos = pos + normal(body, pos) * np.where(need > 0, need, 0)[:, None]
            if hug:                                      # lie against the head, hang free below the jaw
                loose = np.clip(body(pos) - layer - .002, 0, None)
                pos = pos - normal(body, pos) * (loose * hug * np.clip((pos[:, 2] + .085) / .05, .12, 1))[:, None]
            pts.append(pos)
        P = np.stack(pts, 1)
        t = np.linspace(0, 1, segs + 1)[None, :, None]
        P = P * (1 - pull * t) + (P[own] + (roots - roots[own])[:, None] * .45) * pull * t
        if curl:
            ph = g.uniform(0, 6.28, n)[own][:, None] + g.normal(0, .5, n)[:, None]
            a = t[..., 0] * turns * 6.28 + ph
            amp = curl * np.clip(t[..., 0] * 3, 0, 1)
            side = np.cross(nr, A(0, 0, 1) + nr[:, ::-1] * .01)
            side /= np.linalg.norm(side, axis=1)[:, None] + 1e-9
            P = P + (np.cos(a) * amp)[..., None] * nr[:, None] + (np.sin(a) * amp)[..., None] * side[:, None]
        return P

    def hair(self, body):
        o, g = self.o, self.g
        style = o["hair"]
        col = A(*o["hair_col"])
        sets = []
        U = lambda *v: A(*v)
        sway = lambda r, f=30, a=.35: np.stack([N(r, f, 1), N(r, f, 2), N(r, f, 3)], -1) * a * 2
        if style == "ring":
            r = self.roots(1500, body)
            sets.append((self.grow(body, r, lambda p, q, t: U(0, .35, -1) + sway(q, 60, .5), .036, 5, .010, .2, 160), .00050))
        elif style == "perm":
            r = self.roots(2200, body)
            sets.append((self.grow(body, r, lambda p, q, t: normal(body, p) * .9 + sway(q, 45, .8), .034, 14, .012, .1, 170, .80, .0072, 2.3), .00072))
        elif style == "afro":
            r = self.roots(3400, body)
            sets.append((self.grow(body, r, lambda p, q, t: normal(body, p) + sway(q, 60, .5), lambda q: .026 + .022 * np.clip((q[:, 2] - .03) / .09, 0, 1), 10, .002, 0, 420, .55, .0034, 3.4), .00058))
        elif style == "buzz":
            r = self.roots(4200, body)
            sets.append((self.grow(body, r, lambda p, q, t: normal(body, p) * .8 + U(0, -.3, .1), .0050, 2, .0, 0, 4000, 0), .00026))
        elif style == "bun":
            knot = A(0, .072, .150)
            r = self.roots(3000, body)
            sets.append((self.grow(body, r, lambda p, q, t: (knot - [0, 0, .012] - p) * 9 + sway(q, 40, .10), lambda q: np.linalg.norm(q - knot, axis=1) * 1.08, 9, .006, 0, 200, .5), .00062))
            th, ph = g.uniform(0, 6.28, 900), g.uniform(0, 6.28, 900)
            tt = np.linspace(0, 1, 10)[None, :]
            a = th[:, None] + tt * 2.6
            rr = .0125 + .0085 * np.cos(ph)[:, None]
            P = knot + np.stack([np.cos(a) * rr * 1.45, np.sin(a) * rr * 1.45, np.sin(ph)[:, None] * .0135 + .004 * np.sin(a * 3) + .010], -1)
            sets.append((P, .00080))
        elif style == "mohawk":
            r = self.roots(2400, body)
            sets.append((self.grow(body, r, lambda p, q, t: normal(body, q) * [.12, 1, 1] + U(0, .28, .25) + sway(q, 60, .16), lambda q: .058 + .026 * np.sin(np.clip((q[:, 1] + .08) / .19, 0, 1) * 3.14), 7, .001, 0, 90, .72), .00072))
        elif style in ("slick", "parting"):
            r = self.roots(3400, body)
            px = -.028
            def flow(p, q, t):
                if style == "slick":
                    return U(0, 1.0, .10) + np.c_[q[:, 0] * 3, 0 * t + np.zeros(len(q)), -np.clip(np.abs(q[:, 0]) / .05, 0, 1.4)] + sway(q, 34, .16)
                s = np.where(q[:, 0] > px, 1.0, -1.0)
                top = np.clip((q[:, 2] - .075) / .03, 0, 1)
                return np.c_[s * (1.1 * top + .05), .35 + .2 * (1 - top), -.15 * top - .9 * (1 - top)] + sway(q, 34, .14)
            sets.append((self.grow(body, r, flow, .074 if style == "slick" else lambda q: .030 + .042 * np.clip((q[:, 2] - .05) / .05, 0, 1), 8, .011, .12, 190, .62, hug=.6), .00066))
        elif style == "messy":
            r = self.roots(3000, body)
            sets.append((self.grow(body, r, lambda p, q, t: normal(body, p) * (.9 - .5 * t) + U(.25, -.25, .1) + sway(q, 42, 1.25), .046, 7, .012, .35, 120, .78), .00068))
        elif style == "mullet":
            r = self.roots(3600, body)
            sets.append((self.grow(body, r, lambda p, q, t: np.c_[q[:, 0] * 5, .75 + 0 * q[:, 1], -.35 - np.clip((q[:, 1] - .03) / .05, 0, 1)] + sway(q, 30, .30),
                                   lambda q: .045 + .125 * np.clip((q[:, 1] - .035) / .05, 0, 1), 11, .013, .35, 170, .66, .0022, 1.6, hug=.45), .00072))
        elif style in ("bob", "long"):
            r = self.roots(5200, body)
            part = 0.0 if style == "long" else .012
            fringe = lambda q: (style == "bob") & (q[:, 1] < -.030) & (np.abs(q[:, 0]) < .056)
            def flow(p, q, t):
                s = np.sign(q[:, 0] - part + 1e-6)
                top = np.clip((p[:, 2] - .055) / .06, 0, 1)
                f = np.c_[s * (1.3 * top + .02), .18 * (p[:, 1] < -.01) + .05 * top, -.25 * top - 1.0 * (1 - top)] + sway(q, 24, .10)
                fr = fringe(q)
                f[fr] = np.c_[q[fr, 0] * 3, np.full(fr.sum(), -.55 * (t < .35)), np.full(fr.sum(), -1.0)]
                return f
            tip = -.078 if style == "bob" else -.150
            def ln(q):
                base = (q[:, 2] - tip) * .92 + .055 * np.clip((q[:, 2] - .07) / .05, 0, 1)
                return np.where(fringe(q), np.clip(q[:, 2] - .046, .02, .075), base)
            sets.append((self.grow(body, r, flow, ln, 13, .014, .25, 210, .62, .0046 if style == "long" else 0, 2.4, hug=.75), .00078))
        out, cols = [], []
        for P, rad in sets:
            n = len(P)
            m, per = tubes(P, rad * g.uniform(.75, 1.25, n))
            base = col * g.uniform(.65, 1.30, (n, 1)) + g.normal(0, .010, (n, 1))
            if o["streak"]:
                st = np.exp(-((P[:, 0, 0] - .030) / .012) ** 2) * (P[:, 0, 1] < .05)
                base = base * (1 - st[:, None]) + A(*o["streak"]) * st[:, None]
            grad = np.tile(np.repeat(np.linspace(.62, 1.12, P.shape[1]), 3), n)[:, None]
            out.append(m)
            cols.append(np.repeat(base, per, axis=0) * grad)
        return trimesh.util.concatenate(out), np.vstack(cols)

    def beard(self, body):
        kind, L = self.o["beard"]
        g, n = self.g, {"moustache": 900, "goatee": 1300, "full": 3000}[self.o["beard"][0]]
        x, z = g.uniform(-.066, .066, n * 12), g.uniform(-.108, -.004, n * 12)
        y = np.where(g.random(n * 12) < .72, -.100, -.03 - g.uniform(0, .05, n * 12))
        q = np.c_[x, y, z]
        q = onto(self.sdf, np.array([self.out(v) for v in q]), 9)
        p = self.back(q)
        lip = self.lip(p, .0)
        ax = np.abs(p[:, 0])
        front_ = p[:, 1] < -.052
        mous = (ax < .031) & (p[:, 2] > -.0415) & (p[:, 2] < -.0265 - ax * .25) & front_
        chin = (p[:, 2] < -.058) & (ax < .024) & (p[:, 1] < -.040)
        ring = (ax > .029) & (ax < .037) & (p[:, 2] < -.036) & front_
        full = (p[:, 2] < -.034 + np.clip((p[:, 1] + .055) / .05, 0, 1) * .030) & (p[:, 1] < .004) & (p[:, 2] > -.112)
        ok = {"moustache": mous, "goatee": mous | chin | ring, "full": mous | chin | ring | full}[kind] & (lip > .0012)
        q = q[ok][:n]
        flow = lambda r, s, t: np.c_[np.sign(s[:, 0]) * (.75 if kind == "moustache" else .10) * np.clip(np.abs(s[:, 0]) / .012, 0, 1), np.full(len(s), -.18), np.full(len(s), -.75)] + N(s, 60, 2)[:, None] * .5
        ln = (lambda s: np.where(s[:, 2] > -.046, .016, L)) if kind == "full" else L
        P = self.grow(self.sdf, q, flow, ln, 6 if kind == "full" else 4, .005, .1, 90, .55)
        m, per = tubes(P, .00052 * g.uniform(.7, 1.2, len(P)))
        base = A(*self.o["hair_col"]) * g.uniform(.65, 1.25, (len(P), 1))
        return m, np.repeat(base, per, axis=0)

    def brow(self, body):
        thick, dens, rise = self.o["brows"]
        g, out = self.g, []
        for i, side in enumerate((-1, 1)):
            if self.o["patch"] and side > 0:
                continue
            n = int(190 * dens)
            t = g.uniform(0, 1, n)
            z = .0405 + rise * np.sin(t * 2.2) + .005 * np.sin(t * 2.6) - .006 * t + g.normal(0, .0021, n) * thick * (1.15 - t * .7) + (.0015 if i else 0)
            q = np.array([self.out(v) for v in np.c_[side * (.0095 + .041 * t), np.full(n, -.098), z]])
            m = hairs(body, q, (side * 1.0, 0, .30), .0082 * (.6 + .4 * thick), .00031, .22, int(g.integers(99)), .3)
            out.append(m)
        return trimesh.util.concatenate(out)

    def layers(self):
        o, body = self.o, self.sdf
        W = max(o["width"])
        cut = Cut((0, .024, -.130 * max(o["tall"], 1)), (0, .12, -1), o["neck"] * 1.08, [(0, .008, .0150, .030)], 9, o["seed"], 1.0, local=True, reach=1.42)
        lo, hi = (-.098 * W - .012, -.132, -.170), (.098 * W + .012, .120, .144 * o["tall"])
        L = flesh_part(body, [cut], o["tone"], lo, hi, .0018, 70000, self.extra, .22 if o["raw"] else .44)
        R = o["eye_r"]
        for i, c in enumerate(self.eye):
            if o["patch"] and i == 1:
                continue
            f = eye_paint(R, o["iris"][i], c)
            if o["blind"] == i:
                f = lambda v, c=c: mix(eye_paint(R, (.62, .66, .68), c)(v), [.66, .70, .72], .50 * np.exp(-(np.hypot(v[:, 0] - c[0], v[:, 2] - c[2]) / (R * .60)) ** 4) * (v[:, 1] < c[1]))
            L[f"eye_{i}"] = (mesh(lambda p: np.linalg.norm(p - c, axis=-1) - R, c - R * 1.1, c + R * 1.1, .0005, 7000), f, .05)
        dark = A(*(o["brow_col"] or A(*o["hair_col"]) * (.8 if max(o["hair_col"]) > .5 else 1)))
        if o["brows"]:
            L["brows"] = (self.brow(body), flat(dark), .6)
        if o["hair"] != "bald":
            m, c = self.hair(body)
            L["hair"] = (m, lambda v, k=c: k, .42)
        if o["beard"]:
            mb, cb = self.beard(body)
            L["beard"] = (mb, lambda v, k=cb: k, .55)
        if o["lashes"]:
            s = []
            for (c, (u, l)) in zip(self.eye, o["lids"]):
                sl = o["slant"] * (1 if c[0] > 0 else -1)
                for x in np.linspace(-R * .95, R * .95, 30):
                    z = u * (1 - (x / (R * 1.12)) ** 2) + x * sl
                    y = -np.sqrt(max((R + .002) ** 2 - x * x - z * z, 0))
                    b = c + A(x, y, z)
                    s.append(strand([b, b + [x * .10, -.0032, .0008], b + [x * .26, -.0048, .0040 * o["lashes"]]], .00026))
            L["lashes"] = (join(s), flat([.012, .010, .012]), .5)
        if o["grin"]:
            rows = []
            line = curve(self.gap, 8)
            top = curve(self.up, 8)
            bot = curve(self.dn, 8)
            for i, t in enumerate(np.linspace(.07, .93, 13)):
                k = t * (len(line) - 1)
                j = min(int(k), len(line) - 2)
                pick = lambda a: a[j] + (a[j + 1] - a[j]) * (k - j)
                a, b, c = pick(line), pick(top), pick(bot)
                h = max((b[2] - c[2]) * .30, .0016)
                tan = line[j + 1] - line[j]
                ang = np.arctan2(tan[1], tan[0])
                for z, s in ((a[2] + h * .98, 1), (a[2] - h * .98, -1)):
                    rows.append((A(a[0], a[1] + .0052, z), A(.00235, .0020, h), ang))
            def teeth(p):
                q = self.back(p)
                d = np.full(p.shape[:-1], 9.0)
                for c, h, a in rows:
                    d = np.minimum(d, rbox(q, c, h, .0009, [[np.cos(a), np.sin(a), 0], [-np.sin(a), np.cos(a), 0], [0, 0, 1]]))
                return d
            L["teeth"] = (mesh(teeth, (-.045, -.100, -.066), (.045, -.050, -.022), .0006, 12000), paint([.90, .84, .68], ([.66, .50, .24], 150, 2, .7, "blotch")), .15)
            L["mouth"] = (mesh(lambda p: ell(self.back(p), (0, -.066, -.046), (.036, .013, .016)), (-.05, -.09, -.07), (.05, -.04, -.02), .0015, 1500), flat([.10, .008, .012]), .3)
        if o["glasses"]:
            rim = lambda p: np.min([np.hypot(np.hypot((p[..., 0] - c[0]) * .92, p[..., 2] - c[2] + .001) - .0205, p[..., 1] - c[1] + .0265) - .0017 for c in self.eye]
                                   + [path(p, [self.eye[0] + [.0215, -.0265, .003], A(0, self.eye[0][1] - .034, .021), self.eye[1] + [-.0215, -.0265, .003]], .0016)]
                                   + [path(p, [c + [s * .022, -.0265, .004], c + [s * .046, -.006, .006], A(s * .083 * self.w(.015), .012, .022)], .0015) for c, s in zip(self.eye, (-1, 1))], axis=0)
            L["glasses"] = (mesh(rim, (-.100, -.125, -.016), (.100, .022, .046), .0009, 14000), paint([.42, .20, .07], ([.10, .045, .02], 90, 3, .9, "blotch")), .16)
        if o["earrings"]:
            rs = [self.out((s * .0745, .014, dz)) + A(s * .0060 * k, -.001, -.0375 * k) for s, k, dz in ((-1, o["ears"][0], .004), (1, o["ears"][1], -.003))]
            f = lambda p: np.min([np.hypot(np.hypot(p[..., 1] - c[1], p[..., 2] - c[2]) - .0075, p[..., 0] - c[0]) - .0011 for c in rs], axis=0)
            L["earrings"] = (mesh(f, (-.112, -.012, -.062), (.112, .034, -.012), .0006, 8000), flat([.95, .62, .16]), .13)
        if o["nose_ring"]:
            c = self.out((0, -.074 - .0245 * o["nose"][1], .031 - .0505 * o["nose"][2] - .0055))
            L["nose_ring"] = (mesh(lambda p: np.hypot(np.hypot(p[..., 0] - c[0], p[..., 2] - c[2]) - .0052, p[..., 1] - c[1]) - .0009, c - .008, c + .008, .0004, 4000), flat([.80, .82, .84]), .12)
        if o["tone2"]:
            s = []
            for z in np.linspace(-.080, .088, 21):
                x = .010 + .012 * np.sin(z / o["tall"] * 38)
                if -.056 < z < -.034 or abs(z - .016) < .010 and x > .016:
                    continue
                zz = z + self.g.normal(0, .001)
                pts = front(body, [(x * self.w(z) - .0055, zz), (x * self.w(z) - .002, zz), (x * self.w(z) + .002, zz), (x * self.w(z) + .0055, zz)])
                pts[1:3, 1] -= .0011
                pts[[0, 3], 1] += .0004
                s.append(strand(pts, .00062, .00062, 5))
            L["stitches"] = (join(s), flat([.02, .018, .02]), .6)
        if o["patch"]:
            c = self.eye[1]
            def cover(p):
                d = np.abs(np.linalg.norm((p - c - [0, .004, 0]) * [1, 1, .92], axis=-1) - R - .0068) - .0010
                return smax(d, np.maximum(p[..., 1] - c[1] + .0045, -9), .001)
            def strap(p):
                b = body(p)
                plane = np.abs((p[..., 2] - c[2]) + (p[..., 0] - c[0]) * -.62 * (p[..., 1] < .03) + 0) if False else np.abs((p - c) @ (A(.52, -.05, .85) / np.linalg.norm(A(.52, -.05, .85)))) - .0032
                return np.maximum(np.maximum(np.abs(b - .0016) - .0011, plane), .0125 - np.linalg.norm(p - c, axis=-1))
            L["patch"] = (mesh(lambda p: np.minimum(cover(p), strap(p)), lo, (hi[0], hi[1], .150), .0012, 24000), flat([.022, .018, .017]), .55)
        return L


HEADS = {f"head_{k}": ((lambda v=v: Person(**v).layers()), -24) for k, v in PEOPLE.items()}
