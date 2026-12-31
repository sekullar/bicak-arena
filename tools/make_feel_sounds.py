"""Mixes the deep layers of hard hits and the sounds of a slide out of the recordings that are already in audio/.

Usage: python tools/make_feel_sounds.py
"""
import wave
from pathlib import Path

import numpy as np

RATE = 44100
AUDIO = Path(__file__).resolve().parent.parent / "audio"


def load(name, speed=1.0):
    """Mono samples, peak 1. speed < 1 is lower and longer."""
    with wave.open(str(AUDIO / f"{name}.wav")) as f:
        data = np.frombuffer(f.readframes(f.getnframes()), dtype="<i2").astype(float)[::f.getnchannels()]
        step = f.getframerate() / RATE * speed
    data = np.interp(np.arange(0, len(data) - 1, step), np.arange(len(data)), data)
    return data / np.abs(data).max()


def band(data, low, high):
    f = np.fft.rfftfreq(len(data), 1 / RATE)
    keep = 1 / (1 + (low / np.maximum(f, 1)) ** 4) / (1 + (f / high) ** 4)
    return np.fft.irfft(np.fft.rfft(data) * keep, len(data))


def fade(data, seconds, power=2.0):
    data = data[:int(RATE * seconds)].copy()
    return data * np.linspace(1, 0, len(data)) ** power


def drop(start, end, seconds, decay):
    """A falling low tone, loudest within its first few milliseconds."""
    x = np.arange(int(RATE * seconds)) / RATE
    pitch = end + (start - end) * np.exp(-x * 28)
    return np.sin(2 * np.pi * np.cumsum(pitch) / RATE) * np.exp(-x * decay) * np.minimum(1, x / 0.002)


def mix(*layers):
    out = np.zeros(max(len(d) for _, d in layers))
    for gain, data in layers:
        out[:len(data)] += gain * data / np.abs(data).max()
    return out


def save(name, data, level, drive=1.5):
    data = np.tanh(drive * data / np.abs(data).max())
    data = data / np.abs(data).max() * level
    tail = int(RATE * 0.01)
    data[-tail:] *= np.linspace(1, 0, tail)
    with wave.open(str(AUDIO / f"{name}.wav"), "wb") as f:
        f.setnchannels(1)
        f.setsampwidth(2)
        f.setframerate(RATE)
        f.writeframes((data * 32767).astype("<i2").tobytes())


# Under a heavy blow: the weight of it, all in the first instant.
for i, (body, start) in enumerate([("hit_heavy_2", 150), ("hit_heavy_3", 135)], 1):
    save(f"hit_deep_{i}", mix((1.0, drop(start, 52, 0.26, 15)), (0.55, fade(band(load(body, 0.8), 40, 420), 0.18))), 0.9, 1.8)
# Under a killing blow: deeper, with a longer end.
save("kill_deep_1", mix((1.0, drop(170, 40, 0.6, 7)), (0.5, fade(band(load("slam_1", 0.9), 35, 500), 0.5))), 0.9, 1.8)
# The air in front of a heavy weapon: swells until it is loudest after 0.1 s, then falls off.
for i, high in enumerate([520, 430], 1):
    count = int(RATE * 0.36)
    x = np.arange(count) / RATE
    noise = band(np.random.default_rng(20 + i).standard_normal(count), 110, high)
    swell = np.where(x < 0.1, (x / 0.1) ** 2.2, np.exp(-(x - 0.1) * 14)) * np.minimum(1, (0.36 - x) / 0.08)
    save(f"swing_deep_{i}", noise * swell, 0.7, 1.4)
# A hit with style: a small bright bell, one step higher for every kind that comes together.
for i, base in enumerate([1175, 1480, 1760], 1):
    x = np.arange(int(RATE * 0.34)) / RATE
    bell = sum(g * np.sin(2 * np.pi * base * m * x) * np.exp(-x * d) for g, m, d in [(1, 1, 13), (0.45, 2.01, 19), (0.22, 2.99, 30)])
    save(f"style_{i}", bell * np.minimum(1, x / 0.0015), 0.42, 1.1)
# A parry that met nothing: a dull knock of a grip and a short breath of cloth.
x = np.arange(int(RATE * 0.26)) / RATE
dull = np.sin(2 * np.pi * (150 * x - 160 * x ** 2)) * np.exp(-x * 26) + 0.5 * band(np.random.default_rng(41).standard_normal(len(x)), 200, 900) * np.exp(-x * 22)
save("parry_miss_1", dull * np.minimum(1, x / 0.002), 0.4, 1.1)
# Faster after a kill: air that rushes past, from low to high.
x = np.arange(int(RATE * 0.5)) / RATE
breath = np.random.default_rng(40).standard_normal(len(x))
rise = np.minimum(1, x / 0.5)
save("rush_1", (band(breath, 180, 900) * (1 - rise) + band(breath, 900, 4200) * rise) * np.sin(np.pi * rise) ** 1.4, 0.4, 1.1)
# Slide: stones and cloth over the ground, strongest at the start.
for i, (stones, speed) in enumerate([("rock_break_1", 1.25), ("rock_lift_1", 1.4)], 1):
    count = int(RATE * 0.62)
    x = np.arange(count) / RATE
    noise = np.random.default_rng(i).standard_normal(count)
    grain = 0.7 + 0.3 * np.abs(np.interp(x, np.arange(0, 0.7, 0.011), np.random.default_rng(i + 9).standard_normal(64)))
    scrape = band(noise, 350, 2300) * grain
    swell = np.minimum(1, x / 0.02) * np.exp(-x * 3.6) * np.minimum(1, (0.62 - x) / 0.12)
    save(f"slide_{i}", mix((1.0, scrape * swell), (0.5, fade(band(load(stones, speed), 120, 3000), 0.3))), 0.5, 1.2)
