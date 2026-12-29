#!/usr/bin/env python3
"""Synthesises the ambience loops and four pieces of music. The short sounds come from gen_effects.py.
Needs numpy, and ffmpeg with libvorbis.
"""
import subprocess
from pathlib import Path
import numpy as np

SR = 22050
OUT = Path(__file__).resolve().parent.parent / "assets" / "audio"
R = np.random.default_rng(7)


def t(d): return np.arange(int(SR * d)) / SR
def env(x, a=0.004, k=8.0): return np.minimum(x / a, 1) * np.exp(-k * x)
def tone(f, x, shape="sine"):
    ph = 2 * np.pi * np.cumsum(np.broadcast_to(f, x.shape)) / SR
    return np.sin(ph) if shape == "sine" else np.sign(np.sin(ph)) * 0.5 if shape == "square" else 2 / np.pi * np.arcsin(np.sin(ph))
def noise(x, smooth=1):
    n = R.uniform(-1, 1, len(x) + smooth)
    return np.convolve(n, np.ones(smooth) / smooth, "valid")[:len(x)] * smooth ** 0.5
def mix(*parts):
    n = max(len(p) for p in parts); out = np.zeros(n)
    for p in parts: out[:len(p)] += p
    return out
def late(p, s): return np.concatenate([np.zeros(int(SR * s)), p])


OUT.mkdir(parents=True, exist_ok=True)


def lowpass(sig, hz, sr=SR):
    """Zero-phase, through the spectrum: gentle 12 dB per octave."""
    f = np.fft.rfftfreq(len(sig), 1 / sr)
    return np.fft.irfft(np.fft.rfft(sig) / (1 + (f / hz) ** 2), len(sig))


def highpass(sig, hz, sr=SR): return sig - lowpass(sig, hz, sr)


def glass(f, x): return sum(a * tone(f * m, x) * np.exp(-k * x) for m, a, k in ((1, 1.0, 2.0), (2.76, 0.45, 3.4), (5.40, 0.22, 5.5), (8.93, 0.10, 8.0)))


# ------------------------------------------------------------------ loops
# Everything below is written into a buffer that wraps round: a note that rings past the last bar goes on at
# the first one, and the reverb is a circular convolution. That is why the seam cannot be heard.

LR = 32000


def lt(d): return np.arange(int(LR * d)) / LR


def pitch(name):
    """'D4', 'Bb3', 'C#5' to hertz."""
    n = {"C": 0, "D": 2, "E": 4, "F": 5, "G": 7, "A": 9, "B": 11}[name[0]] + (name.count("#") - name[1:].count("b"))
    return 440.0 * 2 ** ((n + 12 * int(name[-1]) - 57) / 12)


class Loop:
    def __init__(self, seconds):
        self.n = int(round(seconds * LR)); self.dry = np.zeros((self.n, 2)); self.wet = np.zeros((self.n, 2))

    def add(self, at, sig, gain=1.0, pan=0.0, send=0.25):
        i = (int(round(at * LR)) + np.arange(len(sig))) % self.n
        lr = np.array([np.cos((pan + 1) * np.pi / 4), np.sin((pan + 1) * np.pi / 4)]) * gain
        st = sig[:, None] * lr
        np.add.at(self.dry, i, st); np.add.at(self.wet, i, st * send)

    def finish(self, room=1.8, bright=3500):
        L = min(self.n, int(room * 1.6 * LR)); x = np.arange(L) / LR
        out = self.dry.copy()
        for c in range(2):
            ir = R.normal(0, 1, L) * np.exp(-6.9 * x / room) * np.minimum(x / 0.012, 1)
            ir = np.pad(lowpass(ir, bright, LR), (0, self.n - L)); ir /= np.sqrt((ir ** 2).sum())
            out[:, c] += np.fft.irfft(np.fft.rfft(self.wet[:, c]) * np.fft.rfft(ir), self.n)
        return out


def loop_noise(n, low, high):
    """Noise whose end meets its beginning, because it is built from whole cycles."""
    f = np.fft.rfftfreq(n, 1 / LR)
    amp = np.where((f > low * 0.3) & (f < high * 4), 1 / (1 + (low / np.maximum(f, 1e-6)) ** 4) / (1 + (f / high) ** 4), 0) / np.sqrt(np.maximum(f, 20))
    z = np.fft.irfft(amp * np.exp(2j * np.pi * R.uniform(0, 1, len(f))), n); return z / z.std()


def save_loop(name, st, rms_db, ceiling_db=-3.0, quality=2):
    """Levels by loudness and not by peak, then rounds off what still sticks out."""
    st = np.roll(st - st.mean(axis=0), int(0.03 * LR), axis=0)      # the cut falls just before the first beat, not on it
    st = st * 10 ** (rms_db / 20) / np.sqrt((st ** 2).mean())
    top = 10 ** (ceiling_db / 20); knee = top * 0.7
    a = np.abs(st); st = np.where(a > knee, np.sign(st) * (knee + (top - knee) * np.tanh((a - knee) / (top - knee))), st)
    subprocess.run(["ffmpeg", "-v", "error", "-y", "-f", "s16le", "-ar", str(LR), "-ac", "2", "-i", "-", "-c:a", "libvorbis", "-q:a", str(quality),
        "-map_metadata", "-1", "-fflags", "+bitexact", "-flags:a", "+bitexact", str(OUT / f"{name}.ogg")], input=(st * 32767).astype("<i2").tobytes(), check=True)


_plucks = {}
def pluck(f, d=2.2, soft=0.5):
    """A string: a burst of noise that goes round and loses its edge every time."""
    key = (round(f, 2), d, soft)
    if key not in _plucks:
        n = max(2, int(LR / f)); rng = np.random.default_rng(int(f * 10)); p = rng.uniform(-1, 1, n)
        for _ in range(int(2 + 6 * soft)): p = 0.5 * (p + np.roll(p, 1))
        p -= p.mean(); p /= np.abs(p).max(); out = []; keep = 0.996 ** (220 / f)
        for _ in range(int(d * LR / n) + 1):
            out.append(p); p = keep * (0.5 * p + 0.5 * np.roll(p, 1))
        y = np.concatenate(out)[:int(d * LR)]
        y = np.interp(np.arange(len(y)) * (f * n / LR), np.arange(len(y)), y, right=0.0)      # from the nearest whole period to the true pitch
        y[-400:] *= np.linspace(1, 0, 400); _plucks[key] = y
    return _plucks[key]


def shape(x, d, a, r): return np.minimum(x / a, 1) * np.clip((d - x) / r, 0, 1)
def ph(f, x): return 2 * np.pi * np.cumsum(np.broadcast_to(f, x.shape)) / LR


def flute(f, d):
    x = lt(d + 0.12); vib = f * (1 + 0.005 * np.sin(2 * np.pi * 5.1 * x) * np.clip((x - 0.25) * 3, 0, 1)); p = ph(vib, x)
    breath = lowpass(R.normal(0, 1, len(x)), 2600, LR) * 0.05
    return (np.sin(p) + 0.32 * np.sin(2 * p) + 0.12 * np.sin(3 * p) + breath) * shape(x, d + 0.12, 0.07, 0.14)


def strings(f, d, a=0.5, r=0.7, bright=7):
    x = lt(d + r); out = np.zeros(len(x))
    for det in (-0.004, 0.0, 0.0035):
        p = ph(f * (1 + det) * (1 + 0.0025 * np.sin(2 * np.pi * (4.6 + det * 90) * x)), x) + det * 900
        out += sum(np.sin(h * p) / h ** 1.35 for h in range(1, bright + 1) if f * h < 9000)
    return out / 3 * shape(x, d + r, a, r)


def stab(f, d=0.16):
    x = lt(d + 0.10); p = ph(f, x)
    return sum(np.sin(h * p + h) / h * np.exp(-x * h * 1.6) for h in range(1, 13) if f * h < 11000) * shape(x, d + 0.10, 0.008, 0.10)


def horn(f, d):
    x = lt(d + 0.10); p = ph(f * (1 - 0.02 * np.exp(-40 * x)), x); push = np.minimum(x / 0.09, 1) * (0.75 + 0.25 * np.exp(-3 * x))
    return sum(np.sin(h * p) / h ** (2.1 - 1.15 * push) for h in range(1, 11) if f * h < 9000) * shape(x, d + 0.10, 0.035, 0.10)


def pulse(f, d, duty=0.25):
    x = lt(d + 0.03); p = ph(f * (1 + 0.004 * np.sin(2 * np.pi * 5.6 * x) * np.clip((x - 0.18) * 5, 0, 1)), x)
    return sum(np.sin(np.pi * h * duty) / h * np.cos(h * p) for h in range(1, 22) if f * h < 9500) * shape(x, d + 0.03, 0.006, 0.05) * (0.65 + 0.35 * np.exp(-6 * x))


def bass(f, d):
    x = lt(d); p = ph(f, x)
    return (np.sin(p) + 0.55 * np.sin(2 * p) * np.exp(-5 * x) + 0.35 * np.sin(3 * p) * np.exp(-8 * x) + 0.18 * np.sin(5 * p) * np.exp(-14 * x)) * shape(x, d, 0.005, 0.05)


def box(f, d=2.6):
    x = lt(d); return (np.sin(ph(f, x)) * np.exp(-1.9 * x) + 0.35 * np.sin(ph(f * 3.0, x)) * np.exp(-5 * x) + 0.12 * np.sin(ph(f * 6.2, x)) * np.exp(-12 * x)) * shape(x, d, 0.003, 0.2)


def choir(f, d):
    x = lt(d + 0.5); out = np.zeros(len(x))
    for det, rate in ((-0.006, 4.3), (0.0, 5.0), (0.006, 5.6)):
        p = ph(f * (1 + det) * (1 + 0.006 * np.sin(2 * np.pi * rate * x)), x)
        out += sum(np.sin(h * p) * np.exp(-((f * h - 640) / 420) ** 2) + 0.35 * np.sin(h * p) * np.exp(-((f * h - 1080) / 260) ** 2) + 0.05 * np.sin(h * p) for h in range(1, 13) if f * h < 4000)
    return out / 3 * shape(x, d + 0.5, 0.22, 0.5)


def taiko(f=62, d=0.7):
    x = lt(d); return np.sin(ph(f * (1 + 0.9 * np.exp(-34 * x)), x)) * np.exp(-6.5 * x) + lowpass(R.normal(0, 1, len(x)), 700, LR) * np.exp(-34 * x) * 1.2


def frame_drum():
    x = lt(0.45); return np.sin(ph(104 * (1 + 0.35 * np.exp(-30 * x)), x)) * np.exp(-9 * x) + lowpass(R.normal(0, 1, len(x)), 1400, LR) * np.exp(-45 * x) * 0.5


def snare():
    x = lt(0.24); return highpass(R.normal(0, 1, len(x)), 1100, LR) * np.exp(-19 * x) * 0.6 + np.sin(ph(196 * (1 + 0.3 * np.exp(-60 * x)), x)) * np.exp(-24 * x)


def hat(k=60):
    x = lt(0.09); return highpass(R.normal(0, 1, len(x)), 6500, LR) * np.exp(-k * x)


CHORDS = {"Dm": "D3 F3 A3", "C": "C3 E3 G3", "G": "G2 B2 D3", "F": "F2 A2 C3", "Am": "A2 C3 E3", "Bb": "Bb2 D3 F3", "A": "A2 C#3 E3", "Gm": "G2 Bb2 D3",
          "Em": "E3 G3 B3", "Fe": "F3 A3 C4", "D5": "D3 A3 D4", "Eb": "Eb3 G3 Bb3", "Bbm": "Bb2 Db3 F3"}
def chord(name): return [pitch(p) for p in CHORDS[name].split()]


def melody(loop, line, bar, beat, play, gain, pan=0.0, send=0.35, octave=1.0, hold=0.96):
    """line: 'A4:1.5 G4:.5 -:1 ...', with | between bars only for the eye."""
    at = bar * 4.0
    for word in line.replace("|", " ").split():
        note, length = word.split(":"); length = float(length)
        if note != "-":
            loop.add(at * beat, play(pitch(note) * octave, length * beat * hold), gain, pan, send)
        at += length
    assert abs(at % 4.0) < 1e-6, (line, at)


def base_day():
    """D dorian, 84 beats a minute, 24 bars: a tune, a lift, and the tune again with company."""
    beat = 60 / 84; L = Loop(24 * 4 * beat)
    a = "Dm C G Dm F C Am Dm".split(); b = "F G Am Am Bb C Dm A".split()
    for i, name in enumerate(a + b + a):
        c = chord(name); up = c + [c[0] * 2, c[1] * 2]
        for k, n in enumerate((0, 2, 3, 4, 3, 2, 3, 1)):         # the lute, eighth by eighth
            L.add((i * 4 + k * 0.5 + (0.03 if k % 2 else 0)) * beat, pluck(up[n], 2.4, 0.5), 0.30 if k % 4 else 0.42, -0.35, 0.22)
        L.add(i * 4 * beat, pluck(c[0] / 2 if c[0] > 105 else c[0], 3.0, 0.9), 0.55, 0.0, 0.15)
        if 8 <= i:
            for j, f in enumerate(c): L.add(i * 4 * beat, strings(f * 2, 4 * beat * 0.98), 0.085 if i < 16 else 0.065, (-0.5, 0.1, 0.6)[j], 0.5)
        if i >= 16:
            for s, g in ((0, 0.5), (1.5, 0.22), (2, 0.34), (3.5, 0.2)): L.add((i * 4 + s) * beat, frame_drum(), g, 0.15, 0.25)
    tune = "A4:1.5 G4:.5 F4:1 D4:1 | E4:1.5 F4:.5 G4:2 | B4:1 A4:.5 G4:.5 D5:2 | A4:3 -:1 | C5:1.5 A4:.5 F4:1 A4:1 | G4:1.5 E4:.5 C4:2 | E4:1 G4:1 A4:1 C5:1 | %s"
    melody(L, tune % "D5:3 -:1", 0, beat, flute, 0.30, 0.2)
    melody(L, "F5:1 E5:.5 D5:.5 C5:2 | D5:1 B4:1 G4:2 | C5:1 B4:.5 C5:.5 E5:2 | A4:3 -:1 | D5:1.5 C5:.5 Bb4:2 | E5:1.5 D5:.5 C5:2 | F5:1 E5:1 D5:1 A4:1 | C#5:2 E5:1 -:1", 8, beat, lambda f, d: pluck(f, 2.0, 0.15), 0.50, 0.3, 0.4)
    melody(L, tune % "D5:1 C5:.5 A4:.5 D4:2", 16, beat, flute, 0.28, 0.2)
    melody(L, "F4:2 A4:2 | G4:4 | G4:2 B4:2 | F4:4 | A4:2 C5:2 | E4:4 | C4:2 E4:2 | F4:4", 16, beat, lambda f, d: strings(f, d, 0.25, 0.4), 0.12, -0.4, 0.5)
    return L.finish(1.9)


def base_night():
    """The same place asleep: 58 beats a minute, the day tune's first notes on a music box, long low chords."""
    beat = 60 / 58; L = Loop(12 * 4 * beat)
    for i, name in enumerate("Dm Bb F C Gm Dm Bb A Dm Bb Gm A".split()):
        c = chord(name)
        for j, f in enumerate(c): L.add(i * 4 * beat, strings(f, 4 * beat, 1.4, 1.8, 4), 0.20, (-0.6, 0.0, 0.6)[j], 0.6)
        L.add(i * 4 * beat, strings(c[0] / 2, 4 * beat, 1.0, 1.5, 3), 0.30, 0.0, 0.3)
        if i % 2: L.add((i * 4 + 2) * beat, pluck(c[2] * 2, 3.0, 0.8), 0.24, -0.4, 0.5)
    melody(L, "A4:3 G4:1 | F4:2 D4:2 | C5:3 A4:1 | G4:4 | Bb4:2 D5:2 | A4:4 | F4:1 G4:1 Bb4:2 | A4:3 -:1 | D5:2 A4:1 F4:1 | G4:2 F4:2 | D4:4 | E4:2 C#4:1 -:1", 0, beat, lambda f, d: box(f * 2), 0.34, 0.25, 0.7)
    return L.finish(3.2, 2600)


def fight():
    """D minor, 138 beats a minute, 32 bars. A bass figure that never sits down, a horn tune, a square-wave answer."""
    beat = 60 / 138; L = Loop(32 * 4 * beat)
    prog = ("Dm Dm Bb C Dm Dm Bb A " * 2 + "Gm Gm Dm Dm Bb C A A " + "Dm Dm Bb C Dm C Bb A").split()
    for i, name in enumerate(prog):
        c = chord(name); root = c[0] / 2 if c[0] > 80 else c[0]; fifth = root * 1.5
        for k, f in enumerate((root, root, root * 2, root, fifth, root, root * 2, fifth)): L.add((i * 4 + k * 0.5) * beat, bass(f, 0.46 * beat), 0.38 if k % 2 == 0 else 0.30, 0.0, 0.05)
        for k in (0, 1.5, 3) if i % 4 != 3 else (0, 1.5, 3, 3.5):
            for j, f in enumerate(c): L.add((i * 4 + k) * beat, stab(f * 2), 0.11, (-0.6, 0.0, 0.6)[j], 0.35)
        for k in (0, 2.5): L.add((i * 4 + k) * beat, taiko(), 0.42, 0.0, 0.12)
        for k in (1, 3): L.add((i * 4 + k) * beat, snare(), 0.26, 0.1, 0.25)
        for k in range(8): L.add((i * 4 + k * 0.5) * beat, hat(60 if k % 2 == 0 else 95), 0.07 if k % 2 == 0 else 0.045, 0.45, 0.05)
        if i % 8 == 7:
            for k in range(6): L.add((i * 4 + 2.5 + k * 0.25) * beat, taiko(84 - 5 * k, 0.4), 0.30 + 0.05 * k, -0.4 + 0.16 * k, 0.2)
    theme = "D4:1.5 F4:.5 A4:1 D5:1 | C5:1.5 A4:.5 F4:2 | Bb4:1 A4:.5 Bb4:.5 D5:1 F5:1 | E5:2 C5:2 | D5:1.5 C5:.5 A4:1 F4:1 | A4:3 -:1 | G4:1 A4:.5 Bb4:.5 D5:2 | C#5:3 -:1"
    melody(L, theme, 8, beat, horn, 0.30, -0.15, 0.35)
    melody(L, "-:4 | -:2 A5:.5 F5:.5 D5:1 | -:4 | -:2 G5:.5 E5:.5 C5:1 | -:4 | F5:.5 E5:.5 D5:.5 A4:.5 D5:2 | -:4 | E5:.5 C#5:.5 A4:.5 E4:.5 A4:2", 8, beat, pulse, 0.17, 0.4, 0.3)
    melody(L, "G5:1 F5:.5 D5:.5 Bb4:2 | D5:1 Bb4:.5 G4:.5 Bb4:2 | A5:1 G5:.5 F5:.5 D5:2 | F5:1 E5:.5 D5:.5 A4:2 | Bb5:1.5 A5:.5 F5:2 | G5:1.5 F5:.5 E5:2 | C#5:1 E5:1 G5:1 A5:1 | A5:3 -:1", 16, beat, pulse, 0.21, 0.2, 0.3)
    melody(L, "Bb3:4 | G3:4 | A3:4 | F3:4 | D4:4 | C4:4 | E4:4 | C#4:4", 16, beat, lambda f, d: strings(f * 2, d, 0.1, 0.3), 0.13, -0.5, 0.5)
    melody(L, theme, 24, beat, horn, 0.30, -0.15, 0.35)
    melody(L, theme, 24, beat, lambda f, d: strings(f * 2, d, 0.04, 0.12, 9), 0.10, 0.4, 0.4)
    return L.finish(1.1, 4200)


def boss():
    """E phrygian, 150 beats a minute, 32 bars, counted three-three-two. The middle eight falls to half time and a choir."""
    beat = 60 / 150; L = Loop(32 * 4 * beat)
    prog = ("Em Em Fe Em Em Em Fe Dm " + "Em Fe Em Dm Fe Em Dm Fe " + "Em Em Fe Fe Dm Dm Bb Bb " + "Em Fe Em Dm Fe Dm Fe Em").split()
    for i, name in enumerate(prog):
        c = chord(name); root = c[0] / 4 if c[0] > 150 else c[0] / 2; half = 16 <= i < 24
        if not half:
            for k in range(16):
                hit = k in (0, 3, 6, 8, 11, 14)
                L.add((i * 4 + k * 0.25) * beat, bass(root * (2 if hit else 4 if k % 4 == 2 else 2), 0.23 * beat), 0.34 if hit else 0.17, 0.0, 0.05)
            for k in (0, 0.75, 1.5, 2, 2.75, 3.5):
                for j, f in enumerate(c): L.add((i * 4 + k) * beat, stab(f, 0.12), 0.14 if k in (0, 1.5) else 0.09, (-0.7, 0.0, 0.7)[j], 0.3)
            for k, g in ((0, 0.46), (0.75, 0.25), (1.5, 0.38), (2, 0.46), (2.75, 0.25), (3.5, 0.38)): L.add((i * 4 + k) * beat, taiko(56), g, -0.1, 0.18)
            for k in (1, 3): L.add((i * 4 + k) * beat, snare(), 0.26, 0.15, 0.3)
        else:
            L.add(i * 4 * beat, taiko(44, 1.1), 0.75, 0.0, 0.4); L.add((i * 4 + 2) * beat, snare(), 0.24, 0.1, 0.6)
            L.add(i * 4 * beat, strings(root * 2, 4 * beat, 0.05, 0.3, 9), 0.34, 0.0, 0.2)
            for j, f in enumerate(c): L.add(i * 4 * beat, choir(f, 4 * beat), 0.30, (-0.6, 0.0, 0.6)[j], 0.6)
        if i % 8 == 7:
            for k in range(8): L.add((i * 4 + 2 + k * 0.25) * beat, taiko(96 - 5 * k, 0.4), 0.24 + 0.05 * k, 0.5 - 0.14 * k, 0.2)
    line = "E3:1.5 F3:1.5 E3:1 | A3:1.5 G3:1.5 F3:1 | E3:3 B3:1 | A3:1.5 F3:1.5 D3:1 | C4:1.5 B3:1.5 A3:1 | B3:3 -:1 | A3:1.5 F3:1.5 A3:1 | C4:2 B3:1 -:1"
    melody(L, line, 8, beat, horn, 0.40, -0.1, 0.35)
    melody(L, line, 8, beat, horn, 0.16, 0.3, 0.35, octave=0.5)
    melody(L, "B4:4 | E5:2 D5:2 | C5:4 | A4:2 C5:2 | D5:4 | F5:2 E5:1 D5:1 | D5:4 | F5:3 -:1", 16, beat, lambda f, d: mix(choir(f, d) * 1.2, strings(f, d, 0.3, 0.4) * 0.35), 0.36, 0.0, 0.6)
    melody(L, line.replace("D3:1 |", "A3:1 |"), 24, beat, horn, 0.38, -0.1, 0.35)
    melody(L, "B4:.75 C5:.75 B4:.5 G4:2 | A4:.75 C5:.75 F5:.5 E5:2 | E5:.75 D5:.75 B4:.5 G4:2 | F4:.75 A4:.75 D5:.5 C5:2 | C5:.75 F5:.75 A5:.5 G5:2 | F5:.75 E5:.75 D5:.5 A4:2 | A4:.75 C5:.75 E5:.5 F5:2 | E5:3 -:1", 24, beat, pulse, 0.17, 0.4, 0.3)
    return L.finish(1.5, 3600)


def chimes():
    """Metal tubes in light wind over the Memorial. Gusts, not a pattern."""
    L = Loop(23.0); at = 0.6
    for gust in range(5):
        for _ in range(int(R.integers(2, 6))):
            f = R.choice([587.3, 659.3, 880.0, 987.8, 1174.7]); x = lt(3.4)
            L.add(at + R.uniform(0, 1.7), sum(a * np.sin(2 * np.pi * f * m * x) * np.exp(-k * x) for m, a, k in ((1, 1, 1.3), (2.76, 0.5, 2.4), (5.4, 0.2, 4.5))) * np.minimum(x / 0.003, 1), R.uniform(0.35, 1.0), R.uniform(-0.7, 0.7), 0.5)
        at += 4.4
    st = L.finish(2.6, 3000); st /= np.abs(st).max(); x = np.arange(L.n) / LR
    for c in range(2): st[:, c] += loop_noise(L.n, 160, 520) * 0.018 * (1 + 0.6 * np.sin(2 * np.pi * x * 2 / 23.0 + c))
    return st


def anvil_far():
    """Two smiths' rhythm heard across a square: the ring, the second lighter tap, the pause while the iron turns."""
    L = Loop(9.6); x = lt(1.4)
    for s, g in ((0.0, 1.0), (0.42, 0.35), (1.2, 0.95), (1.62, 0.33), (2.4, 1.0), (2.82, 0.36), (3.6, 0.8), (6.0, 1.0), (6.42, 0.35), (7.2, 0.9), (7.62, 0.3), (8.4, 0.75)):
        d = R.uniform(0.992, 1.008); ring = sum(a * np.sin(2 * np.pi * f * d * x) * np.exp(-k * x) for f, a, k in ((1180, 1, 7), (1965, 0.7, 9), (3110, 0.4, 14), (640, 0.25, 12)))
        L.add(s, lowpass(ring * np.minimum(x / 0.001, 1) + R.normal(0, 1, len(x)) * np.exp(-140 * x), 2400, LR), g, R.uniform(-0.1, 0.1), 0.35)
    return L.finish(1.2, 1800)


def heartbeat_slow():
    """Your own pulse in your ears while time runs at a quarter speed."""
    L = Loop(2.4)
    for start in (0.0, 1.2):
        for s, g, f in ((0.0, 1.0, 50), (0.30, 0.72, 43)):
            x = lt(0.6); L.add(start + s, sum(a * np.sin(ph(f * m * (1 + 0.7 * np.exp(-28 * x)), x)) * np.exp(-k * x) for m, a, k in ((1, 1.0, 8.5), (2, 0.5, 11), (3, 0.38, 14), (5, 0.2, 20))) * np.minimum(x / 0.008, 1), g,      # the upper partials are what a phone speaker can play
                0.0, 0.1)
    st = L.finish(0.6, 300); st /= np.abs(st).max()
    for c in range(2): st[:, c] += loop_noise(L.n, 40, 110) * 0.03
    return st


for piece, level in ((base_day, -21), (base_night, -24), (fight, -19), (boss, -18.5)):
    save_loop(piece.__name__, piece(), level)
for piece, level, q in ((chimes, -30, 1), (anvil_far, -29, 1), (heartbeat_slow, -17, 0)):
    save_loop(piece.__name__, piece(), level, -3.0, q)
print("wrote", len(list(OUT.glob("*.ogg"))), "loops")
