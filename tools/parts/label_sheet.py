"""Adds names under a contact sheet. Usage: python label_sheet.py SHEET.png OUT COLUMNS name ..."""
import os
import sys
from PIL import Image, ImageDraw, ImageFont
im = Image.open(sys.argv[1]).convert("RGB")
cols, names = int(sys.argv[3]), [os.path.basename(n).split("@")[0].replace(".glb", "") for n in sys.argv[4:]]
t = im.width // cols
f = ImageFont.truetype(os.path.join(os.path.dirname(os.path.abspath(__file__)), "../../assets/fonts/modak/Modak-Regular.ttf"), max(t // 13, 11))
d = ImageDraw.Draw(im)
for i, n in enumerate(names):
    d.text((i % cols * t + t // 2, i // cols * t + t - t // 20), n.replace("_", " "), font=f, fill=(240, 150, 160), anchor="mm", stroke_width=max(t // 100, 2), stroke_fill=(20, 22, 26))
im.save(sys.argv[2], quality=88)
