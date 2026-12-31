"""Voices of the witch and the mimic, wet blows and torn flesh, bent out of the recordings already in horror/audio.

Usage: python tools/make_fiend_sounds.py   (needs numpy)
"""
import wave
from pathlib import Path

import numpy as np

RATE = 44100
AUDIO = Path(__file__).resolve().parent.parent / "horror" / "audio"
rng = np.random.default_rng(11)


def load(name, speed=1.0):
    with wave.open(str(AUDIO / (name + ".wav"))) as file:
        assert file.getframerate() == RATE and file.getnchannels() == 1 and file.getsampwidth() == 2
        data = np.frombuffer(file.readframes(file.getnframes()), "<i2") / 32768
    return np.interp(np.arange(0, len(data) - 1, speed), np.arange(len(data)), data)


def band(data, low, high):
    f = np.maximum(np.fft.rfftfreq(len(data), 1 / RATE), 1)
    return np.fft.irfft(np.fft.rfft(data) / (1 + (low / f) ** 4) / (1 + (f / high) ** 4), len(data))


def mix(seconds, *layers):
    out = np.zeros(int(RATE * seconds))
    for data, at, gain in layers:
        start = int(RATE * at)
        data = data[:len(out) - start] / np.abs(data).max()
        out[start:start + len(data)] += data * gain
    return out


def wobble(data, rate, depth):
    t = np.arange(len(data)) / RATE
    return data * (1 - depth * (0.5 + 0.5 * np.sin(2 * np.pi * rate * t + 3 * np.sin(5.1 * t))))


def noise(seconds, low, high):
    return band(rng.normal(size=int(RATE * seconds)), low, high)


def fall(data, seconds):
    return data * np.exp(-np.arange(len(data)) / RATE / seconds)


def save(name, data):
    data = np.tanh(data / np.abs(data).max() * 1.4)
    data = data / np.abs(data).max() * 0.85
    rise, end = int(RATE * 0.004), int(RATE * 0.06)
    data[:rise] *= np.linspace(0, 1, rise)
    data[-end:] *= np.linspace(1, 0, end)
    with wave.open(str(AUDIO / (name + ".wav")), "wb") as file:
        file.setparams((1, 2, RATE, 0, "NONE", "NONE"))
        file.writeframes((data * 32767).astype("<i2").tobytes())


def whisper(seconds):
    """Breath shaped into syllables that never become a word."""
    out = np.zeros(int(RATE * seconds))
    at = 0.03
    while at < seconds - 0.25:
        long = rng.uniform(0.07, 0.2)
        middle = rng.choice([900, 1500, 2300, 3400])
        part = noise(long, middle * 0.75, middle * 1.35) * np.hanning(int(RATE * long))
        start = int(RATE * at)
        out[start:start + len(part)] += part / np.abs(part).max() * rng.uniform(0.4, 1.0)
        at += long * rng.uniform(0.6, 1.2)
    return out


for i in (1, 2):
    save(f"whisper_{i}", mix(1.5, (whisper(1.45), 0, 1.0), (np.roll(whisper(1.45), 1800), 0, 0.5)))
    # A dry throat drawing in air: the warning before the witch leaps.
    save(f"hiss_{i}", mix(0.9, (wobble(noise(0.85, 1800, 6500), 31, 0.7), 0, 0.7),
                          (wobble(load(f"growl_{i}", 1.9), 43, 0.8), 0, 0.6)))
    save(f"shriek_{i}", mix(1.9, (wobble(load(f"scream_{i}", 1.32), 27, 0.45), 0, 1.0),
                            (load(f"scream_{i + 1}", 0.62), 0.03, 0.55), (band(load(f"roar_{i}", 1.6), 500, 6000), 0, 0.4)))
    # Joints pulled apart, one after the other.
    cracks = [(fall(noise(0.05, 500, 4200), 0.008), 0.04 + k * 0.052 + rng.uniform(0, 0.02), rng.uniform(0.5, 1.0)) for k in range(12)]
    save(f"creak_{i}", mix(0.95, *cracks, (wobble(band(load(f"chain_{i}", 0.34), 90, 900), 19, 0.6), 0, 0.5)))
    save(f"gurgle_{i}", mix(0.95, (wobble(band(load(f"growl_{i}", 0.8), 80, 1600), 17, 0.95), 0, 1.0),
                            (wobble(noise(0.9, 300, 900), 23, 1.0), 0, 0.35)))
    save(f"squeal_{i}", mix(1.7, (wobble(load(f"scream_{i + 1}", 0.8), 61, 0.7), 0, 1.0), (load(f"roar_{i}", 1.25), 0, 0.8)))
    # Skin that splits and closes.
    save(f"flesh_{i}", mix(0.9, (band(load(f"bite_{i}", 0.7), 60, 5000), 0, 1.0), (band(load(f"bite_{i + 1}", 0.9), 60, 5000), 0.2, 0.8),
                           (band(load(f"bite_{i + 2}", 1.2), 60, 6000), 0.38, 0.6)))
for i in (1, 2, 3):
    # A heavy slap, then what it threw comes down in drops.
    drops = [(fall(np.sin(2 * np.pi * np.cumsum(np.linspace(rng.uniform(700, 1500), 300, 1300)) / RATE), 0.007),
              rng.uniform(0.12, 0.62), rng.uniform(0.05, 0.18)) for _ in range(14)]
    save(f"splat_{i}", mix(0.8, (fall(noise(0.3, 60, 1500), 0.045), 0, 1.0), (fall(noise(0.4, 900, 5200), 0.07), 0.012, 0.45),
                           (band(load(f"bite_{i}", 1.1), 80, 5000), 0, 0.7), *drops))
for i in (1, 2, 3, 4):
    # One bone breaking in its flesh.
    save(f"snap_{i}", mix(0.34, (fall(noise(0.06, 700, 6000), 0.006), 0, 1.0), (fall(noise(0.05, 400, 3000), 0.01), rng.uniform(0.018, 0.04), 0.7),
                          (fall(noise(0.2, 50, 260), 0.03), 0, 0.8), (band(load(f"bite_{i}", 1.5), 80, 2500), 0.01, 0.35)))
# The switch of a torch, somebody getting air again, the gate, and the hum of a seal.
save("click_1", mix(0.12, (fall(noise(0.02, 1500, 8000), 0.002), 0, 1.0), (fall(noise(0.02, 900, 5000), 0.003), 0.035, 0.6)))
for i in (1, 2):
    air = noise(0.75, 500, 3600) * np.interp(np.arange(int(RATE * 0.75)) / RATE, [0, 0.3, 0.42, 0.75], [0, 1, 0.25, 0])
    save(f"gasp_{i}", mix(1.0, (air, 0, 1.0), (band(load(f"scream_{i}", 0.75), 200, 1500)[:int(RATE * 0.35)], 0.02, 0.22)))
save("gate_1", mix(3.4, (wobble(band(load("chain_1", 0.22), 40, 900), 7, 0.6), 0, 0.7), (wobble(band(load("chain_2", 0.3), 60, 1400), 11, 0.7), 0.9, 0.7),
                   (fall(noise(1.2, 30, 240), 0.35), 0, 1.0), (fall(noise(1.2, 30, 200), 0.4), 2.2, 1.0)))
LONG = 6
t = np.arange(RATE * LONG) / RATE
# Whole numbers of waves, so that the end runs into the beginning.
tone = sum(np.sin(2 * np.pi * f * t + p) * g for f, p, g in [(55, 0, 1.0), (82.5, 1, 0.55), (110.5, 2, 0.35), (164, 0.5, 0.18), (233.5, 3, 0.1)])
voices = np.roll(whisper(LONG), 700) + 0.6 * np.roll(whisper(LONG), RATE * 2)
beat = 0.55 + 0.45 * np.sin(2 * np.pi * t / 1.5) ** 6
hum = tone / np.abs(tone).max() * beat + voices / np.abs(voices).max() * 0.4
with wave.open(str(AUDIO / "hum_1.wav"), "wb") as file:
    file.setparams((1, 2, RATE, 0, "NONE", "NONE"))
    file.writeframes((hum / np.abs(hum).max() * 0.8 * 32767).astype("<i2").tobytes())
print("made")
