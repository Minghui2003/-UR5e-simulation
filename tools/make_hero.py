"""Compose the README hero image from a green-screen studio render of the UR5e.

usage: python tools/make_hero.py ROBOT_GREEN.png THUMB.png OUT.png
ROBOT_GREEN.png: Webots studio render on a pure green background (tests/webots_bridge, studio).
THUMB.png      : a real simulation still for the "live simulation" card.
Design: light card (product-page style), coral-pink accent, Inter Display type.
"""
import sys

import numpy as np
from PIL import Image, ImageDraw, ImageFilter, ImageFont

ROBOT, THUMB, OUT = sys.argv[1:4]
W, H = 2400, 1350
INK, MUTED, CARD, OUTER = (17, 17, 20), (108, 111, 120), (244, 244, 246), (229, 230, 234)
PINK, PINK2, WHITE = (255, 93, 122), (255, 145, 163), (255, 255, 255)
F = '/usr/share/fonts/opentype/inter/'


def font(w, s):
    return ImageFont.truetype(F + {'b': 'InterDisplay-Bold.otf', 's': 'InterDisplay-SemiBold.otf',
                                   'm': 'InterDisplay-Medium.otf', 'r': 'InterDisplay-Regular.otf',
                                   'l': 'InterDisplay-Light.otf', 'x': 'InterDisplay-ExtraBold.otf'}[w], s)


def rrect(im, box, r, fill, shadow=0):
    if shadow:
        sh = Image.new('RGBA', im.size, (0, 0, 0, 0))
        ImageDraw.Draw(sh).rounded_rectangle([box[0], box[1] + shadow // 2, box[2], box[3] + shadow // 2], r, fill=(0, 0, 0, 40))
        im.alpha_composite(sh.filter(ImageFilter.GaussianBlur(shadow)))
    ImageDraw.Draw(im).rounded_rectangle(box, r, fill=fill)


# ---- robot cut-out from the green screen ---------------------------------------------------
src = np.asarray(Image.open(ROBOT).convert('RGB')).astype(np.float32)
r, g, b = src[..., 0], src[..., 1], src[..., 2]
d = g - np.maximum(r, b)                                  # "greenness"
alpha = np.clip((150.0 - d) / (150.0 - 35.0), 0, 1)
g2 = np.where(d > 0, np.maximum(r, b) + 0.15 * d * alpha, g)   # remove green spill on edges
rgb = np.stack([r, np.minimum(g, g2), b], -1)
cut = Image.fromarray(np.dstack([rgb, alpha * 255]).astype(np.uint8), 'RGBA')
cut = cut.crop(cut.getbbox())
scale = 1180 / cut.height
cut = cut.resize((int(cut.width * scale), int(cut.height * scale)), Image.LANCZOS)

# ---- canvas -----------------------------------------------------------------------------
im = Image.new('RGBA', (W, H), OUTER + (255,))
rrect(im, (36, 36, W - 36, H - 36), 64, CARD + (255,), shadow=30)
dr = ImageDraw.Draw(im)

# nav
dr.rounded_rectangle((100, 92, 160, 152), 18, fill=PINK)
dr.ellipse((116, 108, 144, 136), outline=WHITE, width=5)
dr.line((130, 98, 130, 104), fill=WHITE, width=4)
dr.text((180, 101), 'Station 3', font=font('b', 38), fill=INK)
for i, t in enumerate(['Kinematics', 'Simulation', 'Results', 'Run it']):
    dr.text((760 + i * 210, 108), t, font=font('m', 28), fill=INK)
pill = (1730, 88, 2300, 156)
dr.rounded_rectangle(pill, 34, fill=WHITE)
dr.text((1764, 107), 'Webots R2025a  \u00b7  MATLAB', font=font('m', 28), fill=INK)
dr.ellipse((2232, 94, 2290, 152), fill=INK)
dr.polygon([(2252, 108), (2276, 123), (2252, 138)], fill=WHITE)

# headline (left column)
dr.text((100, 215), 'Precision solar', font=font('s', 112), fill=INK)
dr.text((100, 342), 'cell layup', font=font('s', 112), fill=INK)
x0 = 100 + dr.textlength('cell layup', font=font('s', 112)) + 34
dr.ellipse((x0, 362, x0 + 92, 454), fill=WHITE, outline=(228, 228, 232), width=2)
cx, cy = x0 + 46, 408                                      # sun icon (solar)
dr.ellipse((cx - 16, cy - 16, cx + 16, cy + 16), fill=(255, 190, 0))
for k in range(8):
    a = k * np.pi / 4
    dr.line((cx + 23 * np.cos(a), cy + 23 * np.sin(a), cx + 32 * np.cos(a), cy + 32 * np.sin(a)), fill=(255, 190, 0), width=5)
x1 = x0 + 64
dr.ellipse((x1, 362, x1 + 92, 454), fill=INK)               # bolt icon (speed)
dr.polygon([(x1 + 52, 376), (x1 + 31, 414), (x1 + 48, 414), (x1 + 39, 442), (x1 + 63, 401), (x1 + 46, 401), (x1 + 56, 376)], fill=PINK)
for i, line in enumerate(['A UR5e cobot lays half-cut solar cells on module', 'glass, driven by our own D-H maths in MATLAB.']):
    dr.text((104, 488 + i * 42), line, font=font('r', 30), fill=MUTED)

# pink panel behind the robot (right), with a giant faint model name
panel = (860, 300, W - 100, H - 100)
pm = Image.new('RGBA', (W, H), (0, 0, 0, 0))
gw, gh = panel[2] - panel[0], panel[3] - panel[1]
gd = np.zeros((gh, gw, 4), np.uint8)
tt = (np.linspace(0, 1, gw)[None, :, None] * 0.6 + np.linspace(0, 1, gh)[:, None, None] * 0.4)
gd[..., :3] = (np.array(PINK) * (1 - tt) + np.array(PINK2) * tt).astype(np.uint8)
gd[..., 3] = 255
grad = Image.fromarray(gd, 'RGBA')
mask = Image.new('L', grad.size, 0)
ImageDraw.Draw(mask).rounded_rectangle((0, 0, gw, gh), 64, fill=255)
pm.paste(grad, panel[:2], mask)
im.alpha_composite(pm)
big = Image.new('RGBA', (W, H), (0, 0, 0, 0))
ImageDraw.Draw(big).text((930, 560), 'UR5e', font=font('x', 560), fill=(255, 255, 255, 64))
bm = Image.new('L', (W, H), 0)
ImageDraw.Draw(bm).rounded_rectangle(panel, 64, fill=255)
big.putalpha(Image.fromarray(np.minimum(np.asarray(big)[..., 3], np.asarray(bm))))
im.alpha_composite(big)

# robot + soft contact shadow; the arm breaks out of the panel top
scale2 = 1010 / cut.height
cut2 = cut.resize((int(cut.width * scale2), int(cut.height * scale2)), Image.LANCZOS)
bx, by = 1000, H - 150 - cut2.height
base_c = bx + int(cut2.width * 0.30)
sh = Image.new('RGBA', (W, H), (0, 0, 0, 0))
ImageDraw.Draw(sh).ellipse((base_c - 210, H - 200, base_c + 210, H - 140), fill=(90, 10, 35, 130))
im.alpha_composite(sh.filter(ImageFilter.GaussianBlur(16)))
im.alpha_composite(cut2, (bx, by))
dr = ImageDraw.Draw(im)

# chip on the panel: team and course
chip = (panel[0] + 40, panel[3] - 104, panel[0] + 470, panel[3] - 40)
dr.rounded_rectangle(chip, 32, fill=(255, 255, 255, 235))
dr.text((chip[0] + 30, chip[1] + 16), 'KKMM4843  \u00b7  Group 1  \u00b7  UKM', font=font('m', 26), fill=INK)

# model card (left)
rrect(im, (100, 630, 780, 905), 40, WHITE + (255,), shadow=18)
dr = ImageDraw.Draw(im)
dr.text((140, 650), 'UR5e', font=font('s', 88), fill=INK)
dr.text((144, 755), '6-DOF collaborative arm  \u00b7  5 kg  \u00b7  850 mm', font=font('m', 26), fill=MUTED)
for i, line in enumerate(['Picks each cell from the belt, turns it 90\u00b0,', 'lays a 2 \u00d7 3 module with 2 mm gaps.']):
    dr.text((144, 803 + i * 38), line, font=font('r', 26), fill=INK)
dr.ellipse((680, 660, 750, 730), fill=PINK)
dr.line((698, 695, 728, 695), fill=WHITE, width=6)
dr.polygon([(720, 682), (736, 695), (720, 708)], fill=WHITE)

# stats (2 x 2, left)
stats = [('7.52 s', 'cycle per cell'), ('0.005 mm', 'max placement error'), ('0', 'collisions'), ('6 / 6', 'cells placed')]
for i, (v, l) in enumerate(stats):
    x = 100 + (i % 2) * 350
    y = 935 + (i // 2) * 160
    rrect(im, (x, y, x + 330, y + 145), 30, WHITE + (255,), shadow=12)
    dr = ImageDraw.Draw(im)
    dr.ellipse((x + 26, y + 26, x + 50, y + 50), fill=PINK)
    dr.text((x + 66, y + 18), l, font=font('r', 24), fill=MUTED)
    dr.text((x + 26, y + 64), v, font=font('b', 50), fill=INK)

# live simulation thumbnail card, pinned to the panel corner
th = Image.open(THUMB).convert('RGB')
tw, thh = 250, 150
th = th.resize((tw, int(th.height * tw / th.width)), Image.LANCZOS)
th = th.crop((0, (th.height - thh) // 2, tw, (th.height - thh) // 2 + thh))
cx0, cy0 = panel[2] - 560, panel[3] - 190
rrect(im, (cx0, cy0, cx0 + 520, cy0 + 150), 30, WHITE + (255,), shadow=14)
tm = Image.new('L', th.size, 0)
ImageDraw.Draw(tm).rounded_rectangle((0, 0, tw, thh), 28, fill=255)
im.paste(th, (cx0, cy0), tm)
dr = ImageDraw.Draw(im)
dr.text((cx0 + 274, cy0 + 26), 'Live simulation', font=font('s', 30), fill=INK)
dr.text((cx0 + 274, cy0 + 70), 'Real Webots run', font=font('r', 24), fill=MUTED)
dr.ellipse((cx0 + 276, cy0 + 112, cx0 + 290, cy0 + 126), fill=(30, 190, 110))
dr.text((cx0 + 300, cy0 + 105), 'All checks PASS', font=font('m', 22), fill=(30, 150, 90))

im.convert('RGB').save(OUT, quality=95)
print('hero written', OUT, im.size)
