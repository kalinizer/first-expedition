#!/usr/bin/env python3
"""Synthesises every sound: short effects, ambience loops and four pieces of music.
Needs numpy, and ffmpeg with libvorbis for the loops.
    python3 tools/gen_audio.py            everything
    python3 tools/gen_audio.py effects    only the short ones
"""
import subprocess
import sys
import wave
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


def save(name, sig, peak=0.8):
    sig = sig / (np.abs(sig).max() + 1e-9) * peak
    fade = min(len(sig), 200); sig[-fade:] *= np.linspace(1, 0, fade)
    with wave.open(str(OUT / f"{name}.wav"), "wb") as w:
        w.setnchannels(1); w.setsampwidth(2); w.setframerate(SR)
        w.writeframes((sig * 32767).astype("<i2").tobytes())


OUT.mkdir(parents=True, exist_ok=True)
x = t(0.14); save("hit", noise(x, 3) * env(x, k=38) + tone(210 - 700 * x, x, "tri") * env(x, k=26) * 0.7, 0.55)
x = t(0.22); save("crit", noise(x, 2) * env(x, k=26) + tone(330 - 700 * x, x, "square") * env(x, k=16) * 0.6, 0.7)
x = t(0.18); save("hurt", noise(x, 9) * env(x, k=22) + tone(140 - 300 * x, x) * env(x, k=18), 0.6)
x = t(0.30); save("block", (tone(1240, x) + 0.6 * tone(1873, x) + 0.4 * tone(2710, x)) * env(x, k=17) + noise(x, 1) * env(x, k=70) * 0.5, 0.45)
x = t(0.12); save("shoot", noise(x, 4) * env(x, k=34) + tone(520 + 900 * x, x, "tri") * env(x, k=40) * 0.4, 0.4)
x = t(0.30); save("cast", tone(260 + 900 * x, x, "tri") * env(x, 0.05, 9) + noise(x, 6) * env(x, 0.08, 10) * 0.4, 0.45)
x = t(0.45); save("burst", noise(x, 14) * env(x, k=9) + tone(90 - 60 * x, x) * env(x, k=8), 0.7)
x = t(0.70); save("slam", noise(x, 24) * env(x, k=7) + tone(64 - 30 * x, x) * env(x, k=5) * 1.4, 0.95)
x = t(1.10); save("roar", (tone(92 + 18 * np.sin(2 * np.pi * 23 * x), x, "square") + noise(x, 10) * 0.8) * np.minimum(x / 0.12, 1) * np.exp(-2.6 * x), 0.8)
x = t(1.40); save("death", (tone(196, x, "tri") + 0.7 * tone(233.1, x, "tri")) * env(x, 0.02, 2.6) + tone(65, x) * env(x, k=4), 0.6)
x = t(0.9); save("flare", mix(noise(x, 3) * env(x, 0.02, 6) * 0.5, tone(400 + 700 * np.minimum(x, 0.4), x, "tri") * env(x, 0.01, 4)), 0.6)
x = t(1.2); save("portal", (tone(180 + 220 * x, x) + tone(271 + 330 * x, x) * 0.6) * np.minimum(x / 0.2, 1) * np.exp(-1.8 * x), 0.6)
x = t(1.5); save("chime", mix(*[late(tone(f, x) * env(x, k=3.2) * 0.8 + tone(f * 2.01, x) * env(x, k=6) * 0.3, i * 0.07) for i, f in enumerate((659.3, 830.6, 987.8, 1318.5))]), 0.6)
x = t(0.05); save("tap", tone(720, x, "tri") * env(x, k=70), 0.35)
x = t(0.5); save("anvil", (tone(1560, x) + 0.7 * tone(2340, x) + 0.5 * tone(3790, x)) * env(x, k=9) + noise(x, 1) * env(x, k=90), 0.5)
x = t(1.6); save("summon", (tone(110 + 440 * (x / 1.6) ** 2, x, "tri") + 0.5 * tone(220 + 880 * (x / 1.6) ** 2, x)) * np.minimum(x / 0.5, 1) * np.exp(-1.2 * np.maximum(x - 0.9, 0) * 4), 0.55)
x = t(0.9)
b = np.zeros(len(x))
for s, a in ((0.02, 1.0), (0.26, 0.7)):
    y = np.maximum(x - s, 0); b += a * sum(g * np.sin(2 * np.pi * m * (52 - 20 * y) * y) * np.exp(-(12 + 3 * m) * y) for m, g in ((1, 1.0), (2, 0.5), (3, 0.35), (5, 0.15))) * (x > s)
save("heart", b, 0.9)
x = t(1.8); save("synth", (tone(330 - 150 * x, x, "tri") + tone(349 - 170 * x, x, "tri")) * np.minimum(x / 0.3, 1) * np.exp(-1.4 * x) + noise(x, 30) * np.exp(-2 * x) * 0.3, 0.6)


# ------------------------------------------------------------------ effects added with the Tactical Post

def lowpass(sig, hz, sr=SR):
    """Zero-phase, through the spectrum: gentle 12 dB per octave."""
    f = np.fft.rfftfreq(len(sig), 1 / sr)
    return np.fft.irfft(np.fft.rfft(sig) / (1 + (f / hz) ** 2), len(sig))


def highpass(sig, hz, sr=SR): return sig - lowpass(sig, hz, sr)


# A refusal: the click of a radio key, half a second of static with a voice you cannot make out, a click
x = t(0.42)
gate = ((x > 0.02) & (x < 0.36)) * (0.55 + 0.45 * np.sign(np.sin(2 * np.pi * 7.3 * x + 1.0)))
click = np.zeros(len(x))
for at, a in ((0.004, 1.0), (0.375, 0.8)):
    i = int(at * SR); click[i:i + 40] += a * R.uniform(-1, 1, 40) * np.linspace(1, 0, 40)
save("refuse", highpass(noise(x, 2), 700) * gate * 0.5 + np.sin(2 * np.pi * (380 + 90 * np.sin(2 * np.pi * 5 * x)) * x) * gate * 0.10 + click * 1.4, 0.42)

# Crystal: a stacked fifth chord of glass partials for a fusion, higher and brighter for an awakening
def glass(f, x): return sum(a * tone(f * m, x) * np.exp(-k * x) for m, a, k in ((1, 1.0, 2.0), (2.76, 0.45, 3.4), (5.40, 0.22, 5.5), (8.93, 0.10, 8.0)))
x = t(2.4); save("fusion", mix(*[late(glass(f, x[:len(x) - int(i * 0.055 * SR)]) * np.minimum(x[:len(x) - int(i * 0.055 * SR)] / 0.004, 1), i * 0.055) for i, f in enumerate((587.3, 880.0, 1174.7, 1480.0, 1760.0))]), 0.55)

# Gacha chimes: one star is a single small bell, four stars are a peal
SCALE = (587.3, 740.0, 880.0, 1174.7, 1480.0, 1760.0, 2349.3)
for star, count, gap in ((1, 1, 0.0), (2, 3, 0.10), (3, 5, 0.085), (4, 9, 0.075)):
    x = t(1.0 + star * 0.35)
    notes = [late(glass(SCALE[(i if star < 4 else i * 2) % len(SCALE)] * (1 if i < 7 else 2) * 0.5 ** (star == 1), x) * (0.7 + 0.3 * i / max(1, count - 1)) * np.minimum(x / 0.003, 1), i * gap) for i in range(count)]
    save(f"star_{star}", mix(*notes), 0.34 + 0.06 * star)

# Behind the Promotion doors: blows with all their edge taken off, a hiss, and one heavy latch
for n, (f0, d) in enumerate(((74, 0.55), (61, 0.7), (88, 0.45)), 1):
    x = t(d); save(f"muffled_{n}", lowpass(noise(x, 12) * env(x, k=11), 260) * 1.6 + tone(f0 - 26 * x, x) * env(x, 0.006, 8) + lowpass(tone(420, x) * env(x, k=16), 500) * 0.12, 0.7)
x = t(1.9)
hiss = highpass(noise(x, 2), 1800) * np.minimum(x / 0.05, 1) * np.exp(-2.1 * x) + highpass(noise(x, 1), 4000) * (x > 1.05) * np.exp(-9 * np.maximum(x - 1.05, 0)) * 0.5
latch = late(tone(52, t(0.5)) * env(t(0.5), 0.003, 9) * 1.5 + noise(t(0.5), 6) * env(t(0.5), k=30), 0.95)
save("unseal", mix(hiss * 0.55, latch), 0.75)
x = t(1.6); save("doors", mix(lowpass(noise(x, 8), 900) * np.minimum(x / 0.4, 1) * np.exp(-1.5 * x), late(tone(44, t(0.7)) * env(t(0.7), 0.003, 6) * 1.7 + noise(t(0.7), 5) * env(t(0.7), k=24) * 0.8, 0.72)), 0.8)

# The rest of the fight
x = t(0.75); save("shop", mix(noise(x, 5) * np.minimum(x / 0.35, 1) * (x < 0.36) * 0.5, late(tone(96 - 40 * t(0.35), t(0.35)) * env(t(0.35), k=12) + noise(t(0.35), 8) * env(t(0.35), k=20) * 0.7, 0.36), late(glass(1174.7, t(0.35)) * 0.25, 0.4)), 0.6)
x = t(0.35); save("scavenge", mix((tone(910, x) + 0.6 * tone(1490, x)) * env(x, k=20) * 0.5, noise(x, 3) * env(x, 0.03, 18), late((tone(1210, t(0.2)) + 0.5 * tone(2050, t(0.2))) * env(t(0.2), k=26) * 0.7, 0.13)), 0.42)
x = t(0.9); save("part_break", mix(noise(x, 3) * env(x, k=12) + tone(150 - 90 * x, x, "square") * env(x, k=11) * 0.7, *[late(noise(t(0.12), 2) * env(t(0.12), k=45) * 0.5, s) for s in (0.10, 0.17, 0.29, 0.44)]), 0.75)
x = t(0.5); save("plant", mix(noise(x, 9) * env(x, k=20) + tone(120 - 60 * x, x) * env(x, k=14), late(noise(t(0.2), 6) * env(t(0.2), k=30) * 0.7, 0.16)), 0.55)
x = t(0.9); save("ambush", mix(*[late((tone(f, t(0.6), "square") * 0.6 + tone(f * 1.01, t(0.6), "tri")) * env(t(0.6), 0.01, 6), i * 0.09) for i, f in enumerate((233.1, 246.9, 349.2))]), 0.55)
x = t(0.10); save("draw", highpass(noise(x, 2), 1500) * env(x, 0.01, 30) * 0.6 + tone(980, x) * env(x, k=50) * 0.4, 0.25)
def brass(f, d, k=2.0):
    x = t(d); return sum(tone(f * h, x) / h * np.minimum(x / (0.02 + 0.012 * h), 1) for h in range(1, 9)) * np.exp(-k * x)
save("victory", mix(*[late(brass(f, 1.5 if last else 0.4, 1.6 if last else 5.0) * 0.5, s) for f, s, last in ((293.7, 0.0, 0), (370.0, 0.16, 0), (440.0, 0.32, 0), (293.7, 0.5, 1), (440.0, 0.5, 1), (587.3, 0.5, 1))]), 0.6)
save("defeat", mix(*[late(lowpass(brass(f, 2.2, 1.3), 900), s) for f, s in ((146.8, 0.0), (174.6, 0.0), (138.6, 0.9), (164.8, 0.9), (69.3, 0.9))]), 0.6)
print("wrote", len(list(OUT.glob("*.wav"))), "effects")
if "effects" in sys.argv:
    sys.exit()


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
