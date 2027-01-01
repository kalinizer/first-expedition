#!/usr/bin/env python3
"""The air of each land of the Tower, feet, mail, breath, and the voice of a woman who is hit. Cut from recordings like everything else.

    SOUND_SOURCES=<folder with the four packs> python3 tools/sound/field.py [only ...]

The packs are all CC0 and named in docs/licenses.md: owl (Owlish Media), cc2 (rubberduck), rpg (artisticdude), wind (IgnasD).
Short sounds go through effects.py, loops through music.py, so that they are as loud as the rest.
"""
import sys
import numpy as np
import effects as e
from effects import cut, mix, sound, SR

F, H, CC, INV = "owl/Footsteps/", "owl/Human/", "cc2/sfx100v2_", "rpg/RPG Sound Pack/inventory/"
made = len(e.ALL)


# ------------------------------------------------------------------ feet. Quiet on purpose: under every blow
@sound(-27, 5)
def step_stone(i): return mix(cut(F + "hard-footstep%d" % ((i - 1) % 4 + 1), 0, .2, .7, 1.1, 0, 60), cut(F + "step%d" % ((i - 1) % 4 + 1), 0, .16, .8, .95 + .04 * i, 0, 120))
@sound(-28, 6)
def step_earth(i): return mix(cut(F + "running-shoes-1", i + 2, .2, .8, .9, 0, 60, 7000), cut(F + "grassy-footstep%d" % (i % 3 + 2), 0, .22, .7, 1.1, 0, 60))
@sound(-26, 5)
def step_water(i): return mix(cut(CC + "footstep_wet_0%d" % ((i - 1) % 3 + 1), 0, .28, 1, .8 + .05 * i, 0, 100), cut(CC + "loop_water_03", i, .25, .5, 1.1, .02, 200, 9000, "swell", .8, .03))
@sound(-28, 5)
def step_snow(i): return mix(cut(CC + "footstep_0%d" % (i % 2 + 1), 0, .26, 1, .62 + .05 * i, 0, 150, 8000), cut(F + "grassy-footstep%d" % (i % 3 + 2), 0, .2, .4, .9, 0, 60))
@sound(-31, 5)
def mail(i): return cut(INV + ["chainmail1", "chainmail2", "armor-light"][i % 3], i // 3, .3, 1, .9 + .05 * i, 0, 300, 12000)


# ------------------------------------------------------------------ people
def at(name, when, d, gain=1.0, pitch=1.0, lo=90, rise=0.01): return cut(name, 0, d, gain, pitch, 0, lo, 14000, when, .6, rise)
@sound(-20, 5)
def hurt_w(i):
    """One real cry, three pieces of it, always with breath. Two are breath alone."""
    return [lambda: mix(at(H + "SCREAM", .02, .24, 1, .80), at(H + "gasp1", .2, .25, .5)), lambda: at(H + "gasp1", .18, .32, 1, .95),
            lambda: mix(at(H + "SCREAM", 1.18, .34, 1, .86), at(H + "breath-female2", 1.85, .3, .5)), lambda: at(H + "breath-female2", 3.5, .36, 1, 1.0),
            lambda: mix(at(H + "SCREAM", .38, .22, 1, .74), at(H + "breath-female2", 1.0, .25, .6))][i - 1]()
@sound(-30, 5)
def breath_w(i): return at(H + "breath-female", [.10, .78, 2.15, 2.9, 3.6][i - 1], .5, 1, 1.0, 120, .05)
@sound(-30, 5)
def breath_m(i): return at(H + "breath-male", [.15, .98, 1.9, 2.7, 3.55][i - 1], .5, 1, .95, 120, .05)


# ------------------------------------------------------------------ air
def air():
    import music as m
    m.SRC = e.SRC

    def gusts(L, every, pitches, gain, high):
        t = -2.0; k = 0
        while t < L.seconds - 1.0:
            a = m.rec(["wind/wind/Wind", "wind/wind/Wind2"][k % 2]); p = pitches[k % len(pitches)]
            y = np.interp(np.arange(int(len(a) / p)) * p, np.arange(len(a)), a); y = m.lowpass(y, high, m.LR)
            L.add(t % L.seconds, y / np.sqrt((y ** 2).mean()), gain * m.R.uniform(.6, 1.0), m.R.uniform(-.6, .6), .15); t += every * m.R.uniform(.7, 1.3); k += 1

    def drops(L, n):
        spots = e.blows(CC + "footstep_wet_01")
        for _ in range(n):
            y = m.lowpass(m.rec(CC + "footstep_wet_0%d" % m.R.integers(1, 4)), 5000, m.LR)[:int(.12 * m.LR)]; y = y * np.linspace(1, 0, len(y)) ** 2
            L.add(m.R.uniform(0, L.seconds), y / np.abs(y).max(), m.R.uniform(.5, 1.6), m.R.uniform(-.8, .8), 1.2)

    def made(seconds):
        L = m.Loop(seconds); L.seconds = seconds; return L

    def air_open():
        L = made(26.0); gusts(L, 3.4, [.8, 1.0, .7], .6, 3500); return L.finish(1.0, 3000)
    def air_night():
        L = made(28.0); m.outside(L, "owl/Ambience/night-crickets-ambience-on-rural-property", 12, .5, 900, 9000); gusts(L, 6.0, [.7, .8], .35, 2000); return L.finish(.8, 4000)
    def air_hall():
        L = made(26.0); gusts(L, 2.2, [.42, .5, .36], .7, 700); drops(L, 5); return L.finish(3.2, 1800)
    def air_water():
        L = made(24.0); m.outside(L, CC + "loop_water_02", 0, .5, 120, 7000); gusts(L, 5.0, [.5, .6], .35, 1200); drops(L, 14); return L.finish(2.6, 3500)
    def air_nest():
        """Something very large, asleep: a man's breath at a quarter of its speed."""
        L = made(27.0); a = m.rec(H + "breath-male")
        for k in range(4):
            s = a[int([.1, 1.85, 2.65, 6.0][k] * m.LR):][:int(.62 * m.LR)]; p = .22; y = np.interp(np.arange(int(len(s) / p)) * p, np.arange(len(s)), s)
            y = m.lowpass(y, 1400, m.LR) * np.hanning(len(y)); L.add(.5 + k * 6.75, y / np.abs(y).max(), 1.0, 0.0, .6)
        gusts(L, 3.0, [.33, .4], .18, 500); return L.finish(3.0, 1200)
    def air_snow():
        L = made(26.0); gusts(L, 1.9, [1.05, .85, 1.2, .95], .6, 6000); return L.finish(.8, 5000)
    return m, [(air_open, -30), (air_night, -30), (air_hall, -29), (air_water, -29), (air_nest, -27), (air_snow, -28)]


if __name__ == "__main__":
    only = sys.argv[1:]; n = 0
    for name, make, db, versions, low in e.ALL[made:]:
        if only and name not in only: continue
        for i in range(1, versions + 1): e.save(f"{name}_{i}", make(i), db, low); n += 1
    m, loops = air()
    for make, rms in loops:
        if only and make.__name__ not in only: continue
        m.save_loop(make.__name__, make(), rms, -6.0, 0); n += 1
    if not only: e.noted("field", e.used | m.used)
    print("wrote", n)
