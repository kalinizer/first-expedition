#!/usr/bin/env python3
"""Synthesises every short sound into assets/audio. Needs numpy. The music and ambience come from gen_audio.py.
    python3 tools/gen_effects.py [folder]

How a blow is built: a transient (the first thousandths of a second, what makes it feel hard), a body (what the thing is made of),
weight (under 200 Hz, with overtones, because a phone cannot play the bottom itself) and a little of the room it happens in.
Anything heard often exists in several versions, name_1, name_2 and so on. ui/Sound.gd never plays the same one twice running.
Every version has its own random numbers, seeded by its name, so changing one sound leaves the others as they are.
"""
import sys
import wave
import zlib
from pathlib import Path
import numpy as np

SR = 44100
OUT = Path(sys.argv[1]) if len(sys.argv) > 1 else Path(__file__).resolve().parent.parent / "assets" / "audio"
R = np.random.default_rng(0)               # replaced before each sound


# ------------------------------------------------------------------ tools

def T(d): return np.arange(int(SR * d)) / SR
def U(a, b): return float(R.uniform(a, b))
def exp(x, t60, a=0.0005): return np.minimum(x / a, 1) * np.exp(-6.9 * x / t60)
def phase(f, x): return 2 * np.pi * np.cumsum(np.broadcast_to(f, x.shape)) / SR
def sine(f, x): return np.sin(phase(f, x))
def white(x): return R.normal(0, 0.33, len(x))


def mix(*parts):
    out = np.zeros(max(len(p) for p in parts))
    for p in parts:
        out[:len(p)] += p
    return out


def late(p, s): return np.concatenate([np.zeros(max(0, int(SR * s))), p])


def band(sig, lo, hi, order=2):
    """Through the spectrum, zero phase. The padding keeps the end from leaking into the beginning."""
    n = len(sig); p = np.pad(sig, (0, 2048)); f = np.maximum(np.fft.rfftfreq(len(p), 1 / SR), 1e-3)
    return np.fft.irfft(np.fft.rfft(p) / np.sqrt((1 + (lo / f) ** (2 * order)) * (1 + (f / hi) ** (2 * order))), len(p))[:n]


def sweep(sig, f0, f1, q=1.4):
    """Noise through a band that moves: air, fire, a swing."""
    centre = np.geomspace(f0, f1, len(sig)); low = mid = 0.0; out = np.empty(len(sig))
    k = 2 * np.sin(np.pi * np.minimum(centre, SR / 6.5) / SR); d = 1 / q
    for i, s in enumerate(sig):
        low += k[i] * mid; high = s - low - d * mid; mid += k[i] * high; out[i] = mid
    return out


def modes(x, base, ratios, t60, fall=0.5, spread=0.012, bright=0.6):
    """Something struck: each way it can ring has its own pitch, and the higher ones die sooner."""
    out = np.zeros(len(x))
    for i, r in enumerate(ratios):
        f = base * r * U(1 - spread, 1 + spread)
        if f < SR * 0.45:
            out += bright ** i * U(0.7, 1.2) * np.sin(2 * np.pi * f * x + U(0, 6.28)) * np.exp(-6.9 * x / (t60 * r ** -fall))
    return out * np.minimum(x / 0.0004, 1)


def tick(ms=3.0, lo=1500, hi=12000):
    x = T(ms / 1000 * 3); return band(white(x) * np.exp(-6.9 * x / (ms / 1000 * 2)), lo, hi) * 3


def weight(f, d, drop=0.45):
    """The low part. The overtones carry it on a speaker that has no bottom."""
    x = T(d); p = phase(f * (1 - drop) + f * drop * np.exp(-x * 30), x)
    return (np.sin(p) + 0.7 * np.sin(2 * p + 0.4) + 0.55 * np.sin(3 * p + 1) + 0.35 * np.sin(5 * p)) * exp(x, d, 0.002)


def grains(d, many, lo, hi, first=0.0, power=1.8, ms=(2, 9), ring=None):
    """Splinters, links of mail, sparks, falling stones: many small sounds, thinning out."""
    out = np.zeros(int(SR * (d + 0.08)))
    for _ in range(many):
        at = first + (d - first) * U(0, 1) ** power; x = T(U(*ms) / 1000 * 3)
        g = band(white(x), lo, hi) * np.exp(-6.9 * x / (len(x) / SR)) * U(0.3, 1.0)
        if ring:
            y = T(0.06); g = mix(g * 0.5, np.sin(2 * np.pi * U(*ring) * y) * np.exp(-6.9 * y / U(0.02, 0.06)) * U(0.05, 0.25))
        i = int(at * SR); out[i:i + len(g)] += g[:len(out) - i]
    return out


def room(sig, size=0.35, wet=0.16, bright=4200, tail=None):
    """Stone around it: a few early echoes, then a wash."""
    n = int(SR * size * 1.3); x = np.arange(n) / SR
    ir = band(R.normal(0, 1, n), 180, bright) * np.exp(-6.9 * x / size) * np.minimum(x / 0.012, 1)
    for _ in range(6):
        ir[int(U(0.006, 0.045) * SR)] += U(-9, 9)
    ir /= np.sqrt((ir ** 2).sum()); m = len(sig) + n
    w = np.fft.irfft(np.fft.rfft(sig, m) * np.fft.rfft(ir, m), m)
    end = len(sig) + int(SR * (tail if tail is not None else size * 0.8))
    return (np.pad(sig, (0, n)) + w * wet)[:min(m, end)]


def drive(sig, by=1.5):
    sig = sig / (np.abs(sig).max() + 1e-9); return np.tanh(sig * by) / np.tanh(by)


def throat(d, f0, formants, breath=0.3, rough=0.12, a=0.02, r=0.1):
    """A voice: pulses from a throat, shaped by a mouth. f0 and the formants are (start, middle, end)."""
    x = T(d); u = np.linspace(0, 1, len(x)); way = lambda three: np.interp(u, (0, 0.35, 1), three)
    wander = np.interp(x, np.linspace(0, d, max(3, int(d * 38))), R.normal(0, rough, max(3, int(d * 38))))
    p = phase(way(f0) * (1 + wander), x) / (2 * np.pi)
    pulse = (1 - 2 * np.abs((p % 1.0) - 0.28)) ** 5 * (1 + 0.45 * np.sign(np.sin(np.pi * p)) * min(1.0, rough * 5))      # every second pulse weaker: a growl
    src = pulse - pulse.mean() + white(x) * breath * (0.4 + pulse); out = np.zeros(len(x))
    for (three, width, gain) in formants:
        f = way(three); lo = hi = 0.0; k = 2 * np.sin(np.pi * f / SR); y = np.empty(len(x)); d_ = width / f
        for i in range(len(x)):
            lo += k[i] * hi; hi += k[i] * (src[i] - lo - d_[i] * hi); y[i] = hi
        out += y * gain
    return out * np.minimum(x / a, 1) * np.clip((d - x) / r, 0, 1)


def loud(sig):
    """The loudest twentieth of a second, in decibels."""
    n = int(0.05 * SR); return 10 * np.log10(np.convolve(sig ** 2, np.ones(n) / n).max() + 1e-12)


def save(name, sig, db, low):
    """db is the loudness of what a phone can play, the part over 300 Hz. The part under it may be at most `low` decibels
    louder than that, so a blow is heavy in headphones and still there without them."""
    sig = band(sig, 28, 17000); bottom = band(sig, 1, 300); rest = sig - bottom; gain = db - loud(rest)
    sig = rest * 10 ** (gain / 20) + bottom * 10 ** (min(gain, db + low - loud(bottom)) / 20)
    top = 0.89; a = np.abs(sig); knee = 0.6                    # what still sticks out is rounded, not cut
    sig = np.where(a > knee, np.sign(sig) * (knee + (top - knee) * np.tanh((a - knee) / (top - knee))), sig)
    last = np.nonzero(np.abs(sig) > 10 ** (-52 / 20))[0]; sig = sig[:min(len(sig), last[-1] + 400)]
    n = min(len(sig) // 3, 900); sig[-n:] *= np.linspace(1, 0, n) ** 2; sig[:16] *= np.linspace(0, 1, 16)
    with wave.open(str(OUT / f"{name}.wav"), "wb") as w:
        w.setnchannels(1); w.setsampwidth(2); w.setframerate(SR); w.writeframes((sig * 32767).astype("<i2").tobytes())


ALL = []
def sound(db, versions=1, low=1.0):
    """db: how loud its loudest moment is. This column is the mix of the whole game. low: see save()."""
    def put(make):
        ALL.append((make.__name__, make, db, versions, low)); return make
    return put


# ------------------------------------------------------------------ blows

PLATE = (1, 1.47, 2.09, 2.56, 3.39, 4.08, 5.33, 6.8)
BLADE = (1, 2.76, 5.40, 8.93)
WOOD = (1, 1.58, 2.24, 3.02, 4.6)
BELL = (0.5, 1, 1.19, 1.5, 2, 2.51, 2.66, 3.01, 4.1)


def flesh(f, wet=1.0):
    x = T(0.13)
    return mix(weight(f, 0.13) * 0.8, band(white(x), 280, 1100) * exp(x, 0.085) * 2.2, late(grains(0.07, 7, 700, 3200, ms=(3, 10)) * 0.8 * wet, 0.008))


@sound(-17, 5)
def cut(i):
    v = U(0.9, 1.12); x = T(0.09)
    slice_ = sweep(white(x), 5200 * v, 1500 * v, 1.2) * np.minimum(x / 0.012, 1) * np.exp(-x * 42)
    return room(mix(slice_ * 1.5, late(flesh(118 * v), 0.012), late(tick(2.0), 0.011) * 0.5, late(modes(T(0.16), 2150 * v, BLADE, 0.13) * 0.05, 0.012)), 0.22, 0.14)


@sound(-17, 4)
def stab(i):
    v = U(0.9, 1.12); x = T(0.07)
    return room(mix(tick(1.6, 2200) * 0.9, sweep(white(x), 900 * v, 2600 * v, 1.5) * np.exp(-x * 60) * 1.4, late(flesh(150 * v, 0.6), 0.006)), 0.2, 0.13)


@sound(-19, 4)
def hit(i):
    """Bare hands."""
    v = U(0.9, 1.12); return room(mix(weight(128 * v, 0.12) * 0.7, flesh(140 * v, 0.3), tick(2, 500, 2500) * 0.5), 0.2, 0.12)


@sound(-15.5, 4, 2)
def smash(i):
    """A block of iron: all weight, and the ground answers."""
    v = U(0.9, 1.1); x = T(0.22)
    return room(drive(mix(tick(2.4, 500, 4000), weight(66 * v, 0.28) * 1.4, modes(x, 190 * v, WOOD, 0.09) * 0.8, flesh(88 * v), late(grains(0.12, 12, 500, 3000), 0.02) * 0.8), 1.8), 0.32, 0.2)


@sound(-18, 4)
def punch(i):
    """A wrapped fist with studs in it."""
    v = U(0.9, 1.12); return room(mix(weight(150 * v, 0.1) * 0.8, flesh(165 * v, 0.2), tick(1.4, 700, 3200) * 0.8), 0.18, 0.11)


@sound(-19, 4)
def clink(i):
    """A small thrown bottle: glass, and whatever was in it."""
    v = U(0.92, 1.1)
    return room(mix(tick(1.6, 2500, 9000) * 0.8, modes(T(0.16), 1500 * v, BELL, 0.05) * 0.16, late(grains(0.10, 9, 2500, 8000, ms=(1, 4)), 0.01) * 0.7, flesh(190 * v, 0.2) * 0.5), 0.24, 0.13)


@sound(-16.5, 4)
def bash(i):
    """A door with somebody behind it."""
    v = U(0.9, 1.1)
    return room(mix(weight(84 * v, 0.18), modes(T(0.2), 230 * v, WOOD, 0.08) * 0.9, tick(1.8, 500, 3500), flesh(120 * v) * 0.6), 0.26, 0.15)


@sound(-19, 3)
def snap(i):
    """A big cloth catching the wind."""
    v = U(0.9, 1.1); x = T(0.3)
    puff = lambda d: sweep(white(T(d)), 1400 * v, 350 * v, 0.9) * np.minimum(T(d) / 0.008, 1) * np.exp(-T(d) * 24)
    return room(mix(puff(0.2), late(puff(0.2), 0.09) * 0.8, late(puff(0.24), 0.2) * 0.6), 0.3, 0.16)


@sound(-18, 4)
def sting(i):
    """Frost and sparks: thin, dry, over at once."""
    v = U(0.9, 1.12); x = T(0.2)
    return room(mix(tick(1.0, 3000, 12000), modes(x, 1900 * v, BELL, 0.10) * 0.12, late(grains(0.13, 12, 2600, 9000, ms=(1, 3)), 0.006) * 0.9, weight(180 * v, 0.07) * 0.4), 0.24, 0.14)


@sound(-15.5, 4)
def chop(i):
    v = U(0.9, 1.1); x = T(0.16)
    return room(drive(mix(tick(3.0, 900, 7000) * 1.1, weight(92 * v, 0.2) * 1.2, modes(x, 330 * v, WOOD, 0.075) * 0.9, flesh(105 * v) * 0.9, late(grains(0.09, 9, 1200, 5200), 0.012) * 0.7), 1.6), 0.26, 0.16)


@sound(-17.5, 4)
def pierce(i):
    v = U(0.9, 1.12); x = T(0.16)
    shaft = band(white(x), 500, 2400) * (0.5 + 0.5 * np.sin(2 * np.pi * 74 * v * x)) * np.exp(-x * 26) * 0.5      # the arrow still shivering
    return room(mix(tick(1.4, 2500) * 1.0, modes(x, 420 * v, WOOD, 0.06) * 0.7, weight(165 * v, 0.09) * 0.7, late(shaft, 0.008)), 0.2, 0.13)


@sound(-17.5, 4)
def scorch(i):
    x = T(0.24)
    return room(mix(sweep(white(x), 2600, 420, 1.0) * np.exp(-x * 17) * 1.4, weight(130 * U(0.9, 1.1), 0.12) * 0.6, late(grains(0.2, 16, 1800, 8000, ms=(1, 4)), 0.015) * 0.9), 0.22, 0.12)


@sound(-14, 4, 3)
def crit(i):
    v = U(0.92, 1.08); x = T(0.3)
    crack = mix(tick(4.0, 1000, 11000) * 1.6, grains(0.10, 14, 900, 6500) * 1.0)
    return room(drive(mix(crack, weight(74 * v, 0.34) * 1.5, flesh(98 * v) * 1.1, sweep(white(x), 4200 * v, 600, 0.9) * np.exp(-x * 20), late(modes(x, 1480 * v, BLADE, 0.32) * 0.16, 0.004)), 2.0), 0.42, 0.24)


@sound(-16, 5)
def hurt(i):
    """On one of ours: padding, mail, and the air going out of somebody."""
    v = U(0.9, 1.1)
    air = throat(0.16, (190 * v, 150 * v, 110 * v), (((520, 480, 400), 130, 1.0), ((1150, 1050, 950), 180, 0.6), ((2500, 2400, 2300), 300, 0.3)), 1.4, 0.10, 0.006, 0.10)
    return room(mix(weight(104 * v, 0.17) * 1.0, flesh(120 * v, 0.4) * 0.8, grains(0.10, 16, 2600, 7500, ms=(1, 4), ring=(2800, 6200)) * 0.8, late(air / (np.abs(air).max() + 1e-9) * 0.55, 0.018)), 0.24, 0.14)


@sound(-16.5, 5)
def block(i):
    v = U(0.86, 1.16); x = T(0.42)
    return room(mix(tick(2.2, 1800) * 1.2, modes(x, 610 * v, PLATE, 0.34, 0.55, 0.02, 0.80) * 0.36, weight(150 * v, 0.10) * 0.7, late(grains(0.05, 5, 3000, 9000, ms=(1, 3)), 0.006) * 0.5), 0.34, 0.18)


@sound(-16.5, 4)
def thud(i):
    """Wood: a barricade, a gate, a crate that lands."""
    v = U(0.88, 1.14); x = T(0.2)
    return room(mix(tick(3.0, 700, 5000) * 0.8, modes(x, 205 * v, WOOD, 0.13, 0.4, 0.03, 0.75) * 0.75, weight(88 * v, 0.16) * 0.8, late(grains(0.11, 8, 900, 4500), 0.014) * 0.5), 0.3, 0.16)


@sound(-24, 4)
def whiff(i):
    """The blow that found nobody."""
    x = T(U(0.17, 0.22)); u = x / x[-1]
    return sweep(white(x), 480 * U(0.9, 1.2), 1700 * U(0.9, 1.2), 1.6) * np.sin(np.pi * u ** 0.7) ** 2


@sound(-19.5, 4)
def fall(i):
    """Somebody meeting the ground, and what they were carrying a moment after."""
    v = U(0.9, 1.1)
    return room(mix(weight(78 * v, 0.2), band(white(T(0.16)), 200, 900) * exp(T(0.16), 0.13, 0.004) * 1.5, late(flesh(96 * v, 0.2) * 0.6, U(0.06, 0.1)), late(grains(0.16, 10, 1800, 6000, ms=(1, 5), ring=(1900, 4200)) * 0.5, 0.07)), 0.3, 0.15)


@sound(-15, 3)
def shatter(i):
    v = U(0.92, 1.08); x = T(0.5)
    return room(mix(tick(3.0, 1500) * 1.5, modes(x, 980 * v, PLATE, 0.30, 0.6, 0.02, 0.85) * 0.4, weight(120, 0.12) * 0.6, late(grains(0.5, 20, 2500, 9000, power=1.3, ms=(1, 4), ring=(2200, 6800)), 0.03) * 1.1), 0.45, 0.2)


# ------------------------------------------------------------------ what flies, burns and falls

@sound(-20, 4)
def shoot(i):
    v = U(0.92, 1.1); x = T(0.2)
    string = sum(np.sin(2 * np.pi * 146 * v * h * x * (1 + 0.03 * np.exp(-x * 60)) + h) / h ** 0.8 * np.exp(-x * (16 + 9 * h)) for h in range(1, 12))
    return room(mix(string * 0.32, tick(1.6, 1500, 8000) * 0.7, late(sweep(white(T(0.13)), 3200, 900, 1.6) * np.sin(np.pi * T(0.13) / 0.13) * 0.55, 0.02)), 0.2, 0.1)


@sound(-18.5, 4)
def cast(i):
    x = T(0.42); swell = np.minimum(x / 0.09, 1) ** 2 * np.exp(-np.maximum(x - 0.09, 0) * 11)
    hum = (sine(196 * U(0.96, 1.04) + 160 * x, x) + 0.6 * sine(294 + 260 * x, x) + 0.3 * sine(590 + 420 * x, x)) * swell
    return room(mix(sweep(white(x), 320, 2600, 1.1) * swell * 1.5, hum * 0.28, late(grains(0.3, 18, 1500, 7500, power=1.0, ms=(1, 4)) * 0.6, 0.06)), 0.35, 0.18)


@sound(-15, 4, 3)
def burst(i):
    x = T(0.55)
    return room(drive(mix(tick(4.0, 500, 7000), weight(82 * U(0.9, 1.1), 0.4) * 1.3, sweep(white(x), 2400, 260, 0.8) * np.exp(-x * 9) * 1.7, late(grains(0.5, 26, 1200, 7000, power=1.4, ms=(1, 6)), 0.05) * 0.7), 1.8), 0.5, 0.2)


def rubble(d, many): return grains(d, many, 500, 3200, power=1.5, ms=(4, 16))


@sound(-13.5, 3, 4)
def slam(i):
    v = U(0.93, 1.07); x = T(0.7)
    return room(drive(mix(tick(5.0, 400, 6000) * 1.3, weight(66 * v, 0.62, 0.55) * 1.8, sweep(white(x), 1500, 180, 0.8) * np.exp(-x * 9) * 1.5, modes(x, 142 * v, WOOD, 0.2, 0.3) * 0.6, late(rubble(0.65, 26), 0.06) * 0.7), 2.2), 0.8, 0.26)


@sound(-12.5, 3)
def part_break(i):
    v = U(0.92, 1.08); x = T(0.4)
    return room(drive(mix(tick(4.0, 900, 9000) * 1.4, modes(x, 260 * v, WOOD, 0.12, 0.3, 0.04, 0.85), weight(80 * v, 0.3) * 1.1, grains(0.12, 16, 700, 6000) * 1.1, late(grains(0.55, 18, 700, 4500, power=1.2, ms=(3, 12)), 0.08) * 0.8), 1.8), 0.5, 0.2)


@sound(-19, 3)
def plant(i):
    v = U(0.92, 1.1); return room(mix(weight(112 * v, 0.14), modes(T(0.15), 270 * v, WOOD, 0.09) * 0.7, tick(3, 600, 4000) * 0.5, late(grains(0.16, 10, 500, 2600, ms=(4, 12)), 0.05) * 0.8), 0.25, 0.13)


@sound(-15)
def flare(i):
    x = T(1.0); rise = 420 * 3.2 ** np.minimum(x / 0.32, 1)
    whistle = (sine(rise * (1 + 0.006 * np.sin(2 * np.pi * 31 * x)), x) + 0.4 * sine(rise * 2.01, x)) * np.minimum(x / 0.03, 1) * np.clip((0.34 - x) / 0.06, 0, 1)
    pop = mix(tick(4, 800, 9000) * 1.3, weight(120, 0.22), modes(T(0.6), 880, BLADE, 0.6) * 0.22, grains(0.6, 34, 2500, 9000, power=1.2, ms=(1, 4)) * 0.8)
    return room(mix(whistle * 0.35, sweep(white(x), 900, 4200, 1.3) * np.minimum(x / 0.05, 1) * np.clip((0.34 - x) / 0.05, 0, 1) * 0.8, late(pop, 0.34)), 0.7, 0.24)


@sound(-16)
def shop(i):
    x = T(0.4); drop = sweep(white(x), 2400, 500, 1.4) * (x / 0.4) ** 1.6
    return room(mix(drop * 1.1, late(mix(tick(4, 500, 5000), weight(84, 0.24) * 1.2, modes(T(0.25), 190, WOOD, 0.15, 0.3) * 0.9, grains(0.2, 12, 900, 5000) * 0.8), 0.4), late(modes(T(0.5), 1174.7, BLADE, 0.7) * 0.14, 0.5)), 0.4, 0.18)


@sound(-20, 3)
def scavenge(i):
    v = U(0.92, 1.1); scrape = sweep(white(T(0.16)), 1800 * v, 3600 * v, 2.2) * np.sin(np.pi * T(0.16) / 0.16)
    return room(mix(scrape * 0.7, late(modes(T(0.2), 1130 * v, PLATE, 0.15) * 0.4, 0.05), late(modes(T(0.25), 1420 * v, PLATE, 0.2) * 0.45, 0.16), late(tick(2, 2000) * 0.5, 0.16)), 0.25, 0.13)


# ------------------------------------------------------------------ voices

@sound(-19, 6)
def squeal(i):
    """A goblin that will not get up. Larger things play it lower."""
    v = U(0.85, 1.2); up = U(1.0, 1.35)
    y = throat(U(0.26, 0.42), (330 * v, 400 * v * up, 190 * v), (((800, 980 * up, 560), 110, 1.0), ((1500, 1900, 1250), 160, 0.7), ((3100, 3300, 2800), 300, 0.35)), 0.5, 0.09, 0.012, 0.13)
    return room(drive(y, 1.6), 0.3, 0.16)


@sound(-11.5, 3)
def roar(i):
    v = U(0.92, 1.08)
    make = lambda f, d: throat(d, (74 * f, 118 * f, 62 * f), (((420, 720, 380), 120, 1.0), ((950, 1250, 820), 170, 0.75), ((2300, 2700, 2100), 380, 0.4)), 0.9, 0.16, 0.07, 0.55)
    a = make(v, 1.35); b = make(v * 0.76, 1.3)
    return room(drive(mix(a / np.abs(a).max(), late(b / np.abs(b).max() * 0.8, 0.02), weight(58 * v, 0.9, 0.1) * 0.35), 2.4), 1.0, 0.3)


@sound(-20, 3)
def refuse(i):
    """A radio key, a voice you cannot make out, the key again."""
    x = T(0.36); say = throat(0.32, (150, U(150, 210), 110), (((U(350, 600), U(500, 750), 420), 90, 1.0), ((1300, U(1100, 1900), 1400), 140, 0.8)), 0.3, 0.05, 0.02, 0.05)
    gate = 0.55 + 0.45 * np.tanh(6 * np.sin(2 * np.pi * U(5.5, 8.5) * x + U(0, 6)))
    hiss = band(white(x), 900, 5200) * (0.35 + 0.65 * gate) * 0.5
    voice = band(drive(say, 4.0), 500, 2600) * gate[:len(say)] * 0.4
    return mix(tick(2.0, 1200, 7000) * 1.0, late(mix(hiss, late(voice, 0.02)), 0.012), late(tick(2.5, 900, 6000) * 0.9, 0.38))


# ------------------------------------------------------------------ the moments that matter

def bell(f, d, bright=0.62): x = T(d); return modes(x, f, BELL, d * 0.95, 0.75, 0.002, bright)


@sound(-16.5, 1, 1)
def death(i):
    """One of ours. A blow with nothing behind it, then a bell that is a little flat."""
    toll = mix(bell(466.2, 2.8) * 0.5, bell(554.4, 2.8) * 0.36)
    breath = band(white(T(1.4)), 350, 1300) * np.minimum(T(1.4) / 0.5, 1) * np.exp(-T(1.4) * 2.6) * 0.22
    return room(mix(weight(62, 0.5) * 0.9, tick(4, 300, 2500) * 0.4, late(toll, 0.16), late(breath, 0.12)), 2.0, 0.42, 2600, 0.6)


@sound(-15)
def ambush(i):
    x = T(0.55)
    def cry(f): return sum(np.sin(phase(f * h * (1 + 0.012 * np.exp(-x * 9)), x) + h) / h ** 0.9 for h in range(1, 14)) * np.minimum(x / 0.02, 1) * np.exp(-x * 5)
    return room(drive(mix(weight(82, 0.3) * 1.2, cry(233.1) * 0.5, late(cry(246.9) * 0.5, 0.09), late(cry(349.2) * 0.55, 0.18)), 1.6), 0.7, 0.24)


@sound(-15)
def portal(i):
    x = T(1.3); swell = np.minimum(x / 0.3, 1) ** 1.5 * np.exp(-np.maximum(x - 0.3, 0) * 3.2)
    drone = sum(sine(f * (1 + 0.5 * x / 1.3) * (1 + 0.004 * np.sin(2 * np.pi * r * x)), x) * a for f, r, a in ((196, 5, 1), (293.7, 6.1, 0.7), (440, 4.3, 0.55), (659.3, 7, 0.35), (987.8, 5.7, 0.2)))
    return room(mix(drone * swell * 0.5, sweep(white(x), 300, 3000, 2.0) * swell * 0.8, grains(1.0, 26, 3000, 9000, power=0.9, ms=(1, 3)) * 0.3), 1.1, 0.35)


def glass(f, d): x = T(d); return modes(x, f, BLADE, d, 0.6, 0.0015, 0.42)


@sound(-27, 2)
def heal(i): return room(mix(glass(880.0 if i == 1 else 987.8, 0.8), late(glass(1318.5, 0.8) * 0.7, 0.09)), 0.8, 0.4, 5000)


@sound(-16)
def fusion(i): return room(mix(*[late(glass(f, 2.0), k * 0.055) for k, f in enumerate((587.3, 880.0, 1174.7, 1480.0, 1760.0))], weight(146.8, 0.4, 0.05) * 0.4), 1.6, 0.4, 7000, 0.5)


@sound(-17)
def chime(i): return room(mix(*[late(glass(f, 1.2), k * 0.07) for k, f in enumerate((659.3, 830.6, 987.8, 1318.5))]), 1.0, 0.3, 6500, 0.4)


SCALE = (587.3, 740.0, 880.0, 1174.7, 1480.0, 1760.0, 2349.3)
def stars(n, count, gap):
    notes = [late(glass(SCALE[(k if n < 4 else k * 2) % 7] * (1 if k < 7 else 2) * (0.5 if n == 1 else 1), 1.0 + n * 0.3) * (0.7 + 0.3 * k / max(1, count - 1)), k * gap) for k in range(count)]
    return room(mix(*notes, *([weight(146.8, 0.5, 0.05) * 0.5] if n > 2 else [])), 0.8 + 0.3 * n, 0.32, 7000, 0.4)
@sound(-19)
def star_1(i): return stars(1, 1, 0)
@sound(-17.5)
def star_2(i): return stars(2, 3, 0.10)
@sound(-16)
def star_3(i): return stars(3, 5, 0.085)
@sound(-14.5)
def star_4(i): return stars(4, 9, 0.075)


def brass(f, d, k):
    x = T(d); push = np.minimum(x / 0.05, 1) * (0.7 + 0.3 * np.exp(-3 * x))
    return sum(np.sin(phase(f * det * (1 - 0.015 * np.exp(-40 * x)), x) * h + h) / h ** (2.2 - 1.2 * push) for h in range(1, 13) if f * h < 12000 for det in (0.998, 1.002)) * np.minimum(x / 0.025, 1) * np.exp(-k * x) * np.clip((d - x) / 0.08, 0, 1) * 0.5


@sound(-15)
def victory(i): return room(mix(*[late(brass(f, 1.5 if last else 0.4, 1.6 if last else 4.0) * 0.5, s) for f, s, last in ((293.7, 0.0, 0), (370.0, 0.16, 0), (440.0, 0.32, 0), (293.7, 0.5, 1), (440.0, 0.5, 1), (587.3, 0.5, 1))], late(weight(73.4, 0.6, 0.1) * 0.7, 0.5)), 1.2, 0.3)


@sound(-17)
def defeat(i): return room(mix(*[late(band(brass(f, 2.2, 1.2), 60, 1500), s) for f, s in ((146.8, 0.0), (174.6, 0.0), (138.6, 0.9), (164.8, 0.9), (207.7, 0.9))], late(bell(277.2, 2.0) * 0.25, 0.9)), 1.8, 0.36, 2600)


# ------------------------------------------------------------------ the base and its rooms

@sound(-26, 3)
def tap(i):
    """A fingertip on wood. Heard more than anything else, so it says as little as it can."""
    v = U(0.96, 1.05); return mix(modes(T(0.05), 560 * v, WOOD, 0.035, 0.4, 0.01, 0.45), tick(1.0, 1500, 6000) * 0.22)


@sound(-27, 3)
def draw(i):
    """Charcoal on paper."""
    x = T(U(0.11, 0.15)); return band(white(x), 1400, 6000) * (0.55 + 0.45 * np.interp(x, np.linspace(0, x[-1], 14), R.uniform(0, 1, 14))) * np.sin(np.pi * x / x[-1]) ** 0.7


@sound(-17, 5)
def anvil(i):
    v = U(0.985, 1.015); return room(mix(tick(1.8, 2500) * 1.2, modes(T(1.0), 1240 * v, (1, 1.51, 2.24, 2.83, 3.76, 5.1), 0.9, 0.7, 0.004, 0.78) * 0.4, weight(170, 0.08) * 0.6), 0.5, 0.18)


@sound(-21, 1, 8)
def heart(i):
    beat = lambda f, a: mix(weight(f, 0.24, 0.35) * a, band(white(T(0.06)), 150, 700) * exp(T(0.06), 0.05, 0.006) * a * 0.5)
    return mix(late(beat(58, 1.0), 0.02), late(beat(66, 0.7), 0.27), np.zeros(int(SR * 0.75)))


def door_blow(f, d): return room(band(mix(weight(f, d) * 1.2, flesh(f * 1.3) * 1.2, modes(T(d), f * 3.1, PLATE, d * 0.4) * 0.35), 30, 620, 3), 0.5, 0.3, 700)
@sound(-19)
def muffled_1(i): return door_blow(74, 0.4)
@sound(-19)
def muffled_2(i): return door_blow(61, 0.5)
@sound(-19)
def muffled_3(i): return door_blow(88, 0.35)


@sound(-18, 1, 4)
def doors(i):
    x = T(0.8); drag = band(white(x), 120, 1100) * (0.6 + 0.4 * np.sin(phase(34 - 14 * x, x))) * np.minimum(x / 0.3, 1) * np.clip((0.8 - x) / 0.1, 0, 1)
    return room(mix(drag * 0.9, late(mix(tick(5, 300, 4000), weight(58, 0.6) * 1.8, modes(T(0.5), 118, PLATE, 0.45, 0.4) * 0.5), 0.78)), 1.3, 0.32, 2800)


@sound(-16)
def unseal(i):
    x = T(1.5); hiss = band(white(x), 1800, 9000) * np.minimum(x / 0.04, 1) * np.exp(-1.9 * x)
    latch = mix(tick(4, 500, 5000), weight(60, 0.45) * 1.5, modes(T(0.5), 210, PLATE, 0.4) * 0.45)
    return room(mix(hiss * 0.5, late(latch, 0.95), late(tick(3, 900, 6000) * 0.5, 1.12)), 1.0, 0.28)


@sound(-15)
def summon(i):
    x = T(1.5); u = x / 1.5; env = np.minimum(x / 0.7, 1) ** 1.6 * np.exp(-np.maximum(x - 1.05, 0) * 9)
    rise = sum(sine(f * 2 ** (1.6 * u ** 2), x) * a for f, a in ((146.8, 1), (220, 0.8), (293.7, 0.7), (440, 0.45), (659, 0.25)))
    return room(mix(rise * env * 0.45, sweep(white(x), 260, 5200, 2.2) * env * 1.0, late(glass(1174.7, 1.0) * 0.4, 1.05)), 1.2, 0.34, 6000)


@sound(-16)
def synth(i):
    """Somebody used up for somebody else. Two notes that slide together and do not quite meet."""
    x = T(1.8); env = np.minimum(x / 0.35, 1) * np.exp(-1.5 * x)
    y = sum(sine(f - s * x, x) * a for f, s, a in ((330, 60, 1), (392, 118, 0.9), (660, 122, 0.4), (784, 230, 0.35), (1320, 260, 0.14)))
    return room(mix(y * env * 0.5, band(white(x), 200, 900) * env * 0.7, late(weight(70, 0.4) * 0.6, 0.9)), 1.4, 0.36, 3000)


if __name__ == "__main__":
    OUT.mkdir(parents=True, exist_ok=True)
    made = 0
    for name, make, db, versions, low in ALL:
        for k in range(1, versions + 1):
            full = f"{name}_{k}" if versions > 1 else name
            R = np.random.default_rng(zlib.crc32(full.encode()))
            save(full, make(k), db, low); made += 1
    print("wrote", made, "files for", len(ALL), "sounds")
