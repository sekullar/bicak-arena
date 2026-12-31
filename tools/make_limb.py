"""The skin of the witch's broken arm: starved, veined, bruised and torn open at both ends.

Usage: python tools/make_limb.py   (needs numpy, Pillow). Computed, no licence attached.
"""
from pathlib import Path

import numpy as np
from PIL import Image

OUT = Path(__file__).resolve().parent.parent / "horror" / "blood"
W, H = 512, 1024
rng = np.random.default_rng(23)


def noise(across, along):
    """Smooth noise that closes around the limb."""
    fy, fx = np.fft.fftfreq(H)[:, None] * H, np.fft.fftfreq(W)[None, :] * W
    keep = np.exp(-((fx / across) ** 2 + (fy / along) ** 2))
    out = np.fft.ifft2(np.fft.fft2(rng.normal(size=(H, W))) * keep).real
    return (out - out.mean()) / out.std()


along = np.linspace(0, 1, H)[:, None] * np.ones((1, W))
blotch, pores, tendon = noise(4, 6), noise(90, 170), noise(9, 2)
wrinkle = noise(7, 70)
veins = np.zeros((H, W))
for wide, strength in ((5, 1.0), (10, 0.6)):
    veins += strength * np.exp(-(noise(wide, wide * 1.1) / 0.075) ** 2)
veins *= np.clip(0.6 + 0.5 * noise(3, 4), 0, 1)
end = np.minimum(along, 1 - along)
torn = np.clip((0.12 + 0.045 * noise(9, 14) - end) / 0.035, 0, 1)
seep = np.clip((0.25 + 0.09 * noise(12, 4) - end) / 0.1, 0, 1) * 0.65

height = 1.3 * tendon + 0.22 * wrinkle + 0.035 * pores + 1.2 * veins - 1.6 * torn + 0.5 * torn * noise(30, 40)
colour = np.array([0.43, 0.375, 0.34])[None, None] * (1 + 0.10 * blotch + 0.05 * tendon + 0.03 * wrinkle + 0.02 * pores)[..., None]


def lay(over, much):
    global colour
    colour = colour * (1 - much[..., None]) + np.array(over)[None, None] * much[..., None]


lay([0.30, 0.20, 0.27], np.clip(blotch - 0.5, 0, 1) * 0.55)
lay([0.24, 0.22, 0.30], np.clip(veins, 0, 1) * 0.55)
lay([0.22, 0.02, 0.02], seep)
lay([0.16, 0.012, 0.012], torn)
Image.fromarray((np.clip(colour, 0, 1) * 255).astype("uint8")).save(OUT / "limb.png")
dx = (np.roll(height, -1, 1) - np.roll(height, 1, 1)) * 1.6
dy = np.gradient(height, axis=0) * 1.6
normal = np.dstack([-dx, dy, np.ones_like(height)])
normal /= np.linalg.norm(normal, axis=2, keepdims=True)
Image.fromarray(((normal * 0.5 + 0.5) * 255).astype("uint8")).save(OUT / "limb_normal.png")
rough = np.clip(0.62 - 0.42 * np.maximum(torn, seep) + 0.04 * pores, 0.12, 1)
Image.fromarray((rough * 255).astype("uint8")).save(OUT / "limb_rough.png")
print("made")
