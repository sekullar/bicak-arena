"""Composes the built-in metal tracks from nothing: plucked strings through distortion, bass, drums and a pad.
Run from the project folder: python tools/make_music.py [menu|battle|final|announce]. Needs ffmpeg."""
import subprocess
import sys
import wave
import numpy as np

RATE = 44100
rng = np.random.default_rng(11)


def band(x, low, high, soft=0.35):
    f = np.fft.rfftfreq(len(x), 1 / RATE)
    shape = 1 / (1 + (low / np.maximum(f, 1)) ** (2 / soft)) / (1 + (f / high) ** (2 / soft))
    return np.fft.irfft(np.fft.rfft(x) * shape, len(x))


def string(freq, seconds, damping):
    """Plucked string: one period of noise that is smoothed on every round."""
    period = max(int(round(RATE / freq)), 2)
    rounds = int(seconds * RATE / period) + 2
    x = rng.uniform(-1, 1, period)
    x -= x.mean()
    out = np.empty((rounds, period))
    for i in range(rounds):
        out[i] = x
        x = damping * (0.5 * x + 0.5 * np.roll(x, 1))
    x = out.ravel()
    # Correct the pitch, because a period is a whole number of samples.
    ratio = freq * period / RATE
    n = int(seconds * RATE)
    return np.interp(np.arange(n) * ratio, np.arange(len(x)), x)


def note(semitone, low=73.42):
    return low * 2 ** (semitone / 12)


class Song:
    def __init__(self, bpm, bars):
        self.step = 60 / bpm / 4
        self.size = int(round(bars * 16 * self.step * RATE))
        self.tracks = {}

    def add(self, track, bar, step, x, level=1.0):
        """The tail of the last bars runs into the first one, so the loop has no seam."""
        line = self.tracks.setdefault(track, np.zeros(self.size))
        at = int(round((bar * 16 + step) * self.step * RATE)) % self.size
        while len(x):
            part = x[:self.size - at]
            line[at:at + len(part)] += level * part
            x, at = x[len(part):], 0

    def riff(self, bar, pattern, tuning=0, clean=False):
        """`pattern`: 16 tokens; a number is a ringing chord, with x it is muted, - lets the last one ring."""
        tokens = pattern.split()
        assert len(tokens) == 16, pattern
        for i, token in enumerate(tokens):
            if token in "-.":
                continue
            muted = token.endswith("x")
            tone = int(token.rstrip("x")) + tuning
            length = 1
            while i + length < 16 and tokens[i + length] == "-":
                length += 1
            seconds = length * self.step * (0.85 if muted else 1.0)
            fade = np.clip((seconds + 0.03 - np.arange(int((seconds + 0.03) * RATE)) / RATE) / 0.03, 0, 1)
            for side in ("left", "right"):
                chord = sum(string(note(tone + up) * rng.uniform(0.998, 1.002), seconds + 0.03,
                        0.93 if muted else 0.997) * level for up, level in ((0, 1), (7, 0.8), (12, 0.6)))
                late = int(rng.uniform(0, 0.008) * RATE)
                self.add(side, bar, i, np.concatenate([np.zeros(late), chord * fade]), 0.8 if muted else 0.65)
            self.add("bass", bar, i, string(note(tone - 12), seconds + 0.03, 0.985) * fade)

    def drums(self, bar, kick="", snare="", hat="", crash=""):
        for name, pattern, make in (("kick", kick, kick_drum), ("snare", snare, snare_drum),
                ("hat", hat, hi_hat), ("crash", crash, crash_cymbal)):
            for i, mark in enumerate(pattern.replace(" ", "")):
                if mark != ".":
                    self.add(name, bar, i, make(), rng.uniform(0.9, 1.0) * (1.0 if mark == "X" else 0.65))

    def pad(self, bar, bars, tones, level=1.0):
        seconds = bars * 16 * self.step
        n = int((seconds + 1.5) * RATE)
        t = np.arange(n) / RATE
        shape = np.minimum(1, t / 1.2) * np.clip((seconds + 1.5 - t) / 1.5, 0, 1)
        for side in ("pad_l", "pad_r"):
            x = np.zeros(n)
            for tone in tones:
                for _ in range(3):
                    f = note(tone) * rng.uniform(0.996, 1.004)
                    x += 2 * ((t * f + rng.uniform()) % 1) - 1
            self.add(side, bar, 0, band(x, 120, 1500) * shape, level)

    def lead(self, bar, notes):
        """`notes`: (step, length in steps, semitone) with vibrato and echo."""
        for step, length, tone in notes:
            seconds = length * self.step
            n = int(seconds * RATE)
            t = np.arange(n) / RATE
            phase = np.cumsum(note(tone) * (1 + 0.006 * np.minimum(t / 0.3, 1) * np.sin(2 * np.pi * 5.6 * t))) / RATE
            x = np.tanh(3 * (np.sin(2 * np.pi * phase) + 0.4 * np.sin(4 * np.pi * phase)))
            x *= np.minimum(1, t / 0.015) * np.clip((seconds - t) / 0.06, 0, 1)
            for echo in range(4):
                self.add("lead_l" if echo % 2 else "lead_r", bar, step + echo * 3, x, 0.42 ** echo)

    def mix(self, levels, name):
        t = self.tracks
        zero = np.zeros(self.size)
        def amp(x):
            x = band(x, 90, 6000)
            x = np.tanh(9 * x / (np.abs(x).max() + 1e-9) * 2.2)
            return band(x, 95, 4600) + 0.35 * band(x, 1400, 3200)
        guitars = [amp(t.get(s, zero)) for s in ("left", "right")]
        bass = t.get("bass", zero)
        bass = band(np.tanh(4 * bass / (np.abs(bass).max() + 1e-9)), 38, 900)
        # The kick pushes everything else aside for a moment.
        kick = t.get("kick", zero)
        push = np.convolve(np.abs(kick), np.ones(3000) / 3000, "same")
        duck = 1 - 0.45 * push / (push.max() + 1e-9)
        unit = lambda x: x / (np.sqrt(np.mean(x ** 2)) + 1e-9) if np.abs(x).max() > 0 else x
        out = []
        for i in range(2):
            pan = (1.0, 0.7) if i else (0.7, 1.0)
            x = levels["guitar"] * unit(guitars[i]) + levels["bass"] * unit(bass)
            x = x + levels["pad"] * unit(t.get(("pad_l", "pad_r")[i], zero)) + levels["lead"] * unit(t.get(("lead_l", "lead_r")[i], zero))
            x = x * duck + levels["kick"] * unit(kick) + levels["snare"] * unit(t.get("snare", zero))
            x += levels["hat"] * unit(t.get("hat", zero)) * pan[0] + levels["crash"] * unit(t.get("crash", zero)) * pan[1]
            out.append(x)
        x = np.stack(out, 1)
        x = np.tanh(x / np.percentile(np.abs(x), 99.3) * 1.1)
        x = x / np.abs(x).max() * 0.89
        raw = (x * 32767).astype("<i2").tobytes()
        target = f"audio/music/{name}.ogg"
        # Loudness is set with a plain gain: a filter that adapts would break the seam.
        probe = subprocess.run(["ffmpeg", "-hide_banner", "-f", "s16le", "-ar", str(RATE), "-ac", "2", "-i", "-",
                "-af", "ebur128", "-f", "null", "-"], input=raw, capture_output=True).stderr.decode()
        loud = float(probe.rsplit("I:", 1)[1].split()[0])
        subprocess.run(["ffmpeg", "-v", "error", "-y", "-f", "s16le", "-ar", str(RATE), "-ac", "2", "-i", "-",
                "-af", f"volume={min(-16 - loud, 0)}dB", "-c:a", "libvorbis", "-q:a", "4", target], input=raw, check=True)
        print(target, round(self.size / RATE, 1), "s, was", loud, "LUFS")


def kick_drum():
    t = np.arange(int(0.28 * RATE)) / RATE
    body = np.sin(2 * np.pi * (48 * t + 9 * (1 - np.exp(-t * 32)))) * np.exp(-t * 13)
    return body + 0.5 * band(rng.standard_normal(len(t)), 2000, 7000) * np.exp(-t * 220)


def snare_drum():
    t = np.arange(int(0.4 * RATE)) / RATE
    hit = band(rng.standard_normal(len(t)), 900, 9000) * np.exp(-t * 17)
    return 0.9 * hit + 0.7 * np.sin(2 * np.pi * 195 * t) * np.exp(-t * 26) + 0.18 * band(rng.standard_normal(len(t)), 400, 5000) * np.exp(-t * 7)


def hi_hat():
    t = np.arange(int(0.09 * RATE)) / RATE
    return band(rng.standard_normal(len(t)), 7000, 15000) * np.exp(-t * 55)


def crash_cymbal():
    t = np.arange(int(2.2 * RATE)) / RATE
    return band(rng.standard_normal(len(t)), 3500, 14000) * np.exp(-t * 2.4)


REST = "................"


def menu():
    """Slow and wide, like something huge that swims past."""
    song = Song(84, 24)
    chords = ((0, 12, 19, 24), (-4, 8, 15, 24), (1, 13, 17, 25), (-2, 10, 17, 22))
    for part in range(6):
        for i in range(2):
            song.pad(part * 4 + i * 2, 2, chords[(part * 2 + i) % 4])
    calm = ((0, 6, 24), (6, 6, 25), (12, 4, 19))
    for bar in range(0, 8, 2):
        song.lead(bar, calm if bar % 4 == 0 else ((0, 8, 20), (8, 8, 19)))
    for bar in range(4, 24):
        song.drums(bar, kick="X.....x.........", snare=REST if bar < 8 else "........X.......", hat="" if bar < 8 else "X...x...X...x...",
                crash="X..............." if bar in (8, 16) else "")
    heavy = ("0 - - - - - 0x 0x 1 - - - - - - -", "0 - - - - - 0x 0x -4 - - - -2 - - -")
    for bar in range(8, 24):
        song.riff(bar, heavy[bar % 2], -2 if bar % 8 in (6, 7) else 0)
    for bar in range(16, 24, 2):
        song.lead(bar, ((0, 6, 31), (6, 6, 32), (12, 8, 27), (20, 12, 24)))
    song.mix(dict(guitar=0.75, bass=0.7, pad=0.55, lead=0.35, kick=0.8, snare=0.6, hat=0.1, crash=0.2), "menu")


def battle():
    """Industrial chugging with a half-time break."""
    song = Song(132, 40)
    a = ("0x 0x . 0x 0x . 0x 0x . 0x 1 - 0x 0x 3 -", "0x 0x . 0x 0x . 0x 0x . 0x 6 - 5 - 1 -")
    b = ("0 - 0x 0x 3 - 0x 0x 5 - 0x 0x 6 - 5 -", "0 - 0x 0x 3 - 0x 0x 1 - - - -2 - - -")
    c = ("0 - - - - - - - 1 - - - - - 0x 0x", "-4 - - - - - - - -2 - - - - - 0x 0x")
    for bar in range(40):
        part = bar // 8
        first = bar % 8 == 0
        last = bar % 8 == 7
        riff = (a, b, a, c, b)[part][bar % 2]
        song.riff(bar, riff)
        kick = {0: "XX.XX.XX.XX.XXX.", 1: "X.XXX.XXX.XXX.X.", 2: "XX.XX.XX.XX.XXX.", 3: "X.....X...X...XX", 4: "X.XXX.XXX.XXX.X."}[part]
        snare = "........X......." if part == 3 else "....X.......X..."
        song.drums(bar, kick, "....X...X.XXXXXX" if last else snare, "X.x.X.x.X.x.X.x." if part != 3 else "X...X...X...X...",
                "X..............." if first or part == 3 and bar % 2 == 0 else "")
    for bar in range(24, 40, 2):
        song.pad(bar, 2, (0, 12, 15, 19) if bar % 4 == 0 else (-4, 8, 15, 20), 1.0)
        song.lead(bar, ((0, 6, 24), (6, 6, 27), (12, 4, 25), (16, 10, 24), (26, 6, 19)) if bar % 4 == 0
                else ((0, 6, 32), (6, 6, 31), (12, 4, 27), (16, 16, 24)))
    song.mix(dict(guitar=0.9, bass=0.75, pad=0.3, lead=0.32, kick=0.85, snare=0.65, hat=0.13, crash=0.2), "battle")


def final():
    """The last minute: faster, double kick all the way."""
    song = Song(164, 32)
    a = ("0x 0x 0x 0x 1 - 0x 0x 0x 0x 3 - 0x 0x 1 -", "0x 0x 0x 0x 6 - 0x 0x 5 - 3 - 1 - -2 -")
    b = ("0 - - - 3 - - - 1 - - - 5 - - -", "0 - - - 6 - - - 5 - - - 1 - -2 -")
    for bar in range(32):
        part = bar // 8
        song.riff(bar, (a, b, a, b)[part][bar % 2], 1 if part == 2 and bar % 8 > 3 else 0)
        song.drums(bar, "XxXxXxXxXxXxXxXx", "X.X.X.X.XXXXXXXX" if bar % 8 == 7 else "....X.......X...",
                "X.X.X.X.X.X.X.X.", "X..............." if bar % 4 == 0 else "")
        if part % 2:
            song.lead(bar, ((0, 3, 24), (3, 3, 27), (6, 2, 31), (8, 3, 32), (11, 5, 31)) if bar % 2 == 0
                    else ((0, 3, 29), (3, 3, 27), (6, 2, 25), (8, 8, 24)))
    for bar in range(0, 32, 2):
        song.pad(bar, 2, (0, 12, 19, 25) if bar % 4 == 0 else (1, 13, 17, 20))
    song.mix(dict(guitar=0.9, bass=0.75, pad=0.28, lead=0.34, kick=0.8, snare=0.7, hat=0.13, crash=0.22), "final")


def announce():
    """The boom behind announcements, for which the player has no own sound."""
    t = np.arange(int(1.6 * RATE)) / RATE
    x = np.sin(2 * np.pi * (42 * t + 14 * (1 - np.exp(-t * 14)))) * np.exp(-t * 3.2)
    for f, level in ((146.8, 0.3), (220, 0.25), (293.7, 0.25), (311, 0.12)):
        x += level * np.tanh(3 * np.sin(2 * np.pi * f * t)) * np.exp(-t * 3.5) * np.minimum(1, t / 0.01)
    x += 0.5 * band(rng.standard_normal(len(t)), 200, 3000) * np.exp(-t * 20) + 0.25 * crash_cymbal()[:len(t)]
    x = np.tanh(1.5 * x / np.abs(x).max())
    x *= 0.8 / np.abs(x).max()
    x[-2000:] *= np.linspace(1, 0, 2000)
    with wave.open("audio/announce_1.wav", "wb") as f:
        f.setnchannels(1); f.setsampwidth(2); f.setframerate(RATE)
        f.writeframes((x * 32767).astype("<i2").tobytes())


if __name__ == "__main__":
    for name in sys.argv[1:] or ("menu", "battle", "final", "announce"):
        {"menu": menu, "battle": battle, "final": final, "announce": announce}[name]()
