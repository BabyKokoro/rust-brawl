"""Builds the menu music "Rust", an original song for RUST BRAWL. Everything in it is synthetic.

A heavy riff with drums in the front and synths behind it, 24 bars that repeat without a seam.
Needs numpy, scipy and ffmpeg. Usage: python3 tools/audio/make_music.py
"""
import os
import subprocess
import tempfile
import wave

import numpy as np
from scipy.signal import butter, fftconvolve, lfilter, sosfilt

OUT = os.path.join(os.path.dirname(os.path.abspath(__file__)), "..", "..", "assets", "audio", "music_menu.ogg")
R = 44100
BPM = 92
BARS = 24
BEAT = 60 / BPM
LOOP = int(BARS * 4 * BEAT * R)
TAIL = 5 * R           # echoes after the last bar are added to the start of the loop
LOW_E = 40
rng = np.random.default_rng(7)


def hz(note):
    return 440 * 2 ** ((note - 69) / 12)


def cut(x, f, kind="low", order=2):
    return sosfilt(butter(order, np.array(f) / (R / 2), kind, output="sos"), x)


def seconds(d):
    return np.arange(int(d * R)) / R


def shape(n, attack, decay, sustain, release):
    t = np.arange(n) / R
    level = np.minimum(1, t / attack) * (sustain + (1 - sustain) * np.exp(-np.maximum(t - attack, 0) / decay))
    return level * np.clip((n / R - t) / release, 0, 1)


def saw(f, n, phase=0.0):
    """A sawtooth with rounded corners, so high notes do not whistle."""
    p = (np.cumsum(np.full(n, f / R)) + phase) % 1
    step = f / R
    x = 2 * p - 1
    first, last = p < step, p > 1 - step
    a, b = p[first] / step, (p[last] - 1) / step
    x[first] -= a + a - a * a - 1
    x[last] -= b * b + b + b + 1
    return x


def wide_saw(f, n):
    return sum(saw(f * 2 ** ((i - 2) * .12 / 12), n, rng.random()) for i in range(5)) / 5 ** .7


# ---------- instruments

def kick():
    t = seconds(.38)
    body = np.tanh(1.7 * np.sin(2 * np.pi * np.cumsum(47 + 130 * np.exp(-t * 34)) / R) * np.exp(-t * 8.5))
    return body + .25 * cut(rng.standard_normal(len(t)), 3500, "high") * np.exp(-t * 330)


def snare(gate=.3):
    t = seconds(gate + .06)
    x = cut(rng.standard_normal(len(t)), (350, 7500), "band") * (.62 + .7 * np.exp(-t * 26))
    x += .9 * np.sin(2 * np.pi * np.cumsum(185 + 90 * np.exp(-t * 40)) / R) * np.exp(-t * 20)
    return x * np.clip((gate - t) / .02, 0, 1)


def hat(length):
    t = seconds(length * 5)
    return cut(rng.standard_normal(len(t)), 7500, "high") * np.exp(-t / length)


def tom(f):
    t = seconds(.4)
    return np.sin(2 * np.pi * np.cumsum(f * (1 + .7 * np.exp(-t * 22))) / R) * np.exp(-t * 8)


def crash():
    t = seconds(2.2)
    return cut(rng.standard_normal(len(t)), 4200, "high") * np.exp(-t * 2.1)


def bass(note, d):
    n, f = int(d * R), hz(note)
    x = saw(f, n) + .36 * np.sign(np.sin(2 * np.pi * f / 2 * np.arange(n) / R))
    return np.tanh(1.5 * (cut(x, 650) * .8 + cut(x, 260)) * shape(n, .004, .12, .45, .02))


def string(note, d, bright, mute):
    n, period = int(d * R), int(R / hz(note))
    pick = np.zeros(n)
    pick[:period] = cut(rng.uniform(-1, 1, period + 200), 5200)[200:200 + period][:n]
    loop = np.zeros(period + 2)
    loop[0], loop[period], loop[period + 1] = 1, -.5 * bright * mute, -.5 * bright * mute
    return lfilter([1], loop, pick)


def guitar(root, d, muted):
    """A power chord through a loud cabinet."""
    bright, mute = (.99, .955) if muted else (.9985, 1)
    x = sum(string(root + step, d, bright, mute) * gain for step, gain in ((0, 1), (7, .85), (12, .6)))
    x = np.tanh(11 * cut(x, 110, "high"))
    x = np.tanh(2.2 * cut(x, (170, 4200), "band"))
    x = cut(cut(x, 3900, "low", 4), 90, "high") + .35 * cut(x, (650, 1500), "band")
    return x * shape(int(d * R), .001, 9, 1, .015)


def lead(note, d):
    t = seconds(d)
    f = hz(note) * 2 ** (.16 * np.sin(2 * np.pi * 5.4 * t) * np.clip((t - .16) / .2, 0, 1) / 12)
    p = np.cumsum(f) / R
    x = 2 * (p % 1) - 1 + .7 * (2 * ((p * 1.006 + .3) % 1) - 1)
    return cut(x, 2600) * shape(len(t), .012, .3, .7, .06)


# ---------- mixing

tracks = {}
kicks = []


def add(track, beat, x, gain=1.0, pan=0.0):
    layer = tracks.setdefault(track, np.zeros((2, LOOP + TAIL)))
    start = int(beat * BEAT * R)
    size = min(len(x), layer.shape[1] - start)
    layer[0, start:start + size] += x[:size] * gain * np.cos((pan + 1) * np.pi / 4)
    layer[1, start:start + size] += x[:size] * gain * np.sin((pan + 1) * np.pi / 4)


def reverb(x, length, wet):
    t = seconds(length)
    out = x.copy()
    for side in (0, 1):
        echo = cut(np.random.default_rng(50 + side).standard_normal(len(t)), 4500) * np.exp(-t * 5.2 / length)
        out[side] += wet * fftconvolve(x[side], echo / np.sqrt((echo ** 2).sum()))[:x.shape[1]]
    return out


def delay(x, feedback=.4, wet=.25):
    step = int(BEAT * .75 * R)
    out, tap = x.copy(), x
    for i in range(4):
        tap = np.roll(tap[::-1], step, 1) * (1 if i == 0 else feedback)
        tap[:, :step] = 0
        out += wet * tap
    return out


# ---------- the song. Riffs are lists of (beat, note above low E, length in beats, muted).

RIFF = [(0, 0, .5, 0), (.5, 0, .25, 1), (.75, 0, .25, 1), (1, 3, .5, 0), (1.5, 0, .25, 1), (1.75, 0, .25, 1),
        (2, 5, .75, 0), (2.75, 0, .25, 1), (3, 0, .25, 1), (3.25, 3, .5, 0), (3.75, 0, .25, 1)]
ANSWER = RIFF[:6] + [(2, 7, .5, 0), (2.5, 6, .5, 0), (3, 5, .5, 0), (3.5, 3, .5, 0)]
RISE = [(0, 8, 1.9, 0), (2, 10, 1.9, 0)]
HOLD = [(0, 0, 2.9, 0), (3, 0, .25, 1), (3.25, 0, .25, 1), (3.5, 3, .45, 0)]
CLIMB = [(0, 5, 1.9, 0), (2, 7, 1.4, 0), (3.5, 3, .45, 0)]
REST = [(0, 0, 3.9, 0)]
E_MINOR, C, D, A_MINOR = (52, 59, 64, 67), (48, 55, 64, 67), (50, 57, 62, 66), (45, 57, 60, 64)
FORM = ([(RIFF, E_MINOR), (ANSWER, E_MINOR)] * 2
        + [(RISE, C), (HOLD, (52, 59, 64, 71)), (RISE, C), (HOLD, D)]
        + [(RIFF, E_MINOR), (ANSWER, E_MINOR)] * 2
        + [(REST, E_MINOR), (REST, C), (REST, A_MINOR), (REST, D)]
        + [(RISE, C), (HOLD, (52, 59, 64, 71)), (RISE, C), (CLIMB, A_MINOR)]
        + [(RIFF, E_MINOR), (ANSWER, E_MINOR)] * 2)
SONG = {4: [(0, 79, 1.5), (1.5, 78, .5), (2, 74, 2)], 5: [(0, 76, 3), (3, 74, 1)],
        6: [(0, 79, 1), (1, 81, 1), (2, 83, 1.5), (3.5, 81, .5)], 7: [(0, 83, 1.5), (1.5, 81, .5), (2, 78, 2)],
        10: [(2, 76, .5), (2.5, 74, .5), (3, 71, 1)], 11: [(0, 74, 1), (1, 71, 3)],
        13: [(2, 71, 2)], 14: [(0, 72, 3), (3, 71, 1)], 15: [(0, 69, 2), (2, 74, 2)],
        16: [(0, 79, 1.5), (1.5, 78, .5), (2, 74, 2)], 17: [(0, 76, 2), (2, 79, 1), (3, 78, 1)],
        18: [(0, 79, 1), (1, 81, 1), (2, 83, 2)], 19: [(0, 84, 1), (1, 83, 1), (2, 81, 1), (3, 79, 1)]}
HALF_TIME = (4, 5, 6, 7, 16, 17, 18, 19)
CALM = (12, 13, 14, 15)


def play_bar(bar, riff, chord):
    at = bar * 4
    calm = bar in CALM
    for beat, note, length, muted in riff:
        if not calm:
            for side in (-.9, .9):
                add("guitar", at + beat, guitar(LOW_E + note, length * BEAT * (.85 if muted else .98), muted), 1, side)
        if bar >= 1 and not calm:
            add("bass", at + beat, bass(LOW_E + note - 12, length * BEAT * .95))
    if calm:
        for i in range(8):
            add("bass", at + i / 2, bass(chord[0] - (24 if chord[0] > 47 else 12), BEAT * .42), .8)
    if bar >= 1 and not calm:
        slow = bar in HALF_TIME
        for beat in (0, .75, 2.75) if slow else (0, .75, 1.5, 2.75, 3.25):
            add("kick", at + beat, kick(), 1.05)
            kicks.append(at + beat)
        for beat in (2,) if slow else (1, 3):
            add("snare", at + beat, snare(), 1.1)
    if calm:
        add("kick", at, kick(), .8)
        kicks.append(at)
        if bar == CALM[-1]:   # a growing roll leads out of the calm part
            for i in range(8):
                add("snare", at + 2 + i / 4, snare(.12), .25 + i * .1)
    if bar >= 1:
        for i in range(8):
            add("hat", at + i / 2, hat(.06 if i % 2 else .035), (.5 if i % 2 else .7) * (.6 if calm else 1), .25)
    if bar in (1, 4, 8, 16, 20):
        add("hat", at, crash(), 1.0)
    if bar in (3, 7, 11, 19, 23):
        for i, f in enumerate((200, 200, 150, 150, 110, 90)):
            add("snare", at + 2.5 + i / 4, tom(f), 1.3, (i - 2.5) * .25)
    bright = 2300 if bar in HALF_TIME else 1300
    long = int(4.1 * BEAT * R)
    for k, note in enumerate(chord):
        add("pad", at, cut(wide_saw(hz(note), long), bright) * shape(long, .15, 2, .8, .25), 1, (k - 1.5) * .5)
    for i in range(8):
        n = int(.25 * R)
        note = chord[(0, 2, 3, 2, 1, 2, 3, 2)[i]] + 12
        add("arp", at + i / 2, cut(saw(hz(note), n), 1900) * np.exp(-np.arange(n) / R * 14), 1.3 if calm else .8, .5 if i % 2 else -.5)
    for beat, note, length in SONG.get(bar, []):
        add("lead", at + beat, lead(note, length * BEAT * .98), .75 if calm else 1)


for number, (notes, harmony) in enumerate(FORM):
    play_bar(number, notes, harmony)

# Loudness, whether the kick makes room, and effects of every track.
MIX = {"kick": (.110, False, None), "snare": (.070, False, lambda x: reverb(x, .7, .55)), "hat": (.022, False, None),
       "bass": (.092, True, None), "guitar": (.098, False, lambda x: reverb(x, .4, .18)), "pad": (.040, True, lambda x: reverb(x, 2.4, .7)),
       "arp": (.022, True, lambda x: delay(x, .42, .3)), "lead": (.052, False, lambda x: reverb(delay(x), 2.0, .55))}
duck = np.ones(LOOP + TAIL)
size = int(.26 * R)
dip = 1 - .35 * (1 - np.linspace(0, 1, size) ** .7)
for beat in kicks:
    start = int(beat * BEAT * R)
    duck[start:start + size] = np.minimum(duck[start:start + size], dip)
song = 0
for name, (loudness, ducked, effect) in MIX.items():
    layer = effect(tracks[name]) if effect else tracks[name]
    layer = layer / np.sqrt((layer[:, :LOOP] ** 2).mean()) * loudness
    song = song + (layer * duck if ducked else layer)
song[:, :TAIL] += song[:, LOOP:]
song = np.tanh(song[:, :LOOP] * 1.25)
song = np.clip(song / np.abs(song).max() * .84, -1, 1)
with tempfile.TemporaryDirectory() as folder:
    path = os.path.join(folder, "song.wav")
    with wave.open(path, "wb") as f:
        f.setnchannels(2)
        f.setsampwidth(2)
        f.setframerate(R)
        f.writeframes((song.T * 32767).astype("<i2").tobytes())
    subprocess.run(["ffmpeg", "-v", "error", "-y", "-i", path, "-c:a", "libvorbis", "-q:a", "3.5", OUT], check=True)
print(OUT, f"{LOOP / R:.2f} s", os.path.getsize(OUT) // 1024, "KB")
