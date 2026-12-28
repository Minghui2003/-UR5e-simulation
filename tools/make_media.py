"""README media in the project's style (light card, coral pink, Inter Display).

usage: python tools/make_media.py ROBOT_GREEN.png STILLS_DIR FRAMES_DIR OUT_DIR [what ...]
  ROBOT_GREEN.png  studio render of the UR5e on a green screen (2560 x 1440, pose and camera below)
  STILLS_DIR       film-crew stills (2560 x 1440 PNG, names s01_... as in docs/media)
  FRAMES_DIR       film-crew video frames fNNNNN.jpg (1280 x 720, one every 0.125 s of simulation)
  what             any of: banner bento system steps loops film (default: all)
"""
import os
import subprocess
import sys

import numpy as np
from PIL import Image, ImageDraw, ImageFilter, ImageFont

ROBOT, STILLS, FRAMES, OUT = sys.argv[1:5]
WHAT = sys.argv[5:] or ['banner', 'bento', 'system', 'steps', 'loops', 'film']
os.makedirs(OUT, exist_ok=True)

INK, MUTED, LINE = (17, 17, 20), (108, 111, 120), (222, 223, 228)
BG, CARD, WHITE = (244, 244, 246), (255, 255, 255), (255, 255, 255)
PINK, PINK2, PALE = (255, 93, 122), (255, 145, 163), (255, 226, 231)
F = '/usr/share/fonts/opentype/inter/'


def font(w, s):
    return ImageFont.truetype(F + {'b': 'InterDisplay-Bold.otf', 's': 'InterDisplay-SemiBold.otf',
                                   'm': 'InterDisplay-Medium.otf', 'r': 'InterDisplay-Regular.otf',
                                   'l': 'InterDisplay-Light.otf', 'x': 'InterDisplay-ExtraBold.otf'}[w], s)


def shadow_card(im, box, r, fill, blur=22, alpha=34):
    sh = Image.new('RGBA', im.size, (0, 0, 0, 0))
    ImageDraw.Draw(sh).rounded_rectangle((box[0], box[1] + blur // 2, box[2], box[3] + blur // 2), r, fill=(30, 10, 20, alpha))
    im.alpha_composite(sh.filter(ImageFilter.GaussianBlur(blur)))
    ImageDraw.Draw(im).rounded_rectangle(box, r, fill=fill)


def paste_round(im, tile, xy, r):
    m = Image.new('L', tile.size, 0)
    ImageDraw.Draw(m).rounded_rectangle((0, 0, tile.size[0] - 1, tile.size[1] - 1), r, fill=255)
    im.paste(tile, xy, m)


def cover(img, w, h, fx=0.5, fy=0.5):
    """Scale and crop img to w x h; fx, fy choose which part stays (0..1)."""
    s = max(w / img.width, h / img.height)
    img = img.resize((round(img.width * s), round(img.height * s)), Image.LANCZOS)
    x0, y0 = round((img.width - w) * fx), round((img.height - h) * fy)
    return img.crop((x0, y0, x0 + w, y0 + h))


def still(name):
    return Image.open(os.path.join(STILLS, name + '.png')).convert('RGB')


def save(im, name, q=92):
    p = os.path.join(OUT, name)
    im.convert('RGB').save(p, quality=q, optimize=True)
    print('wrote', p, im.size)


# ---------------------------------------------------------------------------------------------
# Joint positions of the studio pose, projected into the render (UR5e PROTO anchors, base yaw 180)
def ax(v, t):
    v = np.array(v, float) / np.linalg.norm(v)
    K = np.array([[0, -v[2], v[1]], [v[2], 0, -v[0]], [-v[1], v[0], 0]])
    return np.eye(3) + np.sin(t) * K + (1 - np.cos(t)) * K @ K


def joint_pixels():
    Ry = ax([0, 1, 0], np.pi / 2)
    chain = [([0, 0, 1], [0, 0, 0.163], np.eye(3)), ([0, 1, 0], [0, 0.138, 0], Ry), ([0, 1, 0], [0, -0.131, 0.425], np.eye(3)),
             ([0, 1, 0], [0, 0, 0.392], Ry), ([0, 0, 1], [0, 0.127, 0], np.eye(3)), ([0, 1, 0], [0, 0, 0.1], np.eye(3))]
    q = np.radians([-163.8, -78.4, 72.5, -68.3, -63.7, -122.5])
    T, Wr = np.eye(4), ax([0, 0, 1], np.pi)
    pts = []
    for i, (a, p, R) in enumerate(chain):
        pts.append(Wr @ (T[:3, :3] @ np.array(p) + T[:3, 3]))
        A = np.eye(4); A[:3, :3] = ax(a, q[i]) @ R; A[:3, 3] = p
        T = T @ A
    pad = Wr @ (T[:3, :3] @ np.array([0, 0.2, 0]) + T[:3, 3])        # flange + toolSlot + pad
    pts.append(pad)
    P, L = np.array([3.0845058, -1.8697527, 1.0784821]), np.array([0.2, 0.15, 0.33])
    f = (L - P) / np.linalg.norm(L - P); r = np.cross(f, [0, 0, 1]); r /= np.linalg.norm(r); u = np.cross(r, f)
    fl = 1280 / np.tan(0.21)
    return [(1280 + fl * ((X - P) @ r) / ((X - P) @ f), 720 - fl * ((X - P) @ u) / ((X - P) @ f)) for X in pts]


def robot_cutout():
    src = np.asarray(Image.open(ROBOT).convert('RGB')).astype(np.float32)
    r, g, b = src[..., 0], src[..., 1], src[..., 2]
    d = g - np.maximum(r, b)
    alpha = np.clip((150.0 - d) / 115.0, 0, 1)
    g2 = np.where(d > 0, np.maximum(r, b) + 0.15 * d * alpha, g)
    rgb = np.stack([r, np.minimum(g, g2), b], -1)
    cut = Image.fromarray(np.dstack([rgb, alpha * 255]).astype(np.uint8), 'RGBA')
    box = cut.getbbox()
    return cut.crop(box), box


# ---------------------------------------------------------------------------------------------
def banner():
    W, H = 2400, 1240
    im = Image.new('RGBA', (W, H), BG + (255,))
    # the "sun": a soft pink disc with rings, behind the robot
    cx, cy, R = 1520, 600, 430
    sun = Image.new('RGBA', (W, H), (0, 0, 0, 0))
    yy, xx = np.mgrid[0:H, 0:W]
    dist = np.hypot(xx - cx, yy - cy)
    t = np.clip((yy - (cy - R)) / (2 * R), 0, 1)[..., None]
    col = (np.array(PINK2) * (1 - t) + np.array(PINK) * t)
    a = np.clip((R - dist) * 1.5, 0, 255)
    sun = Image.fromarray(np.dstack([col, a]).astype(np.uint8), 'RGBA')
    glow = Image.fromarray(np.dstack([np.broadcast_to(np.array(PINK, float), (H, W, 3)),
                                      np.clip(60 * np.exp(-((dist - R) / 160) ** 2), 0, 60) * (dist > R)]).astype(np.uint8), 'RGBA')
    im.alpha_composite(glow); im.alpha_composite(sun)
    dr = ImageDraw.Draw(im)
    for k, rr in enumerate([R + 60, R + 130]):
        dr.ellipse((cx - rr, cy - rr, cx + rr, cy + rr), outline=(255, 93, 122, 60 - 25 * k), width=2)
    # faint horizon lines through the disc, like a solar module's busbars
    for k in range(7):
        y = cy + R * 0.25 + k * 46
        hw = np.sqrt(max(R ** 2 - (y - cy) ** 2, 0))
        dr.line((cx - hw, y, cx + hw, y), fill=(255, 255, 255, 70), width=3 + k)

    # robot
    cut, box = robot_cutout()
    s = 860 / cut.height
    cut = cut.resize((round(cut.width * s), round(cut.height * s)), Image.LANCZOS)
    rx, ry = 1130, H - 170 - cut.height
    sh = Image.new('RGBA', (W, H), (0, 0, 0, 0))
    bc = rx + int(cut.width * 0.30)
    ImageDraw.Draw(sh).ellipse((bc - 210, H - 215, bc + 210, H - 150), fill=(80, 20, 40, 120))
    im.alpha_composite(sh.filter(ImageFilter.GaussianBlur(18)))
    im.alpha_composite(cut, (rx, ry))
    to_px = lambda p: (rx + (p[0] - box[0]) * s, ry + (p[1] - box[1]) * s)

    # callouts: dot on the joint, thin leader, label card
    dr = ImageDraw.Draw(im)
    pts = [to_px(p) for p in joint_pixels()]
    labels = [('J1', 'Base'), ('J2', 'Shoulder'), ('J3', 'Elbow'), ('J4', 'Wrist 1'), ('J5', 'Wrist 2'), ('J6', 'Wrist 3'),
              ('', 'Vacuum pad + cell')]
    offs = [(-200, 120), (240, 70), (-230, -50), (-60, -110), (90, -140), (120, 50), (50, 150)]
    for (px, py), (j, name), (ox, oy) in zip(pts, labels, offs):
        lx, ly = px + ox, py + oy
        dr.line((px, py, lx, ly), fill=INK, width=3)
        dr.ellipse((px - 11, py - 11, px + 11, py + 11), fill=WHITE, outline=INK, width=4)
        fj, fn = font('b', 26), font('m', 26)
        wj = dr.textlength(j, font=fj) + (14 if j else 0)
        wn = dr.textlength(name, font=fn)
        bw = wj + wn + 40
        x0 = lx - bw if ox < 0 else lx
        dr.rounded_rectangle((x0, ly - 26, x0 + bw, ly + 26), 26, fill=WHITE)
        if j:
            dr.text((x0 + 20, ly - 16), j, font=fj, fill=PINK)
        dr.text((x0 + 20 + wj, ly - 16), name, font=fn, fill=INK)

    # headline
    dr.ellipse((110, 142, 132, 164), fill=PINK)
    dr.text((150, 134), 'KKMM4843 Manufacturing Automation  \u00b7  Group 9', font=font('m', 30), fill=MUTED)
    for i, (t, c) in enumerate([('Solar cell', INK), ('layup by a', INK), ('6-axis cobot', PINK)]):
        dr.text((104, 220 + i * 136), t, font=font('s', 132), fill=c)
    dr.text((110, 660), 'A UR5e lays half-cut solar cells on\nmodule glass, moved by D-H kinematics\nwe derived and coded in MATLAB.',
            font=font('r', 34), fill=MUTED, spacing=14)

    # meta row
    dr.line((110, H - 230, 1130, H - 230), fill=LINE, width=2)
    meta = [('Robot', 'UR5e, 6-DOF'), ('Simulation', 'Webots R2025a'), ('Kinematics + control', 'MATLAB'), ('Result', '6 / 6 cells, 7.52 s each')]
    for i, (k, v) in enumerate(meta):
        x, y = 110 + (i % 2) * 520, H - 200 + (i // 2) * 92
        dr.text((x, y), k, font=font('r', 26), fill=MUTED)
        dr.text((x, y + 32), v, font=font('s', 34), fill=INK)
    save(im, 'banner.jpg', 94)


# ---------------------------------------------------------------------------------------------
def photo_tile(img, w, h, fx=0.5, fy=0.5, dark=0.78):
    t = cover(img, w, h, fx, fy).convert('RGBA')
    g = np.zeros((h, w, 4), np.uint8)
    ramp = np.clip((np.linspace(0, 1, h) - 0.35) / 0.65, 0, 1) ** 1.4
    g[..., 3] = (ramp * 255 * dark)[:, None]
    g[..., :3] = (12, 10, 14)
    t.alpha_composite(Image.fromarray(g, 'RGBA'))
    return t


def big_number(dr, x, y, value, unit, label, sub, col=WHITE, subcol=(225, 225, 230), size=150):
    fv, fu = font('s', size), font('m', int(size * 0.36))
    dr.text((x, y), value, font=fv, fill=col)
    w = dr.textlength(value, font=fv)
    if unit:
        dr.text((x + w + 12, y + size * 0.58), unit, font=fu, fill=col)
    dr.text((x + 4, y + size * 1.12), label, font=font('s', 36), fill=col)
    dr.text((x + 4, y + size * 1.12 + 48), sub, font=font('r', 28), fill=subcol)


def bento():
    W, H, g, r = 2400, 1120, 28, 40
    im = Image.new('RGBA', (W, H), BG + (255,))
    A = (0, 0, 860, H)
    col = [(A[2] + g, (W - A[2] - 2 * g) // 2), (A[2] + g + (W - A[2] - 2 * g) // 2 + g, (W - A[2] - 2 * g) // 2)]
    hh = (H - g) // 2
    # A: finished module
    t = photo_tile(still('s11_top_six'), 860, H, 0.42, 0.5)
    paste_round(im, t, (0, 0), r)
    dr = ImageDraw.Draw(im)
    big_number(dr, 56, H - 400, '6/6', '', 'cells laid, 2 \u00d7 3, 2 mm gaps', 'Every experiment, every run', size=210)
    # B: pink solid, cycle time
    x, w = col[0]
    tile = Image.new('RGBA', (w, hh)); td = np.zeros((hh, w, 4), np.uint8)
    tt = np.linspace(0, 1, w)[None, :, None] * 0.5 + np.linspace(0, 1, hh)[:, None, None] * 0.5
    td[..., :3] = (np.array(PINK) * (1 - tt) + np.array(PINK2) * tt); td[..., 3] = 255
    paste_round(im, Image.fromarray(td, 'RGBA'), (x, 0), r)
    dr = ImageDraw.Draw(im)
    big_number(dr, x + 50, 110, '7.52', 's', 'per cell, target 8 s', 'MATLAB predicted 7.37 s', col=WHITE, subcol=(255, 236, 240))
    # C: accuracy
    x, w = col[1]
    paste_round(im, photo_tile(still('s01_macro_pick'), w, hh, 0.5, 0.55), (x, 0), r)
    dr = ImageDraw.Draw(im)
    big_number(dr, x + 50, hh - 300, '0.005', 'mm', 'largest placement error', '100\u00d7 inside the 0.5 mm target')
    # D: closed loop
    x, w = col[0]
    paste_round(im, photo_tile(still('s05_place_close'), w, hh, 0.5, 0.6), (x, hh + g), r)
    dr = ImageDraw.Draw(im)
    big_number(dr, x + 50, 2 * hh + g - 300, '0.11', '\u00b0', 'Webots vs MATLAB joints', 'At every place pose')
    # E: collisions
    x, w = col[1]
    paste_round(im, photo_tile(still('s09_overview'), w, hh, 0.5, 0.5), (x, hh + g), r)
    dr = ImageDraw.Draw(im)
    big_number(dr, x + 50, 2 * hh + g - 300, '0', '', 'collisions, whole run', 'Start-up included, checked every step')
    save(im, 'results.jpg', 92)


# ---------------------------------------------------------------------------------------------
def system():
    W, H = 2400, 1100
    im = Image.new('RGBA', (W, H), BG + (255,))
    dr = ImageDraw.Draw(im)
    dr.text((80, 60), 'Written in MATLAB', font=font('m', 30), fill=MUTED)
    steps = [('Station table', 'ur5e_params.m: D-H, layout, speeds'), ('Kinematics', 'FK, 8-solution IK, pad-down IK'),
             ('Motion plan', 'plan_cycle.m: quintic joint + straight moves'), ('Joint angles', 'One plan, used twice')]
    ys = [130, 360, 590, 820]
    for i, ((t, s), y) in enumerate(zip(steps, ys)):
        last = i == 3
        shadow_card(im, (80, y, 760, y + 170), 34, PINK + (255,) if last else CARD + (255,), blur=16, alpha=26)
        dr = ImageDraw.Draw(im)
        dr.text((124, y + 34), t, font=font('s', 46), fill=WHITE if last else INK)
        dr.text((124, y + 100), s, font=font('r', 28), fill=(255, 236, 240) if last else MUTED)
        if i < 3:
            dr.line((420, y + 170, 420, y + 230), fill=PINK, width=5)
    # two outputs
    cards = [(130, 'MATLAB prediction', 'predict_layup.m, before any run', Image.open(os.path.join(OUT, 'chart_joints.png')).convert('RGB'), (0.5, 0.45)),
             (590, 'Webots station', 'run_layup.m moves the arm every 16 ms', still('s08_front_medium'), (0.5, 0.5))]
    for y, t, s, img, (fx, fy) in cards:
        x0, w, h = 1000, 820, 400
        if t.startswith('MATLAB'):
            tile = cover(img, w, h, fx, fy).convert('RGBA')
            g = np.zeros((h, w, 4), np.uint8); g[..., :3] = 255
            g[..., 3] = (np.clip((np.linspace(0, 1, h) - 0.45) / 0.55, 0, 1) * 245)[:, None]
            tile.alpha_composite(Image.fromarray(g, 'RGBA'))
            tc, sc = INK, MUTED
        else:
            tile = photo_tile(img, w, h, fx, fy); tc, sc = WHITE, (225, 225, 230)
        shadow_card(im, (x0, y, x0 + w, y + h), 36, CARD + (255,), blur=18, alpha=30)
        paste_round(im, tile, (x0, y), 36)
        dr = ImageDraw.Draw(im)
        dr.text((x0 + 40, y + h - 120), t, font=font('s', 44), fill=tc)
        dr.text((x0 + 40, y + h - 62), s, font=font('r', 28), fill=sc)
        # connector from the pink card
        sx, sy, ex, ey = 760, 905, x0, y + h / 2
        pts = [(sx + (ex - sx) * k / 60 + 0, sy + (ey - sy) * (3 * (k / 60) ** 2 - 2 * (k / 60) ** 3)) for k in range(61)]
        dr.line(pts, fill=PINK, width=5, joint='curve')
        dr.ellipse((ex - 9, ey - 9, ex + 9, ey + 9), fill=PINK)
        # result to the right
        dr.line((x0 + w, ey, 2010, ey), fill=PINK, width=5)
        dr.ellipse((2001, ey - 12, 2025, ey + 12), fill=PINK)
    for y, v, l in [(130 + 120, '7.37', 'predicted cycle'), (590 + 120, '7.52', 'measured cycle')]:
        dr.text((2050, y), v, font=font('s', 120), fill=INK)
        dr.text((2050 + dr.textlength(v, font=font('s', 120)) + 10, y + 64), 's', font=font('m', 48), fill=INK)
        dr.text((2054, y + 140), l, font=font('r', 30), fill=MUTED)
    dr.line((2050, 535, 2330, 535), fill=LINE, width=2)
    dr.text((2050, 552), '0.15 s apart', font=font('s', 32), fill=PINK)
    dr.text((2050, 596), 'settling before vacuum on/off', font=font('r', 24), fill=MUTED)
    dr.line((2050, 640, 2330, 640), fill=LINE, width=2)
    save(im, 'system.jpg', 92)


# ---------------------------------------------------------------------------------------------
STEPS = [('s03_tester_outlet', 'step1_feed.jpg'), ('s02_photo_eye', 'step2_detect.jpg'), ('s01_macro_pick', 'step3_pick.jpg'),
         ('s04_swing', 'step4_turn.jpg'), ('s05_place_close', 'step5_place.jpg'), ('s12_module_rollers', 'step6_transfer.jpg')]


def steps():
    for i, (src, name) in enumerate(STEPS):
        im = cover(still(src), 1280, 720).convert('RGBA')
        d = ImageDraw.Draw(im)
        d.rounded_rectangle((28, 28, 148, 98), 35, fill=WHITE)
        d.ellipse((44, 47, 76, 79), fill=PINK)
        d.text((88, 40), '%02d' % (i + 1), font=font('s', 36), fill=INK)
        save(im, name, 90)
    for src in ['s09_overview', 's10_line_from_tester', 's13_back_view', 's08_front_medium', 's07_top_three']:
        save(cover(still(src), 1280, 720), 'station_' + src.split('_', 1)[1] + '.jpg', 90)
    save(cover(still('s11_top_six'), 1280, 720, 0.5, 0.45), 'station_last_cell.jpg', 90)
    top = 'calculations/2_post_simulation/E2_medium/04_glass_top_view.png'      # laptop run, finished module
    if os.path.exists(top):
        save(cover(Image.open(top).convert('RGB'), 1280, 720, 0.45, 0.5), 'station_finished.jpg', 90)


# ---------------------------------------------------------------------------------------------
def frame(k):
    return Image.open(os.path.join(FRAMES, 'f%05d.jpg' % k)).convert('RGB')


def webp_loop(ks, name, width=720, fps=10):
    tmp = os.path.join(OUT, '_loop')
    os.makedirs(tmp, exist_ok=True)
    for i, k in enumerate(ks):
        frame(k).save(os.path.join(tmp, '%04d.png' % i))
    subprocess.run(['ffmpeg', '-loglevel', 'error', '-y', '-framerate', str(fps), '-i', os.path.join(tmp, '%04d.png'),
                    '-vf', 'scale=%d:-1:flags=lanczos' % width, '-c:v', 'libwebp_anim', '-quality', '72', '-loop', '0',
                    os.path.join(OUT, name)], check=True)
    for f in os.listdir(tmp):
        os.remove(os.path.join(tmp, f))
    os.rmdir(tmp)
    print('wrote', name, os.path.getsize(os.path.join(OUT, name)) // 1024, 'KB')


def loops():
    webp_loop(range(78, 116), 'loop_pick.webp')
    webp_loop(range(148, 180), 'loop_place.webp')
    webp_loop(range(196, 240), 'loop_top.webp')


# ---------------------------------------------------------------------------------------------
SHOTS = [(0, 24, 'Station 3: cell tester, conveyor, UR5e, layup table, stringer'), (24, 56, 'A tested cell leaves the tester on the belt'),
         (56, 116, 'Pick: the pad lands on the cell, vacuum on'), (116, 148, 'The photo-eye stops the next cell for the robot'),
         (148, 180, 'Place: straight down, zero speed at contact'), (180, 240, 'From above: the 2 \u00d7 3 module fills up'),
         (240, 266, 'Six joints, one quintic profile per move'), (336, 368, 'Each cell is turned 90\u00b0 minus its incoming twist'),
         (368, 428, '6 cells in 53 s, no collision'), (428, 549, 'The finished glass rolls on to the stringer')]


def card(lines, stats=None):
    im = Image.new('RGBA', (1280, 720), BG + (255,))
    d = ImageDraw.Draw(im)
    R, cx, cy = 300, 1010, 360
    d.ellipse((cx - R, cy - R, cx + R, cy + R), fill=PINK2)
    d.ellipse((cx - R + 40, cy - R + 40, cx + R - 40, cy + R - 40), fill=PINK)
    for k in range(6):
        y = cy + 60 + k * 34
        hw = (max((R - 40) ** 2 - (y - cy) ** 2, 0)) ** 0.5
        d.line((cx - hw, y, cx + hw, y), fill=(255, 190, 200), width=3 + k)
    d.ellipse((80, 92, 96, 108), fill=PINK)
    d.text((108, 84), 'KKMM4843  \u00b7  Group 9', font=font('m', 22), fill=MUTED)
    y = 200
    for t, w, s, c in lines:
        if w == 'r':
            y += 18
        d.text((80, y), t, font=font(w, s), fill=c); y += s + 14
    if stats:
        for i, (v, l) in enumerate(stats):
            x = 80 + i * 250
            d.text((x, 500), v, font=font('s', 46), fill=INK)
            d.text((x + 2, 560), l, font=font('r', 20), fill=MUTED)
    return im.convert('RGB')


def caption(img, text, k, n):
    im = img.convert('RGBA')
    d = ImageDraw.Draw(im)
    f1, f2 = font('m', 26), font('s', 22)
    tag = '%02d / %02d' % (k, n)
    w = d.textlength(text, font=f1) + d.textlength(tag, font=f2) + 110
    d.rounded_rectangle((40, 640, 40 + w, 692), 26, fill=(255, 255, 255, 236))
    d.text((64, 653), tag, font=f2, fill=PINK)
    d.text((64 + d.textlength(tag, font=f2) + 22, 650), text, font=f1, fill=INK)
    return im.convert('RGB')


def film():
    seq = os.path.join(OUT, '_seq')
    os.makedirs(seq, exist_ok=True)
    frames = []
    intro = card([('Solar cell layup', 's', 76, INK), ('by a 6-axis cobot', 's', 76, PINK),
                  ('UR5e  \u00b7  Webots R2025a  \u00b7  MATLAB', 'r', 26, MUTED)])
    outro = card([('6 cells laid.', 's', 76, INK), ('Zero collisions.', 's', 76, PINK)],
                 [('7.52 s', 'cycle per cell'), ('0.005 mm', 'max error'), ('0.11\u00b0', 'vs MATLAB')])
    frames += [intro] * 40
    shots = [(a, b, t) for a, b, t in SHOTS]
    first = caption(frame(shots[0][0]), shots[0][2], 1, len(shots))
    frames += [Image.blend(intro, first, (i + 1) / 10) for i in range(10)]
    for n, (a, b, t) in enumerate(shots):
        frames += [caption(frame(k), t, n + 1, len(shots)) for k in range(a, b)]
    frames += [Image.blend(frames[-1], outro, (i + 1) / 10) for i in range(10)]
    frames += [outro] * 55
    for i, im in enumerate(frames):
        im.save(os.path.join(seq, '%05d.jpg' % i), quality=93)
    mp4, prev = os.path.join(OUT, 'film.mp4'), os.path.join(OUT, 'film_preview.webp')
    subprocess.run(['ffmpeg', '-loglevel', 'error', '-y', '-framerate', '25', '-i', os.path.join(seq, '%05d.jpg'), '-c:v', 'libx264',
                    '-preset', 'slow', '-crf', '20', '-pix_fmt', 'yuv420p', '-movflags', '+faststart', mp4], check=True)
    subprocess.run(['ffmpeg', '-loglevel', 'error', '-y', '-i', mp4, '-vf', 'fps=10,scale=800:-1:flags=lanczos',
                    '-c:v', 'libwebp_anim', '-quality', '62', '-loop', '0', prev], check=True)
    for f in os.listdir(seq):
        os.remove(os.path.join(seq, f))
    os.rmdir(seq)
    print('wrote film', len(frames), 'frames;', os.path.getsize(mp4) // 1024, 'KB mp4,', os.path.getsize(prev) // 1024, 'KB webp')


for w in WHAT:
    globals()[w]()
