"""Paints every sign, poster and label in Marrow: real materials, real lettering, real neglect. Usage: make_signs.py [name...]
Fonts are open licence (assets/fonts). Output: assets/signs/NAME.jpg. Names that start with neon_ also glow."""
import sys, zlib, numpy as np
from PIL import Image, ImageDraw, ImageFont, ImageFilter
OUT, F = "assets/signs/", "assets/fonts/%s.ttf"
def font(n, s): return ImageFont.truetype(F % n, int(s))
def noise(w, h, cell, rng):
    a = rng.random((max(2, h // cell + 2), max(2, w // cell + 2))).astype("f4")
    return np.asarray(Image.fromarray(a).resize((w, h), Image.BICUBIC))
def fbm(w, h, rng, base=160): return sum(noise(w, h, max(2, base >> i), rng) * .5 ** i for i in range(6)) / 1.97
def rgb(c): return np.array(c, "f4")
class Board:
    def __init__(s, name, w, h):
        s.name, s.w, s.h = name, w, h; s.rng = np.random.default_rng(zlib.crc32(name.encode())); s.n = fbm(w, h, s.rng); s.fine = noise(w, h, 2, s.rng)
        s.a = np.zeros((h, w, 3), "f4")
    def flat(s, c, vary=.25): s.a[:] = rgb(c) * (1 - vary / 2 + vary * s.n[..., None] + (s.fine[..., None] - .5) * .06); return s
    def wood(s, c, planks=1):
        y = np.linspace(0, planks, s.h)[:, None]; g = np.asarray(Image.fromarray(s.rng.random((s.h, 24)).astype("f4")).resize((s.w, s.h), Image.BICUBIC))
        s.a[:] = rgb(c) * (.62 + .5 * g + .3 * (s.n - .5))[..., None]; s.a *= (1 - .75 * (np.abs((y % 1) - .5) > .485))[..., None]; return s
    def mask(s, draw, blur=0):
        im = Image.new("L", (s.w, s.h), 0); draw(ImageDraw.Draw(im), im)
        if blur: im = im.filter(ImageFilter.GaussianBlur(blur))
        return np.asarray(im, "f4") / 255
    def ink(s, m, c, worn=.0):
        if worn: m = m * np.clip((s.n + (s.fine - .5) * .25 - worn * .55) * 9, 0, 1)
        s.a = s.a * (1 - m[..., None]) + rgb(c) * m[..., None]; return s
    def text(s, t, f, size, c, y, x=.5, worn=0., jitter=0., shadow=None, tilt=0., space=0, outline=0, fit=None):
        """y and x are the middle of the line, 0 to 1. size is a share of the height."""
        fo = font(f, size * s.h); wide = lambda: sum(fo.getlength(ch) + space for ch in t) - space if space else fo.getlength(t)
        while fit and wide() > fit * s.w: fo = font(f, fo.size * .96)
        def draw(d, im, off=(0, 0)):
            px = x * s.w - wide() / 2 + off[0]; box = fo.getbbox("H"); py = y * s.h - (box[1] + box[3]) / 2 + off[1]; r = np.random.default_rng(5)
            if not space and not jitter: d.text((px, py), t, 255, fo, stroke_width=outline); return
            for i, ch in enumerate(t):
                d.text((px, py + r.normal() * jitter * fo.size), ch, 255, fo, stroke_width=outline); px += fo.getlength(ch) + space
        turn = (lambda m: np.asarray(Image.fromarray(m).rotate(tilt, Image.BICUBIC, center=(x * s.w, y * s.h)))) if tilt else (lambda m: m)
        if shadow: s.ink(turn(s.mask(lambda d, im: draw(d, im, (size * s.h * .06, size * s.h * .06)))), shadow, worn)
        s.ink(turn(s.mask(draw)), c, worn); return s
    def frame(s, c, inset=.05, width=.018, worn=0., r=0):
        i, wd = int(inset * s.h), max(2, int(width * s.h)); s.ink(s.mask(lambda d, im: d.rounded_rectangle((i, i, s.w - i, s.h - i), int(r * s.h), outline=255, width=wd)), c, worn); return s
    def rust(s, amount=.5, c=(.26, .10, .035)):
        edge = np.minimum.outer(np.minimum(np.arange(s.h), np.arange(s.h)[::-1]), np.full(s.w, 1e9)); ex = np.minimum(np.arange(s.w), np.arange(s.w)[::-1])[None]; e = np.exp(-np.minimum(edge, ex) / (s.h * .05))
        m = np.clip((s.n * .8 + e * .55 + (s.fine - .5) * .2 - 1.05 + amount * .55) * 7, 0, 1); halo = np.clip((s.n * .8 + e * .55 - .95 + amount * .55) * 3, 0, 1) * .4
        s.a *= 1 - halo[..., None] * (1 - rgb((.75, .5, .35))); tex = rgb(c) * (.5 + 1.1 * noise(s.w, s.h, 5, s.rng))[..., None]; s.a = s.a * (1 - m[..., None]) + tex * m[..., None]; return s
    def drips(s, k=7, c=(.10, .06, .04), a=.5):
        def go(d, im):
            for _ in range(k):
                x, y, l = s.rng.integers(0, s.w), s.rng.integers(0, s.h * 6 // 10), s.rng.integers(s.h // 8, s.h * 6 // 10); d.line((x, y, x + s.rng.integers(-3, 4), y + l), fill=int(255 * a), width=int(s.rng.integers(2, max(3, s.h // 50))))
        return s.ink(s.mask(go, 3), c)
    def screws(s, c=(.35, .33, .30), inset=.09):
        i, r = inset * s.h, max(4, s.h * .022)
        for x in (i, s.w - i):
            for y in (i, s.h - i):
                s.ink(s.mask(lambda d, im: d.ellipse((x - r * 1.5, y - r * 1.5, x + r * 1.5, y + r * 1.5), 150), 3), (.03, .02, .02)); s.ink(s.mask(lambda d, im: d.ellipse((x - r, y - r, x + r, y + r), 255), 1), c); s.ink(s.mask(lambda d, im: d.line((x - r * .7, y - r * .4, x + r * .7, y + r * .4), 255, max(1, int(r / 3)))), (.05, .05, .05))
        return s
    def grime(s, k=.5): s.a *= (1 - k * np.clip(s.n * 1.5 - .45, 0, 1))[..., None]; return s
    def folds(s, nx=2, ny=3):
        x, y = np.meshgrid(np.linspace(0, nx, s.w), np.linspace(0, ny, s.h)); s.a *= (1 + .10 * ((x % 1) - .5) + .08 * ((y % 1) - .5) - .22 * np.exp(-np.minimum(x % 1, 1 - x % 1) * 90) - .18 * np.exp(-np.minimum(y % 1, 1 - y % 1) * 90))[..., None]; return s
    def photo(s, part, box, tone=(1., .93, .8)):
        """A picture of a real body part, rendered earlier, printed as a halftone photograph."""
        x0, y0, x1, y1 = [int(v * (s.w if i % 2 == 0 else s.h)) for i, v in enumerate(box)]; w, h = x1 - x0, y1 - y0
        im = Image.open(PHOTO % part).convert("RGB"); k = max(w / im.width, h / im.height); im = im.resize((int(im.width * k) + 1, int(im.height * k) + 1)); l, t = (im.width - w) // 2, (im.height - h) // 2
        g = np.asarray(im.crop((l, t, l + w, t + h)).convert("L"), "f4") / 255; g = np.clip((g - g.min()) / (np.ptp(g) + 1e-3) * 1.15, 0, 1); yy, xx = np.mgrid[0:h, 0:w]
        dots = (np.sin(xx * 1.1 + yy * 1.1) * np.sin(xx * 1.1 - yy * 1.1)) * .10; s.a[y0:y1, x0:x1] = np.clip(g + dots, .05, .95)[..., None] * rgb(tone); return s
    def save(s):
        a = np.clip(s.a, 0, 1) ** (1 / 1.0); Image.fromarray((a * 255).astype("u1")).save(OUT + s.name + ".jpg", quality=88)
PHOTO = "%s"
S = {}
def sign(f): S[f.__name__] = f; return f
def enamel(n, lines, w=1024, h=384, c=(.06, .16, .27), ink=(.88, .85, .74), rust=.45, f="oswald"):
    b = Board(n, w, h).flat(c, .15).frame(ink, .06, .022, .1, .05)
    for t, size, y in lines: b.text(t, f, size, ink, y, worn=.12, fit=.76)
    b.rust(rust).drips(5, (.22, .09, .03), .45).screws().save()
def painted(n, lines, w=1536, h=300, c=(.22, .05, .05), ink=(.86, .68, .32), f="rye", shadow=(.05, .02, .02), planks=2, fr=True):
    b = Board(n, w, h).wood(c, planks)
    if fr: b.frame(ink, .08, .02, .3)
    for l in lines: b.text(l[0], l[3] if len(l) > 3 else f, l[1], ink, l[2], worn=.22, shadow=shadow, fit=.86)
    b.grime(.45).drips(9).save()
def neon(n, lines, w=1024, h=384, back=(.035, .03, .035), box=None):
    b = Board(n, w, h).flat(back, .5)
    for t, size, y, c, f in lines:
        m = b.mask(lambda d, im: None); fo = None
        k = Board(n, w, h); k.text(t, f, size, (1, 1, 1), y, fit=.88); core = np.clip(k.a[..., 0], 0, 1); im = Image.fromarray((core * 255).astype("u1"))
        for r, g in ((h // 9, .55), (h // 28, .65)): b.a += (np.asarray(im.filter(ImageFilter.GaussianBlur(r)), "f4") / 255 * g)[..., None] * rgb(c)
        b.a = b.a * (1 - core[..., None] * .9) + core[..., None] * (rgb(c) * .55 + .55)
    if box: b.frame(box, .07, .02, 0, .2)
    b.save()
def paper(n, w=640, h=900, c=(.74, .67, .50)): return Board(n, w, h).flat(c, .3)
def poster(b, folds=(2, 3)): b.folds(*folds).grime(.5).drips(6, (.16, .10, .05), .35).save()
INK = (.10, .07, .06); RED = (.55, .07, .06)
def all_signs():
    # shop boards: one job each, no two lettered by the same person
    painted("teeth_lamps", [("Teeth & Lamps", .50, .43), ("BITE ONE, LIGHT THE OTHER", .12, .80, "oswald")], c=(.10, .17, .14))
    painted("laundry", [("SKIN LAUNDRY", .46, .42, "alfa-slab-one"), ("in at nine · out by five · mostly yours", .15, .80, "crimson-text")], c=(.16, .30, .32), ink=(.88, .86, .76), shadow=(.04, .10, .11), planks=1)
    painted("moi", [("Restaurant Moi", .52, .42, "limelight"), ("THE CHEF IS OUR ONLY SUPPLIER", .12, .81, "oswald")], c=(.05, .04, .045), ink=(.80, .62, .30), planks=1)
    painted("pawl", [("PAWL'S", .56, .40, "sancreek"), ("BOUGHT · SOLD · FOUND", .14, .82, "oswald")], c=(.12, .20, .09), ink=(.88, .72, .28))
    enamel("lost_limb", [("LOST LIMB OFFICE", .42, .42), ("PLEASE HOLD YOUR OWN HAND WHILE QUEUEING", .13, .78)], 1536, 300, (.20, .19, .16), (.86, .80, .60), .5)
    enamel("oops", [("Dr. Oops", .50, .42), ("SURGEON · SECOND HANDS", .14, .80)], 1280, 300, (.80, .82, .77), (.10, .26, .24), .55, "crimson-text")
    painted("eels", [("EELS", .74, .50, "alfa-slab-one")], 1280, 300, (.34, .12, .20), (.93, .70, .72), planks=3)
    enamel("returns", [("RETURNS & COMPLAINTS", .40, .42), ("The Collectors · a family business", .15, .78)], 1536, 300, (.07, .07, .09), (.78, .66, .40), .2, "crimson-text")
    painted("eel_warehouse", [("EEL STORAGE No. 2", .44, .42, "alfa-slab-one"), ("(No. 1 GOT OUT)", .16, .81, "special-elite")], c=(.20, .19, .17), ink=(.80, .77, .66), fr=False, planks=3)
    enamel("second_opinions", [("SECOND OPINIONS", .42, .42), ("no, try next door", .16, .79)], 1536, 300, (.72, .74, .62), (.33, .08, .07), .4, "crimson-text")
    painted("noses", [("Used Noses", .50, .42), ("ONE PREVIOUS SNEEZER", .13, .81, "oswald")], c=(.38, .20, .08), ink=(.93, .83, .58))
    painted("any_leg", [("WE BUY ANY LEG", .50, .50, "alfa-slab-one")], c=(.55, .42, .06), ink=(.08, .06, .04), shadow=(.75, .62, .2), planks=1)
    painted("butcher", [("Hogg & Daughter & Hogg", .40, .42), ("FAMILY BUTCHERS. NOT OURS.", .14, .80, "oswald")], c=(.42, .07, .06), ink=(.92, .84, .66))
    painted("hats", [("HATS", .66, .44, "limelight"), ("bring your own head", .15, .85, "crimson-text")], 1280, 300, c=(.14, .10, .22), ink=(.83, .72, .55))
    painted("wigs", [("Second Growth", .50, .42), ("WIGS WITH A PAST", .14, .81, "oswald")], c=(.26, .12, .06), ink=(.86, .74, .50))
    enamel("station", [("MARROW CENTRAL", .42, .42), ("the train is not late, it is digesting", .15, .79)], 1536, 300, (.10, .22, .15), (.90, .86, .70), .35)
    enamel("police", [("POLICE", .56, .48)], 1024, 300, (.05, .09, .22), (.90, .90, .84), .25)
    painted("market_gate", [("THE WET MARKET", .52, .44, "sancreek"), ("SINCE BEFORE THE FLOOR", .13, .83, "oswald")], 2048, 340, (.12, .26, .27), (.92, .72, .34))
    painted("chapel", [("Church of the First Kneecap", .40, .45, "unifrakturcook"), ("all bend here", .16, .82, "crimson-text")], 1536, 300, (.09, .08, .08), (.76, .70, .56), planks=1)
    painted("spa", [("THE GUTTER SPA", .48, .42, "limelight"), ("a bath of something", .15, .81, "crimson-text")], c=(.07, .24, .22), ink=(.86, .80, .62))
    enamel("st_vein", [("VEIN ALLEY", .40, .42), ("carries on regardless", .15, .78)], 1024, 300, (.83, .81, .72), (.07, .10, .17), .42)
    enamel("dock_west", [("ELBOW LANE HALT", .36, .42), ("alight here if you still can", .15, .79)], 1536, 300, (.10, .22, .15), (.90, .86, .70), .35)
    enamel("ticket", [("TICKETS", .30, .28), ("adults: one hair", .15, .54), ("heads: free (hand luggage)", .13, .76)], 768, 512, (.82, .80, .70), (.10, .22, .15), .4)
    enamel("weigh", [("WE PAY BY WEIGHT", .22, .30), ("three small for one large", .16, .55), ("no names, please", .13, .78)], 900, 480, (.83, .81, .74), (.50, .07, .06), .3)
    enamel("spa_rules", [("BATHERS ARE ASKED", .15, .16), ("not to drink the bath", .12, .36), ("not to ask the bath", .12, .52), ("not to answer the bath", .12, .68), ("to keep all limbs inside", .12, .84)], 700, 800, (.78, .82, .76), (.08, .28, .26), .3)
    enamel("now_serving", [("NOW SERVING", .17, .22), ("406", .46, .62)], 700, 512, (.08, .08, .08), (.95, .55, .20), .15)
    # neon
    neon("neon_soup", [("Soup of the Day", .56, .42, (1, .42, .10), "limelight"), ("ask who", .20, .84, (.3, .9, 1), "neonderthaw")], 1400, 380)
    neon("neon_vacancy", [("VACANCY", .62, .5, (1, .12, .2), "bebas-neue")], 900, 260, box=(1, .2, .25)); neon("neon_open", [("OPEN", .66, .5, (.2, 1, .55), "bebas-neue")], 512, 256); neon("neon_ish", [("ish", .8, .5, (1, .4, .75), "neonderthaw")], 400, 256)
    neon("neon_eels", [("eels! eels! eels!", .62, .5, (1, .35, .75), "neonderthaw")], 1100, 260); neon("neon_bar", [("BAR", .72, .5, (1, .65, .15), "monoton")], 640, 300); neon("neon_exit", [("EXIT", .62, .40, (1, .12, .08), "bebas-neue"), ("(in theory)", .2, .85, (1, .2, .1), "oswald")], 512, 300)
    neon("neon_lungciano", [("Lungciano", .60, .40, (1, .5, .2), "limelight"), ("tonight, and most of a band", .20, .84, (1, .8, .5), "oswald")], 1100, 360)
    # street furniture
    for n, t, d in (("st_kneecap", "KNEECAP STREET", "bends in two places"), ("st_elbow", "ELBOW LANE", "formerly Straight Street"), ("st_spleen", "SPLEEN ROW", "nobody is sure what it's for"), ("st_gullet", "GULLET WAY", "one way only"), ("st_marrow", "MARROW SQUARE", "a circle"), ("st_dock", "OLD TOE DOCK", "mind your step")): enamel(n, [(t, .36, .42), (d, .15, .78)], 1024, 300, (.83, .81, .72), (.07, .10, .17), .42)
    enamel("no_parking", [("NO PARKING", .24, .28), ("OF ANY KIND", .16, .50), ("this includes sitting", .12, .74)], 512, 640, (.82, .80, .73), (.60, .08, .06), .5); enamel("cross", [("LOOK LEFT", .22, .30), ("LOOK RIGHT", .22, .54), ("collect eyes", .13, .78)], 640, 512, (.75, .58, .10), (.06, .05, .05), .4)
    enamel("wash_hands", [("WASH YOUR HANDS", .22, .33), ("then return them", .16, .66)], 768, 384, (.80, .84, .82), (.10, .32, .36), .3); enamel("mind_step", [("MIND THE STEP", .24, .36), ("it's been through a lot", .15, .68)], 768, 320, (.80, .62, .12), (.07, .06, .05), .4)
    # brass
    def brass(n, lines, w, h):
        b = Board(n, w, h).flat((.52, .38, .16), .5).frame((.16, .10, .04), .06, .015)
        for t, s_, y, f in lines: b.text(t, f, s_, (.72, .55, .27), y + .008, fit=.74).text(t, f, s_, (.09, .06, .03), y, fit=.74)
        b.grime(.5).screws((.6, .45, .2), .10).save()
    brass("bells", [("KNEECAP STREET 13", .07, .12, "oswald"), ("4  the Leaning Family (lean on bell)", .055, .25, "special-elite"), ("3  Two Mikes  ·  ring twice", .055, .39, "special-elite"), ("2  Y O U", .055, .53, "special-elite"), ("2a  bathroom of 2: Mr. Pettibone", .055, .67, "special-elite"), ("1  landlord. He knows.", .055, .81, "special-elite")], 640, 820)
    brass("rent", [("RENT", .30, .34, "alfa-slab-one"), ("toes only · no socks", .15, .72, "crimson-text")], 512, 256); brass("bathroom", [("Mr. Pettibone", .28, .36, "limelight"), ("TENANT, BATHROOM", .15, .70, "oswald")], 640, 256)
    brass("judge", [("NOBODY IS ABOVE THE LAW", .20, .32, "crimson-text"), ("this step is for the judge", .15, .66, "crimson-text")], 900, 256); brass("exhibit", [("EXHIBIT  A–F", .30, .36, "oswald"), ("please do not hold hands with the evidence", .12, .70, "crimson-text")], 900, 256)
    brass("founders", [("THE HOUSE", .20, .24, "limelight"), ("was built by hand.", .13, .50, "crimson-text"), ("Several are still in the wall.", .13, .70, "crimson-text")], 900, 384)
    # chalk, cardboard, thread
    def chalk(n, rows, w=768, h=1024, ink=(.80, .78, .72)):
        b = Board(n, w, h).flat((.055, .065, .06), .9); b.a += (np.clip(noise(w, h, 60, b.rng) - .55, 0, 1) * .16)[..., None]
        for t, s_, y, st in rows:
            b.text(t, "permanent-marker", s_, st if isinstance(st, tuple) else ink, y, worn=.18, jitter=.03, tilt=b.rng.normal() * .8, fit=.88)
            if st == "x": b.ink(b.mask(lambda d, im: d.line((w * .12, y * h + 8, w * .88, y * h - 12), 230, 9), 1), (.72, .20, .16), .2)
        b.save()
    chalk("menu", [("TODAY", .085, .08, (.9, .6, .25)), ("Terry", .075, .20, "x"), ("Terry's brother", .060, .30, 0), ("shoulder of someone", .055, .40, 0), ("tongue (talks back)", .055, .49, 0), ("the usual", .055, .58, 0), ("(he comes in at six)", .038, .645, 0), ("VEGETARIAN", .060, .76, (.45, .75, .4)), ("we have one. in the fridge.", .044, .84, 0), ("dessert: also Terry", .050, .93, "x")])
    chalk("score", [("days without an", .10, .16, 0), ("incident", .13, .32, 0), ("0", .42, .62, (.9, .55, .2)), ("(it's early)", .08, .90, 0)], 640, 640); chalk("doc_board", [("LEFT", .10, .15, 0), ("other left", .08, .36, 0), ("spare left", .08, .52, 0), ("do NOT mix up", .09, .74, (.9, .35, .3)), ("(mixed up)", .06, .89, 0)], 700, 700)
    def card(n, rows, w=900, h=560):
        b = Board(n, w, h).flat((.44, .31, .18), .25); b.a *= (1 + .06 * np.sin(np.arange(w) * .55))[None, :, None]
        for t, s_, y, st in rows:
            b.text(t, "permanent-marker", s_, (.06, .05, .06), y, jitter=.05, tilt=b.rng.normal() * 1.6, fit=.9)
            if st: b.ink(b.mask(lambda d, im: [d.line((w * .10, y * h + k, w * .90, y * h - k * 2), 235, 10) for k in (-14, 0, 13)]), (.06, .05, .06))
        b.grime(.4).drips(4).save()
    card("nigel", [("STOLEN GOODS", .20, .20, 1), ("NOT A SHOP", .21, .47, 0), ("(sorry)", .16, .72, 0), ("don't tell anyone", .09, .90, 0)]); card("free", [("FREE TO GOOD HOME", .16, .35, 0), ("left foot. bites.", .14, .66, 0)], 800, 460)
    b = Board("stitch", 800, 640).flat((.76, .70, .56), .15); yy, xx = np.mgrid[0:640, 0:800]; k = Board("stitch", 800, 640)
    k.text("Please don't", "crimson-text", .13, (1, 1, 1), .33).text("name the food", "crimson-text", .13, (1, 1, 1), .52).text("~ it makes them stay ~", "crimson-text", .06, (1, 1, 1), .73); m = np.asarray(Image.fromarray((k.a[..., 0] * 255).clip(0, 255).astype("u1")).resize((160, 128), Image.BOX).resize((800, 640), Image.NEAREST), "f4") / 255
    x = ((np.abs((xx % 5) - (yy % 5)) < 1.6) | (np.abs((xx % 5) + (yy % 5) - 4) < 1.6)); b.ink((m > .42) * x * 1., (.50, .07, .10)); edge = (np.minimum(np.minimum(xx, 799 - xx), np.minimum(yy, 639 - yy)) // 20 == 2) & (((xx // 20 + yy // 20) % 2) == 0); b.ink(edge * x * 1., (.12, .30, .22)); b.grime(.35).save()
    # posters. The city talks to itself on its walls.
    b = paper("p_lost"); b.text("LOST", "alfa-slab-one", .15, RED, .10).photo("severed_leg", (.14, .20, .86, .62)); [b.text(t, "special-elite", z, INK, y, fit=.86) for t, z, y in (("Left leg. Answers to Keith.", .036, .68), ("Last seen running.", .034, .74), ("We are not angry, Keith.", .034, .80), ("REWARD: his shoe", .040, .89))]; poster(b)
    b = paper("p_wanted", c=(.66, .56, .38)); b.text("WANTED", "sancreek", .13, INK, .10, fit=.86).photo("hand", (.18, .19, .82, .66)); [b.text(t, f, z, INK, y, fit=.86) for t, f, z, y in (("FOR WAVING", "rye", .05, .72), ("with intent", "crimson-text", .04, .78), ("If seen, do not shake.", "special-elite", .036, .88))]; poster(b)
    b = paper("p_lungciano", c=(.42, .07, .07)); b.frame((.86, .66, .32), .03, .008).photo("lungs", (.16, .22, .84, .68), (1, .72, .45)); [b.text(t, f, z, (.90, .72, .38), y, fit=.86) for t, f, z, y in (("LUNGCIANO", "limelight", .11, .12), ("A voice. Nothing else.", "crimson-text", .045, .75), ("Tonight at the House", "limelight", .045, .84), ("bring a hanky, he hasn't got a nose", "crimson-text", .032, .91))]; poster(b)
    b = paper("p_survey", c=(.80, .78, .72)); [b.text(t, f, z, c, y, fit=.84) for t, f, z, y, c in (("HOW DID WE DO?", "alfa-slab-one", .075, .12, (.08, .08, .11)), ("We took something of yours.", "crimson-text", .044, .24, INK), ("Tell us about it.", "crimson-text", .044, .30, INK), ("O  painless", "special-elite", .042, .44, INK), ("O  very painless", "special-elite", .042, .52, INK), ("X  I miss it", "special-elite", .042, .60, RED), ("The Collectors", "limelight", .060, .80, (.08, .08, .11)), ("already in your home", "crimson-text", .036, .87, INK))]; poster(b)
    b = paper("p_eel", c=(.78, .52, .56)); [b.text(t, f, z, c, y, fit=.88) for t, f, z, y, c in (("MOIRA'S", "alfa-slab-one", .08, .12, INK), ("EELS", "alfa-slab-one", .30, .34, RED), ("They're long.", "rye", .06, .62, INK), ("What more do you want.", "rye", .045, .72, INK), ("Corner of Kneecap St.", "special-elite", .036, .88, INK))]; poster(b)
    b = paper("p_room", c=(.70, .72, .60)); [b.text(t, "special-elite", z, INK, y, fit=.86) for t, z, y in (("ROOM TO LET", .075, .10), ("Share with a quiet torso.", .044, .24), ("Own entrance.", .044, .33), ("(It is a hatch.)", .038, .39), ("No pets, no necks.", .044, .50), ("Rent: two toes monthly,", .044, .62), ("first and last in advance.", .044, .69), ("Ask for the Landlord.", .044, .84))]; poster(b)
    b = paper("p_vote", c=(.62, .60, .50)); b.photo("skull", (.18, .20, .82, .62)); [b.text(t, f, z, c, y, fit=.88) for t, f, z, y, c in (("RE-ELECT", "bebas-neue", .13, .10, RED), ("THE MAYOR", "bebas-neue", .13, .70, INK), ("Still mostly here.", "crimson-text", .055, .82, INK), ("paid for in kidneys", "crimson-text", .034, .91, INK))]; poster(b)
    b = paper("p_tuesday", c=(.10, .12, .19)); [b.text(t, f, z, (.78, .74, .60), y, fit=.86) for t, f, z, y in (("Is it", "crimson-text", .08, .20), ("Tuesday?", "limelight", .14, .36), ("If you had to think about it,", "crimson-text", .042, .58), ("talk to someone.", "crimson-text", .042, .64), ("Marrow Board of Health", "oswald", .032, .86), ("(it's the board; he's quite nice)", "crimson-text", .030, .91))]; poster(b)
    b = paper("paper_news", 900, 640, (.70, .66, .55)); b.text("The Marrow Bone", "unifrakturcook", .15, INK, .11, fit=.9); b.ink(b.mask(lambda d, im: [d.rectangle((40, 640 * .20, 860, 640 * .205), 255)] + [d.rectangle((c0, 280 + i * 13, c0 + int(b.rng.integers(150, 185)), 284 + i * 13), 150) for c0 in (40, 670) for i in range(26)]), INK); b.text("RAIN AGAIN", "alfa-slab-one", .10, INK, .29, fit=.9).photo("ear", (.27, .42, .72, .90)); b.folds(2, 2).grime(.4).save()
    b = Board("label_tag", 700, 340).flat((.78, .68, .46), .2); b.frame((.45, .10, .09), .06, .012).text("PROPERTY OF THE HOUSE", "oswald", .085, (.45, .10, .09), .15, x=.55); b.grime(.35).save()
    st = Board("crate_returns", 900, 560).wood((.36, .25, .13), 4); st.text("RETURNS", "alfa-slab-one", .26, INK, .36, worn=.35).text("THIS SIDE SCREAMS", "alfa-slab-one", .11, INK, .72, worn=.35); st.grime(.5).save()
if __name__ == "__main__":
    PHOTO = sys.argv[1] + "/%s.png"; all_signs()
