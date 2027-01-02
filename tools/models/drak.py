"""Numbers of Drak for rig_model.py. The hands stay open: the claws continue the fingers."""
import numpy as np

HEIGHT = 1.93
TRIANGLES, TEXTURE, HEAD_DETAIL = 25000, 2048, 1.9
VOXEL, GAP = 0.0024, 2
GAMMA = 0.76
PHOTO = True
JOINTS = {
    'hips': (0, -0.010, 0.0), 'waist': (0, -0.010, 0.070), 'neck': (0, -0.020, 0.345),
    'shoulder': (0.125, 0.005, 0.270), 'elbow': (0.195, 0.0, 0.150), 'wrist': (0.232, -0.030, 0.050), 'grip': (0.255, -0.045, -0.030),
    'hip': (0.068, -0.010, -0.015), 'knee': (0.088, -0.015, -0.225), 'ankle': (0.102, 0.010, -0.430),
}
SOFT = {'shoulder': 0.022, 'neck': 0.010, 'elbow': 0.20, 'wrist': 0.08, 'waist': 0.030, 'knee': 0.028, 'ankle': 0.014}
ARM_LINE = [(0.33, 0.112), (0.25, 0.114), (0.20, 0.102), (0.17, 0.101), (0.14, 0.110), (0.11, 0.118), (0.08, 0.130), (0.05, 0.145), (0.02, 0.160), (-0.10, 0.185)]
ARM_FLOOR, ARM_CEILING, ARMPIT = -0.10, 0.338, 0.155
HEAD_WIDTH = 0.200
LEG_TOP, LEG_FULL, LEG_GAP, CROTCH = 0.030, -0.052, 0.038, -0.055
CAPE = {
    'columns': (-1.0, -0.5, 0.0, 0.5, 1.0), 'rows': (0.250, 0.130, 0.010, -0.110, -0.230, -0.340), 'held': 0.262,
    'spread': [(0.26, 0.105), (0.10, 0.155), (-0.10, 0.185), (-0.34, 0.222)],
    'depth': [(0.26, 0.052), (0.10, 0.062), (-0.34, 0.095)],
}
CAPE_FREE = 0.150
# Sleeve and cape stay one surface over the armpit, or a gap opens under the raised arm.
CUT_BELOW = 0.170


def head_shift(x, y, z):
    # The high collar belongs to the shoulders.
    r = np.hypot(x, (y + 0.030) * 0.9)
    collar = (z < 0.480) & ((r > np.interp(z, [0.34, 0.38, 0.42, 0.45], [0.056, 0.066, 0.083, 0.100])) | (x > 0.102))
    # The front of the face reaches as far forward as the collar, but turns with the head.
    face = (x < 0.050) & (y < -0.055) & (z > 0.362)
    return np.where(collar & ~face, -0.5, 0.0)


def is_cape(x, y, z, tint):
    r, g, b = tint.T
    red = (r > 0.07) & (r > 2.2 * g) & (r > 2.0 * b)
    back = y > np.interp(z, [-0.34, -0.20, 0.0, 0.08, 0.14, 0.17, 0.25], [0.056, 0.050, 0.046, 0.042, 0.043, 0.0475, 0.050])
    # Its front edges curl around the sides below the elbows.
    side = (x > np.interp(z, [-0.38, -0.20, -0.05, 0.05, 0.12], [0.150, 0.148, 0.146, 0.142, 0.138])) & (z < 0.125) & (y > np.interp(z, [-0.10, 0.0, 0.05, 0.10, 0.12], [-0.060, 0.005, 0.021, 0.0295, 0.036]))
    lining = red & (z < 0.10) & (y > -0.060) & (x > 0.028) & (x < 0.150) | red & (z < 0.19) & (y > 0.0) & (x > 0.050) & (x < 0.160)
    # Between the shoulder blades and the sides the cape tucks in under itself.
    tuck = (z > 0.060) & (z < 0.175) & (x > 0.045) & (x < 0.145) & (y > 0.022)
    arm = (x > np.interp(z, [-0.10, -0.05, 0.0, 0.05, 0.10, 0.14, 0.17, 0.20, 0.25], [0.205, 0.195, 0.186, 0.176, 0.168, 0.160, 0.147, 0.130, 0.122])) & (z > -0.105) & (y < 0.075)
    boot = (np.hypot(x - 0.098, y - 0.018) < 0.052) & (z < -0.300)
    return (z < 0.262) & (z > -0.390) & (back | side | lining | tuck) & ~arm & ~boot


def repaint(c, p):
    """No red stain on the back of the cape."""
    x, y, z = np.moveaxis(p, -1, 0)
    stain = (y > 0.020) & (z > 0.170) & (z < 0.330) & (np.abs(x) < 0.125) & (c[..., 0] > 1.25 * c[..., 1])
    return np.where(stain[..., None], np.minimum(c.min(-1, keepdims=True), 0.035), c)


def glows(c, p, seen):
    x, y, z = np.moveaxis(p, -1, 0); r, g, b = np.moveaxis(seen, -1, 0)
    return (y < -0.060) & (np.abs(x) > 0.010) & (np.abs(x) < 0.045) & (z > 0.390) & (z < 0.425) & (r > 0.45) & (r > 1.35 * g) & (b < 0.5 * r)
