"""Numbers of Bulli for rig_model.py. His legs do not bend, so their joints form a straight line."""
import numpy as np
from hand import fist

HEIGHT = 2.02
TRIANGLES, TEXTURE, HEAD_DETAIL = 24000, 2048, 1.6
VOXEL, GAP = 0.0028, 2
JOINTS = {
    'hips': (0, 0.0, -0.090), 'waist': (0, 0.0, -0.030), 'neck': (0, -0.080, 0.280),
    'shoulder': (0.220, 0.020, 0.245), 'elbow': (0.300, 0.025, 0.035), 'wrist': (0.345, -0.010, -0.105), 'grip': (0.347, -0.032, -0.172),
    'hip': (0.110, 0.0, -0.130), 'knee': (0.125, 0.0, -0.300), 'ankle': (0.137, 0.0, -0.430),
}
SOFT = {'shoulder': 0.030, 'neck': 0.022, 'elbow': 0.18, 'wrist': 0.10, 'waist': 0.035, 'knee': 0.040, 'ankle': 0.015}
ARM_LINE = [(0.36, 0.152), (0.25, 0.162), (0.15, 0.172), (0.08, 0.184), (0.03, 0.196), (-0.05, 0.212), (-0.30, 0.222)]
ARM_FLOOR, ARM_CEILING, ARMPIT = -0.30, 0.365, 0.060
ARM_SPREAD = (0.26, 60)


def HEAD_WIDTH(x, y, z):
    return np.where(y < -0.126, 0.215, 0.150)


LEG_TOP, LEG_FULL, LEG_GAP, CROTCH = -0.080, -0.190, 0.050, -0.180
CAPE = {
    'columns': (-1.0, 0.0, 1.0), 'rows': (-0.105, -0.190, -0.275, -0.360), 'held': -0.100,
    'spread': [(-0.10, 0.050), (-0.36, 0.066)], 'depth': [(-0.10, 0.100), (-0.36, 0.106)],
}
TAIL = [(0.035, 0.100, -0.110), (0.075, 0.150, -0.170), (0.125, 0.195, -0.240), (0.185, 0.225, -0.300), (0.300, 0.220, -0.370)]
APRON = (0, -0.110, -0.115)


CAPE_FREE = -0.130
GAMMA = 0.86


def head_shift(x, y, z):
    return np.maximum(-(y + 0.100), 0) * 1.9 * (z > 0.158)


def is_tail(x, y, z, tint):
    return (x > -0.03) & (z < -0.095) & (z > -0.40) & ((y > np.where(z < -0.32, 0.160, 0.119)) | (x > 0.205) & (y > 0.10) & (z < -0.26))


def is_cape(x, y, z, tint):
    return (z < -0.095) & (x < 0.085) & (y > 0.086)


def is_apron(x, y, z, tint):
    return (z < -0.105) & (x < np.interp(z, [-0.37, -0.15, -0.10], [0.070, 0.082, 0.082])) & (y < np.interp(x, [0.0, 0.05, 0.08], [-0.040, -0.075, -0.108]))


def close_hand(p):
    # The thumb comes around the hilt from the other side.
    thumb = p[:, 0] < 0.305
    p = fist(p, (0.262, -0.075, -0.150), (0.2, 0, -1), (1, 0, 0), 0.050, ~thumb, 1.5)
    return fist(p, (0.383, -0.032, -0.165), (-0.15, 0, -1), (-1, 0, 0), 0.036, thumb)
