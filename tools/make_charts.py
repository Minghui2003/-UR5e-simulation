"""README charts in the project's visual style (Inter, coral-pink accent, light card).

usage: python tools/make_charts.py EXP_ROOT JOINT_LOG SEGMENTS_CSV OUT_DIR
  EXP_ROOT     folder with <experiment>/results/results.csv (or <experiment>/results.csv)
  JOINT_LOG    joint_log.csv of one run (E2_medium)
  SEGMENTS_CSV label,type,dur of one cycle (from plan_cycle.m)
"""
import csv
import os
import sys

import matplotlib
matplotlib.use('Agg')
import matplotlib.pyplot as plt
from matplotlib import font_manager
from matplotlib.patches import FancyBboxPatch, Rectangle, Circle

EXP_ROOT, JLOG, SEGS, OUT = sys.argv[1:5]
os.makedirs(OUT, exist_ok=True)
for f in ['InterDisplay-Regular.otf', 'InterDisplay-Medium.otf', 'InterDisplay-SemiBold.otf', 'InterDisplay-Bold.otf']:
    font_manager.fontManager.addfont('/usr/share/fonts/opentype/inter/' + f)
INK, MUTED, GRID, BG = '#111114', '#6C6F78', '#E3E4E8', '#F4F4F6'
PINK, PINK2, PALE, GREEN = '#FF5D7A', '#FF91A3', '#FFD3DB', '#1EBE6E'
plt.rcParams.update({'font.family': 'Inter Display', 'font.size': 12, 'axes.edgecolor': GRID,
                     'axes.labelcolor': MUTED, 'xtick.color': MUTED, 'ytick.color': MUTED,
                     'axes.spines.top': False, 'axes.spines.right': False, 'figure.facecolor': BG,
                     'axes.facecolor': BG, 'savefig.facecolor': BG, 'axes.grid': True, 'grid.color': GRID,
                     'grid.linewidth': 0.8, 'axes.axisbelow': True})


def title(ax, t, sub):
    ax.text(0, 1.13, t, transform=ax.transAxes, fontsize=19, fontweight='semibold', color=INK)
    ax.text(0, 1.05, sub, transform=ax.transAxes, fontsize=12, color=MUTED)


def save(fig, name):
    fig.savefig(os.path.join(OUT, name), dpi=200, bbox_inches='tight', pad_inches=0.35)
    plt.close(fig)
    print('chart', name)


def read_results(exp):
    for p in (os.path.join(EXP_ROOT, exp, 'results', 'results.csv'), os.path.join(EXP_ROOT, exp, 'results.csv')):
        if os.path.exists(p):
            return [{k: float(v) for k, v in r.items()} for r in csv.DictReader(open(p))]
    return None


EXPS = [('E1_baseline', 'E1\nbaseline'), ('E2_medium', 'E2\nmedium'), ('E2_fast', 'E2\nfast'), ('E3_twist0', 'E3\ntwist 0'),
        ('E3_twist20', 'E3\ntwist 20'), ('E3_twist30', 'E3\ntwist 30'), ('E4a_gap3', 'E4a\ngap 3'), ('E4b_glassX50', 'E4b\nglass +50')]
data = {e: read_results(e) for e, _ in EXPS}
EXPS = [x for x in EXPS if data[x[0]]]

# 1. cycle time per experiment ------------------------------------------------------------
fig, ax = plt.subplots(figsize=(10, 4.6))
vals = [sum(r['cycle_s'] for r in data[e][1:]) / (len(data[e]) - 1) for e, _ in EXPS]
cols = [PINK if v <= 8 else '#C9CBD2' for v in vals]
bars = ax.bar(range(len(vals)), vals, color=cols, width=0.62, zorder=3)
ax.axhline(8, color=INK, lw=1.2, ls=(0, (4, 3)), zorder=4)
ax.text(len(vals) - 0.42, 8.3, 'target 8.0 s', ha='right', color=INK, fontsize=11, fontweight='medium')
for b, v in zip(bars, vals):
    ax.text(b.get_x() + b.get_width() / 2, v - 0.7, '%.2f s' % v, ha='center', fontsize=11,
            color='white' if v <= 8 else INK, fontweight='semibold', zorder=5)
ax.set_xticks(range(len(vals)), [l for _, l in EXPS])
ax.set_ylabel('mean time between placements (s)'); ax.set_ylim(0, max(vals) * 1.22)
title(ax, 'Cycle time per experiment', 'Medium speed meets the 8 s takt; the slow manual baseline (E1) does not.')
save(fig, 'chart_cycle_time.png')

# 2. accuracy (log scale vs target) ----------------------------------------------------------
fig, ax = plt.subplots(figsize=(10, 4.6))
mx = [max(r['pos_err_mm'] for r in data[e]) for e, _ in EXPS]
ax.bar(range(len(mx)), mx, color=PINK, width=0.62, zorder=3)
ax.axhline(0.5, color=INK, lw=1.2, ls=(0, (4, 3)))
ax.text(len(mx) - 0.45, 0.56, 'target 0.5 mm', ha='right', color=INK, fontsize=11)
ax.axhline(0.03, color=MUTED, lw=1, ls=':')
ax.text(len(mx) - 0.45, 0.034, 'real UR5e repeatability \u00b10.03 mm', ha='right', color=MUTED, fontsize=10)
ax.set_yscale('log'); ax.set_ylim(5e-4, 2)
for i, v in enumerate(mx):
    ax.text(i, v * 1.25, '%.3f' % v, ha='center', fontsize=11, color=INK)
ax.set_xticks(range(len(mx)), [l for _, l in EXPS]); ax.set_ylabel('max placement error (mm, log scale)')
title(ax, 'Placement accuracy', 'Every experiment places 6 / 6 cells, the worst still over 60\u00d7 inside the 0.5 mm target.')
save(fig, 'chart_accuracy.png')

# 3. joint trajectories (E2_medium) ----------------------------------------------------------
rows = []
for i, line in enumerate(open(JLOG)):
    if i == 0:
        continue
    v = [x for x in line.strip().split(',') if x != '']
    if len(v) == 21:
        rows.append([float(x) for x in v])
t = [r[0] for r in rows]
fig, ax = plt.subplots(figsize=(10, 4.6))
cmap = [PINK, INK, '#3D7BFF', '#FFB020', '#1EBE6E', '#9B5CFF']
for j in range(6):
    ax.plot(t, [r[8 + j] * 57.29578 for r in rows], color=cmap[j], lw=1.6, label='q%d' % (j + 1))
ax.set_xlabel('simulation time (s)'); ax.set_ylabel('joint angle (deg)')
ax.yaxis.set_major_locator(matplotlib.ticker.MultipleLocator(90))
ax.legend(ncol=6, loc='upper center', bbox_to_anchor=(0.5, -0.17), frameon=False)
title(ax, 'Joint trajectories, measured in Webots', 'Six quintic cycles: q5 stays at -90\u00b0 (pad down), q1 swings belt \u2194 glass, q6 turns each cell.')
save(fig, 'chart_joints.png')

# 4. tcp path over the station (top view) -------------------------------------------------
fig, ax = plt.subplots(figsize=(7.6, 7.6))
ax.add_patch(FancyBboxPatch((-0.9, -0.56), 1.55, 0.22, boxstyle='round,pad=0,rounding_size=0.02', fc='#2B2D33', ec='none', zorder=1))
ax.text(-0.85, -0.6, 'infeed conveyor', va='top', fontsize=10, color=MUTED)
ax.add_patch(FancyBboxPatch((0.25, 0.13), 0.40, 0.44, boxstyle='round,pad=0,rounding_size=0.015', fc='#DDEDEE', ec='#B8C7C9', zorder=1))
ax.text(0.45, 0.6, 'module glass', ha='center', fontsize=10, color=MUTED)
for x in (0.357, 0.450, 0.543):
    for y in (0.442, 0.258):
        ax.add_patch(Rectangle((x - 0.0455, y - 0.091), 0.091, 0.182, fc=PALE, ec=PINK, lw=1, zorder=2))
ax.add_patch(Circle((0, 0), 0.11, fc='#C9CBD2', ec='none', zorder=2))
ax.text(0, 0, 'UR5e', ha='center', va='center', fontsize=10, color=INK, zorder=3)
ax.add_patch(Circle((0, 0), 0.85, fc='none', ec=GRID, ls='--', zorder=1))
ax.text(0.6, -0.62, 'reach 0.85 m', fontsize=9, color=MUTED)
ax.plot([r[14] for r in rows], [r[15] for r in rows], color=PINK, lw=1.3, alpha=0.9, zorder=4)
ax.plot([0.35], [-0.45], 'o', ms=9, color='white', mec=PINK, mew=2, zorder=5); ax.text(0.39, -0.5, 'pick', fontsize=11, color='white', zorder=6)
ax.set_xlim(-0.95, 0.95); ax.set_ylim(-0.95, 0.95); ax.set_aspect('equal')
ax.set_xlabel('x (m)'); ax.set_ylabel('y (m)')
title(ax, 'Suction-pad path, top view', 'Measured in Webots: pick on the belt \u2192 six places; the first and last swings go via HOME.')
save(fig, 'chart_tcp_path.png')

# 5. one cycle as a timeline -------------------------------------------------------------------
seg = list(csv.DictReader(open(SEGS)))
fig, ax = plt.subplots(figsize=(10, 2.9))
t0 = 0
colour = {'joint': PINK, 'linear': INK, 'dwell': '#FFB020'}
for s in seg:
    d = float(s['dur'])
    ax.barh(0, d, left=t0, color=colour[s['type']], height=0.5, edgecolor=BG, linewidth=2, zorder=3)
    ax.text(t0 + d / 2, 0.42, s['label'], ha='center', va='bottom', fontsize=10, color=INK, rotation=0)
    ax.text(t0 + d / 2, 0, '%.2f' % d, ha='center', va='center', fontsize=10, color='white')
    t0 += d
ax.set_ylim(-0.5, 1.0); ax.set_yticks([]); ax.set_xlim(0, t0); ax.set_xlabel('time in one cycle (s)')
ax.grid(axis='y', visible=False)
for k, lab in [('joint', 'joint move (quintic)'), ('linear', 'straight vertical move'), ('dwell', 'vacuum on / off')]:
    ax.barh(-10, 0, color=colour[k], label=lab)
ax.legend(ncol=3, loc='upper center', bbox_to_anchor=(0.5, -0.45), frameon=False)
title(ax, 'One layup cycle = 8 motions, %.2f s planned' % t0, 'From plan_cycle.m: the same plan MATLAB predicts and Webots executes.')
save(fig, 'chart_cycle_timeline.png')

# 6. closed loop: Webots measured vs MATLAB plan at the place pose ------------------------------
r6 = data['E2_medium']
fig, ax = plt.subplots(figsize=(10, 4.0))
w = 0.12
for j in range(6):
    diff = [r['q%d_meas' % (j + 1)] - r['q%d_plan' % (j + 1)] for r in r6]
    ax.bar([i + (j - 2.5) * w for i in range(len(r6))], diff, width=w, color=cmap[j], label='q%d' % (j + 1), zorder=3)
ax.axhline(0, color=INK, lw=0.8)
ax.set_xticks(range(len(r6)), ['cell %d' % int(r['cell']) for r in r6]); ax.set_ylabel('measured - planned (deg)')
ax.legend(ncol=6, loc='upper center', bbox_to_anchor=(0.5, -0.12), frameon=False)
title(ax, 'Closed loop: Webots vs MATLAB', 'Joint angles at each place pose differ from the MATLAB plan by at most 0.11\u00b0 (target < 1\u00b0).')
save(fig, 'chart_closed_loop.png')
