"""Numbers of Windy for rig_model.py."""
import numpy as np
from hand import fist

HEIGHT = 1.88
TRIANGLES, TEXTURE, HEAD_DETAIL = 24000, 2048, 1.8
VOXEL, GAP = 0.0024, 2
JOINTS = {
    'hips': (0, 0.010, -0.015), 'waist': (0, 0.012, 0.080), 'neck': (0, 0.020, 0.345),
    'shoulder': (0.125, 0.020, 0.258), 'elbow': (0.215, 0.015, 0.125), 'wrist': (0.262, -0.020, 0.045), 'grip': (0.267, -0.052, -0.008),
    'hip': (0.068, 0.005, -0.025), 'knee': (0.085, 0.0, -0.215), 'ankle': (0.098, 0.028, -0.425),
}
SOFT = {'shoulder': 0.020, 'neck': 0.010, 'elbow': 0.20, 'wrist': 0.10, 'waist': 0.030, 'knee': 0.028, 'ankle': 0.014}
ARM_LINE = [(0.32, 0.098), (0.25, 0.104), (0.20, 0.106), (0.15, 0.114), (0.12, 0.130), (0.05, 0.165), (0.0, 0.185), (-0.08, 0.200)]
ARM_FLOOR, ARM_CEILING, ARMPIT = -0.08, 0.330, 0.135
HEAD_WIDTH = 0.100
LEG_TOP, LEG_FULL, LEG_GAP, CROTCH = 0.030, -0.060, 0.040, -0.062
CAPE = {
    'columns': (-80, -40, 0, 40, 80), 'rows': (0.015, -0.040, -0.095, -0.150), 'held': 0.020, 'middle': 0.0,
    'spread': [(0.02, 0.110), (-0.15, 0.142)], 'depth': [(0.02, 0.062), (-0.15, 0.092)],
}


CAPE_FREE = -0.020
GAMMA = 0.84
PHOTO = True


def is_cape(x, y, z, tint):
    low, high = tint.min(1), tint.max(1)
    white = (low > 0.30) & (low > high * 0.72)
    return (z < 0.032) & (z > -0.175) & (y > -0.045) & (x < 0.175) & (white | (x > 0.128) & (z < -0.10) | (y > 0.066) & (z < 0.02))


def repaint(c, p):
    """The back plate is plain teal instead of the golden stains."""
    x, y, z = np.moveaxis(p, -1, 0)
    stain = (y > 0.045) & (np.abs(x) < 0.098) & (z > 0.145) & (z < 0.312) & (c[..., 0] > c[..., 2] * 1.0)
    shade = c.mean(-1, keepdims=True)
    return np.where(stain[..., None], np.clip(shade * np.array([0.30, 1.18, 1.22]), 0, 1), c)


def glows(c, p, seen):
    x, y, z = np.moveaxis(p, -1, 0)
    screen = (np.abs(x) < 0.030) & (np.abs(z - 0.235) < 0.030) | (np.abs(x) < 0.024) & (np.abs(z - 0.048) < 0.022)
    return screen & (y < -0.060) & (seen[..., 2] > 0.70) & (seen[..., 2] > seen[..., 0] * 1.10)


def close_hand(p):
    return fist(p, (0.285, -0.052, -0.008), (0.0, -0.1, -1), (-1, 0, 0), 0.018, p[:, 0] < 0.252)
