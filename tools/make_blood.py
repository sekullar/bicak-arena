"""Computes the blood of the horror mode into horror/blood/: no photographs, nothing borrowed.

splat_0..3.png with _normal and _orm   four different stains
drip.png with _normal and _orm         one run of blood down a wall
burst.png                              4 x 4 frames of a sheet of liquid tearing apart: normal in rg, thickness in b, cover in a
"""
import os

import numpy as np
from PIL import Image

OUT = os.path.join(os.path.dirname(__file__), "..", "horror", "blood")
os.makedirs(OUT, exist_ok=True)


def field(size, blobs):
    """Sum of round drops [x, y, radius] in 0..1 space; 1 is the surface of the liquid."""
    y, x = np.mgrid[0:size, 0:size].astype(np.float32) / size
    total = np.zeros((size, size), np.float32)
    for bx, by, r in blobs:
        reach = int(np.ceil(r * 5 * size))
        cx, cy = int(bx * size), int(by * size)
        x0, x1, y0, y1 = max(cx - reach, 0), min(cx + reach, size), max(cy - reach, 0), min(cy + reach, size)
        if x0 >= x1 or y0 >= y1:
            continue
        d = ((x[y0:y1, x0:x1] - bx) ** 2 + (y[y0:y1, x0:x1] - by) ** 2) / (r * r)
        total[y0:y1, x0:x1] += np.clip(1 - d / 6.25, 0, 1) ** 2 * 1.417
    return total


def soft(a, b, v):
    t = np.clip((v - a) / (b - a), 0, 1)
    return t * t * (3 - 2 * t)


def dome(total):
    """Height of the liquid: steep at the rim, flat in the middle, as surface tension has it."""
    return np.sqrt(np.clip(total - 1.0, 0, 1.2) / 1.2)


def normals(height, strength):
    gy, gx = np.gradient(height)
    n = np.dstack([-gx * strength, gy * strength, np.ones_like(height)])
    n /= np.linalg.norm(n, axis=2, keepdims=True)
    return n * 0.5 + 0.5


def grain(size, cells, rng):
    low = Image.fromarray((rng.random((cells, cells)) * 255).astype(np.uint8))
    return np.asarray(low.resize((size, size), Image.BICUBIC), np.float32) / 255


def splat(rng, size):
    """A ragged body, short thin threads, and many drops that stretch away from where the blow fell."""
    blobs = []
    lean = rng.random() * 2 * np.pi
    way = np.array([np.cos(lean), np.sin(lean)])
    middle = 0.5 - way * 0.08
    for _ in range(46):
        a, d = rng.random() * 2 * np.pi, abs(rng.normal(0, 0.075))
        blobs.append((middle[0] + np.cos(a) * d, middle[1] + np.sin(a) * d, rng.uniform(0.008, 0.034)))
    for _ in range(330):
        # Most of it flies the way of the blow; the farther, the smaller and the longer.
        a = lean + rng.normal(0, 0.85) if rng.random() < 0.72 else rng.random() * 2 * np.pi
        far = min(0.05 + rng.exponential(0.125), 0.47)
        r = min(rng.lognormal(-5.35, 0.62), 0.017) * (1.15 - far)
        long = rng.uniform(1.0, 2.0 + far * 13.0) * r
        steps = max(int(long / (r * 0.55)), 1)
        for k in range(steps):
            t = k / steps
            # Round at the head, drawn out thin behind it.
            d = far - long * t
            blobs.append((middle[0] + np.cos(a) * d, middle[1] + np.sin(a) * d, r * (1.0 - 0.8 * t)))
    for _ in range(9):
        a, bend, far = lean + rng.normal(0, 1.2), rng.normal(0, 0.5), rng.uniform(0.1, 0.24)
        for k in range(60):
            t = k / 60
            turn = a + bend * t * t
            blobs.append((middle[0] + np.cos(turn) * (0.05 + far * t), middle[1] + np.sin(turn) * (0.05 + far * t),
                          0.0075 * (1 - t) + 0.0018 + 0.0022 * max(np.sin(t * 23 + bend * 9), 0)))
    total = field(size, blobs)
    # The rim follows the roughness of the wall.
    rough = 0.55 * grain(size, 26, rng) + 0.3 * grain(size, 70, rng) + 0.15 * grain(size, 160, rng)
    return total * (0.55 + 0.9 * rough)


def colour(height, cover, rng):
    # Thin blood is red, thick blood nearly black.
    size = height.shape[0]
    thick = np.clip(height * (0.75 + 0.5 * grain(size, 24, rng)), 0, 1)[..., None]
    rgb = np.array([0.40, 0.012, 0.010]) * (1 - thick) + np.array([0.085, 0.002, 0.003]) * thick
    return np.dstack([np.clip(rgb, 0, 1) ** (1 / 2.2), cover])


def save(name, data):
    Image.fromarray((np.clip(data, 0, 1) * 255 + 0.5).astype(np.uint8)).save(os.path.join(OUT, name), optimize=True)


rng = np.random.default_rng(7)
HALF = 512
for i in range(4):
    total = splat(rng, HALF)
    height, cover = dome(total), soft(0.94, 1.06, total)
    save(f"splat_{i}.png", colour(height, cover, rng))
    save(f"splat_{i}_normal.png", normals(height, 14.0))
    # Occlusion, roughness, metal.
    save(f"splat_{i}_orm.png", np.dstack([np.ones_like(height), 0.30 - 0.24 * soft(0.1, 0.6, height), np.zeros_like(height)]))

# A run: a thin film with a heavy drop at its lower end.
blobs, x = [], 0.5
for k in range(150):
    t = k / 150
    x += rng.normal(0, 0.0022) + (0.5 - x) * 0.03
    blobs.append((x, 0.03 + 0.86 * t, 0.011 + 0.003 * np.sin(t * 11) + 0.004 * t))
blobs += [(x, 0.885, 0.026), (x, 0.905, 0.03)]
total = field(512, blobs)
height, cover = dome(total), soft(0.94, 1.06, total)
crop = np.s_[:, 224:288]
save("drip.png", colour(height, cover, rng)[crop])
save("drip_normal.png", normals(height, 14.0)[crop])
save("drip_orm.png", np.dstack([np.ones_like(height), 0.28 - 0.22 * height, np.zeros_like(height)])[crop])

# The burst: threads and sheets thrown up in a fan, each a string of drops that tears as it flies.
FRAME = 256
threads = []
for _ in range(62):
    a = rng.normal(0, 0.8)
    threads.append((a, rng.uniform(0.35, 1.0), rng.uniform(0.35, 1.0), rng.uniform(0.6, 1.25), rng.random(26)))
sheet = np.zeros((FRAME * 4, FRAME * 4, 4), np.float32)
for frame in range(16):
    t = (frame + 0.6) / 16
    blobs = []
    for angle, speed, length, fat, jitter in threads:
        for k in range(26):
            along = 1.0 - length * k / 26
            reach = speed * along * (1 - np.exp(-3.2 * t)) * 0.62
            px = 0.5 + np.sin(angle) * reach + (jitter[k] - 0.5) * 0.07 * t + np.sin(k * 0.5 + jitter[1] * 9) * 0.02 * t
            py = 0.82 - np.cos(angle) * reach + 0.42 * t * t
            # Surface tension gathers a thread into beads while it thins out.
            bead = 1.0 + 1.5 * t * np.sin(k * 1.9 + jitter[0] * 9)
            r = 0.0088 * fat * (1 - 0.55 * t) * max(bead, 0.12) * (0.6 + 0.6 * along)
            blobs.append((px, py, r))
    total = field(FRAME, blobs)
    # Room to all sides, so that no frame bleeds into the next.
    y, x = np.mgrid[0:FRAME, 0:FRAME] / FRAME
    edge = soft(0, 0.05, np.minimum(np.minimum(x, 1 - x), np.minimum(y, 1 - y)))
    height, cover = dome(total * edge), soft(0.92, 1.08, total * edge)
    n = normals(height, 9.0)
    at = np.s_[(frame // 4) * FRAME:(frame // 4 + 1) * FRAME, (frame % 4) * FRAME:(frame % 4 + 1) * FRAME]
    sheet[at] = np.dstack([n[..., 0], n[..., 1], height, cover])
save("burst.png", sheet)
print("made", os.listdir(OUT))
