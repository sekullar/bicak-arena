"""Models the first-person hand of art/weapons/view_hand.gd as one smooth skin and writes it as JSON.

    python tools/models/hand_mesh.py OUT.json
    godot --headless --path . --script tools/models/hand_mesh.gd -- OUT.json

Units are metres, fingers point along -Z, the back of the hand is +Y, the thumb of this right hand is at -X.
Bones: 0 palm, 1-3 index, 4-6 middle, 7-9 ring, 10-12 little finger, 13-14 thumb.
"""
import json
import sys

import numpy as np

CELL = 0.0029
LENGTHS = [0.95, 1.06, 1.0, 0.82]
BONES = [0.041, 0.028, 0.023]
FAN = 0.20


def smooth_min(a, b, k):
    h = np.clip(0.5 + 0.5 * (b - a) / k, 0.0, 1.0)
    return b + (a - b) * h - k * h * (1.0 - h)


def cone(p, a, b, ra, rb):
    """Distance to a round cone, close enough for small differences of the radii."""
    line = b - a
    t = np.clip((p - a) @ line / (line @ line), 0.0, 1.0)
    return np.linalg.norm(p - a - t[..., None] * line, axis=-1) - (ra + (rb - ra) * t)


def ball(p, c, r):
    """Ellipsoid with the radii r."""
    q = (p - c) / r
    k = np.linalg.norm(q, axis=-1)
    return (k - 1.0) * np.min(r) * (0.5 + 0.5 * np.minimum(k, 1.0))


def turn(axis_z, up=np.array([0.0, 1.0, 0.0])):
    """Basis that looks along -Z like Basis.looking_at: columns right, up, back."""
    back = -axis_z / np.linalg.norm(axis_z)
    right = np.cross(up, back)
    right /= np.linalg.norm(right)
    return np.stack([right, np.cross(back, right), back], axis=1)


def finger_frames():
    frames = []
    for i in range(4):
        at = np.array([(i - 1.5) * 0.0215, 0.004 - 0.003 * abs(i - 1.2), -0.038 + 0.004 * abs(i - 1.0)])
        a = -(i - 1.5) * FAN
        way = np.array([-np.sin(a), 0.0, -np.cos(a)])
        lengths = [b * LENGTHS[i] for b in BONES]
        frames.append((at, turn(way), lengths))
    way = np.array([-0.62, -0.14, -0.76])
    frames.append((np.array([-0.036, -0.008, 0.004]), turn(way), [0.040, 0.032]))
    return frames


FRAMES = finger_frames()


def finger(p, i, claws):
    at, basis, lengths = FRAMES[i]
    q = (p - at) @ basis
    thumb = i == 4
    r = (np.array([0.0122, 0.0110, 0.0100, 0.0082]) if thumb else np.array([0.0112, 0.0101, 0.0092, 0.0076])) \
        * (1.0 if i != 3 else 0.91)
    used = lengths[:2] if claws and not thumb else lengths
    d = None
    z = 0.0
    for n, length in enumerate(used):
        end = z + length
        last = n == len(lengths) - 1
        a, b = np.array([0.0, 0.0, -z]), np.array([0.0, 0.0, -end + (r[n + 1] * 0.75 if last else 0.0)])
        bone = cone(q, a, b, r[n], r[n + 1])
        # Waist between two joints, and the soft pad below.
        middle = (z + end) * 0.5
        bone += 0.0007 * np.exp(-((q[..., 2] + middle) / (length * 0.22)) ** 2)
        pad = ball(q, np.array([0.0, -0.0028, -middle]), np.array([r[n] * 0.86, r[n] * 0.92, length * 0.42]))
        bone = smooth_min(bone, pad, 0.004)
        d = bone if d is None else smooth_min(d, bone, 0.003)
        # Knuckle on the back.
        if n > 0 or thumb:
            d = smooth_min(d, ball(q, np.array([0.0, 0.0022, -z]), np.array([r[n] * 0.90, r[n] * 0.92, 0.0085])), 0.004)
        z = end
    if not thumb and not claws or thumb:
        # Flat bed of the nail.
        tip = -z + 0.011
        d = np.maximum(d, -ball(q, np.array([0.0, r[-1] + 0.0052, tip - 0.001]), np.array([0.0062, 0.0050, 0.0100])))
        d = smooth_min(d, ball(q, np.array([0.0, r[-1] * 0.72, tip - 0.002]), np.array([0.0056, 0.0021, 0.0082])), 0.0008)
    # Folds of the skin over and under every joint.
    z = 0.0
    for n, length in enumerate(used[:-1]):
        z += length
        for shift, depth in ((-0.0030, 0.00055), (0.0, 0.00075), (0.0030, 0.00055)):
            wave = np.exp(-((q[..., 2] + z + shift) / 0.0011) ** 2)
            d += depth * wave * np.clip(np.abs(q[..., 1]) / 0.006, 0.0, 1.0)
    return d


def hand(p, claws):
    x, y, z = p[..., 0], p[..., 1], p[..., 2]
    d = None
    for i in range(4):
        at = FRAMES[i][0]
        root = np.array([(i - 1.5) * 0.0125, 0.0015, 0.040])
        bone = cone(p, root, at + np.array([0.0, -0.001, 0.0]), 0.0150, 0.0128 if i != 3 else 0.0118)
        d = bone if d is None else smooth_min(d, bone, 0.010)
    # Ball of the thumb, outer edge, hollow of the palm.
    d = smooth_min(d, cone(p, np.array([-0.012, -0.007, 0.040]), np.array([-0.033, -0.009, 0.006]), 0.0150, 0.0128), 0.012)
    d = smooth_min(d, cone(p, np.array([0.017, -0.006, 0.036]), np.array([0.027, -0.006, -0.010]), 0.0140, 0.0110), 0.012)
    hollow = np.exp(-((x - 0.001) / 0.013) ** 2 - ((z + 0.002) / 0.020) ** 2)
    d = d + 0.0030 * hollow * np.clip(-y / 0.008, 0.0, 1.0)
    # Wrist.
    wrist = np.linalg.norm(np.stack([x / 1.32, y + 0.001], axis=-1), axis=-1) - 0.0190
    wrist = np.maximum(wrist, np.maximum(0.030 - z, z - 0.074))
    d = smooth_min(d, wrist, 0.016)
    fingers = [finger(p, i, claws) for i in range(5)]
    skin = fingers[0]
    for f in fingers[1:4]:
        skin = smooth_min(skin, f, 0.0035)
    d = smooth_min(d, skin, 0.008)
    d = smooth_min(d, fingers[4], 0.012)
    for i in range(4):
        at = FRAMES[i][0]
        # Knuckle, and the tendon that runs to the wrist.
        d = smooth_min(d, ball(p, at + np.array([0.0, 0.0050, 0.001]), np.array([0.0088, 0.0082, 0.0105])), 0.005)
        a, b = at + np.array([0.0, 0.0085, 0.004]), np.array([(i - 1.5) * 0.0085, 0.0150, 0.046])
        d = smooth_min(d, cone(p, a, b, 0.0034, 0.0022), 0.005)
    # Lines of the palm.
    for a, b in (((-0.028, -0.026), (0.030, -0.010)), ((-0.030, -0.018), (0.018, 0.012)), ((-0.026, -0.016), (-0.004, 0.034))):
        a, b = np.array(a), np.array(b)
        q = np.stack([x, z], axis=-1)
        t = np.clip((q - a) @ (b - a) / ((b - a) @ (b - a)), 0.0, 1.0)
        far = np.linalg.norm(q - a - t[..., None] * (b - a), axis=-1)
        d = d + 0.0008 * np.exp(-(far / 0.0014) ** 2) * (y < -0.004)
    return d


def surface(field, origin):
    """Naive surface nets: one vertex per cell that the surface crosses."""
    inside = field < 0.0
    corners = np.stack([inside[a:a + inside.shape[0] - 1, b:b + inside.shape[1] - 1, c:c + inside.shape[2] - 1]
                        for a in (0, 1) for b in (0, 1) for c in (0, 1)], axis=-1)
    crossed = corners.any(-1) & ~corners.all(-1)
    cells = np.argwhere(crossed)
    number = -np.ones(crossed.shape, dtype=int)
    number[tuple(cells.T)] = np.arange(len(cells))
    points = origin + (cells + 0.5) * CELL
    faces = []
    for axis in range(3):
        u, v = (axis + 1) % 3, (axis + 2) % 3
        step = np.zeros(3, dtype=int)
        step[axis] = 1
        low = inside[tuple(slice(0, s - step[n]) for n, s in enumerate(inside.shape))]
        high = inside[tuple(slice(step[n], None) for n in range(3))]
        for flip, change in ((False, low & ~high), (True, ~low & high)):
            at = np.argwhere(change)
            at = at[(at[:, u] > 0) & (at[:, v] > 0)]
            du, dv = np.zeros(3, dtype=int), np.zeros(3, dtype=int)
            du[u], dv[v] = 1, 1
            ring = [number[tuple((at - o).T)] for o in (du + dv, dv, 0 * du, du)]
            quad = np.stack(ring if not flip else ring[::-1], axis=1)
            faces.append(quad)
    quads = np.concatenate(faces)
    quads = quads[(quads >= 0).all(1)]
    return points, quads


def gradient(p, claws, e=0.0006):
    n = np.stack([hand(p + np.eye(3)[a] * e, claws) - hand(p - np.eye(3)[a] * e, claws) for a in range(3)], axis=-1)
    return n / np.maximum(np.linalg.norm(n, axis=-1, keepdims=True), 1e-9)


def step(low, high, x):
    t = np.clip((x - low) / (high - low), 0.0, 1.0)
    return t * t * (3.0 - 2.0 * t)


def weights(p, claws):
    """Weight per bone, and how far along its finger every point lies: < 0 palm."""
    dist = np.stack([finger(p, i, claws) for i in range(5)], axis=-1)
    near = np.argmin(dist, axis=-1)
    out = np.zeros((len(p), 15))
    along = np.full(len(p), -1.0)
    tip = np.full(len(p), -1.0)
    for i in range(5):
        mine = near == i
        at, basis, lengths = FRAMES[i]
        s = -((p[mine] - at) @ basis)[:, 2]
        first = 1 + i * 3
        if i < 4:
            on = [step(-0.008, 0.007, s), step(-0.0055, 0.0055, s - lengths[0]), step(-0.005, 0.005, s - lengths[0] - lengths[1])]
        else:
            on = [step(-0.022, 0.012, s) * step(0.016, 0.004, dist[mine, 4]), step(-0.006, 0.006, s - lengths[0])]
        rest = np.zeros((mine.sum(), 15))
        rest[:, 0] = 1.0 - on[0]
        for n in range(len(on)):
            after = on[n + 1] if n + 1 < len(on) else 0.0
            rest[:, first + n] = on[n] * (1.0 - after)
        out[mine] = rest
        along[mine] = s - 0.006
        tip[mine] = s - (lengths[0] + lengths[1] if i < 4 else lengths[0]) - 0.001
        if i == 4:
            along[mine] = np.minimum(s - 0.004, 0.010 - dist[mine, 4])
    return out, along, tip


def split(data, tris, value):
    """Cuts triangles where `value` changes its sign. Returns the new data and the triangles of both sides."""
    keep, over = [], []
    rows = [data]
    count = len(data)
    v = value(data)
    cache = {}

    def cut(a, b):
        nonlocal count
        key = (min(a, b), max(a, b))
        if key not in cache:
            t = v[a] / (v[a] - v[b])
            rows.append((data[a] * (1 - t) + data[b] * t)[None])
            cache[key] = count
            count += 1
        return cache[key]

    for tri in tris:
        up = [v[i] >= 0.0 for i in tri]
        if all(up) or not any(up):
            (over if up[0] else keep).append(tri)
            continue
        lone = next(n for n in range(3) if up.count(up[n]) == 1)
        a, b, c = tri[lone], tri[(lone + 1) % 3], tri[(lone + 2) % 3]
        ab, ac = cut(a, b), cut(a, c)
        (over if up[lone] else keep).append([a, ab, ac])
        (keep if up[lone] else over).extend([[ab, b, c], [ab, c, ac]])
    return np.concatenate(rows), keep, over


def build(claws):
    low, high = np.array([-0.088, -0.040, -0.158]), np.array([0.066, 0.036, 0.080])
    axes = [np.arange(low[a], high[a], CELL) for a in range(3)]
    grid = np.stack(np.meshgrid(*axes, indexing="ij"), axis=-1)
    field = np.stack([hand(row, claws) for row in grid])
    points, quads = surface(field, low)
    for _ in range(4):
        n = gradient(points, claws)
        points = points - n * np.clip(hand(points, claws), -CELL, CELL)[:, None] * 0.8
    n = gradient(points, claws)
    # Hollows get dark, tips of the knuckles bright.
    open_ = sum(np.clip(hand(points + n * reach, claws) / reach, 0.0, 1.0) for reach in (0.002, 0.005, 0.010)) / 3.0
    tone = np.clip(0.42 + 0.58 * open_ ** 1.3, 0.0, 1.0)
    w, along, tip = weights(points, claws)
    tris = np.concatenate([quads[:, [0, 1, 2]], quads[:, [0, 2, 3]]])
    normal = np.cross(points[tris[:, 1]] - points[tris[:, 0]], points[tris[:, 2]] - points[tris[:, 0]])
    if (normal * n[tris[:, 0]]).sum() > 0:
        tris = tris[:, ::-1]  # Godot wants the front clockwise.
    # The open end inside the sleeve is not seen.
    tris = tris[points[tris][:, :, 2].min(1) < 0.0735]
    data = np.concatenate([points, n, tone[:, None], w, along[:, None], tip[:, None]], axis=1)
    data, palm, rest = split(data, tris.tolist(), lambda d: d[:, 22])
    data, fingers, tips = split(data, rest, lambda d: d[:, 23])
    surfaces = []
    for part in (palm, fingers, tips):
        if not part:
            surfaces.append({})
            continue
        used, index = np.unique(np.array(part), return_inverse=True)
        d = data[used]
        best = np.argsort(-d[:, 7:22], axis=1)[:, :4]
        share = np.take_along_axis(d[:, 7:22], best, axis=1)
        share /= share.sum(1, keepdims=True)
        unit = d[:, 3:6] / np.linalg.norm(d[:, 3:6], axis=1, keepdims=True)
        surfaces.append({"points": d[:, :3].round(6).ravel().tolist(), "normals": unit.round(4).ravel().tolist(),
                         "tone": d[:, 6].round(3).tolist(), "bones": best.ravel().tolist(), "weights": share.round(4).ravel().tolist(),
                         "index": index.ravel().tolist()})
    print("claws" if claws else "plain", [len(s.get("index", [])) // 3 for s in surfaces])
    return surfaces


if __name__ == "__main__":
    rests = [{"at": f[0].tolist(), "basis": f[1].ravel().tolist(), "lengths": f[2]} for f in FRAMES]
    json.dump({"plain": build(False), "claws": build(True), "rests": rests}, open(sys.argv[1], "w"))
