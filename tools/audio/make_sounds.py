"""Builds the game sounds in assets/audio from the CC0 recordings in tools/audio/sources.

Needs numpy and ffmpeg. Usage: python3 tools/audio/make_sounds.py
The turbo, and the body of the shots and explosions, are synthetic. Credits are in assets/CREDITS.md.
"""
import os
import subprocess
import wave

import numpy as np

HERE = os.path.dirname(os.path.abspath(__file__))
SOURCES = os.path.join(HERE, "sources")
OUT = os.path.join(HERE, "..", "..", "assets", "audio")
R = 44100
VARIATIONS = 4


def load(name):
    raw = subprocess.run(["ffmpeg", "-v", "error", "-i", os.path.join(SOURCES, name), "-ac", "1", "-ar", str(R), "-f", "f32le", "-"],
                         check=True, capture_output=True).stdout
    return np.frombuffer(raw, "<f4").astype(float)


def save(name, x):
    x = np.clip(x, -.97, .97)
    with wave.open(os.path.join(OUT, name), "wb") as f:
        f.setnchannels(1)
        f.setsampwidth(2)
        f.setframerate(R)
        f.writeframes((x * 32767).astype("<i2").tobytes())


def level(x, rms):
    return x / np.sqrt(np.mean(x ** 2)) * rms


def pitch(x, factor):
    """Plays a clip slower (below 1) or faster (above 1)."""
    return np.interp(np.arange(0, len(x) - 1, factor), np.arange(len(x)), x)


def make_loop(x, length, fade):
    """Blends the part after the loop into its start, so the repeat has no click."""
    ramp = np.sin(np.linspace(0, np.pi / 2, fade)) ** 2
    loop = x[:length].copy()
    loop[:fade] = loop[:fade] * ramp + x[length:length + fade] * (1 - ramp)
    return loop


def engine():
    x = load("engine_marlonhj.wav")
    # Find the length near 2.2 s where the engine pulses line up best with the start.
    window = R // 10
    options = range(int(2.05 * R), len(x) - window)
    head = x[:window]
    best = max(options, key=lambda at: np.dot(head, x[at:at + window]))
    save("engine_loop.wav", level(make_loop(x, best, window), .22))


def skid():
    """The recording fades after a second, so short overlapping grains stretch its steady part."""
    gen = np.random.default_rng(3)
    x = load("tires_rutgermuller.aiff")[int(.30 * R):int(1.02 * R)]
    # Undo the falling pitch (about 1690 Hz to 1560 Hz) and the fading volume.
    speed = np.linspace(1.0, 1690 / 1560, len(x))
    x = np.interp(np.cumsum(speed)[np.cumsum(speed) < len(x) - 1], np.arange(len(x)), x)
    smooth = np.convolve(x ** 2, np.ones(4001) / 4001, "same")
    x = x / np.sqrt(smooth + 1e-6)
    n, grain, step = int(2.4 * R), int(.24 * R), int(.06 * R)
    shape = np.sin(np.linspace(0, np.pi, grain)) ** 2
    out = np.zeros(n)
    for at in range(0, n, step):
        start = gen.integers(0, len(x) - grain)
        out[(at + np.arange(grain)) % n] += x[start:start + grain] * shape
    save("skid_loop.wav", level(out, .16))


def turbo():
    gen = np.random.default_rng(7)
    n = int(1.6 * R)
    t = np.arange(n) / R
    f = np.fft.rfftfreq(n, 1 / R)

    def band(lo, hi, tilt):
        shape = np.exp(-np.clip((lo - f) / (lo * .3), 0, None) ** 2 - np.clip((f - hi) / (hi * .3), 0, None) ** 2)
        x = np.fft.irfft(np.fft.rfft(gen.standard_normal(n)) * shape * (np.maximum(f, 20) / 200) ** tilt, n)
        return x / np.std(x)

    save("turbo_loop.wav", level(band(120, 5200, -.35) * (1 + .2 * np.sin(2 * np.pi * 30 * t)) + .4 * band(2500, 7000, 0), .16))


def kenney(name, i):
    return load(f"kenney/{name}_{i % 5:03d}.ogg")


def scrap(i, seconds):
    """One of the six drops in the scrap metal recording."""
    start = (0.02, 2.44, 4.70, 7.95, 12.10, 15.22)[i % 6]
    x = load("scrap_metal_samsterbirdies.flac")[int(start * R):int((start + seconds) * R)]
    return x * np.linspace(1, 0, len(x)) ** 1.5


def yard_echo(x, amount, seconds=.45):
    """A short outdoor echo between container walls, stored in the file for the web version."""
    gen = np.random.default_rng(5)
    n = int(seconds * R)
    room = gen.standard_normal(n) * np.exp(-np.arange(n) / R * 11)
    room = np.convolve(room, np.ones(9) / 9, "same")
    room[:int(.012 * R)] = 0
    size = len(x) + n
    wet = np.fft.irfft(np.fft.rfft(x, size) * np.fft.rfft(room, size), size)
    dry = np.concatenate([x, np.zeros(n)])
    return dry + wet / (np.abs(wet).max() + 1e-9) * np.abs(x).max() * amount


def mix(*layers):
    """Each layer is (clip, volume, delay in seconds)."""
    size = max(len(x) + int(delay * R) for x, _, delay in layers)
    out = np.zeros(size)
    for x, volume, delay in layers:
        at = int(delay * R)
        out[at:at + len(x)] += x / np.abs(x).max() * volume
    return out


# The owner found the drum and the containers too loud and too sharp.
LOUDNESS = {"barrel": .5, "metal": .55}

# Heavy things are played slower than recorded, which makes them sound bigger.
IMPACTS = {
    "metal": lambda i: soften(mix((pitch(kenney("impactPlate_heavy", i), .5), .7, 0), (pitch(kenney("impactBell_heavy", i), .45), .18, .004),
                                  (pitch(kenney("impactPunch_heavy", i), .6), 1, 0), (scrap(i, .5), .08, .05)), 1700),
    "car": lambda i: mix((pitch(load("car_crash_qubodup.wav"), .84 + .09 * i), 1, 0), (pitch(kenney("impactPlate_medium", i), .8), .6, .01),
                         (scrap(i + 2, .8), .32, .06)),
    "concrete": lambda i: mix((pitch(kenney("impactMining", i), .8), 1, 0), (pitch(kenney("impactPunch_heavy", i), .75), .8, 0),
                              (pitch(kenney("impactGeneric_light", i), .7), .4, .02), (scrap(i, .4), .1, .03)),
    "wood": lambda i: mix((pitch(kenney("impactPlank_medium", i), .75), 1, 0), (pitch(kenney("impactWood_heavy", i), .8), .9, 0),
                          (pitch(kenney("impactPlank_medium", i + 1), 1.0), .5, .07), (pitch(kenney("impactPlank_medium", i + 2), 1.2), .25, .16)),
    "barrel": lambda i: soften(mix((pitch(kenney("impactTin_medium", i), .42), .8, 0), (pitch(kenney("impactPlate_light", i), .5), .3, 0),
                                   (pitch(kenney("impactMetal_heavy", i), .5), 1, 0), (pitch(kenney("impactTin_medium", i + 1), .5), .25, .11)), 1100),
    "rubber": lambda i: mix((kenney("impactSoft_heavy", i), 1, 0), (pitch(kenney("impactPunch_medium", i), .8), .5, 0)),
}


def soften(x, limit):
    """Fades out everything above a frequency."""
    f = np.fft.rfftfreq(len(x), 1 / R)
    return np.fft.irfft(np.fft.rfft(x) / (1 + (f / limit) ** 4), len(x))


def punch(x):
    """Squeezes the peak until every impact is equally loud in its first tenth of a second."""
    x = x / np.abs(x).max()
    for drive in np.arange(1.2, 12, .2):
        out = np.tanh(x * drive) * .97
        if np.sqrt(np.mean(out[:R // 10] ** 2)) > .42:
            break
    return out


def impacts():
    for name, recipe in IMPACTS.items():
        for i in range(VARIATIONS):
            x = yard_echo(recipe(i), .06 if name == "rubber" else .16)
            x = punch(x) * LOUDNESS.get(name, 1)
            x = x[:int(1.4 * R)]
            x = x * np.clip((len(x) - np.arange(len(x))) / (.5 * R), 0, 1)
            loud = np.nonzero(np.abs(x) > .004)[0][-1]
            x = x[:loud + 1]
            tail = min(len(x), int(.04 * R))
            x[-tail:] *= np.linspace(1, 0, tail)
            save(f"impact_{name}_{i + 1}.wav", x)
    for i in range(6):
        x = soften(yard_echo(scrap(i, 1.25), .1), 2200)
        save(f"impact_debris_{i + 1}.wav", x / np.abs(x).max() * .9 * np.linspace(1, 0, len(x)) ** .3)


def noise(gen, seconds, low, high):
    """Noise between two frequencies."""
    n = int(seconds * R)
    f = np.fft.rfftfreq(n, 1 / R)
    shape = np.exp(-np.clip((low - f) / (low * .4), 0, None) ** 2 - np.clip((f - high) / (high * .4), 0, None) ** 2)
    x = np.fft.irfft(np.fft.rfft(gen.standard_normal(n)) * shape, n)
    return x / np.std(x)


def fade(x, speed):
    return x * np.exp(-np.arange(len(x)) / R * speed)


def boom(seconds, start, end, speed):
    """A low thud that falls in pitch."""
    t = np.arange(int(seconds * R)) / R
    f = end + (start - end) * np.exp(-t * 22)
    return np.sin(2 * np.pi * np.cumsum(f) / R) * np.exp(-t * speed)


def finish(name, x, peak, drive=1.6):
    x = np.tanh(x / np.abs(x).max() * drive)
    x = x / np.abs(x).max() * peak
    tail = min(len(x), int(.05 * R))
    x[-tail:] *= np.linspace(1, 0, tail)
    save(name, x)


def combat():
    for i in range(VARIATIONS):
        gen = np.random.default_rng(40 + i)
        shot = mix((boom(.16, 210 + 14 * i, 62, 26), 1, 0), (fade(noise(gen, .16, 500, 3600), 42), .75, 0),
                   (fade(noise(gen, .03, 2500, 9000), 160), .5, 0), (pitch(kenney("impactMetal_heavy", i), .9), .35, .012))
        finish(f"shot_{i + 1}.wav", yard_echo(shot, .10, .22), .8, 2.2)
        finish(f"bullet_metal_{i + 1}.wav", yard_echo(pitch(kenney("impactMetal_light", i), .82), .08, .15), .6)
        finish(f"bullet_hard_{i + 1}.wav", mix((pitch(kenney("impactGeneric_light", i), .85), 1, 0), (fade(noise(gen, .12, 700, 3000), 45), .3, 0)), .5)
    for i in range(3):
        gen = np.random.default_rng(80 + i)
        blast = mix((boom(1.5, 120, 30, 3.4), 1, 0), (fade(noise(gen, 1.7, 40, 420), 3.2), .8, 0), (fade(noise(gen, .5, 400, 3800), 11), .7, 0),
                    (pitch(load("car_crash_qubodup.wav"), .62), .7, .01), (soften(scrap(i + 1, 1.3), 2600), .38, .16), (soften(scrap(i + 3, 1.0), 2000), .22, .55))
        finish(f"explosion_{i + 1}.wav", yard_echo(blast, .22, .9), .97, 2.4)
    gen = np.random.default_rng(99)
    hiss = noise(gen, .95, 1600, 5200) * np.minimum(1, np.arange(int(.95 * R)) / (.03 * R))
    finish("overheat.wav", mix((fade(hiss, 3.8), .8, 0), (pitch(kenney("impactMetal_light", 1), .5), .6, 0)), .5)
    finish("hit_marker.wav", mix((pitch(kenney("impactGlass_light", 0), 1.35), 1, 0)), .4)


def abilities():
    gen = np.random.default_rng(120)
    n = int(.42 * R)
    t = np.arange(n) / R
    sweep = np.sin(2 * np.pi * np.cumsum(120 + 900 * (t / t[-1]) ** 2) / R) * (t / t[-1]) ** 1.5
    finish("ability_warning.wav", sweep + .25 * noise(gen, .42, 900, 4000) * (t / t[-1]) ** 2, .5)
    n = int(1.5 * R)
    t = np.arange(n) / R
    growl = sum(np.sign(np.sin(2 * np.pi * np.cumsum(f * (1 + .5 * np.minimum(t * 2, 1))) / R)) for f in (41, 62.5, 83)) / 3
    shape = np.minimum(1, t / .08) * np.minimum(1, (t[-1] - t) / .35)
    finish("stampede.wav", soften(growl, 700) * shape + .5 * soften(noise(gen, 1.5, 60, 900), 900) * shape, .8, 2.0)
    finish("stampede_hit.wav", yard_echo(mix((boom(.7, 150, 34, 7), 1, 0), (soften(pitch(load("car_crash_qubodup.wav"), .6), 2400), .8, 0), (soften(scrap(2, .9), 2000), .25, .1)), .2, .5), .95, 2.2)
    n = int(.75 * R)
    t = np.arange(n) / R
    gate = np.repeat(gen.uniform(0, 1, n // 300 + 1) > .38, 300)[:n]
    buzz = np.sign(np.sin(2 * np.pi * 118 * t)) * .5 + .8 * noise(gen, .75, 1200, 7000) * gate
    finish("venom.wav", yard_echo(mix((fade(buzz, 5.5), 1, 0), (boom(.3, 260, 50, 14), .8, 0)), .14, .3), .8, 1.8)


def weapons():
    """Scattergun, Pulse Blaster and the brass whirlwind of Bullet Storm."""
    gen = np.random.default_rng(230)
    for i in range(3):
        crack = fade(noise(gen, .5, 500, 6500), 17)
        body = boom(.5, 190 - 12 * i, 44, 10)
        pump = np.zeros(int(.5 * R))
        for at, f in ((.27, 1900), (.36, 1450)):  # the slide goes back and forth
            click = fade(noise(gen, .05, f * .6, f * 2.2), 90)
            start = int(at * R)
            pump[start:start + len(click)] += click
        finish(f"scattergun_{i + 1}.wav", yard_echo(mix((crack, 1, 0), (body, 1.1, 0), (pump, .28, 0)), .12, .3), .9, 1.9)
        n = int(.15 * R)
        t = np.arange(n) / R
        fall = 1500 - 90 * i
        tone = np.sin(2 * np.pi * np.cumsum(260 + fall * np.exp(-t * 38)) / R)
        finish(f"pulse_{i + 1}.wav", fade(tone + .35 * np.sign(tone) + .18 * noise(gen, .15, 2500, 9000), 24), .6, 1.4)
    length = 3.6
    n = int(length * R)
    t = np.arange(n) / R
    shape = np.minimum(1, t / .3) * np.clip((length - t) / .7, 0, 1)
    wind = noise(gen, length, 180, 1500) * (.65 + .35 * np.sin(2 * np.pi * 2.9 * t)) * shape
    brass = np.zeros(n)
    for start in np.sort(gen.uniform(.08, length - .25, 150)):
        size = int(.16 * R)
        tt = np.arange(size) / R
        base = gen.uniform(1500, 3000)
        ting = sum(a * np.sin(2 * np.pi * base * k * tt) for k, a in ((1, 1), (1.52, .6), (2.41, .35))) * np.exp(-tt * gen.uniform(30, 70))
        at = int(start * R)
        end = min(at + size, n)
        brass[at:end] += ting[:end - at] * gen.uniform(.2, 1)
    finish("whirlwind.wav", mix((level(wind, .2), 1, 0), (soften(level(brass, .1), 4200) * shape, .45, 0)), .7, 1.3)



def talon():
    """The Railgun and the eagle of Sky Strike. The cry stays low, so it is not shrill."""
    gen = np.random.default_rng(510)
    for i in range(3):
        n = int(.55 * R)
        t = np.arange(n) / R
        zap = np.sin(2 * np.pi * np.cumsum(140 + (1150 - 80 * i) * np.exp(-t * 16)) / R)
        hum = soften(np.sign(np.sin(2 * np.pi * (92 + 4 * i) * t)), 900) * np.exp(-t * 7)
        crack = fade(noise(gen, .5, 700, 5200), 26)
        finish(f"railgun_{i + 1}.wav", yard_echo(mix((fade(zap + .3 * np.sign(zap), 11), .8, 0), (crack, .9, 0), (boom(.5, 170, 36, 9), 1.2, 0), (hum, .35, .02)), .22, .5), .9, 2.0)
    length = 1.25
    n = int(length * R)
    t = np.arange(n) / R
    part = t / length
    tone = 980 * np.exp(-part * .75) * (1 + .035 * np.sin(2 * np.pi * 26 * t))
    phase = 2 * np.pi * np.cumsum(tone) / R
    rasp = .72 + .28 * np.sign(np.sin(2 * np.pi * 61 * t))
    cry = (np.sin(phase) + .45 * np.sin(2 * phase) + .2 * np.sin(3 * phase)) * rasp * np.minimum(1, t / .05) * np.clip((.8 - t) / .45, 0, 1)
    dive = noise(gen, length, 150, 1700) * part ** 2.2
    finish("eagle_cry.wav", yard_echo(mix((soften(cry, 2600), .55, 0), (dive, 1.1, 0)), .2, .4), .75, 1.4)
    gust = noise(gen, 1.1, 120, 1300)
    t = np.arange(len(gust)) / R
    gust *= np.minimum(1, t / .05) * np.exp(-t * 3.2) * (1 + .4 * np.sin(2 * np.pi * 6 * t))
    finish("eagle_hit.wav", yard_echo(mix((boom(.9, 130, 28, 5.5), 1.2, 0), (gust, .9, 0), (soften(fade(noise(gen, .4, 300, 3500), 12), 3000), .7, 0)), .2, .5), .95, 2.0)


def horns():
    """An old truck honks twice. Low enough not to be shrill."""
    for i, (low, high) in enumerate([(185, 233), (208, 262)]):
        n = int(.62 * R)
        t = np.arange(n) / R
        tone = sum(np.sign(np.sin(2 * np.pi * f * t)) + .5 * np.sin(4 * np.pi * f * t) for f in (low, high))
        gate = np.clip(np.minimum(t / .015, (.17 - t) / .04), 0, 1) + np.clip(np.minimum((t - .24) / .015, (.55 - t) / .06), 0, 1)
        finish(f"horn_{i + 1}.wav", yard_echo(soften(tone, 1500) * gate, .2, .4), .7, 1.5)


def items():
    """Pick-ups, missiles, mines and the sea. All of them stay below the range that hurts in headphones."""
    gen = np.random.default_rng(410)

    def tone(f, seconds, speed, overtone=.3):
        t = np.arange(int(seconds * R)) / R
        return (np.sin(2 * np.pi * f * t) + overtone * np.sin(4 * np.pi * f * t)) * np.exp(-t * speed) * np.minimum(1, t / .004)

    def whoosh(seconds, high, low, attack):
        """Rushing air whose colour falls from high to low."""
        t = np.arange(int(seconds * R)) / R
        part = np.clip(t / seconds, 0, 1)
        bright, dark = noise(gen, seconds, high * .35, high), noise(gen, seconds, 60, low)
        size = min(len(t), len(bright), len(dark))
        return ((bright[:size] * (1 - part[:size]) ** 2 + dark[:size]) * np.minimum(1, t[:size] / attack) * (1 - part[:size]) ** 1.2)

    finish("pickup.wav", mix((tone(262, .30, 13), .8, 0), (tone(392, .42, 10), 1, .075), (pitch(kenney("impactMetal_light", 2), .8), .25, 0)), .55, 1.2)
    ratchet = np.zeros(int(.42 * R))
    for at in (.0, .055, .11, .165):
        click = soften(fade(noise(gen, .05, 500, 2400), 85), 2600)
        ratchet[int(at * R):int(at * R) + len(click)] += click
    finish("repair.wav", mix((ratchet, .8, 0), (tone(294, .5, 8), .7, .20), (tone(440, .6, 7), .8, .28)), .6, 1.2)
    finish("slot_empty.wav", mix((tone(110, .12, 30), 1, 0), (soften(fade(noise(gen, .05, 300, 1200), 80), 1200), .5, 0)), .4, 1.2)
    finish("lock_tick.wav", tone(523, .07, 45, .15), .3, 1.1)
    finish("lock_on.wav", mix((tone(523, .11, 22, .2), 1, 0), (tone(698, .22, 14, .2), 1, .09)), .42, 1.1)
    finish("missile_alarm.wav", mix((tone(440, .12, 14, .35), 1, 0), (tone(349, .14, 14, .35), 1, .12)), .45, 1.2)
    finish("missile.wav", yard_echo(mix((whoosh(.95, 3200, 520, .02), 1, 0), (boom(.3, 190, 60, 13), .9, 0)), .12, .3), .75, 1.8)
    finish("rocket.wav", yard_echo(mix((whoosh(1.3, 2400, 340, .015), 1, 0), (boom(.6, 150, 36, 7), 1.2, 0)), .18, .45), .9, 2.1)
    finish("missile_hit.wav", yard_echo(mix((boom(.6, 170, 42, 8), 1, 0), (fade(noise(gen, .5, 120, 2200), 9), .8, 0), (soften(scrap(4, .7), 2200), .25, .03)), .15, .35), .88, 2.0)
    finish("mine_drop.wav", mix((pitch(kenney("impactMetal_heavy", 1), .7), 1, 0), (boom(.2, 140, 60, 20), .6, 0)), .55, 1.3)
    finish("mine_armed.wav", mix((tone(392, .08, 30, .3), 1, 0), (tone(523, .12, 24, .3), 1, .11)), .4, 1.1)
    drops = np.zeros(int(1.5 * R))
    for start in gen.uniform(.12, 1.2, 60):
        drop = tone(gen.uniform(320, 900), .05, 70, 0) * gen.uniform(.1, .5)
        at = int(start * R)
        drops[at:at + len(drop)] += drop[:len(drops) - at]
    finish("splash.wav", yard_echo(mix((boom(.8, 110, 30, 6), 1, 0), (whoosh(1.5, 2600, 700, .05), 1, 0), (drops, .35, 0)), .15, .5), .9, 1.6)


engine()
skid()
turbo()
impacts()
combat()
abilities()
weapons()
items()
talon()
horns()
