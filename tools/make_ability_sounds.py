"""Fire, smoke and chain sounds. Mixes filtered noise with the takes in audio/. Run from the project folder."""
import wave
import numpy as np

RATE = 44100
rng = np.random.default_rng(7)


def load(name, speed=1.0):
    with wave.open(f"audio/{name}.wav") as f:
        data = np.frombuffer(f.readframes(f.getnframes()), np.int16).astype(float) / 32768
        if f.getnchannels() == 2:
            data = data.reshape(-1, 2).mean(axis=1)
        step = speed * f.getframerate() / RATE
    return np.interp(np.arange(0, len(data) - 1, step), np.arange(len(data)), data)


def noise(seconds, low, high):
    n = int(RATE * seconds)
    f = np.fft.rfftfreq(n, 1 / RATE)
    shape = (f > low) * (f < high) / np.sqrt(np.maximum(f, 30))
    out = np.fft.irfft(np.fft.rfft(rng.standard_normal(n)) * shape, n)
    return out / np.abs(out).max()


def fade(x, attack, release, power=1.5):
    t = np.arange(len(x)) / RATE
    return x * np.minimum(1, t / attack) * np.clip((len(x) / RATE - t) / release, 0, 1) ** power


def crackle(seconds, per_second):
    n = int(RATE * seconds)
    out = np.zeros(n + 2000)
    for at in rng.integers(0, n, int(seconds * per_second)):
        size = int(rng.integers(80, 900))
        out[at:at + size] += rng.standard_normal(size) * np.exp(-np.arange(size) / (size / 5)) * rng.uniform(0.15, 1)
    return out[:n]


def ring(seconds, pitch, count):
    """Struck metal links."""
    n = int(RATE * seconds)
    t = np.arange(n) / RATE
    out = np.zeros(n)
    for start in np.sort(rng.uniform(0, seconds * 0.75, count)):
        base = pitch * rng.uniform(0.8, 1.3)
        for ratio, level in ((1, 1), (2.76, 0.6), (5.4, 0.35), (8.9, 0.2)):
            local = np.maximum(t - start, 0)
            out += (t >= start) * level * np.sin(2 * np.pi * base * ratio * local) * np.exp(-local * 38 * ratio ** 0.5)
    return out / np.abs(out).max()


def mix(*parts):
    n = max(len(p) for _, p in parts)
    out = np.zeros(n)
    for level, p in parts:
        out[:len(p)] += level * p
    return out


def save(name, x, peak):
    x = np.tanh(1.6 * x / np.abs(x).max())
    x = x / np.abs(x).max() * peak
    x[-400:] *= np.linspace(1, 0, 400)
    with wave.open(f"audio/{name}_1.wav", "wb") as f:
        f.setnchannels(1); f.setsampwidth(2); f.setframerate(RATE)
        f.writeframes((x * 32767).astype(np.int16).tobytes())
    print(name, round(len(x) / RATE, 2), "s")


def roar(seconds, attack, release):
    t = np.arange(int(RATE * seconds)) / RATE
    flutter = 0.75 + 0.25 * np.sin(2 * np.pi * 11 * t + 2 * np.sin(2 * np.pi * 3.1 * t))
    return fade(mix((1, noise(seconds, 50, 500)), (0.55, noise(seconds, 400, 3500))) * flutter, attack, release)


save("fire_burst", mix((0.9, load("slam_1", 0.9)), (1, roar(1.3, 0.02, 1.2)), (0.35, fade(crackle(1.3, 45), 0.02, 1.0))), 0.9)
save("fire_ignite", mix((1, roar(0.7, 0.12, 0.5)), (0.4, fade(crackle(0.7, 60), 0.05, 0.4)), (0.5, load("wind_burst_1", 1.2))), 0.65)
save("fire_shield", mix((1, roar(1.0, 0.2, 0.7)), (0.4, load("wind_burst_1", 0.7)), (0.25, fade(crackle(1.0, 30), 0.1, 0.6))), 0.65)
save("beam_charge", mix((1, roar(0.65, 0.6, 0.05)), (0.35, fade(crackle(0.65, 90), 0.5, 0.05))), 0.7)
save("beam_fire", mix((1, load("slam_1", 0.7)), (1, roar(5.1, 0.04, 0.4)), (0.6, fade(noise(5.1, 35, 120), 0.05, 0.4)), (0.25, fade(crackle(5.1, 35), 0.1, 0.4))), 0.85)
save("smoke", mix((1, fade(noise(0.55, 250, 2600), 0.05, 0.5, 2.0)), (0.5, load("wind_burst_1", 1.3))), 0.5)
save("smoke_burst", mix((1, load("rock_break_1", 1.5)), (0.9, fade(noise(0.8, 150, 2200), 0.01, 0.75, 2.0))), 0.75)
save("chain_spin", mix((0.6, ring(0.6, 1500, 12)), (0.7, load("swing_light_1", 0.8))), 0.45)
save("chain_throw", mix((0.6, ring(0.45, 1700, 16)), (1, load("swing_medium_1", 1.2))), 0.65)
save("chain_hit", mix((0.5, ring(0.5, 900, 7)), (1, load("hit_wall_1", 0.9))), 0.8)
save("shadow_mark", mix((1, fade(noise(0.75, 60, 700), 0.55, 0.15)), (0.4, load("wind_burst_1", 0.5))), 0.6)
save("shadow_cut", mix((1, load("swing_light_2", 1.3)), (0.8, load("hit_light_2", 1.1)), (0.25, ring(0.3, 2300, 3))), 0.8)


def caw(seconds, pitch, rough=0.5):
    """Harsh falling call: a pulse train through throat resonances, broken up by noise."""
    n = int(RATE * seconds)
    t = np.arange(n) / RATE
    slide = pitch * (1 + 0.12 * np.sin(np.pi * t / seconds) - 0.25 * t / seconds)
    wobble = np.interp(t, np.arange(0, seconds + 0.02, 0.012), rng.uniform(-1, 1, len(np.arange(0, seconds + 0.02, 0.012))))
    phase = np.cumsum(slide * (1 + 0.06 * rough * wobble)) / RATE
    pulses = (1 - (phase % 1)) ** 6 + rough * 0.5 * noise(seconds, 700, 5000)
    f = np.fft.rfftfreq(n, 1 / RATE)
    throat = sum(level / (1 + ((f - center) / width) ** 2) for center, width, level in ((1150, 170, 1), (1750, 230, 0.9), (2900, 400, 0.45)))
    out = np.fft.irfft(np.fft.rfft(pulses - pulses.mean()) * throat, n)
    return fade(out / np.abs(out).max(), 0.025, seconds * 0.45, 1.3)


def flaps(count, gap, low=60, high=900):
    beat = fade(noise(0.16, low, high), 0.035, 0.12, 1.6)
    out = np.zeros(int(RATE * (count * gap + 0.2)))
    for i in range(count):
        at = int(RATE * i * gap)
        out[at:at + len(beat)] += beat * (1 - 0.6 * i / count)
    return out


def delayed(seconds, x):
    return np.concatenate([np.zeros(int(RATE * seconds)), x])


save("crow_call", mix((0.8, caw(0.34, 430)), (0.7, delayed(0.4, caw(0.42, 400))), (0.6, flaps(5, 0.13))), 0.7)
save("wing_flap", mix((1, flaps(3, 0.11, 60, 1400)), (0.3, load("wind_burst_1", 1.5))), 0.6)
save("shadow_walk", mix((1, fade(noise(1.3, 80, 900), 0.3, 0.8)), (0.4, load("wind_burst_1", 0.6)), (0.25, flaps(2, 0.15))), 0.55)
save("flurry", mix(*[(1 - 0.08 * i, delayed(0.1 * i, load(f"swing_light_{i % 3 + 1}", 1.15 + 0.08 * i))) for i in range(5)], (0.5, flaps(3, 0.14))), 0.8)
save("giant_crow", mix((1, caw(1.0, 210, 0.9)), (0.6, caw(0.9, 315, 0.7)), (0.6, load("slam_1", 0.7)), (0.8, flaps(4, 0.24, 40, 500))), 0.9)


def gulp(pitch, seconds=0.16):
    """Wet swallow: a falling tone with a short click of noise."""
    n = int(RATE * seconds)
    t = np.arange(n) / RATE
    tone = np.sin(2 * np.pi * np.cumsum(pitch * (1 + 1.4 * np.exp(-t * 26))) / RATE) * np.exp(-t * 19)
    return fade(tone + 0.35 * noise(seconds, 300, 2600) * np.exp(-t * 45), 0.004, 0.06)


def hiss(seconds, attack, release):
    n = int(RATE * seconds)
    rasp = 0.65 + 0.35 * np.sin(2 * np.pi * 47 * np.arange(n) / RATE)
    return fade(noise(seconds, 1800, 7500) * rasp, attack, release)


save("claw_circle", mix(*[(1 - 0.1 * i, delayed(0.08 * i, load(f"swing_light_{i % 3 + 1}", 1.0 + 0.09 * i))) for i in range(4)], (0.35, hiss(0.45, 0.05, 0.3))), 0.8)
save("pounce", mix((0.9, hiss(0.5, 0.04, 0.4)), (0.8, load("wind_burst_1", 1.25)), (0.6, flaps(3, 0.10, 60, 1200))), 0.75)
save("blood_drain", mix((0.7, load("hit_light_1", 0.85)), *[(0.8, delayed(0.10 + 0.13 * i, gulp(150 + 22 * i))) for i in range(3)]), 0.75)
save("blood_cloud", mix((1, fade(noise(1.1, 90, 1100), 0.06, 0.95, 1.8)), (0.5, load("wind_burst_1", 0.7)), *[(0.25, delayed(0.15 + 0.17 * i, gulp(210 - 20 * i))) for i in range(4)]), 0.65)
save("feast_mark", mix((1, fade(noise(0.6, 50, 420), 0.45, 0.12)), (0.7, hiss(0.6, 0.4, 0.15)), (0.5, delayed(0.44, load("hit_wall_2", 1.3)))), 0.75)


def buzz(seconds, pitch, bend=0.0, rough=0.6):
    """Electric arc: a sharp mains-like wave that keeps breaking off."""
    n = int(RATE * seconds)
    t = np.arange(n) / RATE
    phase = np.cumsum(pitch * (1 + bend * t / seconds)) / RATE
    wave_ = 2 * (phase % 1) - 1
    steps = int(seconds * 90) + 2
    gate = np.repeat(rng.uniform(1 - rough, 1, steps), n // steps + 1)[:n]
    edge = noise(seconds, 1500, 9000)
    out = np.tanh(2.5 * wave_) * gate * 0.55 + edge * gate ** 3 * 0.8
    f = np.fft.rfftfreq(n, 1 / RATE)
    return np.fft.irfft(np.fft.rfft(out) * (f > 90) / (1 + (f / 6500) ** 2), n)


def crack(seconds=0.25):
    """The snap of a discharge."""
    n = int(RATE * seconds)
    t = np.arange(n) / RATE
    return noise(seconds, 300, 12000) * (np.exp(-t * 60) + 0.5 * np.exp(-np.maximum(t - 0.035, 0) * 45) * (t > 0.035))


save("zap_orb", mix((0.8, fade(buzz(0.4, 170, 0.9), 0.02, 0.3)), (0.8, load("swing_medium_1", 1.3))), 0.6)
save("zap_burst", mix((1, crack()), (0.8, fade(buzz(0.6, 120, -0.5), 0.004, 0.5, 2.0)), (0.5, load("rock_break_1", 1.4))), 0.8)
save("zap_dash", mix((0.9, crack(0.2)), (0.7, fade(buzz(0.32, 220, 1.8), 0.01, 0.25)), (0.8, load("wind_burst_1", 1.6))), 0.75)
save("thunder_mark", mix((1, fade(buzz(0.5, 90, 2.2, 0.8), 0.45, 0.05)), (0.4, fade(crackle(0.5, 80), 0.3, 0.05))), 0.5)
save("thunder", mix((1.1, crack(0.3)), (0.9, load("slam_1", 0.75)), (0.9, fade(noise(1.5, 35, 260), 0.01, 1.4, 2.0)), (0.35, fade(buzz(0.4, 100, -0.4), 0.003, 0.35))), 0.9)
save("bolt_charge", mix((1, fade(buzz(0.42, 110, 3.0), 0.38, 0.03)), (0.4, fade(crackle(0.42, 110), 0.3, 0.05))), 0.65)
save("big_bolt", mix((1, crack(0.3)), (0.9, fade(buzz(1.5, 75, 0.7), 0.02, 0.8)), (0.7, load("slam_1", 0.9)), (0.6, fade(noise(1.5, 40, 300), 0.03, 1.2))), 0.88)


def clang(pitch, seconds=0.7):
    """Two blades meet: hard click and long bright overtones."""
    t = np.arange(int(RATE * seconds)) / RATE
    out = sum(level * np.sin(2 * np.pi * pitch * r * t + r) * np.exp(-t * decay)
              for r, level, decay in ((1, 1, 7), (1.51, 0.7, 9), (2.32, 0.6, 12), (3.17, 0.5, 15), (4.73, 0.35, 22), (6.9, 0.25, 30)))
    return out / np.abs(out).max() + 0.6 * noise(seconds, 2500, 14000) * np.exp(-t * 70)


def growl(seconds, low, high):
    """Roar of a large animal: a rough voice that rises and falls."""
    n = int(RATE * seconds)
    t = np.arange(n) / RATE
    bend = low + (high - low) * np.sin(np.pi * np.minimum(t / seconds * 1.15, 1)) ** 0.7
    phase = np.cumsum(bend * (1 + 0.05 * np.sin(2 * np.pi * 27 * t))) / RATE
    voice = sum(np.sin(2 * np.pi * k * phase + k * k) / k ** 0.75 for k in range(1, 16))
    return np.tanh(voice * (0.7 + 0.3 * np.sin(2 * np.pi * 33 * t)) * 0.6) + 0.45 * noise(seconds, 300, 3200)


save("iai", mix((1, load("swing_medium_1", 1.35)), (0.9, load("wind_burst_1", 1.7)), (0.30, delayed(0.05, clang(1900, 0.5)))), 0.8)
save("guard_up", mix((0.5, clang(1500, 0.8)), (0.7, load("swing_light_1", 0.8))), 0.5)
save("parry", mix((1, clang(1180, 0.7)), (0.7, clang(1730, 0.5)), (0.5, load("hit_wall_1", 1.5))), 0.85)
save("blade_wave", mix((1, load("swing_heavy_1", 1.3)), (0.7, fade(noise(0.6, 700, 6000), 0.03, 0.5, 2.0)), (0.22, clang(2300, 0.5))), 0.75)
save("dragon_call", mix((1, fade(noise(0.6, 90, 900), 0.4, 0.15)), (0.6, fade(growl(0.6, 60, 110), 0.3, 0.2)), (0.3, clang(900, 0.6))), 0.65)
save("dragon_roar", mix((1, fade(growl(1.5, 75, 210), 0.05, 0.7)), (0.8, load("slam_1", 0.8)), (0.6, fade(noise(1.5, 200, 2600), 0.1, 1.1))), 0.92)
save("dragon_bite", mix((1, load("hit_heavy_1", 0.8)), (0.8, fade(growl(0.7, 90, 260), 0.02, 0.4)), (0.7, load("slam_1", 1.3)), (0.3, clang(700, 0.5))), 0.9)
save("dragon_dive", mix((1, load("slam_1", 0.75)), (0.6, fade(noise(0.9, 80, 1400), 0.02, 0.7)), (0.4, fade(growl(0.8, 60, 120), 0.05, 0.6))), 0.75)
save("dragon_cut", mix((1, load("swing_heavy_2", 1.1)), (0.9, load("slam_1", 1.1)), (0.45, clang(1400, 0.9)), (0.6, load("hit_heavy_1", 0.95))), 0.9)
save("shade_whirl", mix(*[(1 - 0.1 * i, delayed(0.08 * i, load(f"swing_light_{i % 3 + 1}", 1.15 + 0.1 * i))) for i in range(4)], (0.6, fade(noise(0.6, 60, 600), 0.05, 0.45))), 0.8)
save("shade_throw", mix((1, fade(noise(0.45, 120, 1500), 0.02, 0.4, 2.0)), (0.7, load("wind_burst_1", 1.5))), 0.6)
save("shade_step", mix((1, load("shadow_walk_1", 2.2)), (0.8, load("wind_burst_1", 1.9)), (0.5, fade(noise(0.4, 40, 260), 0.01, 0.35))), 0.7)
save("sharpen", mix((0.8, fade(noise(0.5, 3500, 12000), 0.25, 0.1)), (0.8, delayed(0.30, clang(2100, 0.7)))), 0.6)
save("umbra", mix((1, fade(noise(1.0, 40, 420), 0.35, 0.5)), (0.5, fade(growl(1.0, 45, 70), 0.3, 0.5)), (0.6, delayed(0.35, load("wind_burst_1", 1.1)))), 0.75)


def bray():
    """A donkey: three times a squeezed hee while breathing in and a hoarse haw while breathing out."""
    parts = []
    at = 0.0
    for turn in range(3):
        for low, high, seconds, rough, level in ((430, 640, 0.17, 38, 0.75), (250, 190, 0.27, 29, 1.0)):
            n = int(RATE * seconds)
            t = np.arange(n) / RATE
            drift = np.interp(t, np.linspace(0, seconds, 12), rng.uniform(0.96, 1.04, 12))
            pitch = np.linspace(low, high, n) * drift * (1 + 0.035 * np.sin(2 * np.pi * rough * t))
            phase = np.cumsum(pitch) / RATE
            # The throat lets some overtones through better than others.
            voice = sum(np.sin(2 * np.pi * k * phase + k) * sum(np.exp(-((k * (low + high) / 2 - f) / w) ** 2) * a
                        for f, w, a in ((700, 350, 1.0), (1400, 450, 0.8), (2700, 700, 0.35))) for k in range(1, 18))
            voice = np.tanh(voice / np.abs(voice).max() * 2.5) * (0.75 + 0.25 * np.sin(2 * np.pi * rough * t))
            voice = voice + (0.45 if low > 300 else 0.2) * noise(seconds, 900, 5000)
            parts.append((level * (1 - 0.12 * turn), delayed(at, fade(voice, 0.02, 0.07))))
            at += seconds + 0.012
    return mix(*parts)


save("bray", bray(), 0.85)
