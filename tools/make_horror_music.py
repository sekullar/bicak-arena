"""Arranges the horror music from real orchestral recordings.

    python tools/make_horror_music.py SAMPLE_CACHE

The notes are CC0 samples from VSCO 2 Community Edition (github.com/sgossner/VSCO-2-CE). They are
downloaded into SAMPLE_CACHE once. Writes mus_sting, mus_chase and mus_dread into horror/audio.
"""
import os
import subprocess
import sys
import urllib.parse
import urllib.request

import numpy as np

RATE = 44100
BASE = "https://raw.githubusercontent.com/sgossner/VSCO-2-CE/master/"
OUT = os.path.join(os.path.dirname(__file__), "..", "horror", "audio")
VIOLINS = "Strings/Violin Section/"
CELLOS = "Strings/Cello Section/"
BASSES = "Strings/Solo Contrabass/"
TIMPANI = "Percussion/Timpani/"
GONG = "VSCO 1 Percussion/varMetal/Gong/"
cache = sys.argv[1]
loaded = {}


def load(path):
    if path in loaded:
        return loaded[path]
    local = os.path.join(cache, path.replace("/", "_"))
    if not os.path.exists(local):
        urllib.request.urlretrieve(BASE + urllib.parse.quote(path), local)
    raw = subprocess.run(["ffmpeg", "-v", "error", "-i", local, "-f", "f32le", "-ac", "2", "-ar", str(RATE), "-"],
                         capture_output=True, check=True).stdout
    data = np.frombuffer(raw, np.float32).reshape(-1, 2).astype(np.float64)
    # The bow or stick has to land on the beat: cut the silence in front.
    loud = np.flatnonzero(np.abs(data).max(axis=1) > np.abs(data).max() * 0.04)
    data = data[max(loud[0] - 200, 0):]
    data = data / np.abs(data).max()
    loaded[path] = data
    return data


def note(path, semitones=0.0, seconds=None, fade_in=0.004, fade_out=0.08):
    data = load(path)
    if semitones:
        step = 2.0 ** (semitones / 12.0)
        at = np.arange(0.0, len(data) - 1, step)
        data = np.stack([np.interp(at, np.arange(len(data)), data[:, c]) for c in range(2)], axis=1)
    if seconds is not None:
        data = data[:int(seconds * RATE)]
    data = data.copy()
    head = min(int(fade_in * RATE), len(data))
    tail = min(int(fade_out * RATE), len(data))
    data[:head] *= np.linspace(0.0, 1.0, head)[:, None]
    data[len(data) - tail:] *= np.linspace(1.0, 0.0, tail)[:, None]
    return data


def place(mix, sound, at, gain):
    """Adds a sound; whatever runs past the end wraps to the start, so loops have no seam."""
    start = int(at * RATE)
    index = (np.arange(len(sound)) + start) % len(mix)
    np.add.at(mix, index, sound * gain)


def save(name, mix, peak):
    mix = np.tanh(mix / np.abs(mix).max() * 1.6)
    mix *= peak / np.abs(mix).max()
    subprocess.run(["ffmpeg", "-v", "error", "-y", "-f", "f32le", "-ac", "2", "-ar", str(RATE), "-i", "-",
                    "-c:a", "libvorbis", "-q:a", "5", os.path.join(OUT, name + ".ogg")],
                   input=mix.astype(np.float32).tobytes(), check=True)
    print(name, round(len(mix) / RATE, 1), "s")


def sting():
    """The moment the wolf sees somebody."""
    mix = np.zeros((int(4.5 * RATE), 2))
    for path, shift, gain in [("Trem/VlnEns_Trem_B4_v2.wav", 0, 1.0), ("Trem/VlnEns_Trem_B4_v2.wav", 1, 0.9),
                              ("Trem/VlnEns_Trem_D5_v2.wav", 3, 0.8), ("susVib/VlnEns_susVib_D5_v2.wav", 6, 0.6)]:
        place(mix, note(VIOLINS + path, shift, 3.6, 0.02, 1.6), 0.0, gain)
    for shift, gain in [(0, 0.9), (1, 0.7)]:
        place(mix, note(CELLOS + "trem/trem_C1_v2_1.wav", shift, 3.6, 0.01, 1.8), 0.0, gain)
    place(mix, note(TIMPANI + "Timpani1_Hit_v3_rr1_Sum.wav", seconds=2.5, fade_out=1.0), 0.0, 1.6)
    place(mix, note(GONG + "gong_smack_low_1.wav", seconds=4.0, fade_out=1.5), 0.0, 1.1)
    for i, shift in enumerate([0, 1, 2, 4]):
        place(mix, note(VIOLINS + "Spic/VlnEns_Spic_B4_v2_rr1.wav", shift + 5), i * 0.07, 0.9)
    mix[-int(0.3 * RATE):] *= np.linspace(1.0, 0.0, int(0.3 * RATE))[:, None]
    save("mus_sting", mix, 0.95)


def chase():
    """Eight bars at 160 beats a minute: low strings hammering, violins shrieking above."""
    beat = 60.0 / 160.0
    mix = np.zeros((int(round(32 * beat * RATE)), 2))
    random = np.random.default_rng(7)
    # Eighth notes; the half step up in the last bar of each pair is what makes it anxious.
    pattern = [0, 0, 1, 0, 0, 3, 1, 0]
    for eighth in range(64):
        bar = eighth // 8
        shift = pattern[eighth % 8] + (1 if bar % 4 == 3 else 0)
        accent = 1.0 if eighth % 8 in (0, 3, 6) else 0.6
        take = 1 + eighth % 2
        at = eighth * beat / 2 + random.uniform(-0.004, 0.004)
        place(mix, note(CELLOS + "spic/spic_C1_v2_RR%d.wav" % take, shift + 2, 0.4), at, 0.9 * accent)
        place(mix, note(BASSES + "Spic/BKCtbss_Spic_D1_v3_rr%d.wav" % take, shift, 0.4), at, 0.75 * accent)
    for bar in range(8):
        start = bar * 4 * beat
        place(mix, note(TIMPANI + "Timpani1_Hit_v3_rr%d_Sum.wav" % (1 + bar % 2), seconds=1.4, fade_out=0.6), start, 1.0)
        place(mix, note(TIMPANI + "Timpani2_Hit_v3_rr1_Sum.wav", seconds=0.7, fade_out=0.3), start + 2.5 * beat, 0.55)
        if bar % 2 == 1:
            for i, shift in enumerate([0, 1, 6]):
                place(mix, note(VIOLINS + "Spic/VlnEns_Spic_D5_v2_rr%d.wav" % (1 + i % 2), shift), start + 3 * beat, 0.8)
                place(mix, note(VIOLINS + "Spic/VlnEns_Spic_D5_v2_rr%d.wav" % (1 + i % 2), shift), start + 3.5 * beat, 0.65)
    # Two four-bar waves of tremolo that climb and break off.
    for half in range(2):
        start = half * 16 * beat
        place(mix, note(VIOLINS + "Trem/VlnEns_Trem_B4_v2.wav", half, 16 * beat, 4.0, 0.4), start, 0.6)
        place(mix, note(VIOLINS + "Trem/VlnEns_Trem_B4_v2.wav", half + 1, 16 * beat, 5.0, 0.4), start, 0.5)
        place(mix, note(VIOLINS + "Trem/VlnEns_Trem_E4_v2.wav", half + 2, 8 * beat, 1.5, 0.3), start + 8 * beat, 0.4)
    place(mix, note(TIMPANI + "Rolls/Timpani1_Roll_v5_rr1_Sum.wav", seconds=8 * beat, fade_in=2.5), 24 * beat, 0.6)
    save("mus_chase", mix, 0.9)


def dread():
    """Something is close: a low bow that does not stop and one thin violin."""
    mix = np.zeros((int(16.0 * RATE), 2))
    for at in [0.0, 4.0, 8.0, 12.0]:
        place(mix, note(BASSES + "SusVib/BKCtbss_SusVib_D1_v1_rr1.wav", 0, 6.0, 2.0, 2.0), at, 0.9)
    for at, shift in [(2.0, 0), (6.0, 1), (10.0, 0), (14.0, -1)]:
        place(mix, note(VIOLINS + "susVib/VlnEns_susVib_D5_v1.wav", shift, 5.0, 2.2, 2.2), at, 0.22)
    place(mix, note(CELLOS + "trem/trem_A2_v1_1.wav", -4, 7.0, 3.0, 3.0), 5.0, 0.35)
    save("mus_dread", mix, 0.6)


os.makedirs(cache, exist_ok=True)
sting()
chase()
dread()
