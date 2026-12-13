"""Hokage Budget bot avatar: a wallet wearing a ninja headband, a tenge coin and a rising bar chart. Our own drawing."""

import math
import random
import sys

from PIL import Image, ImageDraw, ImageFilter, ImageFont

K = 4
W = 640 * K


def s(v):
    return int(round(v * K))


rad = Image.radial_gradient("L").resize((W, W))
img = Image.composite(Image.new("RGB", (W, W), (232, 84, 20)), Image.new("RGB", (W, W), (255, 168, 40)), rad)
d = ImageDraw.Draw(img, "RGBA")
cx, cy = 320, 330
for i in range(28):
    a0 = 2 * math.pi * i / 28
    a1 = a0 + 2 * math.pi / 28 * 0.45
    d.polygon([(s(cx), s(cy)), (s(cx + 700 * math.cos(a0)), s(cy + 700 * math.sin(a0))), (s(cx + 700 * math.cos(a1)), s(cy + 700 * math.sin(a1)))], fill=(255, 220, 120, 45))


def shuriken(x, y, r, rot, col=(52, 58, 72, 255)):
    pts = []
    for k in range(8):
        ang = rot + k * math.pi / 4
        rr = r if k % 2 == 0 else r * 0.32
        pts.append((s(x + rr * math.cos(ang)), s(y + rr * math.sin(ang))))
    d.polygon(pts, fill=col)
    d.ellipse([s(x - r * 0.12), s(y - r * 0.12), s(x + r * 0.12), s(y + r * 0.12)], fill=(255, 190, 80, 255))


random.seed(4)
for x, y, r in [(80, 100, 20), (570, 520, 20), (70, 470, 17), (300, 60, 13), (590, 300, 13)]:
    shuriken(x, y, r, random.uniform(0, math.pi))

sh = Image.new("RGBA", (W, W), (0, 0, 0, 0))
ImageDraw.Draw(sh).ellipse([s(120), s(545), s(470), s(590)], fill=(110, 30, 0, 110))
sh = sh.filter(ImageFilter.GaussianBlur(s(12)))
img.paste(sh, (0, 0), sh)
d = ImageDraw.Draw(img, "RGBA")

navy, navy_dark, steel = (36, 44, 70), (24, 30, 52), (52, 62, 92)
green = (60, 200, 110)

# bar chart behind the wallet (rising)
for k, h in enumerate([90, 150, 215]):
    x = 400 + k * 52
    d.rounded_rectangle([s(x), s(330 - h), s(x + 38), s(340)], radius=s(8), fill=(255, 250, 242))
d.line([(s(404), s(250)), (s(455), s(195)), (s(510), s(130))], fill=green, width=s(10), joint="curve")
d.polygon([(s(525), s(112)), (s(492), s(122)), (s(516), s(146))], fill=green)

# wallet
x0, y0, x1, y1 = 120, 255, 480, 545
d.rounded_rectangle([s(x0 + 8), s(y0 + 10), s(x1 + 8), s(y1 + 10)], radius=s(34), fill=(190, 70, 20, 120))
d.rounded_rectangle([s(x0), s(y0), s(x1), s(y1)], radius=s(34), fill=navy)
d.rounded_rectangle([s(x0 + 14), s(y0 + 14), s(x1 - 14), s(y0 + 30)], radius=s(8), fill=steel)
# clasp tab on the right
d.rounded_rectangle([s(370), s(370), s(x1 + 20), s(450)], radius=s(22), fill=navy_dark)
d.ellipse([s(395), s(392), s(431), s(428)], fill=(232, 238, 244))

# headband across the wallet with tails flying left
d.polygon([(s(x0 + 6), s(300)), (s(x0 - 95), s(262)), (s(x0 - 105), s(293)), (s(x0 + 4), s(330))], fill=navy_dark)
d.polygon([(s(x0 + 6), s(322)), (s(x0 - 80), s(342)), (s(x0 - 72), s(370)), (s(x0 + 6), s(350))], fill=(18, 24, 44))
px0, px1, py0, py1 = 175, 335, 292, 356
d.rounded_rectangle([s(px0), s(py0), s(px1), s(py1)], radius=s(10), fill=(196, 204, 214))
d.rounded_rectangle([s(px0 + 5), s(py0 + 5), s(px1 - 5), s(py0 + 17)], radius=s(6), fill=(232, 238, 244))
for bx in (px0 + 14, px1 - 14):
    for by in (py0 + 14, py1 - 14):
        d.ellipse([s(bx - 5), s(by - 5), s(bx + 5), s(by + 5)], fill=(140, 150, 162))
shuriken(255, 324, 21, math.pi / 8, col=(92, 102, 116, 255))

# tenge coin peeking out of the wallet
ccx, ccy, cr = 250, 455, 62
d.ellipse([s(ccx - cr), s(ccy - cr), s(ccx + cr), s(ccy + cr)], fill=(255, 196, 60))
d.ellipse([s(ccx - cr + 10), s(ccy - cr + 10), s(ccx + cr - 10), s(ccy + cr - 10)], outline=(214, 140, 20), width=s(5))
# ₸ drawn as shapes: two bars on top, a stem
bar = (150, 90, 10)
d.rounded_rectangle([s(ccx - 30), s(ccy - 30), s(ccx + 30), s(ccy - 20)], radius=s(4), fill=bar)
d.rounded_rectangle([s(ccx - 30), s(ccy - 12), s(ccx + 30), s(ccy - 2)], radius=s(4), fill=bar)
d.rounded_rectangle([s(ccx - 5), s(ccy - 12), s(ccx + 5), s(ccy + 34)], radius=s(4), fill=bar)

out = img.resize((640, 640), Image.LANCZOS)
out.save(sys.argv[1] if len(sys.argv) > 1 else "bot_avatar.png")
