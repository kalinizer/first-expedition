#!/usr/bin/env python3
"""Cuts a few more sounds out of ones the game already has: what only one land sounds like, and cloth. Nothing here makes a
sound by itself, and it needs no source recordings, only ffmpeg.

    python3 tools/sound/derived.py        # writes assets/audio/land_*.wav, bell.wav and cloth_*.wav from the finished .wav files
"""
import array, subprocess, sys, wave
from pathlib import Path

SR = 44100
OUT = Path(__file__).resolve().parents[2] / "assets" / "audio"


def speed(rate):                       # slower and lower together, as a tape
    return f"asetrate={int(SR * rate)},aresample={SR}"


# name: (layers of (file, filters, delay in ms, gain), filter over the whole, peak in dB)
SOUNDS = {
    # the Goblin Frontier: somebody beats on wood a long way off
    "land_frontier": ([("thud_1", speed(0.55), 0, 1.0), ("thud_1", speed(0.55), 420, 0.7), ("thud_3", speed(0.5), 1050, 0.9)], "lowpass=f=1600,aecho=0.8:0.7:180|310:0.4|0.25", -8),
    # the Drowned Streets: a bell under the water
    "land_drowned": ([("tune_1", speed(0.42), 0, 1.0), ("tune_1", speed(0.41), 60, 0.6)], "lowpass=f=900,tremolo=f=3.1:d=0.4,aecho=0.8:0.8:240|390:0.5|0.35", -9),
    # the Nest: something chitters
    "land_nest": ([("snap_%d" % (1 + i % 3), speed(1.5 + 0.09 * i), int(70 * i + 9 * i * i), 1.0 - 0.09 * i) for i in range(7)], "highpass=f=700,aecho=0.8:0.6:40:0.3", -10),
    # the White Road: ice sings
    "land_white": ([("shatter_1", "areverse," + speed(0.5), 0, 1.0)], "highpass=f=1400,aecho=0.8:0.8:130|270:0.5|0.35", -12),
    # the Frozen Bastion: a great chain takes up the strain
    # the bell of a floor that calls: the tubular bell under "death", higher, without its drum
    "bell": ([("death", speed(1.42), 0, 1.0), ("death", speed(1.425), 12, 0.4)], "highpass=f=260,highpass=f=260,aecho=0.8:0.7:150|330:0.35|0.2", -11),
    "land_bastion": ([("mail_1", speed(0.34), 0, 1.0), ("mail_3", speed(0.3), 380, 0.8)], "lowpass=f=2400,aecho=0.8:0.8:90|210:0.5|0.3", -9),
}
for i in (1, 2, 3):                    # a sleeve: the air of a swing, slowed to a brush
    SOUNDS["cloth_%d" % i] = ([("whiff_%d" % i, speed(0.55), 0, 1.0)], "lowpass=f=2600,highpass=f=350,afade=t=in:d=0.05", -14)


def make(name, layers, over, peak):
    args, parts = [], []
    for n, (file, filters, delay, gain) in enumerate(layers):
        args += ["-i", str(OUT / f"{file}.wav")]
        parts.append(f"[{n}:a]{filters},adelay={delay},volume={gain:.3f}[a{n}]")
    graph = ";".join(parts) + ";" + "".join(f"[a{n}]" for n in range(len(layers))) + f"amix=inputs={len(layers)}:duration=longest:normalize=0,{over}[out]"
    raw = subprocess.run(["ffmpeg", "-v", "error", *args, "-filter_complex", graph, "-map", "[out]", "-ac", "1", "-ar", str(SR), "-f", "s16le", "-"], capture_output=True, check=True).stdout
    samples = array.array("h", raw)
    top = max(1, max(abs(v) for v in samples))
    gain = 32767 * 10 ** (peak / 20) / top
    samples = array.array("h", (int(v * gain) for v in samples))
    with wave.open(str(OUT / f"{name}.wav"), "wb") as w:
        w.setnchannels(1)
        w.setsampwidth(2)
        w.setframerate(SR)
        w.writeframes(samples.tobytes())
    print(f"{name}: {len(samples) / SR:.2f} s")


for name, (layers, over, peak) in SOUNDS.items():
    if sys.argv[1:] and name not in sys.argv[1:]:
        continue
    make(name, layers, over, peak)
