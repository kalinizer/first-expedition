#!/usr/bin/env python3
"""Synthesises the sound effects. Needs numpy.
    python3 tools/gen_audio.py
"""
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
x = t(0.16); save("refuse", noise(x, 1) * (np.sin(2 * np.pi * 31 * x) > 0) * env(x, k=9), 0.4)
x = t(0.9); save("flare", mix(noise(x, 3) * env(x, 0.02, 6) * 0.5, tone(400 + 700 * np.minimum(x, 0.4), x, "tri") * env(x, 0.01, 4)), 0.6)
x = t(1.2); save("portal", (tone(180 + 220 * x, x) + tone(271 + 330 * x, x) * 0.6) * np.minimum(x / 0.2, 1) * np.exp(-1.8 * x), 0.6)
x = t(1.5); save("chime", mix(*[late(tone(f, x) * env(x, k=3.2) * 0.8 + tone(f * 2.01, x) * env(x, k=6) * 0.3, i * 0.07) for i, f in enumerate((659.3, 830.6, 987.8, 1318.5))]), 0.6)
x = t(0.05); save("tap", tone(720, x, "tri") * env(x, k=70), 0.35)
x = t(0.5); save("anvil", (tone(1560, x) + 0.7 * tone(2340, x) + 0.5 * tone(3790, x)) * env(x, k=9) + noise(x, 1) * env(x, k=90), 0.5)
x = t(1.6); save("summon", (tone(110 + 440 * (x / 1.6) ** 2, x, "tri") + 0.5 * tone(220 + 880 * (x / 1.6) ** 2, x)) * np.minimum(x / 0.5, 1) * np.exp(-1.2 * np.maximum(x - 0.9, 0) * 4), 0.55)
x = t(0.9)
b = np.zeros(len(x))
for s, a in ((0.02, 1.0), (0.26, 0.7)):
    y = np.maximum(x - s, 0); b += a * np.sin(2 * np.pi * (52 - 20 * y) * y) * np.exp(-15 * y) * (x > s)
save("heart", b, 0.9)
x = t(1.0); save("doors", mix(noise(x, 5) * np.minimum(x / 0.02, 1) * np.exp(-4 * x), late(tone(58, t(0.5)) * env(t(0.5), k=8) * 1.6, 0.4)), 0.8)
x = t(1.8); save("synth", (tone(330 - 150 * x, x, "tri") + tone(349 - 170 * x, x, "tri")) * np.minimum(x / 0.3, 1) * np.exp(-1.4 * x) + noise(x, 30) * np.exp(-2 * x) * 0.3, 0.6)
print("wrote", len(list(OUT.glob("*.wav"))), "sounds")
