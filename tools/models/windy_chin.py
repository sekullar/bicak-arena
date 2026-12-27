"""Frees Windy's chin and chin straps from his collar. Run once after rig_model.py and install.sh:
python tools/models/windy_chin.py [SOURCE.glb]

The scan melted them together. Chin and straps now turn with the head, the collar stays with the chest, and the
few faces between them are taken out; the hole is hidden below the chin."""
import json
import struct
import sys
import numpy as np
from PIL import Image

FILE = 'art/characters/skins/windy/windy'
TYPES = {5126: 'f4', 5123: 'u2', 5121: 'u1', 5125: 'u4'}
WIDTHS = {'SCALAR': 1, 'VEC2': 2, 'VEC3': 3, 'VEC4': 4}

raw = open(sys.argv[1] if len(sys.argv) > 1 else FILE + '.glb', 'rb').read()
start = 28 + struct.unpack('<I', raw[12:16])[0]
info, data = json.loads(raw[20:start - 8]), bytearray(raw[start:])


def view(i):
    a = info['accessors'][i]; v = info['bufferViews'][a['bufferView']]
    t, c = np.dtype(TYPES[a['componentType']]), WIDTHS[a['type']]
    return np.ndarray((a['count'], c), t, data, v.get('byteOffset', 0) + a.get('byteOffset', 0), (v.get('byteStride') or t.itemsize * c, t.itemsize))


part = info['meshes'][0]['primitives'][0]
P, UV, J, W = (view(part['attributes'][k]) for k in ('POSITION', 'TEXCOORD_0', 'JOINTS_0', 'WEIGHTS_0'))
faces = view(part['indices'])
names = [info['nodes'][k]['name'] for k in info['skins'][0]['joints']]
HEAD, TORSO = names.index('head'), names.index('torso')

picture = np.asarray(Image.open(FILE + '_color.webp').convert('RGB'), float) / 255
size = picture.shape[0]
at = np.clip((UV * size).astype(int), 0, size - 1)
r, g, b = picture[at[:, 1], at[:, 0]].T
x, y, z = P.T
# Corners at one place were cut apart for the texture: they decide together.
_, same = np.unique(np.round(P * 20000).astype(int), axis=0, return_inverse=True); same = same.ravel()


def together(mask):
    return (np.bincount(same, mask) / np.bincount(same))[same] >= 0.5


zone = (y > 1.545) & (y < 1.612) & (np.abs(x) < 0.10) & (z < -0.026)
skin = together((r > g * 1.35) & (r > b * 1.35)) & (np.abs(x) < 0.060) & (y > 1.560)
strap = together((np.minimum(np.minimum(r, g), b) > 0.30) & (np.abs(r - g) < 0.07)) & (np.abs(x) > 0.055) & (np.abs(x) < 0.086) & (z > -0.076) & (y > 1.560)
high = y > 1.596
hangs = zone & (skin | strap | high)
collar = zone & ~hangs
print('chin', (zone & skin).sum(), 'straps', (zone & strap).sum(), 'collar', collar.sum())

share = np.where(hangs, 1.0, 0.0)
for i in np.where(zone)[0]:
    both = W[i][(J[i] == HEAD) | (J[i] == TORSO)].sum()
    if both < 0.5: continue
    J[i] = (HEAD, TORSO, 0, 0); W[i] = (share[i], 1 - share[i], 0, 0)
    if share[i] == 0: J[i] = (TORSO, 0, 0, 0); W[i] = (1, 0, 0, 0)

tri = faces.reshape(-1, 3)
torn = (hangs[tri].any(1)) & (collar[tri].any(1))
print('faces taken out', torn.sum())
tri = tri.copy(); tri[torn] = tri[torn][:, :1]
faces[:] = tri.reshape(faces.shape)
open(FILE + '.glb', 'wb').write(raw[:start] + bytes(data))
