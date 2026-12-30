"""Usage: python backdrop.py LOGO.png OUT.png   Puts the logo on a dark, grimy preview background."""
import sys
import numpy as np
from PIL import Image, ImageFilter
logo = Image.open(sys.argv[1]).convert("RGBA")
w, h = logo.size
y, x = np.mgrid[0:h, 0:w]
v = np.clip(1.15 - np.hypot((x - w * .5) / w, (y - h * .45) / h) * 1.25, 0, 1)[..., None]
rng = np.random.default_rng(1)
g = np.asarray(Image.fromarray((rng.random((h // 60, w // 60)) * 255).astype(np.uint8)).resize((w, h), Image.BICUBIC)) / 255
bg = np.array([30, 38, 42]) * v * (.75 + .5 * g[..., None]) + rng.normal(0, 1.6, (h, w, 1))
bg = Image.fromarray(np.clip(bg, 0, 255).astype(np.uint8)).convert("RGBA")
sh = Image.new("RGBA", (w, h), (0, 0, 0, 0))
sh.paste((0, 0, 0, 190), (w // 110, w // 70), logo.split()[3])
bg.alpha_composite(sh.filter(ImageFilter.GaussianBlur(w // 90)))
bg.alpha_composite(logo)
bg.convert("RGB").save(sys.argv[2])
