#!/usr/bin/env python3
"""Cuts every sound of the game out of recordings. Nothing here is calculated: no tone, no noise, only files somebody recorded,
trimmed, layered, slowed or quickened, filtered, and brought to the loudness of the sound they replace (assets/audio as it is).
The recordings are CC0 and not in the repository; docs/SOUND.md says where they come from.
  cut_sounds.py RECORDINGS OUT        RECORDINGS holds dl/{cc2,owl,rpg,wind,wm} and vsco/. Needs numpy, ffmpeg and Blender."""
import sys, glob, os, subprocess, wave, numpy as np
X, OUT = sys.argv[1], sys.argv[2]; HERE = os.path.dirname(os.path.abspath(__file__)) + "/../assets/audio/"; SR = 44100; LR = 32000
FILES = {os.path.basename(f).rsplit(".", 1)[0].replace("sfx100v2_", "cc_").split("__owlstorm__")[-1]: f
         for f in glob.glob(X + "/dl/**/*.*", recursive=True) + glob.glob(X + "/vsco/*") if f.endswith((".wav", ".ogg"))}
used, cache, TO_OGG = set(), {}, []

def rec(name, speed=1.0, lo=0, hi=0, at=None, d=None, back=False):
    """One recording from where it starts to sound. speed under 1 is slower and lower."""
    k = (name, speed, lo, hi)
    if k not in cache:
        used.add(name); f = [f"aresample={SR}"] + ([f"asetrate={SR * speed:.0f}", f"aresample={SR}"] if speed != 1 else []) + ([f"highpass=f={lo}"] * 2 if lo else []) + ([f"lowpass=f={hi}"] if hi else [])
        r = subprocess.run(["ffmpeg", "-v", "error", "-i", FILES[name], "-af", ",".join(f), "-ac", "1", "-f", "f32le", "-"], capture_output=True, check=True)
        cache[k] = np.frombuffer(r.stdout, "<f4").astype(float)
    x = cache[k]; m = np.abs(x); i = int(at * SR) if at is not None else max(0, int(np.argmax(m > m.max() * .1)) - 90)
    x = x[i:i + int(d * SR)] if d else x[i:]; x = x / np.abs(x).max(); return x[::-1] if back else x

def lay(d, *parts):
    """parts: (recording, when, dB[, fade in])."""
    out = np.zeros(int(d * SR))
    for p in parts:
        x = p[0].copy(); i = int(p[1] * SR); a = min(len(x), int((p[3] if len(p) > 3 else .001) * SR)); x[:a] *= np.linspace(0, 1, a); x = x[:len(out) - i]; out[i:i + len(x)] += x * 10 ** (p[2] / 20)
    r = int(min(d * .4, .5) * SR); out[-r:] *= np.linspace(1, 0, r) ** 1.6; return out

def loud(x):
    """The loudest 50 ms above 300 Hz: what a phone plays."""
    f = np.fft.rfft(x, len(x) + SR // 4); h = np.fft.rfftfreq(len(x) + SR // 4, 1 / SR); y = np.fft.irfft(f * (h ** 2 / (h ** 2 + 300 ** 2)))
    w = int(.05 * SR); c = np.cumsum(np.concatenate([[0], y ** 2])); return np.sqrt((c[w:] - c[:-w]).max() / w)

def old(name):
    w = wave.open(HERE + name + ".wav"); return np.frombuffer(w.readframes(w.getnframes()), "<i2") / 32768

def save(name, x):
    x = x * loud(old(name)) / loud(x)
    for _ in range(4):          # what sticks out is rounded off, and the loudness taken again
        a = np.abs(x); x = np.where(a > .6, np.sign(x) * (.6 + .3 * np.tanh((a - .6) / .3)), x); x *= min(1.4, loud(old(name)) / loud(x))
    x = np.clip(x, -.95, .95); w = wave.open(f"{OUT}/{name}.wav", "wb"); w.setparams((1, 2, SR, 0, "NONE", "")); w.writeframes((x * 32767).astype("<i2").tobytes()); w.close()

R = rec
def many(name, made):
    for i, x in enumerate(made): save(f"{name}_{i + 1}", x)

flesh, hit, cl = ["fruit1", "fruit2", "fruit3"], ["cc_hit_01", "cc_hit_02", "cc_hit_03", "hit"], "clamour{}"
steel = ["metal_hit_01", "metal_hit_02", "metal_hit_03", "metal_hit_04", "metal_hit_05"]; wood = [f"wood_hit_0{i}" for i in range(1, 10)]
blade = ["sword-unsheathe", "sword-unsheathe2", "sword-unsheathe3", "sword-unsheathe4", "sword-unsheathe5"]
many("cut", [lay(.24, (R(blade[i], 1.5, lo=900, d=.12), 0, -7), (R(flesh[i % 3], 1.25), .015, 0), (R("swing2", 1.1), 0, -9)) for i in range(5)])
many("stab", [lay(.22, (R(flesh[i % 3], 1.0 + .08 * i), 0, 0), (R(steel[i], 1.5, lo=800, d=.06), 0, -13), (R("blanket-movement-%d" % (i + 1), lo=300), .03, -12)) for i in range(4)])
many("chop", [lay(.32, (R(wood[i], .85), 0, 0), (R(flesh[i % 3], .8), .01, -1), (R("wood_cracking_0%d" % (i + 1), .9), .03, -8)) for i in range(4)])
many("pierce", [lay(.22, (R(wood[i + 4], 1.7, lo=400), 0, -2), (R(flesh[i % 3], 1.5), .008, -2)) for i in range(4)])
many("bash", [lay(.32, (R(hit[i], .8), 0, 0), (R(wood[i + 2], .7), 0, -5), (R("djembe%d" % (i % 3 + 1), .8), 0, -5)) for i in range(4)])
many("punch", [lay(.2, (R(["hit", "slap2", "cc_hit_03", "shouldergrab"][i], 1.0), 0, 0), (R(flesh[i % 3], 1.1), 0, -5)) for i in range(4)])
many("hit", [lay(.2, (R(hit[i], 1.15), 0, 0), (R("blanket-movement-%d" % (i + 2), lo=300), 0, -12)) for i in range(4)])
many("hurt", [lay(.32, (R(flesh[i % 3], .85 + .05 * i), 0, 0), (R("blanket-movement-%d" % (i + 1), lo=200), .02, -7), (R(["armor-light", "chainmail1", "cloth-heavy", "chainmail2", "cloth"][i], 1.0), .02, -8)) for i in range(5)])
many("block", [lay(.36, (R(steel[i], 1.0), 0, 0), (R(wood[i + 1], .8), 0, -4)) for i in range(5)])
many("clink", [lay(.22, (R(["metal-small1", "metal-small2", "metal-small3", "coin3"][i], 1.1), 0, 0)) for i in range(4)])
many("crit", [lay(.45, (R(steel[i], .8), 0, -3), (R(flesh[i % 3], .7), .01, 0), (R("wood_cracking_0%d" % (i + 1), .75), .05, -4)) for i in range(4)])
many("whiff", [lay(.2, (R(["swing", "swing2", "swing3", "swing"][i], [.9, .75, .8, .75][i]), 0, 0, .01)) for i in range(4)])
many("shoot", [lay(.26, (R("wood_squeak_02", 1.8, d=.05), 0, -12), (R(["wood_misc_02", "wood_misc_05", "wood_misc_08", "cc_wood_04"][i], 1.5), .02, 0), (R("swing3", 1.3), .03, -5)) for i in range(4)])
many("thud", [lay(.3, (R(["wood_slam_01", "wood_slam_03", "wood_slam_04", "wood_close_01"][i], .7), 0, 0), (R("hard-footstep%d" % (i + 1), .8), 0, -5)) for i in range(4)])
many("fall", [lay(.6, (R("blanket-movement-%d" % (i + 1), .8, lo=150), 0, -7), (R(["cc_hit_01", "cc_hit_02", "wood_slam_02", "hit"][i], .6), .09, 0), (R(["chainmail1", "armor-light", "chainmail2", "cloth-heavy"][i], .85), .11, -8)) for i in range(4)])
many("scorch", [lay(.34, (R("cc_air_0%d" % (i % 3 + 1), [1.3, 1.6, .8, 1.0][i]), 0, 0, .004), (R("wood_cracking_0%d" % (i + 1), 1.2), .02, -4)) for i in range(4)])
many("cast", [lay(.55, (R("bass__bdrum_f_1", 1.6, d=.3, back=True), 0, -4, .1), (R("cc_glass_0%d" % (i + 1), .6, lo=500), .27, -9), (R("cc_air_02", 1.2 + .1 * i), .2, 0, .06)) for i in range(4)])
many("burst", [lay(.75, (R(["bass__bdrum_muted_ff_1", "bass__bdrum_f_1"][i % 2], .9), 0, 0), (R("cc_thunder_01", 1.5 + .15 * i, d=.7), 0, -3), (R("cc_stones_0%d" % (i % 3 + 1), .8), .04, -7)) for i in range(4)])
many("slam", [lay(1.3, (R("bass__bdrum_fff_1", 1 - .05 * i, d=1.2), 0, 0), (R("cc_stones_0%d" % (i + 1), .6), .02, -3), (R("wood_slam_0%d" % (i + 1), .5), 0, -3)) for i in range(3)])
many("smash", [lay(.6, (R("wood_breaking_0%d" % (i % 2 + 1), .85 + .1 * i), 0, 0), (R("wood_falling_0%d" % (i + 1)), .1, -6), (R(hit[i], .7), 0, -4)) for i in range(4)])
many("snap", [lay(.4, (R("wood_cracking_0%d" % (i + 1), .7), 0, 0), (R("wood_cracking_0%d" % (i + 2), 1.0), .05, -3)) for i in range(3)])
many("shatter", [lay(.7, (R("cc_glass_0%d" % (i + 1), .85), 0, 0), (R("cc_glass_0%d" % (i + 3), 1.1), .06, -4), (R("metal_falling_02", 1.2, d=.6), .05, -8)) for i in range(3)])
many("part_break", [lay(.85, (R("wood_breaking_0%d" % (i % 2 + 1), .65), 0, 0), (R("metal_slam_01", .8 + .1 * i), 0, -4), (R(flesh[i], .6), .04, -3), (R("wood_falling_0%d" % (i + 3), .8), .3, -9)) for i in range(3)])
many("sting", [lay(.26, (R(["bite-small", "bite-small2", "bite-small3", "bite-small"][i], [1.3, 1.2, 1.4, 1.6][i]), 0, 0)) for i in range(4)])
many("squeal", [lay(.5, (R(n, s), 0, 0)) for n, s in (("mnstr1", 1.5), ("mnstr12", 1.6), ("mnstr15", 1.5), ("mnstr13", 1.7), ("mnstr10", 1.6), ("mnstr2", 1.6))])
many("roar", [lay(1.7, (R(a, .55), 0, 0, .03), (R(b, .6), .12, -4, .03), (R("bass__bdrum_roll_short_1", d=1.6, at=.5), 0, -10, .2)) for a, b in (("giant2", "ogre2"), ("mnstr5", "giant5"), ("mnstr11", "ogre3"))])
many("muffled", [lay(d, (R(a, .7, hi=900), 0, 0), (R(b, .7, hi=900), .16, -4)) for d, a, b in ((.5, "wood_slam_01", "wood_hit_04"), (.95, "metal_slam_01", "wood_falling_05"), (.5, "wood_slam_03", "wood_hit_06"))])
many("anvil", [lay(.6, (R(["hammer_01", "hammer_02", "hammer_03", "hammer_04", "hammer_01"][i], [1, 1, 1, 1, .9][i]), 0, -3), (R(steel[i], 1.15), 0, 0)) for i in range(5)])
many("draw", [lay(.24, (R(blade[i], 1.4, d=.24), 0, 0, .006)) for i in range(3)])
many("scavenge", [lay(.4, (R(["cc_items_01", "cc_items_02", "chainmail1"][i]), 0, 0), (R("cc_metal_0%d" % (i + 2), 1.1), .1, -7)) for i in range(3)])
many("plant", [lay(.34, (R(["wood_hammer_01", "wood_hammer_02", "wood_hit_03"][i], .9), 0, 0), (R("cc_stones_0%d" % (i + 1), 1.2, lo=300), .02, -9)) for i in range(3)])
many("refuse", [lay(.55, (R(n, 1.0, lo=250, at=None), 0, 0, .02)) for n in ("breath-male", "sniff", "breath-female")])
many("heal", [lay(.8, (R(n, s, lo=300, d=.5), 0, 0), (R("cloth", 1.0), .05, -11)) for n, s in (("metal-ringing", 1.0), ("metal-ringing", 1.19))])
many("tap", [lay(.07, (R(["cc_switch_01", "cc_switch_02", "tap"][i], 1.2, d=.07), 0, 0)) for i in range(3)])
bell = lambda s: R("metal-ringing", s, lo=250)
save("chime", lay(1.1, (bell(.9), 0, 0), (bell(1.35), .16, -5), (R("coin2", .8), .02, -13)))
save("shop", lay(.95, (R("coin2"), 0, 0), (R("coin"), .22, -3)))
save("doors", lay(1.7, (R("metal_open_01", .6), 0, -3), (R("cc_door_03", .5), .1, 0), (R("bass__bdrum_mp_1", 1.0, d=1.2), .7, -2)))
save("ambush", lay(1.2, (R("bass__bdrum_fff_1", 1.1, d=1.0), 0, 0), (R("trem__trem_D2_v2_1", 1.5, d=1.1, at=.5), 0, -4, .02), (R("cc_metal_hit_01", .7), 0, -6)))
save("flare", lay(1.1, (R("cc_air_01", 1.3, d=1.0), 0, 0, .05), (R("wood_cracking_02", 1.3), .02, -3), (R("wood_cracking_04", 1.1), .3, -9)))
save("heart", lay(.6, (R("bass__bdrum_muted_ff_1", 1.4, d=.3), 0, 0), (R("bass__bdrum_muted_mp_1", 1.5, d=.3), .2, -3)))
save("death", lay(3.6, (R("bass__bdrum_f_1", .8, d=3.0), 0, 0), (R("breath-male", .85, lo=120, d=1.6), .25, -7, .05), (R("susvib__susvib_D2_v1_1", 1.0, d=3.2), .35, -8, .6)))
save("defeat", lay(4.4, (R("bass__bdrum_mp_1", .8, d=2.5), 0, -3), (R("susvib__susvib_F2_v1_1", 1.0, d=2.0), .05, -2, .3), (R("susvib__susvib_D2_v1_1", 1.0, d=3.4), 1.0, 0, .4)))
save("victory", lay(3.0, (R("bass__bdrum_f_1", 1.1, d=1.6), 0, -4), (R("sus__tenortbn_sus_D2_v3_1", 2.0, d=1.0), 0, -4, .03), (R("susvib__susvib_D4_v1_1", 1.0, d=2.3), .5, 0, .08), (R("susvib__ViolaEns_susvib_A3_v1_1", 1.0, d=2.3), .5, -2, .08)))
save("portal", lay(1.9, (R("bass__bdrum3_fff_1", 1.0, d=1.2, back=True), 0, -2, .5), (R("cc_air_01", .7, d=1.8), .2, 0, .4), (R("bass__bdrum_f_1", 1.0, d=.7), 1.2, -2)))
save("summon", lay(2.3, (R("trem__trem_A2_v1_1", 1.0, d=1.3, at=.6), 0, -4, .8), (R("bass__bdrum3_fff_1", 1.0, d=1.2, back=True), 0, -3, .6), (R("bass__bdrum_f_1", 1.0, d=1.0), 1.2, 0), (bell(.7), 1.2, -4)))
save("synth", lay(2.6, (R("trem__trem_G1_v2_1", 1.0, d=2.4, at=.6), 0, -2, .7), (R("metal_sheet_03", .5), .5, -5), (R("bass__bdrum_fff_1", 1.0, d=1.0), 1.5, 0), (R("cc_glass_02", .6), 1.5, -8)))
save("unseal", lay(1.9, (R("keys_03"), 0, -4), (R("metal_open_01", .55), .3, 0), (R("bass__bdrum_mp_1", 1.0, d=1.0), .9, -1)))
save("fusion", lay(2.0, (R("cc_metal_hit_01", .8), 0, 0), (R("trem__trem_D2_v2_1", 2.0, d=1.8, at=.6), 0, -3, .05), (R("bass__bdrum_fff_1", 1.2, d=1.2), 0, -1)))
for i in range(4): save(f"star_{i + 1}", lay(1.1 + .45 * i, *[(bell([.9, 1.01, 1.13, 1.35][k]), .13 * k, -2 * (i - k)) for k in range(i + 1)], (R("susvib__susvib_D4_v1_1", 1.0, d=1.0 + .4 * i), .1, -9 + 2 * i, .2)))

# ---------------------------------------------------------------- loops, in stereo
def loop(name, d, parts, rms):
    """parts: (recording at 44.1, when, dB, pan, fade in, fade out). What rings past the end begins the next round."""
    n = int(d * SR); st = np.zeros((n, 2))
    for x, t, db, pan, a, r in parts:
        x = x.copy(); i, j = min(len(x), int(a * SR)), min(len(x), int(r * SR)); x[:i] *= np.sin(np.linspace(0, np.pi / 2, i)); x[len(x) - j:] *= np.cos(np.linspace(0, np.pi / 2, j))
        at = (int(t * SR) + np.arange(len(x))) % n; g = 10 ** (db / 20) * 1.414
        np.add.at(st[:, 0], at, x * g * np.cos((pan + 1) * np.pi / 4)); np.add.at(st[:, 1], at, x * g * np.sin((pan + 1) * np.pi / 4))
    st *= 10 ** (rms / 20) / np.sqrt((st ** 2).mean()); a = np.abs(st); st = np.where(a > .5, np.sign(st) * (.5 + .2 * np.tanh((a - .5) / .2)), st)
    subprocess.run(["ffmpeg", "-v", "error", "-y", "-f", "f32le", "-ar", str(SR), "-ac", "2", "-i", "-", "-ar", str(LR), f"{OUT}/{name}.loop.wav"], input=st.astype("<f4").tobytes(), check=True)
    TO_OGG.append(name)

def level(name):
    r = subprocess.run(["ffmpeg", "-v", "error", "-i", HERE + name + ".ogg", "-ac", "2", "-f", "f32le", "-"], capture_output=True, check=True); x = np.frombuffer(r.stdout, "<f4"); return 20 * np.log10(np.sqrt((x ** 2).mean()))

BASE = {"cello": {38: "susvib__susvib_D2_v1_1", 41: "susvib__susvib_F2_v1_1", 45: "susvib__susvib_A2_v1_1", 48: "susvib__susvib_C3_v1_1", 31: "susvib__susvib_G1_v1_1"}, "viola": {50: "susvib__ViolaEns_susvib_D3_v1_1", 53: "susvib__ViolaEns_susvib_F3_v1_1", 57: "susvib__ViolaEns_susvib_A3_v1_1"},
        "trem": {38: "trem__trem_D2_v2_1", 41: "trem__trem_F2_v2_1", 45: "trem__trem_A2_v2_1", 31: "trem__trem_G1_v2_1"}, "bone": {38: "sus__tenortbn_sus_D2_v3_1", 29: "sus__tenortbn_sus_F1_v3_1"}, "bass": {26: "SusVib__BKCtbss_SusVib_D1_v3_rr1", 33: "SusVib__BKCtbss_SusVib_A1_v3_rr1"}}
def note(who, key, d):
    """The nearest note somebody played, brought to this one."""
    k = min(BASE[who], key=lambda b: abs(b - key)); return R(BASE[who][k], round(2 ** ((key - k) / 12), 5), d=d)
def bed(name, d, step, db, **k): return [(R(name, d=step + 1.5, **k), i * step, db, (-.3, .3)[i % 2], 1.5, 1.5) for i in range(round(d / step))]
CH = [(38, 45, 53), (34, 46, 53), (41, 48, 57), (36, 48, 55)]          # D minor, B flat, F, C

def day():
    d = 64.0; p = bed("Wind2", d, 4.0, -15, at=.4, speed=.9, hi=2500) + bed("cc_loop_water_02", d, 4.0, -26, at=0, speed=.8, lo=200, hi=2500)
    for r in range(2):
        for i, c in enumerate(CH):
            t = r * 32 + i * 8; p.append((note("cello", c[0], 8.6), t - .4, -9, -.2, .9, 1.4)); p.append((note("viola", c[1 + r], 8.4), t + 1.2, -12, .3, 1.4, 2.2))
    for t, k in ((4.8, 57), (12.8, 58), (20.8, 60), (28.8, 55), (52.8, 57), (60.8, 55)): p.append((note("viola", k, 3.4), t, -15, .1, 1.0, 1.6))
    return d, p
def night():
    d = 48.0; p = bed("night-crickets-ambience-on-rural-property", d, 12.0, -14, at=14, lo=250, hi=7000) + bed("Wind2", d, 4.0, -26, at=.4, speed=.7, hi=1200)
    for i, k in enumerate((38, 41, 36, 38)): p.append((note("cello", k, 8.0), i * 12 + 1, -12, (-.2, .2)[i % 2], 2.0, 3.5))
    return d, p + [(note("viola", 53, 6.5), 15, -18, .3, 2.0, 3.0), (note("viola", 57, 6.5), 39, -19, -.3, 2.0, 3.0)]
def drums(d, beat, pattern, soft):
    p = []
    for bar in range(round(d / (beat * 4))):
        for k, v in enumerate(pattern[bar % len(pattern)]):
            if v != ".": p.append((R({"X": "bass__bdrum_fff_1", "x": "bass__bdrum_muted_ff_1", "o": "bass__bdrum_muted_mp_1", "w": "wood_hit_04", "m": "metal_hit_02"}[v], 1.0 if v in "Xxo" else .8, d=1.4 if v == "X" else .7), (bar * 8 + k) * beat / 2, {"X": -4, "x": -8, "o": -13, "w": -20, "m": -23}[v] + soft, {"w": .4, "m": -.4}.get(v, 0), .001, .3))
    return p
def fight():
    b = 60 / 92; d = b * 4 * 20; p = drums(d, b, ["X..o..x.", "X.wo..xo", "X..o..x.", "X.wox.xx"], 0)
    for bar in range(0, 20, 2):
        k = (38, 38, 34, 36, 38, 41, 34, 36, 38, 33)[bar // 2]; t = bar * b * 4; p.append((note("trem", k, b * 8 + .5), t, -13, -.3, .06, .6)); p.append((note("bass", k - 12, b * 8 + .4), t, -13, 0, .1, .8)); p.append((note("cello", k + 12, b * 5), t + b * 4, -17, .3, .8, .8))
        if bar >= 8: p.append((note("trem", k + 7, b * 8), t, -16, .3, .3, .4))
        if bar in (10, 14, 18): p.append((note("bone", k, b * 6), t, -14, .15, .15, .8))
    return d, p
def boss():
    b = 60 / 76; d = b * 4 * 16; p = drums(d, b, ["X.x.X.xo", "X..mX.xx"], 1)
    for bar in range(0, 16, 2):
        k = (38, 39, 38, 34, 38, 39, 41, 33)[bar // 2]; t = bar * b * 4; p += [(note("trem", k, b * 8 + .5), t, -11, -.3, .05, .6), (note("trem", k - 7, b * 8 + .5), t, -12, .3, .05, .6), (note("bone", k, b * 5), t, -10, .1, .1, .8), (note("bass", k - 12, b * 8 + .4), t, -12, 0, .1, .8)] + ([(note("cello", k + 19, b * 6), t + b * 2, -13, .3, .5, 1.0)] if bar >= 8 else [])
    return d, p
LOOPS = {"base_day": day, "base_night": night, "fight": fight, "boss": boss,
    "anvil_far": lambda: (9.6, [(R(("hammer_01", "hammer_03")[i % 2], .95, lo=300, hi=2600), t, -6 - 4 * (i % 2), .3, .001, .1) for i, t in enumerate((.4, 1.2, 2.0, 2.9, 5.6, 6.4, 7.3))] + [(R(steel[i % 3], 1.0, lo=500, hi=3000), t, -12, .3, .001, .2) for i, t in enumerate((.4, 2.0, 5.6, 7.3))]),
    "chimes": lambda: (23.0, [(R(n, s, lo=300), t, g, p, .001, .3) for t, n, s, g, p in ((1.2, "metal-ringing", .9, -6, -.4), (2.1, "metal-ringing", 1.35, -11, .3), (7.5, "metal-ringing", 1.01, -8, .4), (8.0, "metal-ringing", 1.2, -12, 0), (13.4, "metal-ringing", .8, -8, -.2), (14.9, "metal-ringing", 1.13, -12, .5), (19.6, "metal-ringing", .9, -11, .2))]),
    "heartbeat_slow": lambda: (2.4, [x for t in (.05, 1.25) for x in ((R("bass__bdrum_muted_ff_1", 1.2, d=.4), t, 0, 0, .001, .2), (R("bass__bdrum_muted_mp_1", 1.3, d=.4), t + .33, -4, 0, .001, .2))])}
for n, make in LOOPS.items(): d, parts = make(); loop(n, d, parts, level(n) - {"anvil_far": 6, "chimes": 3, "heartbeat_slow": 2}.get(n, 1.5))
# Not every ffmpeg can write Vorbis; the one inside Blender can
code = "import aud\nfor n in %r:\n    s = aud.Sound(n + '.loop.wav'); s.write(n + '.ogg', %d, aud.CHANNELS_STEREO, aud.FORMAT_FLOAT32, aud.CONTAINER_OGG, aud.CODEC_VORBIS, 96000)" % ([OUT + "/" + n for n in TO_OGG], LR)
subprocess.run([os.environ.get("BLENDER", "/Applications/Blender.app/Contents/MacOS/Blender"), "-b", "--factory-startup", "--python-exit-code", "1", "--python-expr", code], stdout=subprocess.DEVNULL, check=True)
for n in TO_OGG: os.remove(f"{OUT}/{n}.loop.wav")
made = {os.path.basename(f) for f in glob.glob(OUT + "/*.wav") + glob.glob(OUT + "/*.ogg")}; there = {f for f in os.listdir(HERE) if f.endswith((".wav", ".ogg"))}
print(len(made), "made;", "missing:", sorted(there - made), "extra:", sorted(made - there)); open(OUT + "/used.txt", "w").write("\n".join(sorted(os.path.relpath(FILES[n], X) for n in used)))
