"""Numbers of Shad for rig_model.py."""
import numpy as np
from hand import fist

HEIGHT = 1.97
TRIANGLES, TEXTURE, HEAD_DETAIL = 26000, 2048, 1.6
VOXEL, GAP = 0.0024, 2
GAMMA = 0.74
PHOTO = True
JOINTS = {
    'hips': (0, -0.015, 0.0), 'waist': (0, -0.015, 0.070), 'neck': (0, -0.010, 0.330),
    'shoulder': (0.128, 0.0, 0.250), 'elbow': (0.200, 0.0, 0.130), 'wrist': (0.248, -0.045, 0.015), 'grip': (0.262, -0.078, -0.040),
    'hip': (0.072, -0.015, -0.030), 'knee': (0.108, -0.030, -0.235), 'ankle': (0.150, -0.010, -0.435),
}
SOFT = {'shoulder': 0.022, 'neck': 0.014, 'elbow': 0.20, 'wrist': 0.10, 'waist': 0.030, 'knee': 0.028, 'ankle': 0.014}
ARM_LINE = [(0.45, 0.112), (0.33, 0.098), (0.25, 0.108), (0.20, 0.116), (0.15, 0.130), (0.10, 0.152), (0.05, 0.172), (0.0, 0.190), (-0.10, 0.200)]
ARM_FLOOR, ARM_CEILING, ARMPIT = -0.100, 0.460, 0.165
HEAD_WIDTH = 0.092
LEG_TOP, LEG_FULL, LEG_GAP, CROTCH = 0.020, -0.100, 0.045, -0.130
CAPE = {
    'columns': (-1.0, 0.0, 1.0), 'rows': (0.200, 0.080, -0.050, -0.180, -0.330), 'held': 0.215,
    'spread': [(0.24, 0.100), (0.10, 0.130), (-0.10, 0.180), (-0.38, 0.230)],
    'depth': [(0.24, 0.070), (0.10, 0.070), (-0.10, 0.090), (-0.38, 0.110)],
}
CAPE_FREE = 0.130
APRON = (0, -0.095, 0.030)


def head_shift(x, y, z):
    # The chin of the mask hangs below the neck joint and would tear off when the head turns.
    tip = (x < 0.032) & (y < -0.082) & (z > 0.308)
    return np.where(tip, 0.036, np.where((x < 0.045) & (y < -0.075) & (z > 0.322), 0.016, 0.0))


def is_cape(x, y, z, tint):
    r, g, b = tint.T
    green = (g > 1.12 * r) & (g > 1.12 * b) & (g > 0.03)
    back = y > np.interp(z, [-0.38, -0.25, 0.0, 0.10, 0.24], [0.045, 0.045, 0.040, 0.044, 0.060])
    side = green & (x > 0.112) & (y > np.interp(z, [-0.3, 0.0, 0.2], [0.010, 0.012, 0.030]))
    wraps = (z < -0.270) & (np.hypot(x - np.interp(-z, [0.27, 0.45], [0.118, 0.152]), y + 0.015) < 0.062)
    return (z < 0.235) & (z > -0.390) & (back | side | (x > 0.190) & (z < -0.12)) & ~wraps & ~((x > 0.130) & (z > 0.16) & (y < 0.062))


def is_apron(x, y, z, tint):
    r, g, b = tint.T
    green = (g > 1.08 * r) & (g > 1.08 * b)
    return (z < 0.035) & (z > -0.385) & (x < 0.050) & (y < -0.060) & (green | (z < -0.14) & (x < 0.035))


def glows(c, p, seen):
    x, y, z = np.moveaxis(p, -1, 0); r, g, b = np.moveaxis(seen, -1, 0)
    line = (g > 0.55) & (g > 1.45 * r) & (g > 1.20 * b)
    own = (c[..., 1] > 0.30) & (c[..., 1] > 1.8 * c[..., 0]) & (c[..., 1] > 1.6 * c[..., 2])
    return (line & (y < -0.030)) | own & (y < 0.020)


def close_hand(p):
    return fist(p, (0.283, -0.078, -0.035), (-0.1, 0, -1), (-1, 0, 0), 0.021, p[:, 0] < 0.236)
