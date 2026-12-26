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
    return np.where((np.hypot(x, y + 0.045) > 0.069) & (z < 0.347), -0.5, 0.0)


def is_cape(x, y, z, tint):
    r, g, b = tint.T
    red = (r > 0.05) & (r > 1.9 * g) & (r > 1.7 * b)
    legs = (np.hypot(x - 0.09, y + 0.005) < 0.060) & (z < -0.05)
    outside = (np.hypot(x / np.interp(-z, [0, 0.1, 0.32], [0.096, 0.121, 0.168]), (y + 0.015) / np.interp(-z, [0, 0.1, 0.32], [0.056, 0.075, 0.100])) > 1.0)
    return (z < -0.010) & (z > -0.340) & (x < np.interp(-z, [0, 0.1, 0.2], [0.130, 0.180, 0.225])) & ((red & ~legs) | outside & (z < -0.02) & ((y > -0.035) | (x > np.interp(-z, [0, 0.1, 0.32], [0.098, 0.120, 0.175]))))


def is_flame(p):
    x, y, z = np.moveaxis(p, -1, 0)
    face = (y < np.interp(z, [0.34, 0.37, 0.405, 0.42], [-0.030, -0.045, -0.052, -0.110])) & (np.abs(x) < 0.056)
    return (z > 0.349) & (np.hypot(x, y) < 0.13) & ~face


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
