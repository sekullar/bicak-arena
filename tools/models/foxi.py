"""Numbers of Foxi for rig_model.py, seen from the middle of the body."""
import numpy as np
from hand import fist

HEIGHT = 1.90
TRIANGLES, TEXTURE, HEAD_DETAIL = 26000, 2048, 1.6
VOXEL, GAP = 0.0026, 2
GAMMA = 0.88
CENTRE = (0.057, -0.205, 0.0)
JOINTS = {
    'hips': (0, 0.0, -0.020), 'waist': (0, 0.0, 0.055), 'neck': (0, 0.0, 0.290),
    'shoulder': (0.125, 0.010, 0.215), 'elbow': (0.208, 0.010, 0.105), 'wrist': (0.280, -0.020, -0.020), 'grip': (0.293, -0.045, -0.062),
    'hip': (0.068, 0.0, -0.030), 'knee': (0.088, -0.005, -0.225), 'ankle': (0.097, 0.025, -0.430),
}
SOFT = {'shoulder': 0.020, 'neck': 0.012, 'elbow': 0.18, 'wrist': 0.08, 'waist': 0.030, 'knee': 0.028, 'ankle': 0.014}
ARM_LINE = [(0.28, 0.094), (0.23, 0.098), (0.15, 0.106), (0.10, 0.120), (0.05, 0.150), (0.0, 0.178), (-0.05, 0.195), (-0.11, 0.205)]
ARM_FLOOR, ARM_CEILING, ARMPIT = -0.115, 0.284, 0.125
HEAD_WIDTH = 0.145
LEG_TOP, LEG_FULL, LEG_GAP, CROTCH = 0.010, -0.110, 0.045, -0.118
TAIL = [(-0.010, 0.070, 0.005), (-0.060, 0.170, -0.010), (-0.150, 0.310, 0.020), (-0.245, 0.400, 0.110), (-0.305, 0.440, 0.200), (-0.385, 0.500, 0.290)]
CAPE = {
    'columns': (-1.0, 0.0, 1.0), 'rows': (0.235, 0.170, 0.105, 0.040), 'held': 0.245,
    'spread': [(0.25, 0.120), (0.12, 0.150), (0.03, 0.135)], 'depth': [(0.25, 0.085), (0.12, 0.120), (0.03, 0.180)],
}
CAPE_FREE = 0.110
CUT_ARMS = False
PHOTO = True
# Column of the middle of the face in the picture and pixels for one unit there: the tail widens the model.
PHOTO_X = (490.5, 700)
APRON = (0, -0.070, -0.008)


def is_tail(x, y, z, tint):
    r, g, b = tint.T
    fur = (r > 1.15 * b)
    return ((y > 0.190) | (y > 0.105) & (z < 0.060) & fur | (y > 0.062) & fur & (z < 0.040) & (z > -0.045) & (x < 0.050) & (x > -0.080)) & (z > -0.10)


def is_cape(x, y, z, tint):
    r, g, b = tint.T
    purple = (b > 1.15 * g) & (b > 0.9 * r)
    return (z < 0.262) & (z > 0.018) & ((y > np.interp(z, [0.02, 0.15, 0.26], [0.074, 0.070, 0.066])) | purple & (y > -0.035) & (x > 0.105))


def is_apron(x, y, z, tint):
    r, g, b = tint.T
    return (z < -0.022) & (z > -0.150) & (x < 0.042) & (y < -0.062) & (b > 1.15 * g)


def glows(c, p, seen):
    x, y, z = np.moveaxis(p, -1, 0); r, g, b = np.moveaxis(seen, -1, 0)
    return (y < -0.050) & (np.abs(x) < 0.070) & (z > 0.325) & (z < 0.385) & (b > 1.25 * g) & (r > 1.10 * g) & (b > 0.32)


def close_hand(p):
    return fist(p, (0.311, -0.045, -0.055), (0.05, 0, -1), (-1, 0, 0), 0.018, p[:, 0] < 0.275)
