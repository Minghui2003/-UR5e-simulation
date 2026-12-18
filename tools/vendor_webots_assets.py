"""Copy Webots R2025a PROTOs (and every mesh/texture they use) into webots/assets/.

Why: this project must open without internet. Webots normally downloads the UR5e and other
PROTOs from raw.githubusercontent.com at every new install, and GitHub often drops the
connection ("Connection closed", "error code 399"). With the files in the repository, the
world loads them from disk.

Usage (from the repository root, internet needed once):  python tools/vendor_webots_assets.py
It mirrors https://raw.githubusercontent.com/cyberbotics/webots/R2025a/projects/<path> to
webots/assets/projects/<path> and rewrites every EXTERNPROTO and url inside the copied PROTOs to a
relative path, so nothing points to the web any more. The assets keep their original
licences (Cyberbotics "use with Webots" / Apache 2.0 / CC BY-NC for FireExtinguisher).
"""
import os
import re
import subprocess
import sys

BASE = 'https://raw.githubusercontent.com/cyberbotics/webots/R2025a/projects/'
ROOT = os.path.join(os.path.dirname(os.path.abspath(__file__)), '..', 'webots', 'assets', 'projects')

# PROTOs used by the world (paths below projects/)
PROTOS = [
    'robots/universal_robots/protos/UR5e.proto',
    'humans/pedestrian/protos/Pedestrian.proto',
    'objects/factory/forklift/protos/Forklift.proto',
    'objects/factory/pallet/protos/WoodenPalletStack.proto',
    'objects/factory/containers/protos/PlasticCrate.proto',
    'objects/factory/fire_extinguisher/protos/FireExtinguisher.proto',
    'objects/factory/tools/protos/EmergencyButton.proto',
    'objects/factory/tools/protos/PlatformCart.proto',
    'appearances/protos/RoughConcrete.proto',
    'appearances/protos/BrushedAluminium.proto',
    'appearances/protos/BrushedSteel.proto',
    'appearances/protos/GlossyPaint.proto',
    'appearances/protos/MattePaint.proto',
    'appearances/protos/Rubber.proto',
    'appearances/protos/SolarCell.proto',
    'appearances/protos/ThreadMetalPlate.proto',
    'appearances/protos/GalvanizedMetal.proto',
    'appearances/protos/RoughPolymer.proto',
]
# files a JavaScript template builds at run time (not visible as plain strings)
EXTRA = ['default/worlds/textures/cubic/factory_%s.%s' % (s, e)
         for s in ['back', 'bottom', 'front', 'left', 'right', 'top'] for e in ['jpg', 'hdr']]

FILE_RE = re.compile(r'"([^"\s]+\.(?:proto|obj|dae|stl|jpg|jpeg|png|hdr))"', re.I)
done = set()


def fetch(rel):
    dst = os.path.join(ROOT, rel)
    if os.path.exists(dst) and os.path.getsize(dst) > 0:
        return dst
    os.makedirs(os.path.dirname(dst), exist_ok=True)
    for attempt in range(5):           # GitHub drops connections: retry
        r = subprocess.run(['curl', '-sSfL', '--retry', '3', '-o', dst, BASE + rel])
        if r.returncode == 0:
            return dst
    if os.path.exists(dst):
        os.remove(dst)
    print('MISSING', rel)
    return None


def to_rel(ref, here):
    """Map a reference found in file `here` (path below projects/) to a path below projects/."""
    if ref.startswith('webots://projects/'):
        return ref[len('webots://projects/'):]
    if ref.startswith(BASE):
        return ref[len(BASE):]
    if ref.startswith('http') or ref.startswith('webots://'):
        return None
    return os.path.normpath(os.path.join(os.path.dirname(here), ref)).replace('\\', '/')


def vendor(rel):
    if rel in done:
        return
    done.add(rel)
    dst = fetch(rel)
    if not dst or not rel.endswith('.proto'):
        return
    text = open(dst, encoding='utf-8').read()

    def repl(m):
        ref = m.group(1)
        target = to_rel(ref, rel)
        if target is None:
            return m.group(0)
        vendor(target)
        local = os.path.relpath(os.path.join(ROOT, target), os.path.dirname(dst)).replace('\\', '/')
        return '"%s"' % local
    new = FILE_RE.sub(repl, text)
    if new != text:
        open(dst, 'w', encoding='utf-8', newline='\n').write(new)


# Some PROTOs build texture names in JavaScript (e.g. Rubber: type + '_rubber_...jpg'), which
# no text search can see. Open the world once in Webots, save its console output, and pass it
# here: every "Unable to find resource at '.../assets/projects/<path>'" is downloaded.
#   python tools/vendor_webots_assets.py --from-log webots_console.log
if '--from-log' in sys.argv:
    log = open(sys.argv[sys.argv.index('--from-log') + 1], encoding='utf-8', errors='ignore').read()
    for path in sorted(set(re.findall(r"Unable to find resource at '[^']*?assets/projects/([^']+)'", log))):
        print('from log:', path)
        fetch(path)
for p in PROTOS:
    vendor(p)
for e in EXTRA:
    fetch(e)
size = sum(os.path.getsize(os.path.join(d, f)) for d, _, fs in os.walk(ROOT) for f in fs)
print('vendored %d files, %.1f MB in %s' % (len(done) + len(EXTRA), size / 1e6, os.path.normpath(ROOT)))
left = [l for d, _, fs in os.walk(ROOT) for f in fs if f.endswith('.proto')
        for l in open(os.path.join(d, f), encoding='utf-8') if 'webots://' in l or 'raw.githubusercontent' in l]
print('remaining web references:', len(left))
for l in left[:20]:
    print('  ', l.strip())
sys.exit(0)
