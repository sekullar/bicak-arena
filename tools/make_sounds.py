"""Mixes the combat sounds in audio/ from recorded CC0 packs (see audio/CREDITS.txt).

Usage: python tools/make_sounds.py FOLDER_WITH_EXTRACTED_PACKS   (needs ffmpeg)
"""
import subprocess
import sys
import wave
from pathlib import Path

import numpy as np

RATE = 44100
SOURCE = Path(sys.argv[1])
OUT = Path(__file__).resolve().parent.parent / "audio"
FILES = {p.name.split(".")[0]: p for p in SOURCE.rglob("*")
         if p.suffix in (".ogg", ".wav", ".flac") and not p.name.startswith("._")}


def load(name, speed=1.0):
    """Mono samples, peak 1, starting at the audible onset. speed < 1 is lower and longer."""
    raw = subprocess.run(["ffmpeg", "-v", "error", "-i", str(FILES[name]), "-ac", "1", "-ar",
                          str(int(RATE / speed)), "-f", "f32le", "-"], capture_output=True, check=True).stdout
    data = np.frombuffer(raw, dtype=np.float32).astype(float)
    data = data / np.abs(data).max()
    onset = np.argmax(np.abs(data) > 0.12)
    return data[max(onset - int(RATE * 0.003), 0):]


def cut(data, seconds):
    data = data[:int(RATE * seconds)].copy()
    tail = len(data) // 2
    data[-tail:] *= np.linspace(1, 0, tail) ** 1.5
    return data


def highpass(data, freq):
    spectrum = np.fft.rfft(data)
    f = np.fft.rfftfreq(len(data), 1 / RATE)
    return np.fft.irfft(spectrum / (1 + (freq / np.maximum(f, 1)) ** 4), len(data))


def mix(*layers):
    """Layers of (gain, samples[, start time])."""
    layers = [(g, d, int(RATE * (s[0] if s else 0))) for g, d, *s in layers]
    out = np.zeros(max(start + len(d) for _, d, start in layers))
    for gain, data, start in layers:
        out[start:start + len(data)] += gain * data
    return out


def air(seconds, speed):
    """Rush of air: a slowed blade recording with a smooth swell."""
    data = highpass(load("knifeSlice", speed), 180)[:int(RATE * seconds)]
    envelope = np.convolve(np.abs(data), np.ones(1764) / 1764, "same")
    x = np.linspace(0, 1, len(data))
    data = data / (envelope + 0.15 * envelope.max()) * np.sin(np.pi * x ** 1.3) ** 2
    return data / np.abs(data).max()


def peak_at(data, seconds):
    """Shift so that the loudest moment comes `seconds` after the start."""
    envelope = np.convolve(np.abs(data), np.ones(882) / 882, "same")
    shift = int(RATE * seconds) - int(envelope.argmax())
    return np.concatenate([np.zeros(shift), data]) if shift > 0 else data[-shift:]


def save(name, data, level, drive=1.6):
    data = np.tanh(drive * data / np.abs(data).max())
    data = data / np.abs(data).max() * level
    fade = int(RATE * 0.008)
    data[-fade:] *= np.linspace(1, 0, fade)
    with wave.open(str(OUT / f"{name}.wav"), "wb") as f:
        f.setnchannels(1)
        f.setsampwidth(2)
        f.setframerate(RATE)
        f.writeframes((data * 32767).astype("<i2").tobytes())


# Axe blow: deep body hit, wooden crack on top, a touch of iron.
for i, (body, crack, iron) in enumerate([("hit20", "chop", "metalPot3"), ("hit08", "doorClose_3", "metalPot1"),
                                         ("hit24", "chop", "metalPot1"), ("hit35", "doorClose_1", "metalPot3")], 1):
    save(f"hit_heavy_{i}", mix((0.6, cut(load(body), 0.6)), (0.8, cut(highpass(load(body, 1.5), 110), 0.35)),
                               (0.9, cut(load(crack, 0.85), 0.22)),
                               (0.6, cut(highpass(load("hit13", 0.9), 150), 0.25)), (0.18, cut(load(iron, 0.8), 0.4), 0.01)), 0.95, 2.2)
# Knife: sharp slice with a short body hit under it.
for i, (body, blade, speed) in enumerate([("hit12", "knifeSlice2", 1.0), ("hit14", "knifeSlice2", 1.12),
                                          ("hit18", "knifeSlice", 1.05), ("hit17", "knifeSlice2", 0.92)], 1):
    save(f"hit_light_{i}", mix((0.9, cut(load(body, 1.1), 0.22)), (0.6, cut(load(blade, speed), 0.3))), 0.8)
for i, (ring, body) in enumerate([("metalPot2", "hit05"), ("metalPot3", "hit11"), ("metalPot1", "hit16")], 1):
    save(f"hit_wall_{i}", mix((0.7, cut(load(ring, 1.15), 0.5)), (0.8, cut(load(body), 0.25)),
                              (0.5, cut(load("chop"), 0.15))), 0.7)
# Swings: air recordings, slowed down for weight.
for i, (swish, speed) in enumerate([("swish-10", 0.75), ("swish-11", 0.7), ("swish-9", 1.3)], 1):
    save(f"swing_light_{i}", peak_at(mix((0.6, load(swish, speed)), (0.5, highpass(cut(load("knifeSlice"), 0.2), 1500))), 0.04), 0.4)
for i, (swish, speed) in enumerate([("swish-10", 0.5), ("swish-9", 0.95), ("swish-4", 0.9)], 1):
    save(f"swing_medium_{i}", peak_at(mix((0.4, load(swish, speed)), (0.9, air(0.3, 0.55))), 0.13), 0.55)
for i, (swish, speed) in enumerate([("swish-9", 0.62), ("swish-9", 0.8), ("swish-10", 0.33)], 1):
    save(f"swing_heavy_{i}", peak_at(mix((0.45, load(swish, speed)), (1.0, air(0.5, 0.35))), 0.36), 0.7)
save("kill_1", mix((0.9, cut(load("hit22"), 0.5)), (0.6, cut(load("metalLatch", 0.7), 0.3)),
                   (0.4, cut(load("metalPot2", 1.5), 0.6), 0.05)), 0.75)


# --- Abilities -------------------------------------------------------------
def wind(seconds, low, high, wobble):
    """Gusting wind: noise whose colour and level drift, like a real storm."""
    rng = np.random.default_rng(int(seconds * 100))
    count = int(RATE * seconds)
    f = np.fft.rfftfreq(count, 1 / RATE)
    x = np.arange(count) / RATE
    out = np.zeros(count)
    for i, center in enumerate(np.geomspace(low, high, 5)):
        band = np.fft.irfft(np.fft.rfft(rng.standard_normal(count)) * np.exp(-((f - center) / (center * 0.3)) ** 2), count)
        band /= np.abs(band).max()
        out += band * (0.55 + 0.45 * np.sin(2 * np.pi * wobble * (1 + 0.23 * i) * x + i * 1.7)) / (1 + i * 0.35)
    return out * np.minimum(1, x / 0.25) * np.minimum(1, (seconds - x) / 0.6)


save("wind_small_1", wind(3.6, 260, 2400, 2.6), 0.55)
save("wind_big_1", mix((1.0, wind(5.6, 90, 1500, 1.4)), (0.5, wind(5.5, 45, 160, 0.9))), 0.85)
save("wind_burst_1", mix((1.0, air(0.45, 0.45)), (0.5, load("swish-9", 0.6))), 0.7)
save("bull_snort_1", mix((1.0, cut(load("cloth1", 0.6), 0.7)), (0.6, cut(highpass(load("doorOpen_1", 0.5), 80), 0.6))), 0.7)
steps = [(0.9, cut(load(f"footstep0{i % 4}", 0.6), 0.3), 0.11 * i) for i in range(6)]
save("bull_charge_1", mix(*steps, (0.6, air(0.6, 0.3), 0.05), (0.7, cut(load("hit20", 0.8), 0.5))), 0.85)
save("bull_rage_1", mix((1.0, cut(load("hit21", 0.55), 1.2)), (0.5, cut(highpass(load("doorOpen_2", 0.45), 70), 1.4)),
                        (0.4, cut(load("metalPot1", 0.5), 1.2))), 0.8)
save("rock_lift_1", mix((1.0, cut(load("doorClose_3", 0.55), 0.6)), (0.8, cut(load("chop", 0.5), 0.4))), 0.75)
save("rock_break_1", mix((0.8, cut(load("hit23", 0.8), 0.5)), (1.0, cut(load("doorClose_1", 0.6), 0.6)),
                         (0.7, cut(load("chop", 0.6), 0.3), 0.05), (0.5, cut(load("bookPlace1", 0.7), 0.3), 0.14)), 0.9)
save("slam_1", mix((1.0, cut(load("hit35", 0.6), 1.2)), (0.9, cut(load("doorClose_4", 0.5), 0.9)),
                   (0.8, cut(highpass(load("hit10", 0.6), 90), 0.7)), (0.5, cut(load("chop", 0.45), 0.4), 0.03)), 0.95, 2.4)
