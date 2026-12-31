"""Points on the witch's forearms that hang on the upper arm by mistake are pulled into sheets when she bends
her elbows. This hands them over to the joint of the forearm they lie next to, in place.

    python tools/models/horror_mend_arms.py horror/models/cadi.glb
"""
import json
import struct
import sys

import numpy as np

ELBOW, WRIST = np.array([.215, .14, -.04]), np.array([.32, 0, .08])
CHAIN = ['forearm_', 'fore2_', 'fore3_', 'hand_']

path = sys.argv[1]
data = bytearray(open(path, 'rb').read())
length = struct.unpack('<I', data[12:16])[0]
info = json.loads(data[20:20 + length])
start = 28 + length


def view(index):
    accessor = info['accessors'][index]
    part = info['bufferViews'][accessor['bufferView']]
    kind = {5121: 'u1', 5123: '<u2', 5126: '<f4'}[accessor['componentType']]
    wide = {'VEC3': 3, 'VEC4': 4}[accessor['type']]
    return np.frombuffer(data, kind, accessor['count'] * wide,
                         start + part.get('byteOffset', 0) + accessor.get('byteOffset', 0)).reshape(-1, wide)


names = [info['nodes'][k]['name'] for k in info['skins'][0]['joints']]
used = info['meshes'][0]['primitives'][0]['attributes']
places, joints, weights = view(used['POSITION']), view(used['JOINTS_0']), view(used['WEIGHTS_0'])
along = WRIST - ELBOW
mirrored = places * [1, 1, 1]
mirrored[:, 0] = abs(mirrored[:, 0])
t = (mirrored - ELBOW) @ along / (along @ along)
off = np.linalg.norm(mirrored - ELBOW - np.clip(t, 0, 1)[:, None] * along, axis=1)
moved = 0
for i in np.where((off < .036) & (t > .12) & (t < 1))[0]:
    side = 'L' if places[i, 0] > 0 else 'R'
    for k in range(4):
        if weights[i, k] > 0 and names[joints[i, k]] not in [n + side for n in CHAIN]:
            joints[i, k] = names.index(CHAIN[min(int(round(t[i] * 3)), 3)] + side)
            moved += 1
open(path, 'wb').write(data)
print('moved', moved)
