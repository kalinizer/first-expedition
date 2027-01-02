#!/usr/bin/env python3
"""The music and the ambience. The score is written here note by note; every note is a recorded one, played by people on real instruments
(Versilian Studios' VSCO 2 and VCSL, CC0), and what birds, wind, crickets, rain and fire there is was recorded outdoors.

    python3 tools/sound/fetch.py
    python3 tools/sound/music.py [only ...]      # writes assets/audio/*.ogg. Needs numpy, and ffmpeg with libvorbis
"""
import fcntl, json, os, re, subprocess, sys
from functools import lru_cache
from pathlib import Path
import numpy as np

HERE = Path(__file__).resolve().parent
SRC = Path(os.environ.get("SOUND_SOURCES", HERE / "sources"))
OUT = HERE.parent.parent / "assets" / "audio"
R = np.random.default_rng(7)
used = set()


def mix(*parts):
    out = np.zeros(max(len(p) for p in parts))
    for p in parts: out[:len(p)] += p
    return out


def lowpass(sig, hz, sr):
    f = np.fft.rfftfreq(len(sig), 1 / sr)
    return np.fft.irfft(np.fft.rfft(sig) / (1 + (f / hz) ** 2), len(sig))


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


def by_blender(name, st, quality):
    """Not every ffmpeg can write Ogg Vorbis. Blender brings a library that can."""
    raw = OUT / f"{name}.f32"; st.astype("<f4").tofile(raw)
    code = "import aud, sys, numpy as np; a = sys.argv[-4:]; aud.Sound.buffer(np.fromfile(a[0], '<f4').reshape(-1, 2), int(a[2])).write(a[1], int(a[2]), 2, aud.FORMAT_FLOAT32, aud.CONTAINER_OGG, aud.CODEC_VORBIS, int(a[3]))"
    try: subprocess.run([os.environ.get("BLENDER", "/Applications/Blender.app/Contents/MacOS/Blender"), "-b", "--factory-startup", "--python-exit-code", "1", "--python-expr", code, "--",
        str(raw), str(OUT / f"{name}.ogg"), str(LR), str(48000 + 16000 * quality)], check=True, stdout=subprocess.DEVNULL)
    finally: raw.unlink()


def save_loop(name, st, rms_db, ceiling_db=-3.0, quality=2):
    """Levels by loudness and not by peak, then rounds off what still sticks out."""
    st = np.roll(st - st.mean(axis=0), int(0.03 * LR), axis=0)      # the cut falls just before the first beat, not on it
    st = st * 10 ** (rms_db / 20) / np.sqrt((st ** 2).mean())
    top = 10 ** (ceiling_db / 20); knee = top * 0.7
    a = np.abs(st); st = np.where(a > knee, np.sign(st) * (knee + (top - knee) * np.tanh((a - knee) / (top - knee))), st)
    if "libvorbis" not in subprocess.run(["ffmpeg", "-hide_banner", "-encoders"], capture_output=True, text=True).stdout: return by_blender(name, st, quality)
    subprocess.run(["ffmpeg", "-v", "error", "-y", "-f", "s16le", "-ar", str(LR), "-ac", "2", "-i", "-", "-c:a", "libvorbis", "-q:a", str(quality),
        "-map_metadata", "-1", "-fflags", "+bitexact", "-flags:a", "+bitexact", str(OUT / f"{name}.ogg")], input=(st * 32767).astype("<i2").tobytes(), check=True)


# ------------------------------------------------------------------ the players

@lru_cache(None)
def rec(name):
    f = next(p for p in (SRC / (name + e) for e in (".wav", ".mp3", ".ogg")) if p.exists()); used.add(name)
    raw = subprocess.run(["ffmpeg", "-v", "error", "-i", str(f), "-ac", "1", "-ar", str(LR), "-f", "f32le", "-"], capture_output=True, check=True).stdout
    return np.frombuffer(raw, "<f4").astype(float)


def begun(a):
    """From where it can first be heard."""
    e = np.sqrt(np.convolve(a ** 2, np.ones(160) / 160, "same")); return a[max(0, int(np.argmax(e > e.max() * 0.06)) - 90):]


def heard(a, near):
    """The pitch that is really in a recording: the octave its name is off by, and how far it is out of tune."""
    b = a[int(0.08 * LR):int(0.08 * LR) + 8192]; b = b * np.hanning(len(b)); s = np.abs(np.fft.rfft(b, 65536)); f = np.fft.rfftfreq(65536, 1 / LR); best = None
    for octave in (0.5, 1, 2, 4):
        for cents in range(-60, 61, 4):
            p = near * octave * 2 ** (cents / 1200); at = [int(round(p * h / f[1])) for h in range(1, 9) if p * h < 7000]
            score = sum(s[i] ** 0.5 / h ** 0.35 for h, i in enumerate(at, 1)) - 0.8 * sum(s[int(round(p * (h - 0.5) / f[1]))] ** 0.5 / h ** 0.35 for h in range(1, len(at) + 1))
            if best is None or score > best[0]: best = (score, p)
    return best[1]


@lru_cache(None)
def section(who):
    """Everything one instrument has recorded: [(pitch, sound at one loudness)]. The octave is settled once for the whole instrument."""
    rows = []
    for f in sorted(SRC.glob(who + "__*")):
        m = re.search(r"_([A-G]#?)(\d)_", f.stem)
        if m: a = begun(rec(f.stem)); rows.append((pitch(m[1] + m[2]), a, f.stem))
    off = np.median([np.log2(heard(a, p) / p) for p, a, _ in rows]); octave = 2.0 ** round(off)
    return [(p * octave, a / (np.sqrt((a[:LR] ** 2).mean()) * 4 + 1e-9)) for p, a, _ in rows]


@lru_cache(4000)
def note(who, f, d, a=0.004, r=0.12, late=0.0):
    p, s = min(section(who), key=lambda x: abs(np.log2(x[0] / f)) + (0.15 if x[0] > f * 1.3 else 0)); k = f / p; n = int((d + r) * LR); s = s[int(late * LR):]
    y = np.interp(np.arange(n) * k, np.arange(len(s)), s, right=0.0); x = np.arange(n) / LR
    return y * np.minimum(x / a, 1) * np.clip((d + r - x) / r, 0, 1)


@lru_cache(None)
def struck(name, d, k=1.0):
    a = begun(rec(name)); y = np.interp(np.arange(int(d * LR)) * k, np.arange(len(a)), a, right=0.0); y[-1600:] *= np.linspace(1, 0, 1600); return y / (np.abs(y).max() + 1e-9)


def pluck(f, d=2.2, soft=0.5): return note("harp", f, d, r=0.4) * 1.1
def flute(f, d): return note("flute", f, d, 0.03, 0.16) * 1.5
def strings(f, d, a=0.5, r=0.7, bright=7): return note("cello" if f < 200 else "violin", f, d, min(a, 0.35), r) * 2.2
def stab(f, d=0.16): return note("cellost" if f < 200 else "violinst", f, 0.35, r=0.2) * 3.0
def horn(f, d):
    """A French horn as far up as it was recorded, a trumpet above that."""
    if f > 290: return note("trumpet", f, d, 0.012, 0.14) * 1.2
    return note("hornst" if d < 0.3 else "horn", f, d, 0.01, 0.16) * 1.5
def pulse(f, d, duty=0.25): return note("oboe", f, d, 0.012, 0.1) * 1.3
def bass(f, d): return note("bass", f, max(d, 0.4), r=0.12) * 1.9
def box(f, d=2.6): return note("kalimba", f / 2, d, r=0.5) * 1.2
def choir(f, d): return note("bassoon" if f < 330 else "horn", f, d, 0.2, 0.5) * 1.3 + note("violin", f * 2, d, 0.3, 0.5) * 0.5


def taiko(f=62, d=0.7): return struck("vsco_mallet_EthnicLargeMallet_hit_ff_%d" % R.integers(1, 3), 1.1, f / 62 if f <= 62 else 1 + (f - 62) / 90)
def frame_drum(): return struck(['vcsl_FrameDrum_HDrumL_Hit_v3_rr1_Sum', 'vcsl_FrameDrum_HDrumL_Hit_v3_rr2_Sum'][R.integers(0, 2)], 0.9)
def snare(): return struck(['snare__RopeSnare_low_sn_Main_vl3_rr1', 'snare__RopeSnare_low_sn_Main_vl3_rr3'][R.integers(0, 2)], 0.4)
def hat(k=60): return struck("shaker__Mid_ShakerDouble_%s_rr%d" % ("Down" if k < 80 else "Up", R.integers(1, 3)), 0.14)


def outside(L, name, start, gain, low=60, high=9000):
    """A stretch of a recording laid under the whole loop. Its end runs into its beginning, so nothing jumps."""
    a = rec(name)[int(start * LR):]; over = min(3 * LR, L.n // 4); need = L.n + over
    while len(a) < need: a = np.concatenate([a[:-over], a[-over:] * np.linspace(1, 0, over) + a[:over] * np.linspace(0, 1, over), a[over:]])
    a = a[:need].copy(); a = lowpass(a, high, LR); a -= lowpass(a, low, LR); y = a[:L.n].copy(); w = np.sqrt(np.linspace(0, 1, over)); y[:over] = a[:over] * w + a[L.n:] * w[::-1]
    y *= gain / np.sqrt((y ** 2).mean()); L.dry += np.stack([y, np.roll(y, 411)], 1)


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


def base_day(gone=False):
    """D dorian, 84 beats a minute, 24 bars: a tune, a lift, and the tune again with company.
    gone: the one who played the flute is not there. Everybody else plays on, and leaves the place for it."""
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
    if not gone: melody(L, tune % "D5:3 -:1", 0, beat, flute, 0.30, 0.2)
    melody(L, "F5:1 E5:.5 D5:.5 C5:2 | D5:1 B4:1 G4:2 | C5:1 B4:.5 C5:.5 E5:2 | A4:3 -:1 | D5:1.5 C5:.5 Bb4:2 | E5:1.5 D5:.5 C5:2 | F5:1 E5:1 D5:1 A4:1 | C#5:2 E5:1 -:1", 8, beat, lambda f, d: pluck(f, 2.0, 0.15), 0.50, 0.3, 0.4)
    if not gone: melody(L, tune % "D5:1 C5:.5 A4:.5 D4:2", 16, beat, flute, 0.28, 0.2)
    melody(L, "F4:2 A4:2 | G4:4 | G4:2 B4:2 | F4:4 | A4:2 C5:2 | E4:4 | C4:2 E4:2 | F4:4", 16, beat, lambda f, d: strings(f, d, 0.25, 0.4), 0.12, -0.4, 0.5)
    outside(L, "nps_YELLDawnChorus", 4, 0.022, 300)          # birds at first light, Yellowstone
    return L.finish(1.9)


def base_day_gone(): return base_day(True)


def base_night():
    """The same place asleep: 58 beats a minute, the day tune's first notes on a music box, long low chords."""
    beat = 60 / 58; L = Loop(12 * 4 * beat)
    for i, name in enumerate("Dm Bb F C Gm Dm Bb A Dm Bb Gm A".split()):
        c = chord(name)
        for j, f in enumerate(c): L.add(i * 4 * beat, strings(f, 4 * beat, 1.4, 1.8, 4), 0.20, (-0.6, 0.0, 0.6)[j], 0.6)
        L.add(i * 4 * beat, strings(c[0] / 2, 4 * beat, 1.0, 1.5, 3), 0.30, 0.0, 0.3)
        if i % 2: L.add((i * 4 + 2) * beat, pluck(c[2] * 2, 3.0, 0.8), 0.24, -0.4, 0.5)
    melody(L, "A4:3 G4:1 | F4:2 D4:2 | C5:3 A4:1 | G4:4 | Bb4:2 D5:2 | A4:4 | F4:1 G4:1 Bb4:2 | A4:3 -:1 | D5:2 A4:1 F4:1 | G4:2 F4:2 | D4:4 | E4:2 C#4:1 -:1", 0, beat, lambda f, d: box(f * 2), 0.34, 0.25, 0.7)
    outside(L, "nps_YELLLakeSoundscape20160914T03ms", 5, 0.010, 150)      # a lake at night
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
            L.add(at + R.uniform(0, 1.7), note("handchime", float(R.choice([587.3, 659.3, 880.0, 1174.7])), 3.0, r=0.6), R.uniform(0.35, 1.0), R.uniform(-0.7, 0.7), 0.5)
        at += 4.4
    outside(L, "nps_040201LowerGeyserBasinWindInTreesBinaural01011", 20, 0.02, 120, 3000); return L.finish(2.6, 3000)


def anvil_far():
    """Two smiths' rhythm heard across a square: the ring, the second lighter tap, the pause while the iron turns."""
    L = Loop(9.6)
    for s, g in ((0.0, 1.0), (0.42, 0.35), (1.2, 0.95), (1.62, 0.33), (2.4, 1.0), (2.82, 0.36), (3.6, 0.8), (6.0, 1.0), (6.42, 0.35), (7.2, 0.9), (7.62, 0.3), (8.4, 0.75)):
        L.add(s, lowpass(struck("vcsl_Anvil_Anvil_Hit%d_v%d_rr1_Mid" % (R.integers(1, 4), 3 if g > 0.5 else 2), 1.4), 2600, LR), g, R.uniform(-0.1, 0.1), 0.35)
    return L.finish(1.2, 1800)


def heartbeat_slow():
    """A real heart, slowed down: your own pulse in your ears while time runs at a quarter speed."""
    L = Loop(2.4); a = rec("wiki_heartbeat"); e = np.convolve(a ** 2, np.ones(1600) / 1600, "same"); top = int(np.argmax(e[LR:-LR])) + LR; beat = a[top - 2400:top + int(0.42 * LR)]
    y = np.interp(np.arange(int(len(beat) / 0.5)) * 0.5, np.arange(len(beat)), beat); y *= np.minimum(np.arange(len(y)) / 900, 1) * np.linspace(1, 0, len(y)) ** 0.5; y /= np.abs(y).max()
    for start in (0.1, 1.3): L.add(start, y, 1.0, 0.0, 0.1)
    return L.finish(0.6, 400)


def rain():
    """Rain, recorded in the rain."""
    L = Loop(14.0); outside(L, "fsd_416961", 0, 0.1, 150, 12000); return L.dry



def rain_tin():
    """On metal, from under it."""
    L = Loop(6.4); outside(L, "fsd_415236", 0, 0.1, 200, 12000); return L.dry


def rain_wood():
    """On boards and shingles, from the attic."""
    L = Loop(6.4); outside(L, "fsd_333509", 1, 0.1, 110, 8000); return L.dry


def rain_tile():
    """Heavy on clay and slate."""
    L = Loop(6.4); outside(L, "fsd_397409", 0, 0.1, 150, 11000); return L.dry


def rain_straw():
    """Thatch and turf swallow it: what is heard is the rain beside them."""
    L = Loop(6.4); outside(L, "fsd_338372", 0, 0.1, 120, 5000); return L.dry


def rain_cloth():
    """On stretched canvas, from inside a tent."""
    L = Loop(6.4); outside(L, "fsd_117625", 1, 0.1, 90, 7000); return L.dry


PIECES = [(base_day, -21, 1), (base_day_gone, -22.5, 0), (base_night, -24, 3), (fight, -19, 3), (boss, -18.5, 3), (chimes, -30, 1), (anvil_far, -29, 1), (heartbeat_slow, -17, 0), (rain, -27, 2), (rain_tin, -27, 0), (rain_wood, -27, 0), (rain_tile, -27, 0), (rain_straw, -29, 0), (rain_cloth, -27, 0)]
if __name__ == "__main__":
    for piece, level, q in PIECES:
        if sys.argv[1:] and piece.__name__ not in sys.argv[1:]: continue
        used.clear(); rec.cache_clear(); section.cache_clear(); note.cache_clear(); struck.cache_clear()      # so that each piece lists what it uses itself
        save_loop(piece.__name__, piece(), level, -3.0, q); f = HERE / "used.json"
        with open(HERE / ".lock", "w") as lock:
            fcntl.flock(lock, fcntl.LOCK_EX); d = json.loads(f.read_text()) if f.exists() else {}; d[piece.__name__] = sorted(used); f.write_text(json.dumps(d, indent=1, sort_keys=True) + "\n")
