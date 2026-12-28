"""README media in the project's style (light card, coral pink, Inter Display).

usage: python tools/make_media.py ROBOT_GREEN.png STILLS_DIR FRAMES_DIR RESULTS_CSV SEGMENTS_CSV OUT_DIR [what ...]
  ROBOT_GREEN.png  studio render of the UR5e on a green screen (2560 x 1440, pose and camera below)
  STILLS_DIR       film-crew stills (2560 x 1440 PNG, names s01_... as in docs/media)
  FRAMES_DIR       film-crew video frames fNNNNN.jpg (1280 x 720, one every 0.125 s of simulation)
  RESULTS_CSV      results.csv of the filmed run (per cell)
  SEGMENTS_CSV     label,type,dur of one cycle, from plan_cycle.m
  what             any of: banner ledger dial strip gauges station film multiview moments (default: all)
  MV_DIR (env)     multi-camera output: cam0..cam5/fNNNNN.jpg and stills/<moment>_<cam>.jpg
"""
import csv
import os
import subprocess
import sys

import numpy as np
from PIL import Image, ImageDraw, ImageFilter, ImageFont

ROBOT, STILLS, FRAMES, RESULTS, SEGMENTS, OUT = sys.argv[1:7]
WHAT = sys.argv[7:] or ['banner', 'ledger', 'dial', 'strip', 'gauges', 'station', 'film', 'multiview', 'moments']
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

    # sun rays = the six joint angles of the pose shown; ray length grows with |q|
    q = [-163.8, -78.4, 72.5, -68.3, -63.7, -122.5]
    SS = 2
    rays = Image.new('RGBA', (W * SS, H * SS), (0, 0, 0, 0))
    rd = ImageDraw.Draw(rays)
    ends = []
    for k, qk in enumerate(q):
        ang = np.radians(6 + k * 10)
        r0, L = R + 34, 50 + 120 * abs(qk) / 180
        for j in range(40):                                   # tapered stroke
            f0, f1 = j / 40, (j + 1) / 40
            wdt = (16 - 11 * f0) * SS
            p0 = (cx + (r0 + L * f0) * np.cos(ang), cy + (r0 + L * f0) * np.sin(ang))
            p1 = (cx + (r0 + L * f1) * np.cos(ang), cy + (r0 + L * f1) * np.sin(ang))
            rd.line((p0[0] * SS, p0[1] * SS, p1[0] * SS, p1[1] * SS), fill=PINK + (255,), width=int(wdt))
        ex, ey = cx + (r0 + L) * np.cos(ang), cy + (r0 + L) * np.sin(ang)
        rd.ellipse(((ex - 9) * SS, (ey - 9) * SS, (ex + 9) * SS, (ey + 9) * SS), fill=PINK + (255,))
        ends.append((ex, ey, k, qk))
    im.alpha_composite(rays.resize((W, H), Image.LANCZOS))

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
    dr = ImageDraw.Draw(im)
    for ex, ey, k, qk in ends:
        t1, t2 = 'q%d' % (k + 1), '%+.1f\u00b0' % qk
        f1, f2 = font('b', 26), font('s', 28)
        w = dr.textlength(t1, font=f1) + dr.textlength(t2, font=f2) + 54
        x0, y0 = ex + 18, ey - 24
        dr.rounded_rectangle((x0, y0, x0 + w, y0 + 48), 24, fill=WHITE)
        dr.text((x0 + 18, y0 + 9), t1, font=f1, fill=PINK)
        dr.text((x0 + 30 + dr.textlength(t1, font=f1), y0 + 7), t2, font=f2, fill=INK)
    note = 'Sun rays: the six joint angles of this pose'
    dr.ellipse((W - 130 - dr.textlength(note, font=font('r', 26)) - 34, H - 84, W - 130 - dr.textlength(note, font=font("r", 26)) - 14, H - 64), fill=PINK)
    dr.text((W - 130 - dr.textlength(note, font=font("r", 26)), H - 94), note, font=font('r', 26), fill=MUTED)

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
def rows(path):
    return list(csv.DictReader(open(path)))


def solar_cell(w, h, chamfer=True):
    """A half-cut mono cell seen from above: navy gradient, fingers, two busbars, cut corners on one side."""
    yy, xx = np.mgrid[0:h, 0:w]
    t = (xx / w * 0.35 + yy / h * 0.65)[..., None]
    rgb = np.array([22, 38, 74]) * (1 - t) + np.array([38, 66, 118]) * t
    sheen = np.exp(-((xx - w * 0.75) ** 2 + (yy - h * 0.2) ** 2) / (2 * (w * 0.55) ** 2))[..., None]
    rgb = rgb + 38 * sheen
    im = Image.fromarray(np.clip(rgb, 0, 255).astype(np.uint8), 'RGB').convert('RGBA')
    d = ImageDraw.Draw(im)
    for y in range(10, h, 12):
        d.line((6, y, w - 6, y), fill=(120, 140, 175, 90), width=1)
    for x in (w * 0.3, w * 0.7):
        d.line((x, 0, x, h), fill=(205, 210, 220, 255), width=max(3, w // 60))
    m = Image.new('L', (w, h), 0)
    c = int(w * 0.14) if chamfer else 0
    ImageDraw.Draw(m).polygon([(0, 0), (w - c, 0), (w, c), (w, h), (0, h)] if chamfer else [(0, 0), (w, 0), (w, h), (0, h)], fill=255)
    im.putalpha(m)
    return im


def ledger():
    """Results as the module itself: the six measured cells in their real 2 x 3 layout, plus the nameplate."""
    R = rows(RESULTS)
    W, H = 2400, 1260
    im = Image.new('RGBA', (W, H), BG + (255,))
    dr = ImageDraw.Draw(im)
    # glass sheet with a soft shadow
    gx0, gy0, gx1, gy1 = 90, 90, 1370, 1170
    shadow_card(im, (gx0, gy0, gx1, gy1), 26, (220, 232, 234, 255), blur=28, alpha=40)
    dr = ImageDraw.Draw(im)
    dr.rounded_rectangle((gx0 + 10, gy0 + 10, gx1 - 10, gy1 - 10), 20, outline=(196, 212, 215), width=2)
    cw, ch, gap = 360, 470, 22
    ox = (gx0 + gx1 - (3 * cw + 2 * gap)) // 2
    oy = (gy0 + gy1 - (2 * ch + gap)) // 2
    for r in R:
        i, rr, cc = int(r['cell']), int(r['row']), int(r['col'])
        x, y = ox + (cc - 1) * (cw + gap), oy + (rr - 1) * (ch + gap)
        cell = solar_cell(cw, ch)
        im.alpha_composite(cell, (x, y))
        d = ImageDraw.Draw(im)
        d.rectangle((x + 22, y + 22, x + 52, y + 52), fill=(255, 205, 40))          # orientation mark
        d.text((x + 24, y + 70), '%02d' % i, font=font('s', 120), fill=WHITE)
        # data plate on the cell
        px0, py0 = x + 18, y + ch - 210
        d.rounded_rectangle((px0, py0, x + cw - 18, y + ch - 18), 20, fill=(255, 255, 255, 236))
        vals = [('cycle', '%.2f s' % float(r['cycle_s'])), ('error', '%.3f mm' % float(r['pos_err_mm'])),
                ('twist in', '%+.1f\u00b0' % float(r['twist_deg']))]
        for k, (kk, vv) in enumerate(vals):
            yy = py0 + 18 + k * 58
            d.text((px0 + 22, yy + 6), kk, font=font('r', 24), fill=MUTED)
            d.text((x + cw - 40 - d.textlength(vv, font=font('s', 32)), yy), vv, font=font('s', 32), fill=INK)
        if i == 1:
            d.text((px0 + 22, py0 - 40), 'incl. first feed', font=font('r', 22), fill=(190, 200, 222))
    dr = ImageDraw.Draw(im)
    dr.text((gx0 + 6, gy1 + 22), 'Top view of the glass after the run. Each cell carries its own measured numbers.',
            font=font('r', 26), fill=MUTED)

    # nameplate, like the label on the back of a module
    nx0, ny0, nx1, ny1 = 1470, 90, 2310, 1170
    shadow_card(im, (nx0, ny0, nx1, ny1), 30, CARD + (255,), blur=24, alpha=34)
    dr = ImageDraw.Draw(im)
    dr.rounded_rectangle((nx0, ny0, nx1, ny0 + 150), 30, fill=PINK)
    dr.rectangle((nx0, ny0 + 110, nx1, ny0 + 150), fill=PINK)
    dr.text((nx0 + 50, ny0 + 34), 'STATION 3  \u00b7  LAYUP REPORT', font=font('b', 34), fill=WHITE)
    dr.text((nx0 + 50, ny0 + 88), 'Webots R2025a run, experiment E2_medium, seed 1', font=font('r', 24), fill=(255, 236, 240))
    cyc = [float(r['cycle_s']) for r in R[1:]]
    spec = [('Robot', 'UR5e, 6-DOF'), ('Cells laid', '%d / %d' % (len(R), len(R))),
            ('Mean cycle, cells 2-6', '%.2f s' % (sum(cyc) / len(cyc))), ('Takt', '8.00 s'),
            ('Max position error', '%.3f mm' % max(float(r['pos_err_mm']) for r in R)),
            ('Max angle error', '%.3f\u00b0' % max(float(r['ang_err_deg']) for r in R)),
            ('Webots vs MATLAB joints', '\u2264 0.11\u00b0'), ('Collisions', '0')]
    for k, (kk, vv) in enumerate(spec):
        y = ny0 + 190 + k * 78
        dr.text((nx0 + 50, y), kk, font=font('r', 30), fill=MUTED)
        dr.text((nx1 - 50 - dr.textlength(vv, font=font('s', 36)), y - 4), vv, font=font('s', 36), fill=INK)
        dr.line((nx0 + 50, y + 58, nx1 - 50, y + 58), fill=LINE, width=2)
    # PASS stamp and a run barcode
    sy = ny1 - 150
    dr.rounded_rectangle((nx0 + 50, sy, nx0 + 300, sy + 110), 24, outline=(30, 170, 100), width=5)
    dr.text((nx0 + 82, sy + 18), 'PASS', font=font('b', 64), fill=(30, 170, 100))
    rng = np.random.default_rng(3)
    x = nx0 + 360
    while x < nx1 - 60:
        w = int(rng.integers(2, 8))
        dr.rectangle((x, sy + 6, x + w, sy + 86), fill=INK)
        x += w + int(rng.integers(3, 9))
    dr.text((nx0 + 360, sy + 90), 'S3-E2M-0001', font=font('m', 20), fill=MUTED)
    save(im, 'module_report.jpg', 93)


def dial():
    """One cycle as a sundial: eight arcs sized by their planned time, inside the 8 s takt ring."""
    seg = rows(SEGMENTS)
    total = sum(float(x['dur']) for x in seg)
    W, H = 2400, 1300
    S = 2                                                     # supersample for smooth arcs
    im = Image.new('RGBA', (W * S, H * S), BG + (255,))
    d = ImageDraw.Draw(im)
    cx, cy = 1560 * S, 650 * S
    R1, R0 = 470 * S, 330 * S                                 # segment ring
    T1, T0 = 540 * S, 515 * S                                 # takt ring
    col = {'joint': PINK, 'linear': INK, 'dwell': (255, 176, 32)}
    meas = 7.52
    # takt ring: grey 8 s, pink up to the measured cycle
    d.ellipse((cx - T1, cy - T1, cx + T1, cy + T1), fill=LINE)
    d.pieslice((cx - T1, cy - T1, cx + T1, cy + T1), -90, -90 + 360 * meas / 8.0, fill=PINK2)
    d.ellipse((cx - T0, cy - T0, cx + T0, cy + T0), fill=BG)
    # segments; the dial is scaled to the takt so every arc is true to time
    a0 = -90.0
    mids = []
    for x in seg:
        sweep = 360 * float(x['dur']) / 8.0
        d.pieslice((cx - R1, cy - R1, cx + R1, cy + R1), a0, a0 + sweep, fill=col[x['type']])
        d.pieslice((cx - R1, cy - R1, cx + R1, cy + R1), a0 + sweep - 0.6, a0 + sweep, fill=BG)
        mids.append((a0 + sweep / 2, x))
        a0 += sweep
    d.ellipse((cx - R0, cy - R0, cx + R0, cy + R0), fill=CARD)
    # minute-style ticks every 0.5 s on the takt ring
    for k in range(17):
        ang = np.radians(-90 + 360 * k * 0.5 / 8.0)
        r_in = T1 + (14 if k % 2 else 4) * S
        d.line((cx + r_in * np.cos(ang), cy + r_in * np.sin(ang), cx + (T1 + 34 * S) * np.cos(ang), cy + (T1 + 34 * S) * np.sin(ang)),
               fill=INK if k % 2 == 0 else MUTED, width=(4 if k % 2 == 0 else 2) * S)
        if k % 2 == 0:
            tx, ty = cx + (T1 + 70 * S) * np.cos(ang), cy + (T1 + 70 * S) * np.sin(ang)
            t = '%d s' % (k // 2)
            f = font('m', 26 * S)
            d.text((tx - d.textlength(t, font=f) / 2, ty - 16 * S), t, font=f, fill=MUTED)
    # labels inside the ring
    for ang, x in mids:
        r = (R0 + R1) / 2
        tx, ty = cx + r * np.cos(np.radians(ang)), cy + r * np.sin(np.radians(ang))
        v = '%.2f' % float(x['dur'])
        f = font('s', 28 * S)
        d.text((tx - d.textlength(v, font=f) / 2, ty - 18 * S), v, font=f, fill=WHITE if x['type'] != 'dwell' else INK)
    # centre
    f1, f2 = font('s', 120 * S), font('r', 30 * S)
    t = '%.2f' % total
    d.text((cx - d.textlength(t, font=f1) / 2 - 20 * S, cy - 120 * S), t, font=f1, fill=INK)
    d.text((cx + d.textlength(t, font=f1) / 2 - 10 * S, cy - 50 * S), 's', font=font('m', 48 * S), fill=INK)
    for k, line in enumerate(['planned, one cell', '%.2f s measured in Webots' % meas]):
        d.text((cx - d.textlength(line, font=f2) / 2, cy + 30 * S + k * 46 * S), line, font=f2, fill=MUTED if k == 0 else PINK)
    im = im.resize((W, H), Image.LANCZOS)
    d = ImageDraw.Draw(im)
    # left column: legend as the motion list, in order
    d.text((110, 150), 'One cell,', font=font('s', 96), fill=INK)
    d.text((110, 260), 'eight motions', font=font('s', 96), fill=PINK)
    d.text((114, 390), 'The dial is the 8 s takt. Read it clockwise from the top:', font=font('r', 30), fill=MUTED)
    t0 = 0.0
    for k, x in enumerate(seg):
        y = 470 + k * 82
        dur = float(x['dur'])
        d.rounded_rectangle((110, y, 150, y + 40), 12, fill=col[x['type']])
        d.text((176, y - 2), x['label'], font=font('s', 36), fill=INK)
        d.text((560, y + 2), '%.2f \u2192 %.2f s' % (t0, t0 + dur), font=font('r', 30), fill=MUTED)
        t0 += dur
    for k, (c, l) in enumerate([(PINK, 'joint move'), (INK, 'straight line'), ((255, 176, 32), 'vacuum'), (PINK2, 'used takt')]):
        x = 110 + k * 230
        d.ellipse((x, 1150, x + 22, 1172), fill=c)
        d.text((x + 34, 1143), l, font=font('r', 26), fill=MUTED)
    save(im, 'cycle_dial.jpg', 93)


STRIP = [('s03_tester_outlet', 'Feed', 'Cell leaves the tester, belt 0.35 m/s', 'while the robot places'),
         ('s02_photo_eye', 'Detect', 'Front edge breaks the beam: belt stops', 'READY, t = 0'),
         ('s01_macro_pick', 'Pick', 'Down 100 mm, vacuum on, up 150 mm', '0.00 \u2192 3.99 s'),
         ('s04_swing', 'Turn', 'One joint move, wrist 3 turns the cell', '3.99 \u2192 5.28 s'),
         ('s05_place_close', 'Place', 'Straight down, vacuum off, back up', '5.28 \u2192 7.45 s'),
         ('s12_module_rollers', 'Transfer', 'After cell 6 the glass rolls on', 'at 53.4 s')]


def strip():
    """The process as a string of cells: six photos threaded on a pink tabbing ribbon, snaking 1 -> 6."""
    W, H = 2400, 1280
    S = 2
    im = Image.new('RGBA', (W * S, H * S), BG + (255,))
    d = ImageDraw.Draw(im)
    cw, ch, xs = 640, 360, [90, 790, 1490]
    ys = [110, 700]
    pos = [(xs[0], ys[0]), (xs[1], ys[0]), (xs[2], ys[0]), (xs[2], ys[1]), (xs[1], ys[1]), (xs[0], ys[1])]
    y1, y2 = (ys[0] + ch / 2) * S, (ys[1] + ch / 2) * S
    xl, xr, rr = (xs[0] + cw / 2) * S, 2260 * S, 90 * S
    for off in (-9 * S, 9 * S):                                   # two wires, like a cell string's ribbon
        w = 5 * S
        d.line((xl, y1 + off, xr - rr, y1 + off), fill=PINK, width=w)
        d.line((xl, y2 + off, xr - rr, y2 + off), fill=PINK, width=w)
        d.line((xr + off, y1 + rr, xr + off, y2 - rr), fill=PINK, width=w)
        d.arc((xr - 2 * rr - off, y1 + off, xr + off, y1 + 2 * rr - off), 270, 360, fill=PINK, width=w)
        d.arc((xr - 2 * rr - off, y2 - 2 * rr - off, xr + off, y2 - off), 0, 90, fill=PINK, width=w)
    im = im.resize((W, H), Image.LANCZOS)
    for i, ((src, t, sub, chip), (x, y)) in enumerate(zip(STRIP, pos)):
        shadow_card(im, (x, y, x + cw, y + ch), 30, CARD + (255,), blur=18, alpha=30)
        paste_round(im, cover(still(src), cw, ch), (x, y), 30)
        d = ImageDraw.Draw(im)
        d.ellipse((x + 24, y + 24, x + 94, y + 94), fill=PINK)
        n = '%d' % (i + 1)
        d.text((x + 59 - d.textlength(n, font=font('b', 40)) / 2, y + 32), n, font=font('b', 40), fill=WHITE)
        d.text((x + 4, y + ch + 22), t, font=font('s', 44), fill=INK)
        tw = d.textlength(t, font=font('s', 44))
        cwid = d.textlength(chip, font=font('m', 24)) + 36
        d.rounded_rectangle((x + tw + 26, y + ch + 30, x + tw + 26 + cwid, y + ch + 74), 22, fill=PALE)
        d.text((x + tw + 44, y + ch + 38), chip, font=font('m', 24), fill=PINK)
        d.text((x + 4, y + ch + 84), sub, font=font('r', 28), fill=MUTED)
    save(im, 'process_string.jpg', 92)


GAUGES = [('J1', 'Base', 'swings belt \u2194 glass'), ('J2', 'Shoulder', 'reach out and back'), ('J3', 'Elbow', 'height of the pad'),
          ('J4', 'Wrist 1', 'keeps the pad level'), ('J5', 'Wrist 2', 'locked: pad faces down'), ('J6', 'Wrist 3', 'turns each cell 90\u00b0')]


def gauges():
    """How much of each joint the task uses: grey = the UR5e's +-360 deg range, pink = the arc used while laying."""
    jl = os.path.join(os.path.dirname(RESULTS), 'joint_log.csv')
    data = []
    for i, line in enumerate(open(jl)):
        v = line.strip().split(',')
        if i and len(v) == 21:
            data.append([float(x) for x in v])
    A = np.array(data)
    m = (A[:, 0] > 7.5) & (A[:, 0] < 53.5)
    q = np.degrees(A[m, 8:14])
    W, H, S = 2400, 900, 2
    im = Image.new('RGBA', (W * S, H * S), BG + (255,))
    d = ImageDraw.Draw(im)
    R, r0 = 210 * S, 168 * S
    centres = [((260 + 376 * k) * S, 560 * S) for k in range(6)]
    R, r0 = 150 * S, 118 * S
    for k, (cx, cy) in enumerate(centres):
        lo, hi = q[:, k].min(), q[:, k].max()
        d.ellipse((cx - R, cy - R, cx + R, cy + R), fill=LINE)
        # map -360..360 onto the full circle, 0 deg at the top
        a0, a1 = -90 + lo / 2, -90 + hi / 2
        if hi - lo < 1.5:
            a0, a1 = a0 - 0.8, a1 + 0.8
        d.pieslice((cx - R, cy - R, cx + R, cy + R), a0, a1, fill=PINK)
        d.ellipse((cx - r0, cy - r0, cx + r0, cy + r0), fill=BG)
        d.line((cx, cy - R - 14 * S, cx, cy - R + 6 * S), fill=INK, width=3 * S)
        t = '%.0f\u00b0' % (hi - lo)
        f = font('s', 64 * S)
        d.text((cx - d.textlength(t, font=f) / 2, cy - 52 * S), t, font=f, fill=INK)
        f2 = font('r', 24 * S)
        t2 = 'used'
        d.text((cx - d.textlength(t2, font=f2) / 2, cy + 22 * S), t2, font=f2, fill=MUTED)
    im = im.resize((W, H), Image.LANCZOS)
    d = ImageDraw.Draw(im)
    d.text((90, 70), 'Meet the robot', font=font('s', 76), fill=INK)
    d.text((90, 160), 'How much of each joint one layup uses', font=font('s', 46), fill=PINK)
    d.text((94, 232), 'Grey ring: the UR5e\u2019s \u00b1360\u00b0 range per joint.  Pink arc: what the six cells actually needed.',
           font=font('r', 28), fill=MUTED)
    for k, ((cx, cy), (j, name, sub)) in enumerate(zip(centres, GAUGES)):
        cx, cy = cx / S, cy / S
        lo, hi = q[:, k].min(), q[:, k].max()
        for txt, fnt, col, dy in [('%s  %s' % (j, name), font('s', 36), INK, 200), (sub, font('r', 26), MUTED, 250),
                                  ('%+.1f\u00b0 \u2192 %+.1f\u00b0' % (lo, hi), font('m', 26), PINK, 292)]:
            d.text((cx - d.textlength(txt, font=fnt) / 2, cy + dy - 30), txt, font=fnt, fill=col)
    save(im, 'joint_gauges.jpg', 93)


# six tracking telephoto cameras (fov 0.38 rad, about a 93 mm lens on full frame); one frame every 0.128 s
ANGLES = [('cam0', 'Front'), ('cam1', 'Behind the glass'), ('cam2', 'Across the belt'), ('cam3', 'High rear'),
          ('cam4', 'Overhead'), ('cam5', 'Low front')]
MV_DT = 0.128


def mv_frames():
    mv = os.environ['MV_DIR']
    n = min(len(os.listdir(os.path.join(mv, c))) for c, _ in ANGLES)
    return mv, n


def mv_tile(img, label, w, h):
    t = img.convert('RGB').resize((w, h), Image.LANCZOS).convert('RGBA')
    d = ImageDraw.Draw(t)
    f = font('m', max(16, h // 18))
    tw = d.textlength(label, font=f)
    pad = h // 30
    d.rounded_rectangle((pad, pad, pad + tw + 3.2 * f.size, pad + 1.9 * f.size), f.size, fill=(255, 255, 255, 230))
    d.ellipse((pad + 0.7 * f.size, pad + 0.65 * f.size, pad + 1.3 * f.size, pad + 1.25 * f.size), fill=PINK)
    d.text((pad + 1.8 * f.size, pad + 0.35 * f.size), label, font=f, fill=INK)
    return t


def multiview():
    """3 x 2 grid film of the whole run from the six tracking telephoto cameras, plus one loop per angle."""
    mv, n = mv_frames()
    seq = os.path.join(OUT, '_mv')
    os.makedirs(seq, exist_ok=True)
    tw, th, g = 632, 356, 12
    W, H = 3 * tw + 4 * g, 2 * th + 3 * g + 64
    for i in range(n):
        im = Image.new('RGBA', (W, H), BG + (255,))
        for k, (c, label) in enumerate(ANGLES):
            tile = mv_tile(Image.open(os.path.join(mv, c, 'f%05d.jpg' % i)), label, tw, th)
            paste_round(im, tile, (g + (k % 3) * (tw + g), g + (k // 3) * (th + g)), 16)
        d = ImageDraw.Draw(im)
        t = (i + 1) * MV_DT
        y = H - 44
        d.text((g + 4, y - 4), 'Six tracking telephoto cameras  \u00b7  one run, E2_medium', font=font('m', 24), fill=MUTED)
        x0, x1 = 760, W - 200
        d.rounded_rectangle((x0, y + 6, x1, y + 16), 5, fill=LINE)
        d.rounded_rectangle((x0, y + 6, x0 + (x1 - x0) * i / max(n - 1, 1), y + 16), 5, fill=PINK)
        d.text((x1 + 24, y - 4), 't = %5.1f s' % t, font=font('s', 26), fill=INK)
        im.convert('RGB').save(os.path.join(seq, '%05d.jpg' % i), quality=92)
    mp4, prev = os.path.join(OUT, 'multiview.mp4'), os.path.join(OUT, 'multiview_preview.webp')
    subprocess.run(['ffmpeg', '-loglevel', 'error', '-y', '-framerate', '24', '-i', os.path.join(seq, '%05d.jpg'), '-c:v', 'libx264',
                    '-preset', 'slow', '-crf', '21', '-pix_fmt', 'yuv420p', '-movflags', '+faststart', mp4], check=True)
    subprocess.run(['ffmpeg', '-loglevel', 'error', '-y', '-i', mp4, '-vf', 'fps=8,scale=960:-1:flags=lanczos',
                    '-c:v', 'libwebp_anim', '-quality', '60', '-loop', '0', prev], check=True)
    for f in os.listdir(seq):
        os.remove(os.path.join(seq, f))
    os.rmdir(seq)
    print('wrote multiview', n, 'frames;', os.path.getsize(mp4) // 1024, 'KB mp4,', os.path.getsize(prev) // 1024, 'KB webp')
    # one cycle (cell 3: ready at 22.9 s, placed at 29.2 s) from each angle, as a loop
    a, b = int(22.4 / MV_DT), int(30.0 / MV_DT)
    for c, label in ANGLES:
        tmp = os.path.join(OUT, '_a')
        os.makedirs(tmp, exist_ok=True)
        for j, i in enumerate(range(a, min(b, n))):
            mv_tile(Image.open(os.path.join(mv, c, 'f%05d.jpg' % i)), label, 640, 360).convert('RGB').save(os.path.join(tmp, '%04d.png' % j))
        out = os.path.join(OUT, 'angle_%s.webp' % c)
        subprocess.run(['ffmpeg', '-loglevel', 'error', '-y', '-framerate', '12', '-i', os.path.join(tmp, '%04d.png'),
                        '-c:v', 'libwebp_anim', '-quality', '66', '-loop', '0', out], check=True)
        for f in os.listdir(tmp):
            os.remove(os.path.join(tmp, f))
        os.rmdir(tmp)
        print('wrote', os.path.basename(out), os.path.getsize(out) // 1024, 'KB')


MOMENTS = [('m1_pick', 'Pick', 'vacuum on'), ('m3_turn', 'Turn', 'wrist 3 rotates'), ('m4_place', 'Place', 'soft touchdown'),
           ('m5_done', 'Done', 'six cells laid')]


def moments():
    """Contact sheet: four moments of the task (rows) seen by the six cameras at the same instant (columns)."""
    mv = os.environ['MV_DIR']
    tw, th, g, lw = 344, 194, 14, 230
    W = lw + 6 * tw + 7 * g
    H = 150 + len(MOMENTS) * (th + g) + 30
    im = Image.new('RGBA', (W, H), BG + (255,))
    d = ImageDraw.Draw(im)
    d.text((24, 30), 'Same instant, six angles', font=font('s', 44), fill=INK)
    for k, (c, label) in enumerate(ANGLES):
        x = lw + g + k * (tw + g)
        d.text((x + 4, 104), label, font=font('m', 24), fill=MUTED)
    for r, (key, name, sub) in enumerate(MOMENTS):
        y = 150 + r * (th + g)
        d.ellipse((24, y + 20, 44, y + 40), fill=PINK)
        d.text((56, y + 10), name, font=font('s', 36), fill=INK)
        d.text((56, y + 58), sub, font=font('r', 22), fill=MUTED)
        for k, (c, label) in enumerate(ANGLES):
            src = Image.open(os.path.join(mv, 'stills', '%s_%s.jpg' % (key, c))).convert('RGB')
            paste_round(im, cover(src, tw, th), (lw + g + k * (tw + g), y), 14)
    save(im, 'moments.jpg', 92)


def station():
    save(cover(still('s09_overview'), 2400, 1000, 0.5, 0.55), 'station_wide.jpg', 90)


def frame(k):
    return Image.open(os.path.join(FRAMES, 'f%05d.jpg' % k)).convert('RGB')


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
