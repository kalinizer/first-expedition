"""The picture behind the title screen, in three layers so they can move against each other:
sky (clouds at dusk), far (the Tower and the dead city at its foot) and near (what grows on the wall in front of the camera).
Run: python tools/art/title.py assets/title [preview.png]"""
import sys
import numpy as np, skia
from PIL import Image

W, H = 2560, 1280
SUN = np.array([.80, -.42, .43]); SUN /= np.linalg.norm(SUN)          # low, from the right, a little in front of the clouds
rng = np.random.RandomState(11)


def hexc(s): return np.array([int(s[i:i + 2], 16) for i in (0, 2, 4)], float) / 255
def mix(a, b, t): return a + (b - a) * t
def smooth(a, b, x): t = np.clip((x - a) / (b - a), 0, 1); return t * t * (3 - 2 * t)


def noise(w, h, cell, seed, octaves=4):
    """Soft value noise, 0 to 1."""
    r = np.random.RandomState(seed); out = np.zeros((h, w)); amp = tot = 1.0; tot = 0
    for o in range(octaves):
        c = max(2, cell / 2 ** o); g = r.rand(int(h / c) + 3, int(w / c) + 3).astype(np.float32)
        im = Image.fromarray(g).resize((int(g.shape[1] * c), int(g.shape[0] * c)), Image.BICUBIC)
        out += amp * np.asarray(im)[:h, :w]; tot += amp; amp *= .5
    return out / tot


# ---------------------------------------------------------------- sky
def sky():
    y, x = np.mgrid[0:H, 0:W].astype(np.float32); u, v = x / W, y / H
    stops = [(0, hexc("141b31")), (.35, hexc("26345a")), (.62, hexc("50608a")), (.80, hexc("a08c8d")), (1, hexc("cba98a"))]
    a = np.stack([np.interp(v, [s[0] for s in stops], [s[1][k] for s in stops]) for k in range(3)], -1)
    glow = np.exp(-(((u - .84) / .30) ** 2 + ((v - .50) / .42) ** 2))[..., None]
    a = mix(a, hexc("e9c89c"), glow * .62)
    a = mix(a, hexc("10162a"), (smooth(.52, 0, u) * .62)[..., None])                # the name of the game stands on this side
    stars = np.zeros((H, W)); 
    for _ in range(260):
        sx, sy = int(rng.rand() ** 1.4 * W * .75), int(rng.rand() ** 1.6 * H * .5); stars[sy:sy + 2, sx:sx + 2] = rng.uniform(.15, .75)
    a = a + stars[..., None] * .55 * smooth(.5, .1, v)[..., None]
    # far ribbons of cloud, then heaps, the near ones last
    streak = noise(W, H * 5, 420, 5, 5)[::5][:H]
    a = mix(a, mix(hexc("6f7aa0"), hexc("f0cfa6"), smooth(.35, .95, u)[..., None]), (smooth(.55, .72, streak) * smooth(.05, .3, v) * smooth(.85, .5, v) * .42)[..., None])
    for top, low, lit, dark, cell, wide, seed, fade in [
            (.40, .78, "f0cfa4", "6d7296", 230, 2.6, 41, .25),
            (.52, .92, "d9b7a0", "4c5880", 300, 2.0, 52, .10),
            (.66, 1.05, "b9a2a4", "3d4870", 340, 1.8, 67, .05)]:
        a = bank(a, u, v, top, low, hexc(lit), hexc(dark), cell, wide, seed, fade)
    return np.clip(a, 0, 1)


def bank(a, u, v, top, low, lit, dark, cell, wide, seed, fade):
    """A bank of cloud between two heights: torn at the top, closed at the bottom, lit on the side toward the sun."""
    n = noise(W, int(H * wide), cell, seed, 6); n = np.asarray(Image.fromarray(n.astype(np.float32)).resize((W, H), Image.BICUBIC))
    d = n + .55 * smooth(top, low, v) - .30 * smooth(top, top - .14, v)
    dx, dy = 16, 13; ahead = np.roll(np.roll(d, -dx, 1), dy, 0); ahead[:, -dx:] = d[:, -dx:] + (ahead[:, -dx - 1:-dx] - d[:, -dx - 1:-dx]); ahead[:dy] = d[:dy]
    l = (d - ahead) * 6.5 + .30 + .42 * smooth(.15, .95, u) - .35 * smooth(top + .1, low, v)
    tone = .45 * smooth(.18, .40, l) + .55 * smooth(.52, .78, l); c = mix(dark, lit, tone[..., None]); c = mix(c, mix(c, hexc("2c3860"), .75), smooth(.62, .10, u)[..., None])
    return mix(a, c, (smooth(.56, .68, d) * (1 - fade))[..., None])


# ---------------------------------------------------------------- the Tower
def paint(c, a=1.0, wide=None, blur=0):
    p = skia.Paint(AntiAlias=True, Color=skia.Color4f(float(c[0]), float(c[1]), float(c[2]), a))
    if wide: p.setStyle(skia.Paint.kStroke_Style); p.setStrokeWidth(wide); p.setStrokeCap(skia.Paint.kRound_Cap); p.setStrokeJoin(skia.Paint.kRound_Join)
    if blur: p.setMaskFilter(skia.MaskFilter.MakeBlur(skia.kNormal_BlurStyle, blur))
    return p


def path(pts, close=True):
    p = skia.Path(); p.moveTo(*map(float, pts[0]))
    for q in pts[1:]: p.lineTo(*map(float, q))
    if close: p.close()
    return p


STONE = [hexc(s) for s in ("202a49", "2d3a5f", "455279", "8d859c", "e9c49b")]; INK = hexc("121830"); GOLD = hexc("ffd58c")
CX, EYE = 1950.0, 1080.0                                 # its axis, and the height of whoever looks


def tower(c):
    def on(t, y, R):                                     # t: degrees round it, 0 toward us. Above the eye a ring bends up in the middle.
        s = np.radians(t); return CX + R * np.sin(s), y - R * np.cos(s) * (EYE - y) / 2300.

    def tone(t, more=0.0):
        l = np.sin(np.radians(t)) * .78 + np.cos(np.radians(t)) * .10 + more; return STONE[int(np.clip(np.floor((l + .62) / 1.42 * 5), 0, 4))]

    def drum(y0, y1, R0, R1, more=0.0, step=3, gone=None):
        for t in np.arange(-90, 90, step):
            if gone and gone(t): continue
            j = rng.uniform(-.05, .05); p = path([on(t, y0, R0), on(t + step + .3, y0, R0), on(t + step + .3, y1, R1), on(t, y1, R1)]); c.drawPath(p, paint(tone(t, more + j)))

    def ring(y, R, thick, more=.06):
        drum(y, y + thick, R, R, more); a = np.linspace(-90, 90, 60)
        under = [on(t, y + thick, R) for t in a] + [on(t, y + thick + 1, R * .90) for t in a[::-1]]; c.drawPath(path(under), paint(STONE[0]))
        for yy, w, al in ((y, 2.2, .9), (y + thick, 2.6, .9)): c.drawPath(path([on(t, yy, R) for t in a], False), paint(INK, al, w))
        c.drawPath(path([on(t, y + 1.5, R) for t in np.linspace(38, 88, 20)], False), paint(hexc("fff0cf"), .75, 2.6))

    levels = 10; ys = [EYE + 60]; Rs = [330.]
    for k in range(levels): ys.append(ys[-1] - 138 * .945 ** k); Rs.append(Rs[-1] * .915)
    for k in range(levels):
        y1, y0, R1, R0 = ys[k], ys[k + 1], Rs[k], Rs[k + 1] * 1.02; h = y1 - y0; last = k == levels - 1
        # the crown is broken off
        jag = {t: rng.rand() for t in range(-90, 91, 6)}; gone = (lambda t: False)
        top = (lambda t: y0 + h * (.10 + .75 * np.clip((t + 60) / 150, 0, 1) + .22 * jag[int(np.floor((t + 90) / 6) * 6 - 90)])) if last else (lambda t: y0)
        if last:
            for t in np.arange(-90, 90, 3): c.drawPath(path([on(t, top(t), R0), on(t + 3.3, top(t), R0), on(t + 3.3, y1, R1), on(t, y1, R1)]), paint(tone(t, rng.uniform(-.05, .05))))
        else: drum(y0, y1, R0, R1)
        for row in range(1, 9):                                                    # courses of stone, not all of them
            for t in np.arange(-85, 85, 7):
                if rng.rand() < .34 and not last: c.drawPath(path([on(t + rng.uniform(0, 3), y0 + h * row / 9, mix(R0, R1, row / 9)), on(t + rng.uniform(4, 8), y0 + h * row / 9, mix(R0, R1, row / 9))], False), paint(INK, .34, 1.4))
        arches = 11 if k < 6 else 9; gap = 180 / arches
        if not last:
            for i in range(arches):                                                # tall blind arches, a few with somebody's lamp in them
                t = -90 + gap * (i + .5); wide = gap * .30; foot, head = y1 - h * .16, y0 + h * .34; Rm = (R0 + R1) / 2
                a = np.linspace(np.pi, 0, 12); pts = [on(t - wide, foot, R1)] + [on(t + wide * np.cos(s), head - h * .14 * np.sin(s), Rm) for s in a] + [on(t + wide, foot, R1)]
                lit = k < 4 and rng.rand() < .34 and abs(t) < 72
                if lit: c.drawPath(path(pts), paint(GOLD, .55, blur=14))
                c.drawPath(path(pts), paint(mix(hexc("b8733f"), GOLD, .75) if lit else mix(STONE[0], INK, .55)))
                if lit: x, y = on(t, (foot + head) / 2, Rm); c.drawPath(path([on(t, foot, R1), on(t, head - h * .1, Rm)], False), paint(hexc("7a4526"), .8, 2.4))
                c.drawPath(path([(x + 2.5, y) for x, y in pts], False), paint(tone(t, .30), .85, 2.0)); c.drawPath(path(pts, False), paint(INK, .8, 1.8))
            for i in range(arches + 1):                                            # piers between them
                t = -90 + gap * i; w = gap * .13
                if abs(t) > 86: continue
                c.drawPath(path([on(t - w, y0, R0 * 1.03), on(t + w, y0, R0 * 1.03), on(t + w * 1.35, y1, R1 * 1.05), on(t - w * 1.35, y1, R1 * 1.05)]), paint(tone(t, .12)))
                c.drawPath(path([on(t - w, y0, R0 * 1.03), on(t - w * 1.35, y1, R1 * 1.05)], False), paint(INK, .75, 2.0)); c.drawPath(path([on(t + w, y0, R0 * 1.03), on(t + w * 1.35, y1, R1 * 1.05)], False), paint(tone(t, .45), .8, 2.0))
            ring(y0 - 5, R0 * 1.10, 15 * .96 ** k)
        # one road winds up round it
        a = np.linspace(-88, 88, 40); s = (a + 90) / 180; way = [on(t, mix(y1, y0, q) - 6, mix(R1, R0, q) * 1.12) for t, q in zip(a, s)]
        if k in (1, 3, 5, 7):
            lowr = [(x, y + 13) for x, y in way]
            for i in range(39): c.drawPath(path([way[i], way[i + 1], lowr[i + 1], lowr[i]]), paint(tone(a[i], .16)))
            c.drawPath(path(way, False), paint(INK, .9, 2.2)); c.drawPath(path(lowr, False), paint(INK, .9, 2.6)); c.drawPath(path([(x, y + 2) for x, y in way[24:]], False), paint(hexc("fff0cf"), .7, 2.2))
        if not last:
            for s_ in (-1, 1): c.drawPath(path([on(89 * s_, y0, R0), on(89 * s_, y1, R1)], False), paint(INK, .8, 2.4))
    # what fell off the crown hangs in the air, as everything the Tower keeps
    for dx, dy, s in ((-150, 40, 30), (150, 118, 22), (205, 60, 13), (-196, 120, 14), (118, 6, 15)):
        n = 7; ang = np.sort(rng.rand(n) * 6.28); pts = [(CX + dx + np.cos(q) * s * rng.uniform(.7, 1.2), ys[-1] + dy + np.sin(q) * s * .72 * rng.uniform(.7, 1.2)) for q in ang]
        c.drawPath(path(pts), paint(STONE[1])); half = [p for p in pts if p[0] > CX + dx - s * .1]
        if len(half) > 2: c.drawPath(path(half), paint(STONE[3]))
        c.drawPath(path(pts), paint(INK, .85, 2.0))


def city(c, base, tall, color, edge, seed, wide, lamps=0):
    """What stood round the Tower: walls with nothing behind them, arches that lead nowhere, a spire here and there."""
    r = np.random.RandomState(seed); x = -80.0
    def broken(x0, x1, y0, y1, n):
        q = np.linspace(0, 1, n); return [(mix(x0, x1, k) + r.uniform(-3, 3), mix(y0, y1, k) + r.uniform(-.5, .5) * tall * .10) for k in q]
    while x < W + 80:
        w = r.uniform(.5, 1.7) * wide; h = tall * (.22 + .78 * r.rand() ** 1.8); y = base - h; kind = r.rand()
        if kind < .16:                                                             # a spire, snapped
            w *= .42; h = tall * r.uniform(.8, 1.25); y = base - h; top = [(x + w * .22, y), (x + w * .5, y - tall * .10 * r.rand()), (x + w * .74, y + tall * .13)]
            c.drawPath(path([(x - w * .1, base + 200), (x, base - h * .4), (x + w * .1, base - h * .42)] + top + [(x + w * .92, base - h * .42), (x + w, base - h * .4), (x + w * 1.1, base + 200)]), paint(color))
            c.drawPath(path([top[2], (x + w * .92, base - h * .42), (x + w, base - h * .4), (x + w * 1.1, base + 200)], False), paint(edge, .7, 3)); x += w * 1.3; continue
        top = broken(x, x + w, y + h * r.uniform(0, .5), y + h * r.uniform(0, .5), 9)
        c.drawPath(path([(x, base + 200)] + top + [(x + w, base + 200)]), paint(color)); c.drawPath(path(top[4:], False), paint(edge, .5, 2.4)); c.drawPath(path([top[-1], (x + w, base + 200)], False), paint(edge, .55, 3.0))
        n = int(w / 34)
        for i in range(n):                                                          # openings with the light behind them
            ax = x + w * (i + .5) / n; ah = min(h * .34, 46) * r.uniform(.7, 1.1); ay = base - h * .16; aw = 8.5
            if r.rand() < .35: continue
            s = np.linspace(np.pi, 0, 9); p = path([(ax - aw, ay)] + [(ax + aw * np.cos(q), ay - ah - aw * np.sin(q)) for q in s] + [(ax + aw, ay)]); lit = r.rand() < lamps
            c.drawPath(p, paint(GOLD if lit else mix(color, INK, .6), .9 if lit else .75))
        x += w * r.uniform(.62, 1.15)


def haze(a, y0, y1, color, much):
    """Mist over what is already painted, thicker further down."""
    v = np.mgrid[0:H, 0:W][0]; n = noise(W, H, 300, 77, 4); t = (smooth(y0, y1, v + (n - .5) * 160) * much)[..., None]
    a[..., :3] = mix(a[..., :3], color, t); return a


def canvas(fn):
    """What fn paints, as straight colour and alpha."""
    s = skia.Surface(W, H); c = s.getCanvas(); c.clear(0); fn(c)
    a = s.makeImageSnapshot().toarray(colorType=skia.kRGBA_8888_ColorType).astype(float) / 255; return a


def over(a, b):
    al = b[..., 3:] + a[..., 3:] * (1 - b[..., 3:]); return np.concatenate([(b[..., :3] * b[..., 3:] + a[..., :3] * a[..., 3:] * (1 - b[..., 3:])) / np.maximum(al, 1e-5), al], -1)


def far():
    a = canvas(lambda c: city(c, 1010, 190, hexc("77799a"), hexc("d3b19b"), 4, 120))
    a = haze(a, 780, 1050, hexc("c9ab98"), .62); a = over(a, haze(canvas(tower), 520, 1130, hexc("8f8ca6"), .66))
    a = over(a, haze(canvas(lambda c: city(c, 1130, 210, hexc("39456b"), hexc("a68f94"), 9, 150, .07)), 900, 1240, hexc("6a7196"), .55))
    a = over(a, haze(canvas(lambda c: city(c, 1240, 170, hexc("1f2947"), hexc("5b6388"), 15, 190, .10)), 1100, 1300, hexc("2b365a"), .5))
    return a


# ---------------------------------------------------------------- in front
def near():
    def blade(c, x, y, long_, lean, wide, col, rim):
        t = np.linspace(0, 1, 12); px = x + lean * t ** 1.8 * long_; py = y - long_ * (t - .16 * abs(lean) * t ** 3); w = wide * (1 - t) ** .8 * (.55 + 1.2 * t * (1 - t) * 2)
        l = list(zip(px - w, py)); r_ = list(zip(px + w, py)); c.drawPath(path(l + r_[::-1]), paint(col)); c.drawPath(path(r_, False), paint(rim, .75, 1.8))

    def bough(c, x, y, ang, long_, seed, col, rim):
        r = np.random.RandomState(seed); pts = [(x, y)]
        for i in range(16): ang += r.normal() * .06 + .018; pts.append((pts[-1][0] + np.cos(ang) * long_ / 16, pts[-1][1] + np.sin(ang) * long_ / 16))
        c.drawPath(path(pts, False), paint(col, 1, 7))
        for i in range(2, 17):
            for s in (-1, 1):
                a = ang + s * r.uniform(.5, 1.15); L = r.uniform(46, 88) * (1.15 - i / 28); q = np.array(pts[i]); d = np.array([np.cos(a), np.sin(a)]); n = np.array([-d[1], d[0]]); t = np.linspace(0, 1, 9)[:, None]; w = np.sin(np.pi * t ** .8) * L * .19
                mid = q + d * L * t + np.array([0, 9.]) * t ** 2; A, B = mid + n * w, mid - n * w; c.drawPath(path(list(A) + list(B[::-1])), paint(col))
                edge = A if n[0] > 0 else B; c.drawPath(path(list(edge[2:]), False), paint(rim, .55, 1.8)); c.drawPath(path(list(mid[1:8]), False), paint(rim, .20, 1.2))

    def go(c):
        r = np.random.RandomState(5); dark, rim = hexc("0c111f"), hexc("6d6f86")
        bough(c, -30, -26, .42, 560, 3, dark, rim); bough(c, 210, -46, .78, 300, 9, hexc("0a0e1a"), rim); bough(c, -40, 190, .55, 280, 12, hexc("0a0e1a"), rim)
        x = np.linspace(-20, W + 20, 60); y = 1196 + 22 * np.sin(x / 260.) + r.uniform(-9, 9, 60) + 46 * smooth(.30, .55, x / W) * smooth(.80, .60, x / W)        # the wall one looks over
        c.drawPath(path([(-20, H + 20)] + list(zip(x, y)) + [(W + 20, H + 20)]), paint(dark)); c.drawPath(path(list(zip(x, y)), False), paint(rim, .4, 2.2))
        for k in range(230):
            u = r.rand(); u = u * .34 if r.rand() < .62 else .66 + u * .34; big = 1.0 - .55 * smooth(.05, .30, u) * smooth(.97, .72, u)
            warm = smooth(.4, 1., u); blade(c, u * W, 1250 + r.uniform(-20, 30), r.uniform(70, 235) * big, r.normal() * .42 + .12, r.uniform(4, 11), mix(dark, hexc("1a2238"), r.rand()), mix(rim, hexc("c9a27c"), warm))
    return canvas(go)


if __name__ == "__main__":
    out = sys.argv[1]; parts = {"sky": sky(), "far": far(), "near": near()}
    for name, a in parts.items():
        grain = (np.random.RandomState(1).rand(H, W, 1) - .5) * .012; a = a.copy(); a[..., :3] = np.clip(a[..., :3] + grain, 0, 1)
        Image.fromarray((a * 255 + .5).astype(np.uint8)).save(f"{out}/{name}.webp", quality=90, method=5)
    if len(sys.argv) > 2:
        p = parts["sky"]
        for n in ("far", "near"): p = mix(p, parts[n][..., :3], parts[n][..., 3:])
        Image.fromarray((np.clip(p, 0, 1) * 255).astype(np.uint8)).save(sys.argv[2])
