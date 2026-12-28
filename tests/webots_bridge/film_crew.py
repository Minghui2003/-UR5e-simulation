"""Test/media-only Webots controller: a camera "film crew" that flies a scripted path.

It is added only to a temporary copy of the world (see film_run.sh), never to the real one.
The FILM_CREW robot carries two cameras: "video" (frames for the movie) and "still"
(high-resolution photos). Each step it moves itself (supervisor) along keyframes and saves
frames, so the robot run itself is not changed at all.

Plan file (JSON): {"video_every": 2, "frames_dir": "...", "shots": [...], "stills": [...]}
  shot : {"t0": s, "t1": s, "from": [x,y,z], "to": [x,y,z], "look_from": [x,y,z],
          "look_to": [x,y,z], "track": "DEF" (optional: look at that node), "track_off": [dx,dy,dz]
          (optional: camera = node position + offset, "follow"), "orbit": {"c": [..], "r": .., "z": ..,
          "a0": deg, "a1": deg} (optional)}
  still: {"t": s, "name": "file", "pos": [x,y,z], "look": [x,y,z]}
usage: webots-controller --robot-name=FILM_CREW film_crew.py plan.json
"""
import json
import math
import os
import sys

from controller import Supervisor

plan = json.load(open(sys.argv[1]))
bot = Supervisor()
dt = int(bot.getBasicTimeStep())
me = bot.getSelf()
tf, rf = me.getField('translation'), me.getField('rotation')
video, still = bot.getDevice('video'), bot.getDevice('still')
out = plan['frames_dir']
os.makedirs(out, exist_ok=True)
every = plan.get('video_every', 2)
stills = sorted(plan.get('stills', []), key=lambda s: s['t'])
video.enable(dt)


def ease(u):
    u = min(max(u, 0.0), 1.0)
    return u * u * (3 - 2 * u)


def lerp(a, b, u):
    return [a[i] + (b[i] - a[i]) * u for i in range(3)]


def look_rotation(p, t):
    f = [t[i] - p[i] for i in range(3)]
    n = math.sqrt(sum(v * v for v in f)) or 1.0
    f = [v / n for v in f]
    l = [-f[1], f[0], 0.0]                          # z x f
    ln = math.sqrt(l[0] ** 2 + l[1] ** 2) or 1e-9
    l = [v / ln for v in l]
    u = [f[1] * l[2] - f[2] * l[1], f[2] * l[0] - f[0] * l[2], f[0] * l[1] - f[1] * l[0]]
    R = [[f[0], l[0], u[0]], [f[1], l[1], u[1]], [f[2], l[2], u[2]]]
    c = max(-1.0, min(1.0, (R[0][0] + R[1][1] + R[2][2] - 1) / 2))
    a = math.acos(c)
    if a < 1e-6:
        return [0, 0, 1, 0]
    if math.pi - a < 1e-4:
        k = max(range(3), key=lambda i: R[i][i])
        v = [R[i][k] + (1 if i == k else 0) for i in range(3)]
    else:
        v = [R[2][1] - R[1][2], R[0][2] - R[2][0], R[1][0] - R[0][1]]
    n = math.sqrt(sum(x * x for x in v)) or 1.0
    return [v[0] / n, v[1] / n, v[2] / n, a]


def node_pos(defname):
    n = bot.getFromDef(defname)
    return list(n.getPosition()) if n else None


def pose_at(t):
    for s in plan['shots']:
        if s['t0'] <= t < s['t1']:
            u = ease((t - s['t0']) / max(1e-6, s['t1'] - s['t0']))
            if 'orbit' in s:
                o = s['orbit']; a = math.radians(o['a0'] + (o['a1'] - o['a0']) * u)
                r = o['r'] + (o.get('r1', o['r']) - o['r']) * u
                p = [o['c'][0] + r * math.cos(a), o['c'][1] + r * math.sin(a), o['z'] + (o.get('z1', o['z']) - o['z']) * u]
                look = lerp(s.get('look_from', o['c']), s.get('look_to', o['c']), u)
            else:
                p = lerp(s['from'], s['to'], u)
                look = lerp(s['look_from'], s['look_to'], u)
            if 'track' in s:
                q = node_pos(s['track'])
                if q:
                    look = [q[i] + s.get('look_off', [0, 0, 0])[i] for i in range(3)]
                    if 'track_off' in s:
                        p = [q[i] + s['track_off'][i] for i in range(3)]
            return p, look
    return None, None


def place(p, look):
    tf.setSFVec3f(p)
    rf.setSFRotation(look_rotation(p, look))


k = 0
frame = 0
skip = 0
while bot.step(dt) != -1:
    t = bot.getTime()
    if stills and t >= stills[0]['t']:
        s = stills.pop(0)
        place(s['pos'], s['look'])
        still.enable(dt)
        bot.step(dt)
        still.saveImage(os.path.join(out, '..', 'stills', s['name'] + '.png'), 100)
        still.disable()
        skip = 2                                # the next video image still shows the still pose
    p, look = pose_at(t)
    if p is None:
        continue
    place(p, look)
    k += 1
    if skip > 0:
        skip -= 1
        continue
    if k % every == 0:
        video.saveImage(os.path.join(out, 'f%05d.jpg' % frame), 95)
        frame += 1
