"""Numbers of Hanz for rig_model.py."""
import numpy as np

HEIGHT = 1.95
TRIANGLES = 24000
TEXTURE = 2048
HEAD_DETAIL = 1.7
VOXEL = 0.0024
# Gaps in the raw surface up to twice this many voxels are closed.
GAP = 2
JOINTS = {
    'hips': (0, 0, -0.030), 'waist': (0, 0, 0.012), 'neck': (0, 0.010, 0.272),
    'shoulder': (0.132, 0.010, 0.222), 'elbow': (0.205, 0.0, 0.112), 'wrist': (0.262, -0.030, 0.012), 'grip': (0.270, -0.072, -0.035),
    'hip': (0.075, 0.0, -0.040), 'knee': (0.095, -0.010, -0.272), 'ankle': (0.105, 0.005, -0.462),
}
SOFT = {'shoulder': 0.022, 'neck': 0.014, 'elbow': 0.20, 'wrist': 0.10, 'waist': 0.030, 'knee': 0.030, 'ankle': 0.012}
# Border between trunk and arm: distance from the middle by height.
ARM_LINE = [(0.30, 0.112), (0.22, 0.122), (0.14, 0.122), (0.10, 0.130), (0.05, 0.165), (0.0, 0.215), (-0.12, 0.225)]
ARM_FLOOR, ARM_CEILING, ARMPIT = -0.12, 0.290, 0.10
HEAD_WIDTH = 0.112
LEG_TOP, LEG_FULL, LEG_GAP, CROTCH = 0.0, -0.150, 0.055, -0.150
CAPE = {
    'columns': (-1.0, 0.0, 1.0), 'rows': (0.215, 0.070, -0.075, -0.220, -0.385), 'held': 0.225,
    'spread': [(0.25, 0.10), (0.10, 0.12), (-0.10, 0.155), (-0.385, 0.225)],
    'depth': [(0.25, 0.075), (0.10, 0.080), (-0.10, 0.090), (-0.385, 0.110)],
}
GLOW = [((0.0225, -0.080, 0.3412), (0.0115, 0.03, 0.0048))]


CAPE_FREE = 0.06


def is_cape(x, y, z, tint):
    line = np.interp(z, [-0.40, -0.30, -0.10, 0.05, 0.15, 0.24], [0.030, 0.042, 0.052, 0.052, 0.060, 0.066])
    r, g, b = tint.T
    cloth = (b > 1.6 * r + 0.04) | (np.minimum(np.minimum(r, g), b) > 0.30)
    behind = (y > line) & (x < np.interp(z, [-0.1, 0.1, 0.2], [0.30, 0.150, 0.128]))
    # Below the armour plates only the cloth is blue or white; its edges reach forwards beside the legs.
    low = (z < -0.10) & cloth & ((y > 0.0) | (x > 0.165))
    beside = (z >= -0.10) & (z < 0.08) & cloth & (y > 0.012) & (x > np.interp(z, [-0.10, 0.0, 0.08], [0.150, 0.128, 0.122])) & (x < np.interp(z, [-0.12, 0.0, 0.05], [0.235, 0.205, 0.160]))
    dark = (z < -0.10) & ~cloth & (y < line + 0.03)
    # Its lining lies on the back and on the sleeves and would go along with them. Cords on the plates are greyer.
    lining = (z >= 0.030) & (z < 0.250) & (y > 0.012) & (x < 0.172) & (b > 3.0 * r) & (b > 0.14)
    return (z < 0.262) & (z > -0.415) & ((behind & ~dark) | low | beside | lining | stained(x, y, z))


def stained(x, y, z):
    """Where the raw sleeves bulge through the edges of the cape."""
    return (z > 0.040) & (z < 0.215) & (x > 0.080) & (x < np.interp(z, [0.040, 0.215], [0.140, 0.126])) & (y > 0.044)


def repaint(c, p):
    x, y, z = np.moveaxis(p, -1, 0); x = np.abs(x)
    blue = np.median(c[(z > 0.08) & (z < 0.20) & (x < 0.07) & (y > 0.070)], 0)
    return np.where((stained(x, y, z) & (c[..., 2] < 0.55 * blue[2]))[..., None], blue, c)


def close_hand(p):
    """Rolls the fingers around a hilt that runs forwards through the hand."""
    x, z = p[:, 0].copy(), p[:, 2].copy()
    top, middle, radius = -0.036, 0.292, 0.021
    finger = (z < top) & (x > 0.266)
    turn = np.clip((top - z) / radius, 0, 3.3)
    reach = np.maximum(radius + (x - middle), 0.004)
    p[:, 0] = np.where(finger, middle - radius + reach * np.cos(turn), x)
    p[:, 2] = np.where(finger, top - reach * np.sin(turn), z)
    return p
