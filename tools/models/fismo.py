"""Numbers of Fismo for rig_model.py."""
import numpy as np
from hand import fist

HEIGHT = 1.98
TRIANGLES, TEXTURE, HEAD_DETAIL = 24000, 2048, 1.7
VOXEL, GAP = 0.0024, 2
JOINTS = {
    'hips': (0, -0.010, -0.030), 'waist': (0, -0.010, 0.025), 'neck': (0, -0.020, 0.275),
    'shoulder': (0.135, 0.0, 0.215), 'elbow': (0.205, -0.005, 0.100), 'wrist': (0.250, -0.045, 0.010), 'grip': (0.267, -0.085, -0.050),
    'hip': (0.070, -0.010, -0.045), 'knee': (0.092, -0.010, -0.255), 'ankle': (0.108, 0.010, -0.435),
}
SOFT = {'shoulder': 0.020, 'neck': 0.012, 'elbow': 0.20, 'wrist': 0.10, 'waist': 0.030, 'knee': 0.028, 'ankle': 0.014}
ARM_LINE = [(0.29, 0.098), (0.22, 0.112), (0.15, 0.120), (0.12, 0.125), (0.08, 0.142), (0.02, 0.165), (-0.03, 0.180), (-0.12, 0.196)]
ARM_FLOOR, ARM_CEILING, ARMPIT = -0.125, 0.300, 0.115
ARM_SPREAD = (0.13, 14)
HEAD_WIDTH = 0.150
LEG_TOP, LEG_FULL, LEG_GAP, CROTCH = 0.0, -0.100, 0.045, -0.108
CAPE = {
    'columns': (-130, -75, -25, 25, 75, 130), 'rows': (-0.020, -0.095, -0.170, -0.245, -0.320), 'held': -0.012, 'middle': -0.015,
    'spread': [(0.0, 0.104), (-0.10, 0.145), (-0.32, 0.200)], 'depth': [(0.0, 0.060), (-0.10, 0.085), (-0.32, 0.130)],
}


CAPE_FREE = -0.045
GAMMA = 0.80
PHOTO = True


def head_shift(x, y, z):
    # The collar stands around the head without turning with it.
    collar = (np.hypot(x, y + 0.045) > 0.069) & (z < 0.347)
    # The pointed chin reaches below the neck joint and far forward; it turns with the head all the same.
    chin = (x < 0.046) & (y < -0.055) & (z > 0.238) & (z < 0.320)
    return np.where(chin, 0.060, np.where(collar, -0.5, 0.0))


def is_cape(x, y, z, tint):
    r, g, b = tint.T
    red = (r > 0.05) & (r > 1.9 * g) & (r > 1.7 * b)
    legs = (np.hypot(x - 0.09, y + 0.005) < 0.060) & (z < -0.05)
    outside = (np.hypot(x / np.interp(-z, [0, 0.1, 0.32], [0.096, 0.121, 0.168]), (y + 0.015) / np.interp(-z, [0, 0.1, 0.32], [0.056, 0.075, 0.100])) > 1.0)
    return (z < -0.010) & (z > -0.340) & (x < np.interp(-z, [0, 0.1, 0.2], [0.130, 0.180, 0.225])) & ((red & ~legs) | outside & (z < -0.02) & ((y > -0.035) | (x > np.interp(-z, [0, 0.1, 0.32], [0.098, 0.120, 0.175]))))


def is_flame(p):
    x, y, z = np.moveaxis(p, -1, 0)
    face = (y < np.interp(z, [0.34, 0.37, 0.405, 0.42], [-0.030, -0.045, -0.052, -0.110])) & (np.abs(x) < 0.056)
    ragged = 0.349 + 0.007 * np.sin(np.arctan2(np.abs(x), y) * 13.0)
    return (z > ragged) & (np.hypot(x, y) < 0.13) & ~face


def repaint(c, p):
    """Flames burn from yellow at the head to red at the tips."""
    x, y, z = np.moveaxis(p, -1, 0); far = np.hypot(np.abs(x) * 1.1, y + 0.01)
    t = np.clip((z - 0.36) / 0.12 * 0.75 + (far - 0.05) / 0.05 * 0.35, 0, 1)[..., None]
    fire = np.array([1.0, 0.66, 0.16]) * (1 - t) + np.array([0.92, 0.20, 0.03]) * t
    stain = (c[..., 0] > 0.35) & (c[..., 1] > 0.75 * c[..., 0]) & (c[..., 2] < 0.45 * c[..., 0]) & (z < 0.03) & (z > -0.04)
    c = np.where(stain[..., None], c * np.array([0.45, 0.30, 0.8]), c)
    return np.where(is_flame(p)[..., None], fire, c)


def glows(c, p, seen):
    """Lava and eyes, taken from the picture, and the flames."""
    x, y, z = np.moveaxis(p, -1, 0); r, g, b = np.moveaxis(seen, -1, 0)
    fire = (r > 0.55) & (r - b > 0.38) & (g > 0.27 * r) & (g < 0.92 * r)
    bright = fire & (r > 0.78)
    arm = (np.abs(x) > np.interp(z, [-0.12, 0.05, 0.12, 0.22], [0.20, 0.155, 0.125, 0.115])) & (z < 0.23) & ((x < 0) | (z < 0.12))
    face = (y < -0.045) & (z > 0.25) & (np.abs(x) < 0.062)
    chest = (y < -0.050) & (np.abs(x) < 0.060) & (z > 0.02) & (z < 0.26)
    hem = (z < -0.16) & (np.abs(x) > 0.12)
    return fire & (arm | face) | bright & (chest | hem)


def close_hand(p):
    return fist(p, (0.287, -0.085, -0.045), (-0.1, 0, -1), (-1, 0, 0), 0.020, p[:, 0] < 0.246)


def face_of(x, y, z):
    """Front of the head below the flames, up to a ragged hairline."""
    hairline = 0.348 + 0.010 * np.abs(np.sin(np.abs(x) * 150.0))
    return (y < -0.030) & (np.abs(x) < 0.050) & (z > 0.240) & (z < hairline)


def finish(colour, light, p, there):
    """The picture lies askew on the head, so the face is drawn anew, the same on both sides. Lava cracks on the arms
    let them stand out against the dark chest."""
    x, y, z = np.moveaxis(p, -1, 0); a = np.abs(x)
    face = face_of(x, y, z) & there
    # Facets of basalt, each with its own shade, and a heavy brow above the eyes.
    spots = np.stack([a[face], y[face], z[face]], 1)
    random = np.random.default_rng(3)
    seeds = random.uniform((0.0, -0.11, 0.25), (0.055, -0.02, 0.36), (260, 3))
    far = np.stack([np.linalg.norm(spots - seed, axis=1) for seed in seeds], 1)
    nearest = far.argmin(1); two = np.partition(far, 1, axis=1)
    shade = random.uniform(0.075, 0.150, len(seeds))[nearest]
    shade = np.where(two[:, 1] - two[:, 0] < 0.0012, 0.045, shade)
    rock = np.zeros_like(a); rock[face] = shade
    brow = face & (np.abs(z - 0.3375 - (a - 0.016) * 0.42) < 0.0045) & (a > 0.003) & (a < 0.036)
    rock = np.where(brow, 0.21, rock)
    colour = np.where(face[..., None], rock[..., None] * np.array([1.0, 0.94, 0.92]), colour)
    light = np.where(face, 0.0, light)

    def paint(mask, tone, strength):
        nonlocal colour, light
        colour = np.where(mask[..., None], np.array(tone), colour); light = np.where(mask, strength, light)

    # Narrow eyes that fall towards the nose.
    lid = 0.3285 + (a - 0.018) * 0.42
    paint(face & (a > 0.0065) & (a < 0.031) & (z < lid + 0.0022) & (z > lid - 0.0062 * np.clip(1 - ((a - 0.019) / 0.0125) ** 2, 0, 1)), (1.0, 0.80, 0.28), 1.0)
    # A wide maw with fangs from above and below.
    share = np.clip(a / 0.027, 0, 1)
    middle = 0.2865 + 0.012 * share ** 2
    half = 0.0078 * (1 - share ** 2) + 0.0008
    teeth = np.abs(((a / 0.0075) % 1.0) - 0.5) * 2.0
    upper = middle + half - half * 1.15 * teeth
    lower = middle - half + half * 0.95 * (1 - teeth)
    paint(face & (a < 0.027) & (z < upper) & (z > lower), (1.0, 0.50, 0.07), 0.9)
    # Cracks that run from the eyes down the cheeks and over the brow.
    crack = lambda line, wide, low, high: face & (np.abs(a - line) < wide) & (z > low) & (z < high)
    paint(crack(0.026 + 0.004 * np.sin(z * 620), 0.0011, 0.299, 0.318), (1.0, 0.45, 0.06), 0.75)
    paint(crack(0.0022 * np.abs(np.sin(z * 500)), 0.0011, 0.340, 0.360), (1.0, 0.55, 0.10), 0.85)

    arm = there & (a > np.interp(z, [-0.12, 0.05, 0.12, 0.22], [0.20, 0.160, 0.135, 0.125])) & (z < 0.215) & (z > -0.010) & ((x < 0) | (z < 0.12))
    spots = np.stack([a[arm], y[arm], z[arm]], 1)
    if len(spots):
        seeds = np.random.default_rng(7).uniform((0.12, -0.11, -0.02), (0.29, 0.05, 0.22), (170, 3))
        first = np.full(len(spots), 9.0); second = np.full(len(spots), 9.0)
        for seed in seeds:
            far = np.linalg.norm(spots - seed, axis=1)
            second = np.minimum(second, np.maximum(first, far)); first = np.minimum(first, far)
        crack = np.zeros_like(arm); crack[arm] = second - first < 0.0028
        paint(crack, (1.0, 0.46, 0.06), 0.85)
    return colour, light


def reshape(co):
    """Makes face and chin the same on both sides."""
    x, y, z = co.T
    some = np.nonzero((y < -0.025) & (np.abs(x) < 0.052) & (z > 0.250) & (z < 0.350))[0]
    front = co[some]; mirrored = front * np.array([-1.0, 1.0, 1.0])
    far = np.linalg.norm(front[:, None] - mirrored[None], axis=2)
    weight = np.exp(-(far / 0.006) ** 2); weight /= np.maximum(weight.sum(1, keepdims=True), 1e-9)
    even = co.copy(); near = weight @ mirrored
    even[some] = np.where(far.min(1)[:, None] < 0.015, (front + near) / 2, front)
    # A shorter chin, less like a spike.
    low = (y < -0.055) & (np.abs(x) < 0.046) & (z > 0.238) & (z < 0.290)
    even[low, 2] = 0.290 - (0.290 - even[low, 2]) * 0.65
    return even
