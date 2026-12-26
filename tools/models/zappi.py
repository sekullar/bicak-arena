"""Numbers of Zappi for rig_model.py."""
import numpy as np
from hand import fist

HEIGHT = 1.86
TRIANGLES, TEXTURE, HEAD_DETAIL = 25000, 2048, 1.6
VOXEL, GAP = 0.0024, 2
GAMMA = 0.86
PHOTO = True
JOINTS = {
    'hips': (0, -0.010, -0.030), 'waist': (0, -0.010, 0.010), 'neck': (0, -0.020, 0.262),
    'shoulder': (0.128, 0.0, 0.200), 'elbow': (0.205, 0.0, 0.085), 'wrist': (0.268, -0.040, -0.010), 'grip': (0.283, -0.075, -0.070),
    'hip': (0.066, -0.010, -0.050), 'knee': (0.092, -0.015, -0.260), 'ankle': (0.108, 0.010, -0.425),
}
SOFT = {'shoulder': 0.022, 'neck': 0.012, 'elbow': 0.20, 'wrist': 0.10, 'waist': 0.028, 'knee': 0.028, 'ankle': 0.014}
ARM_LINE = [(0.26, 0.108), (0.20, 0.114), (0.15, 0.116), (0.10, 0.122), (0.05, 0.138), (0.0, 0.170), (-0.05, 0.205), (-0.13, 0.215)]
ARM_FLOOR, ARM_CEILING, ARMPIT = -0.130, 0.255, 0.100
HEAD_WIDTH = 0.150
LEG_TOP, LEG_FULL, LEG_GAP, CROTCH = -0.020, -0.145, 0.045, -0.150
# From the back to the tip, which lies on the right.
TAIL = [(-0.004, 0.065, -0.050), (-0.010, 0.105, -0.120), (-0.030, 0.140, -0.215), (-0.085, 0.140, -0.290), (-0.165, 0.110, -0.325),
        (-0.245, 0.080, -0.295), (-0.278, 0.062, -0.235), (-0.262, 0.050, -0.190)]


def head_shift(x, y, z):
    # The jaw hangs in front of the collar.
    return np.where(y < -0.080, 0.012, np.where(z < 0.300, -0.040, 0.0))


def is_tail(x, y, z, tint):
    near = np.zeros(len(x), bool); p = np.stack([x, y, z], 1); line = np.array(TAIL)
    for i in range(len(line) - 1):
        a, d = line[i], line[i + 1] - line[i]; t = np.clip((p - a) @ d / (d @ d), 0, 1)
        near |= np.linalg.norm(p - a - t[:, None] * d, axis=1) < 0.036
    return near & (y > np.interp(x, [-0.21, -0.14, 0.0], [0.0, 0.066, 0.066]))


def glows(c, p, seen):
    x, y, z = np.moveaxis(p, -1, 0); r, g, b = np.moveaxis(seen, -1, 0)
    return (y < -0.060) & (np.abs(x) > 0.016) & (np.abs(x) < 0.056) & (z > 0.310) & (z < 0.368) & (r > 0.55) & (g > 0.38) & (b < 0.5 * r)


def close_hand(p):
    return fist(p, (0.303, -0.075, -0.065), (-0.1, 0, -1), (-1, 0, 0), 0.020, p[:, 0] < 0.262)
