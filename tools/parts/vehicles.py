"""The car: a heavy old saloon you can see out of. Front is -Y, driver on the left (x > 0)."""
from kit import *

WHEEL_Y, WHEEL_X, WHEEL_R = 1.32, .74, .335


def hull(p):
    q = np.abs(p[..., 0])
    s = np.stack([q, p[..., 1], p[..., 2]], -1)
    low = rbox(s, (0, 0, .60), (.80, 2.08, .27), .20)
    nose = rbox(s, (0, -1.30, .82), (.50, .78, .16), .15)
    tail = rbox(s, (0, 1.42, .82), (.56, .60, .13), .12)
    slope = 1 - np.clip((p[..., 2] - .85) / .62, 0, 1) * .20
    cab = rbox(np.stack([q / slope, (p[..., 1] - .16) / (1 - np.clip((p[..., 2] - .85) / .62, 0, 1) * .24), p[..., 2]], -1), (0, 0, 1.12), (.74, 1.02, .38), .16)
    wings = np.minimum(ell(s, (.70, -1.30, .62), (.22, .74, .34)), ell(s, (.72, 1.30, .62), (.19, .70, .34)))
    d = smin(smin(smin(low, nose, .10), tail, .10), smin(cab, wings, .06), .07)
    return d


def openings(p):
    q = np.abs(p[..., 0])
    s = np.stack([q, p[..., 1], p[..., 2]], -1)
    side = np.minimum(rbox(s, (.75, -.20, 1.19), (.30, .33, .165), .07), rbox(s, (.75, .58, 1.19), (.30, .32, .165), .07))
    front = rbox(s, (0, -.85, 1.19), (.55, .36, .17), .08)
    back = rbox(s, (0, 1.16, 1.20), (.48, .36, .14), .08)
    return np.minimum(np.minimum(side, front), back)


def body(p):
    d = hull(p)
    d = smax(d, -openings(p), .012)
    room = rbox(p, (0, .16, .92), (.67, .93, .50), .12)
    d = np.maximum(d, -np.maximum(room, d * 0 + hull(p) + .062))
    q = np.abs(p[..., 0])
    for y in (-WHEEL_Y, WHEEL_Y):
        arch = np.maximum(np.sqrt((p[..., 1] - y) ** 2 + (p[..., 2] - .335) ** 2) - .415, .50 - q)
        d = smax(d, -arch, .015)
    seam = np.minimum(np.minimum(np.abs(p[..., 1] + .60), np.abs(p[..., 1] - .19)), np.abs(p[..., 1] - .95))
    line = np.where((p[..., 2] > .42) & (p[..., 2] < 1.05) & (q > .6), np.clip(.016 - seam, 0, .016), 0)
    dents = N(p, 2.6, 4) * .010 + np.clip(N(p, 5, 9) - .45, 0, 1) * -.03
    return d + line - dents * .8


def rust(v):
    base = A(.17, .29, .27)
    n = N(v, 7, 2) + N(v, 22, 5) * .5
    low = np.clip((.62 - v[:, 2]) / .30, 0, 1)
    c = np.tile(base, (len(v), 1)) * (1 + N(v, 3, 1)[:, None] * .14)
    r = np.clip((n + low * .9 - .55) * 4, 0, 1)
    c = mix(c, A(.22, .085, .035) * 1.0, r)
    c = mix(c, A(.36, .17, .07), np.clip((N(v, 60, 7) - .1) * 3, 0, 1) * r)
    inside = np.clip((-(hull(v)) - .030) * 80, 0, 1)
    c = mix(c, A(.115, .075, .05), inside)
    odd = ((v[:, 0] > .70) & (v[:, 1] > .20) & (v[:, 1] < .94) & (v[:, 2] < 1.02)).astype(float)      # one door is from another car
    return mix(c, A(.42, .12, .10) * (1 + N(v, 9, 3)[:, None] * .2), odd * (1 - inside) * (1 - r * .7))


def car():
    L = {}
    L["body"] = (mesh(body, (-1.0, -2.22, .18), (1.0, 2.22, 1.62), .017, 22000), rust, .34)

    def chrome(p):
        s = np.stack([np.abs(p[..., 0]), p[..., 1], p[..., 2]], -1)
        d = np.minimum(rbox(s, (0, -2.12, .47), (.84, .06, .075), .05), rbox(s, (0, 2.12, .47), (.84, .06, .075), .05))
        d = np.minimum(d, rbox(s, (0, -2.06, .72), (.42, .045, .125), .04) * 1.0)
        d = np.maximum(d, -rbox(s, (0, -2.12, .72), (.38, .05, .095), .02))
        for y in (-WHEEL_Y * 0 - .30, .52):
            d = np.minimum(d, cone(s, (.835, y, .93), (.835, y + .13, .93), .012, .012))
        ring = np.sqrt((s[..., 0] - .62) ** 2 + (s[..., 2] - .74) ** 2)
        return np.minimum(d, np.maximum(np.abs(ring - .115) - .014, np.abs(s[..., 1] + 2.00) - .07))
    L["chrome"] = (mesh(chrome, (-.95, -2.22, .36), (.95, 2.22, 1.0), .013, 6000), lambda v: mix(np.tile(A(.62, .61, .58), (len(v), 1)), A(.25, .12, .06), np.clip((N(v, 16, 3) - .28) * 5, 0, 1)), .18)

    def teeth(p):                                                     # the grille came from somebody
        d = np.full(p.shape[:-1], 9.0)
        for i in range(9):
            x = -.32 + i * .08
            d = np.minimum(d, rbox(p, (x, -2.105, .765 + .004 * np.sin(i * 4)), (.034, .022, .046), .02))
            d = np.minimum(d, rbox(p, (x + .01, -2.105, .672 + .004 * np.sin(i * 3)), (.031, .022, .042), .02))
        return d
    L["teeth"] = (mesh(teeth, (-.45, -2.17, .60), (.45, -2.03, .84), .007, 5000), lambda v: mix(np.tile(A(.80, .73, .55), (len(v), 1)), A(.42, .27, .10), np.clip(N(v, 30, 1) * 2, 0, 1) * .6), .3)

    def lamps(p):
        s = np.stack([np.abs(p[..., 0]), p[..., 1], p[..., 2]], -1)
        return ell(s, (.62, -2.02, .74), (.105, .055, .105))
    L["lamps"] = (mesh(lamps, (-.75, -2.12, .60), (.75, -1.94, .88), .010, 1600), flat([.95, .88, .68]), .1)

    def tails(p):
        s = np.stack([np.abs(p[..., 0]), p[..., 1], p[..., 2]], -1)
        return ell(s, (.70, 2.05, .74), (.055, .05, .10))
    L["tails"] = (mesh(tails, (-.80, 1.96, .60), (.80, 2.14, .88), .010, 1000), flat([.55, .02, .02]), .15)

    def seats(p):
        s = np.stack([np.abs(p[..., 0]), p[..., 1], p[..., 2]], -1)
        d = rbox(s, (.36, .10, .50), (.27, .27, .09), .07)
        d = smin(d, rbox(s, (.36, .40, .80), (.26, .075, .30), .07), .05)
        d = np.minimum(d, rbox(s, (0, .86, .50), (.62, .16, .09), .07))
        d = np.minimum(d, rbox(s, (0, -.62, .84), (.64, .16, .085), .06))      # dashboard
        return d + N(p, 9, 2) * .006
    L["seats"] = (mesh(seats, (-.72, -.85, .36), (.72, 1.08, 1.16), .017, 6000), lambda v: mix(np.tile(A(.23, .11, .07), (len(v), 1)), A(.09, .045, .03), np.clip(N(v, 11, 6) * 2.2, 0, 1)), .5)
    return L


def wheel():
    def tyre(p):
        r = np.sqrt(p[..., 1] ** 2 + p[..., 2] ** 2)
        d = rbox(np.stack([p[..., 0], r - .265], -1), (0, 0), (.085, .07), .045)
        a = np.arctan2(p[..., 2], p[..., 1])
        return d + np.where(r > .31, .005 * (np.sin(a * 40 + np.sign(p[..., 0]) * 1.2) > .2), 0)

    def hub(p):
        r = np.sqrt(p[..., 1] ** 2 + p[..., 2] ** 2)
        a = np.arctan2(p[..., 2], p[..., 1])
        dish = np.maximum(r - .20, np.abs(p[..., 0]) - .045 - .02 * np.cos(r * 16))
        for k in range(5):
            b = k * 2 * np.pi / 5
            dish = np.minimum(dish, ell(p, (.075, np.cos(b) * .085, np.sin(b) * .085), (.02, .016, .016)))
        return np.maximum(dish, -(np.hypot(r - .15, 0) - .018 + .02 * (np.sin(a * 5) < 0)))
    lo, hi = (-.12, -.36, -.36), (.12, .36, .36)
    return dict(tyre=(mesh(tyre, lo, hi, .0095, 2600), flat([.028, .027, .028]), .85), hub=(mesh(hub, lo, hi, .008, 1800), lambda v: mix(np.tile(A(.52, .50, .46), (len(v), 1)), A(.27, .12, .05), np.clip(N(v, 24, 1) * 2.5, 0, 1)), .35))


VEHICLES = dict(car=(car, 0), car_wheel=(wheel, 0))
