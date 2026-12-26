"""Closes a modelled hand around a hilt."""
import numpy as np


def fist(p, knuckle, along, palm, radius, thumb, most=3.3):
    """Rolls everything beyond the knuckles around a hilt. `along` is the way of the straight fingers, `palm` the way
    from the back of the hand to its inside, `thumb` tells which points stay."""
    along = np.array(along, float); along /= np.linalg.norm(along)
    palm = np.array(palm, float); palm -= along * (palm @ along); palm /= np.linalg.norm(palm)
    off = p - np.array(knuckle, float)
    s, w = off @ along, off @ palm
    turn = np.clip(s / radius, 0, most)
    reach = np.maximum(radius - w, 0.004)
    moved = p - s[:, None] * along - w[:, None] * palm + palm * radius + reach[:, None] * (np.sin(turn)[:, None] * along - np.cos(turn)[:, None] * palm)
    return np.where(((s > 0) & ~thumb)[:, None], moved, p)
