"""Mixes the sounds of the horror mode in horror/audio/ from recorded CC0 packs (see audio/CREDITS.txt).

Usage: python tools/make_horror_sounds.py FOLDER_WITH_EXTRACTED_PACKS   (needs ffmpeg and numpy)
"""
import subprocess
import sys
import wave
from pathlib import Path

import numpy as np

RATE = 44100
SOURCE = Path(sys.argv[1])
OUT = Path(__file__).resolve().parent.parent / "horror" / "audio"


def load(name, speed=1.0):
    """Mono samples, peak 1, starting at the audible onset. speed < 1 is lower and longer."""
    path = next(p for p in sorted(SOURCE.rglob(name + ".*")) if p.suffix in (".ogg", ".wav", ".flac", ".mp3"))
    raw = subprocess.run(["ffmpeg", "-v", "error", "-i", str(path), "-ac", "1", "-ar", str(int(RATE / speed)),
                          "-f", "f32le", "-"], capture_output=True, check=True).stdout
    data = np.frombuffer(raw, dtype=np.float32).astype(float)
    data = data / np.abs(data).max()
    onset = np.argmax(np.abs(data) > 0.12)
    return data[max(onset - int(RATE * 0.003), 0):]


def band(data, low, high):
    spectrum = np.fft.rfft(data)
    f = np.maximum(np.fft.rfftfreq(len(data), 1 / RATE), 1)
    return np.fft.irfft(spectrum / (1 + (low / f) ** 4) / (1 + (f / high) ** 4), len(data))


def add(out, data, at, gain):
    start = int(RATE * at)
    out[start:start + len(data)] += gain * data[:len(out) - start]


def corridor(dry):
    """A few dull echoes off stone walls."""
    out = np.zeros(len(dry) + int(RATE * 0.35))
    add(out, dry, 0.0, 1.0)
    dull = band(np.pad(dry, (0, 2048)), 60, 2500)
    for at, gain in ((0.071, 0.2), (0.149, 0.11), (0.263, 0.055)):
        add(out, dull, at, gain)
    return out


def save(name, data):
    data = data / np.abs(data).max() * 0.85
    if not name.startswith(("breath", "heart", "drone")):
        fade = int(RATE * 0.05)
        data[-fade:] *= np.linspace(1, 0, fade)
    with wave.open(str(OUT / (name + ".wav")), "wb") as file:
        file.setparams((1, 2, RATE, 0, "NONE", "NONE"))
        file.writeframes((data * 32767).astype("<i2").tobytes())


OUT.mkdir(parents=True, exist_ok=True)
random = np.random.default_rng(7)

# A boot on a wet floor with a rustle of clothing behind it.
for i, foot in enumerate(("footstep00", "footstep02", "footstep04", "footstep06", "footstep08"), 1):
    dry = np.zeros(int(RATE * 0.4))
    add(dry, band(load(foot, 0.92), 50, 7000), 0.0, 1.0)
    add(dry, band(load("cloth%d" % (i % 4 + 1)), 300, 5000)[:int(RATE * 0.2)], 0.02, 0.12)
    save("step_%d" % i, corridor(dry))

# A heavy paw: a slowed, muffled thud and two claws ticking on the stone.
for i, foot in enumerate(("footstep01", "footstep03", "footstep05", "footstep07"), 1):
    dry = np.zeros(int(RATE * 0.45))
    add(dry, band(load(foot, 0.62), 35, 1400), 0.0, 1.0)
    for claw in (0.012, 0.038):
        tick = random.uniform(-1, 1, int(RATE * 0.012)) * np.exp(-np.linspace(0, 8, int(RATE * 0.012)))
        add(dry, band(np.pad(tick, (0, 512)), 2500, 9000), claw + random.uniform(0, 0.008), 0.3)
    save("paw_%d" % i, corridor(dry))


def part(name, seconds, speed=1.0):
    """At most `seconds` of a recording, faded out."""
    data = load(name, speed)[:int(RATE * seconds)].copy()
    tail = min(len(data), int(RATE * seconds * 0.35))
    data[-tail:] *= np.linspace(1, 0, tail)
    return data


def mix(seconds, *layers, echo=True):
    """Layers of (samples, gain, start)."""
    out = np.zeros(int(RATE * seconds))
    for data, gain, at in layers:
        add(out, data, at, gain)
    return corridor(out) if echo else out


def boom(seconds, pitch):
    t = np.arange(int(RATE * seconds)) / RATE
    return np.sin(2 * np.pi * pitch * t * (1 - 0.3 * t)) * np.exp(-t * 7)


def looped(data, overlap=0.5):
    """Folds the end over the start so that the loop has no seam."""
    n = int(RATE * overlap)
    body = data[:-n].copy()
    ramp = np.linspace(0, 1, n)
    body[:n] = body[:n] * ramp + data[-n:] * (1 - ramp)
    return body


# The wolf.
for i, (voice, under) in enumerate((("monster-snarls_0", "dog-growl"), ("monster-snarls-2_0", "dog-snarl"),
                                    ("monsters-snarls-3_0", "dog-grumble")), 1):
    save("growl_%d" % i, mix(1.3, (part(voice, 1.2, 0.85), 1.0, 0.0), (part(under, 1.1, 0.8), 0.7, 0.05)))
for i, (voice, under) in enumerate((("roar_01", "monster-snarl-attack"), ("creature_roar_02", "dog-snarl"),
                                    ("roar_04", "monster.3")), 1):
    save("roar_%d" % i, mix(1.6, (part(voice, 1.5, 0.9), 1.0, 0.0), (part(under, 1.0, 0.75), 0.75, 0.0),
                            (boom(0.6, 70), 0.5, 0.0)))
for i, (jaw, wet) in enumerate((("attack_01", "impactsplat01.mp3"), ("attack_02", "impactsplat03.mp3"),
                                ("attack_03", "impactsplat05.mp3"), ("eat_02", "impactsplat07.mp3")), 1):
    save("bite_%d" % i, mix(0.7, (part(jaw, 0.55, 0.85), 1.0, 0.0), (part(wet, 0.45), 0.8, 0.03),
                            (boom(0.3, 90), 0.45, 0.0), echo=False))
save("howl_1", mix(3.6, (part("howl", 3.2, 0.72), 1.0, 0.0), (part("howl", 3.0, 0.7), 0.45, 0.35)))
save("howl_2", mix(3.2, (part("wolf_monster_6", 3.0, 0.8), 1.0, 0.0)))
save("breath_1", looped(mix(4.0, (part("ghostbreath", 2.0, 0.7), 0.8, 0.0), (part("dog-grumble", 1.8, 0.65), 0.6, 1.6),
                            (part("breath_02", 1.4, 0.7), 0.8, 2.4), echo=False)))

# People.
save("scream_1", mix(2.2, (part("scream_horror1_0", 2.0), 1.0, 0.0)))
save("scream_2", mix(1.6, (part("scream_01", 1.4, 0.9), 1.0, 0.0)))
save("scream_3", mix(1.6, (part("scream_02", 1.4, 0.92), 1.0, 0.0)))
for i in (1, 2, 3):
    save("swing_%d" % i, mix(0.45, (part("blade_0%d" % i, 0.4, 0.95), 1.0, 0.0), echo=False))

# The crystal and its chains.
for i in (1, 2, 3, 4):
    save("crystal_%d" % i, mix(1.4, (part("bfh1_glass_hit_0%d" % (1 + i % 2), 0.6, 0.9 + 0.05 * i), 1.0, 0.0),
                               (part("item_gem_0%d" % i, 0.9, 0.62), 0.9, 0.01),
                               (part("bfh1_metal_hit_0%d" % i, 0.6, 0.8), 0.55, 0.0),
                               (boom(0.7, 55 + 6 * i), 0.7, 0.0)))
for i in (1, 2):
    save("shatter_%d" % i, mix(2.6, (part("bfh1_glass_breaking_0%d" % i, 1.8, 0.8), 1.0, 0.0),
                               (part("glass_breaking", 1.8, 0.75), 0.7, 0.05),
                               (part("item_gem_0%d" % i, 1.4, 0.45), 0.6, 0.1),
                               (part("bfh1_rock_breaking_0%d" % i, 1.2, 0.8), 0.5, 0.0), (boom(1.2, 42), 1.0, 0.0)))
for i in (1, 2, 3):
    save("chain_%d" % i, mix(1.2, (part("chain_0%d" % i, 1.0, 0.8), 1.0, 0.0),
                             (part("bfh1_metal_hit_0%d" % (i + 2), 0.8, 0.85), 0.6, 0.0)))
save("ring_1", mix(3.4, (part("bfh1_metal_hit_01", 2.5, 0.45), 1.0, 0.0), (part("chain_02", 1.4, 0.7), 0.7, 0.05),
                   (part("bfh1_glass_hit_01", 1.5, 0.55), 0.6, 0.0), (boom(2.0, 48), 0.6, 0.0)))

# Mood.
save("heart_1", looped(part("heartbeat_slow_0", 6.0), 0.2))
save("drone_1", looped(load("ambient_horror")[:RATE * 24], 3.0))
save("stinger_1", mix(1.8, (part("roar_05", 1.4, 1.15), 0.8, 0.0), (part("bfh1_metal_hit_06", 1.2, 0.5), 0.9, 0.0),
                      (part("scream_horror1_0", 1.0, 1.5), 0.35, 0.0), (boom(1.0, 38), 1.0, 0.0)))
