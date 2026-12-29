"""Clothes for a bust, cut from the body's own surface so they follow any build, with collars, straps and plates put on top.
An outfit is a list of parts under one name. Colours are slots: cloth, under, accent, leather, steel, fur."""
import numpy as np
from mesh import Part, clip, ribbon, tube, lock, join, grid, ball, unit

AXIS = np.array([0.0, 0.0, .12])               # up the middle of the neck


def make(c):
    head, skin = c["head"], c["skin"]; parts = []
    body = skin[(head[skin][:, :, 1].max(1) < 6.6)]
    x, y, z = head.T; ax = np.abs(x); N = c["normals"]
    low = head[body].reshape(-1, 3); rng = np.random.RandomState(3)
    for_shoulder = np.zeros(len(head), bool); for_shoulder[np.unique(body)] = True

    def add(name, slot, piece, **k): parts.append(Part("body", name, slot, *piece, only=for_shoulder, **k))

    def around(az, h, lift):
        """A point beside the neck: az as for hair, h the height."""
        az = np.radians(np.asarray(az, float)); h = np.broadcast_to(np.asarray(h, float), az.shape); way = np.stack([np.sin(az), np.zeros_like(az), np.cos(az)], -1); o = AXIS + np.stack([0 * h, h, 0 * h], -1)
        r = np.concatenate([c["rays"].cast(o[i:i + 1], way[i:i + 1]) for i in range(len(az))]); r = np.minimum(np.where(np.isnan(r), .7, r), np.where(np.cos(az) > .2, .74, 1.0))
        if len(r) > 8:
            for _ in range(3): r = r * .5 + (np.roll(r, 1) + np.roll(r, -1)) * .25
        return o + way * (r + lift)[:, None]

    def shell(f, lift, puff=0.0, trim=None, name="", slot="cloth", shade=.5):
        """Cloth over the body wherever f(points) is above nothing. trim: colour and width of a band along its edge."""
        used = np.unique(body); at = np.full(len(head), -1); at[used] = np.arange(len(used)); p = head[used]; nn = N[used].copy()
        t = at[body]
        near = (p[t][:, :, 1].min(1) > 4.7) & (np.abs(p[t][:, :, 0]).max(1) < 2.6); t = t[near]
        p, t, nn = finer(p, t, nn)
        for _ in range(5):                      # cloth does not follow every hollow
            q = np.zeros_like(p); k = np.zeros(len(p))
            for a in range(3):
                np.add.at(q, t[:, a], p[t[:, (a + 1) % 3]]); np.add.at(k, t[:, a], 1)
            p = p * .5 + q / np.maximum(k, 1)[:, None] * .5
        val = f(p); fold = puff * (np.sin(p[:, 0] * 9 + p[:, 1] * 4) * .5 + np.sin(p[:, 0] * 4.3 - p[:, 1] * 7) * .5)
        q = p + nn * (lift + fold)[:, None] if puff else p + nn * lift
        P, T, E, NN = clip(q, t, val, nn)
        add(name, slot, (P, T, np.tile([.0, shade], (len(P), 1))))
        if trim and len(E):
            loops = chain(E)
            for l in loops:
                if len(l) > 8:
                    e = P[l]; o = NN[l]
                    for _ in range(2): e[1:-1] = e[1:-1] * .5 + (e[:-2] + e[2:]) * .25
                    add(name, trim[0], ribbon(e + o * .012, o, trim[1]), line=.6)

    def neck(front, sides=6.02, nape=6.18, vee=0.0):
        """Below a neckline: how low it comes in front, at the sides and behind."""
        def f(p):
            a = np.abs(np.degrees(np.arctan2(p[:, 0], p[:, 2] - .12))); r = np.abs(p[:, 0])
            return np.interp(a, [0, 25, 90, 180], [front, front + (sides - front) * .30, sides, nape]) - vee * np.clip(1 - r / .35, 0, 1) - p[:, 1]
        return f

    def collar(name, slot, h0, h1, flare=.10, open_=14, thick=.03, dip=.12, lift=.05, shade=.5):
        """A standing collar, open in front."""
        az = np.linspace(open_, 360 - open_, 44); f = np.cos(np.radians(az)); lo, hi = around(az, h0 - dip * np.clip(f, 0, 1), lift), []
        top = h1 - dip * 1.1 * np.clip(f, 0, 1) - .06 * np.clip(-f, 0, 1); mid = around(az, (h0 + h1) / 2, lift + flare * .35); hi = around(az, h1 - .02, lift + flare); mid[:, 1] = (lo[:, 1] + top) / 2; hi[:, 1] = top
        inner = hi - unit((hi - AXIS) * [1, 0, 1]) * thick; deep = lo - unit((lo - AXIS) * [1, 0, 1]) * thick
        low_ = .42 if shade > .4 and slot == "steel" else 0          # under .4 steel is drawn as rings
        p = np.concatenate([lo, mid, hi, inner, mid - unit((mid - AXIS) * [1, 0, 1]) * thick, deep]); add(name, slot, (p, grid(6, 44), np.stack([np.repeat([0, .3, 1, 1, .3, 0], 44), np.repeat([shade, shade, shade, max(low_, shade - .3), max(low_, shade - .3), max(low_, shade - .4)], 44)], 1)))

    def wrap(name, slot, h, r, n=2, tail=True):
        """A scarf: thick turns round the neck."""
        for k in range(n):
            az = np.linspace(0, 360, 40); s = np.radians(az)
            p = around(az, h + .13 * k, r * .75) + np.stack([0 * s, -.12 * np.cos(s) * (1 - .3 * k) + .03 * np.sin(3 * s + k), .05 * np.cos(s)], -1)
            add(name, slot, tube(p, r * (1 + .18 * np.sin(s * 5 + k * 2)), 9, 1.1, shade=.45 + .2 * k))
        if tail:
            t = np.linspace(0, 1, 12)[:, None]; a = around(np.array([32.]), h - .1, r)[0]
            add(name, slot, lock(a + np.array([.12, -1.05, .30]) * t + [0, 0, .06], np.tile([0.1, .3, 1.], (12, 1)), .34, .06, .5))

    def fur(name, slot, h, length=.36, open_=6, r=.10):
        out = []
        for row in range(3):
            for az in np.arange(open_ + 4 * row, 360 - open_, 8.0):
                j = rng.uniform(-1, 1, 4); p = around(np.array([az + 3 * j[0]]), h + .10 * row - .13 * max(0, np.cos(np.radians(az))), r)[0]; o = unit((p - AXIS) * [1, 0, 1] + [0, .5 - .5 * row * .5, 0]); t = np.linspace(0, 1, 6)[:, None]
                out.append(lock(p - o * .05 + (o * .7 + np.array([.2 * j[1], -.45 + .5 * (row == 2), 0])) * length * (1 + .3 * j[2]) * t, np.tile(o + [0, 1, 0], (6, 1)), .20, .07, .5 + .35 * j[3]))
        add(name, slot, join(out))

    def onto(pts, lift):
        """Points seen from in front, put on the chest."""
        pts = np.asarray(pts, float); zz = 5 - c["rays"].cast(np.stack([pts[:, 0], pts[:, 1], np.full(len(pts), 5.)], -1), np.tile([0, 0, -1.], (len(pts), 1)), far=False)
        zz = np.where(np.isnan(zz), np.nanmin(zz), zz); return np.stack([pts[:, 0], pts[:, 1], zz + lift], -1)

    def strap(name, slot, a, b, wide, lift=.10, bow=.0):
        t = np.linspace(0, 1, 22); p = onto(np.stack([a[0] + (b[0] - a[0]) * t, a[1] + (b[1] - a[1]) * t + bow * np.sin(np.pi * t)], 1), lift)
        for _ in range(4): p[1:-1, 2] = np.maximum(p[1:-1, 2], (p[:-2, 2] + p[2:, 2]) / 2)
        add(name, slot, ribbon(p, np.gradient(p, axis=0)[:, [1, 0, 2]] * 0 + [0, .25, 1.], wide), line=.7)
        return p

    def plate(name, side, slot="steel", size=1.0, layers=3, trim="accent", crest=False):
        """A shoulder guard: a dome over the shoulder and bands under it down the arm, each with a rolled edge and rivets. crest: a wall that keeps a blade off the neck."""
        top = 9 - c["rays"].cast(np.array([[side * 1.40, 9., -.05]]), np.array([[0, -1., 0]]), far=False)[0]
        at = np.array([side * 1.40, top - .40, -.02]); R = np.array([.70, .60, .74]) * size
        def on(tilt, round_, grow):                                                     # tilt: 0 straight up, minus toward the neck; round_: minus behind, plus in front
            d = np.stack([side * np.sin(tilt) * np.cos(round_), np.cos(tilt) * np.cos(round_), np.sin(round_)], -1)
            return at + d * R * np.asarray(grow)[..., None]
        bands = [(-.72, .52, 1.10)] + [(.40 + .34 * k, .86 + .34 * k, 1.06 - .045 * k) for k in range(layers - 1)]
        for k, (t0, t1, g) in enumerate(bands):
            a, b = np.linspace(-1.15, 1.15, 17), np.linspace(0, 1, 9); A, B = np.meshgrid(a, b)
            pinch = 1 - .10 * (A / 1.15) ** 2                                            # the bands draw together front and back
            T = (t0 + (t1 - t0) * B) * pinch + (.10 * (A / 1.15) ** 2 if k == 0 else 0)
            p = on(T, A, g + .035 * B * (k > 0) + (.05 * np.exp(-(A / .13) ** 2) if k == 0 else 0))          # a ridge along the dome
            add(name, slot, (p.reshape(-1, 3), grid(9, 17, flip=side < 0), np.stack([B.ravel(), np.full(B.size, .60 - .06 * k)], 1)), line=.9)
            edge = np.concatenate([p[0], p[1:, -1], p[-1, ::-1][1:], p[::-1, 0][1:]])
            add(name, trim if k == 0 else slot, tube(edge, .030 * size, 6, up=(.3, .2, 1), shade=.62), line=.5)
            heads = [on(np.array(t1 - .13), np.array(r), g + .035) for r in (-.8, -.3, .3, .8)] if k else [on(np.array(t0 + .16), np.array(r), g + .01) for r in (-.62, .62)]
            add(name, trim if slot == "leather" else slot, join([ball(h, (.034,) * 3, 5, 8, .75) for h in heads]), line=.4)
        if crest:
            r = np.linspace(-.80, .80, 13); foot = on(np.full(13, -.50), r, np.full(13, 1.11)); rise = .30 * np.cos(r * 1.35)[:, None] * size
            wall = [foot, foot + rise * [side * -.10, .55, 0], foot + rise * [side * .06, 1.0, 0]]
            add(name, slot, (np.concatenate(wall), grid(3, 13, flip=side < 0), np.stack([np.repeat([0, .5, 1], 13), np.full(39, .62)], 1)), line=.9)
            add(name, trim, tube(wall[2], .026, 6, up=(0, .2, 1), shade=.62), line=.5)

    def stud(name, slot, pts, r=.035):
        add(name, slot, join([ball(p, (r, r, r * .7), 5, 8, .7) for p in pts]), line=.4)

    everywhere = lambda p: p[:, 1] * 0 + 1.0
    # plain folk
    shell(neck(5.62, vee=.0), .06, .02, ("accent", .07), "tunic"); shell(neck(5.86), .035, .0, None, "tunic", "under")
    strap("tunic", "leather", (.0, 5.60), (.0, 5.05), .035, .10)
    shell(neck(5.55, vee=.55), .07, .015, ("accent", .06), "vest"); shell(neck(5.92), .03, .015, None, "vest", "under"); collar("vest", "under", 5.98, 6.22, .06, 26, dip=.16)
    shell(neck(5.80), .045, .02, None, "apron", "under"); shell(lambda p: np.minimum(5.25 - p[:, 1], .95 - np.abs(p[:, 0])), .10, 0, ("accent", .05), "apron", "leather"); strap("apron", "leather", (.75, 5.24), (.62, 6.0), .17, .09); strap("apron", "leather", (-.75, 5.24), (-.62, 6.0), .17, .09); wrap("apron", "accent", 5.90, .10, 1, False)
    ragged = lambda p: neck(5.55, 5.92, 6.1, .2)(p) + .09 * np.sin(p[:, 0] * 23) + .05 * np.sin(p[:, 0] * 41 + 1)
    shell(ragged, .05, .025, None, "rags"); shell(lambda p: ragged(p) - .35 - .5 * (p[:, 0] > 0), .085, .02, None, "rags", "under"); wrap("rags", "under", 5.92, .11, 2, True)
    shell(neck(5.50, 5.98, 6.15), .045, .01, ("accent", .08), "dress"); shell(neck(5.68, 6.02, 6.2), .03, 0, None, "dress", "under"); strap("dress", "accent", (.0, 5.46), (.0, 4.4), .11, .09)
    # travellers and fighters
    shell(neck(5.62, vee=.9), .13, .02, ("accent", .06), "coat"); shell(neck(5.90), .05, .01, None, "coat", "under"); collar("coat", "cloth", 5.92, 6.62, .22, 24, dip=.26, lift=.09); collar("coat", "accent", 5.95, 6.55, .15, 28, .01, .26, .02, .45)
    p = strap("coat", "leather", (.95, 5.75), (-.75, 4.3), .15, .17); stud("coat", "steel", [p[9] + [0, 0, .03]], .06)
    shell(neck(5.70), .08, .0, ("accent", .05), "leather", "leather"); shell(neck(5.88), .035, .02, None, "leather", "cloth"); collar("leather", "leather", 5.92, 6.30, .08, 20, dip=.16)
    p = strap("leather", "leather", (-.95, 5.75), (.75, 4.3), .15, .14); stud("leather", "steel", p[2:20:4] + [0, 0, .015], .035); plate("leather", 1, "leather", .94, 3, "steel")
    shell(neck(5.60, vee=.35), .11, .03, ("accent", .11), "robe"); shell(neck(5.88), .05, .015, None, "robe", "under"); shell(lambda p: np.minimum(neck(5.72, 6.0, 6.2)(p), p[:, 1] - 5.12 + .25 * np.abs(p[:, 0])), .20, .0, ("accent", .05), "robe", "accent", .4); collar("robe", "cloth", 5.98, 6.40, .16, 30, dip=.2, lift=.10)
    # armour
    shell(neck(5.86), .06, 0, ("accent", .05), "mail", "steel", .3); shell(neck(5.42, vee=.25), .10, .02, ("accent", .07), "mail", "cloth"); collar("mail", "steel", 5.92, 6.34, .05, 6, dip=.10, shade=.3); plate("mail", 1, size=.98, layers=3)
    p = strap("mail", "leather", (-.95, 5.75), (.75, 4.3), .15, .15)
    shell(neck(5.60), .12, 0, ("accent", .08), "plate", "steel", .43); shell(neck(5.86), .05, 0, None, "plate", "under", .3); collar("plate", "steel", 5.86, 6.42, .10, 8, dip=.10, lift=.09, shade=.55); plate("plate", 1, size=1.10, crest=True); plate("plate", -1, size=1.10, crest=True)
    strap("plate", "accent", (0, 5.5), (0, 4.2), .05, .17)
    # over anything
    def extra(name, start): 
        for q in parts[start:]: q.kind = "extra"
    k = len(parts); wrap("scarf", "accent", 5.94, .125, 2, True); extra("scarf", k)
    k = len(parts); fur("fur", "fur", 5.88); extra("fur", k)
    k = len(parts); shell(lambda p: np.minimum(neck(5.78, 6.05, 6.2)(p), p[:, 1] - 4.55 - .35 * np.cos(p[:, 0] * 2.2)), .20, .03, ("accent", .06), "mantle", "cloth", .4); extra("mantle", k)
    s = c["skull"]
    # headwear, fastened to the head
    def hat(name, slot, piece, **k): parts.append(Part("hat", name, slot, *piece, **k))
    from hair import cap, line
    edge = lambda a: np.interp(np.abs((a + 180) % 360 - 180), [0, 60, 100, 180], [27, 24, 14, -6])
    hat("bandana", "accent", cap(s, .10, edge=edge, shade=.5))
    az = np.linspace(-180, 180, 60); e = s.at(az, edge(az) + 3, .12); hat("bandana", "accent", tube(e, .055, 7, 1.5, shade=.7))
    kn = s.at(172, 2, .14); hat("bandana", "accent", join([ball(kn, (.10, .09, .08), 6, 8, .6)] + [lock(kn + np.array([d, -.75, -.22]) * np.linspace(0, 1, 9)[:, None], np.tile([0, .2, -1.], (9, 1)), .22, .03, .5) for d in (-.10, .28)]), rigid=True)
    face_ = np.linspace(-1, 1, 41); depth = np.linspace(0, 1, 11); rowsp = []
    for d in depth:                             # a hood: an arch round the face, drawn back over the skull
        a = face_ * np.radians(148); r = 1.10 + .16 * np.sin(np.pi * min(1, d * 1.05)); up_ = np.cos(a) * r * (1.02 - .30 * d ** 3) + 7.42 + .05; xx = np.sin(a) * r * .97 * (1 - .55 * d ** 3); zz = .92 - 2.0 * d + .16 * np.cos(a) * (1 - d)
        low_ = np.clip((np.abs(face_) - .78) / .22, 0, 1); rowsp.append(np.stack([xx * (1 - .25 * low_), up_ - .35 * low_ * 0, np.full(41, 0.) + zz], -1))
    hp = np.concatenate(rowsp); hat("hood", "cloth", (hp, grid(11, 41), np.stack([np.repeat(depth, 41), np.full(len(hp), .5)], 1)), line=1.2); hat("hood", "accent", tube(rowsp[0], .05, 7, shade=.6))
    # what wounds leave on a head: a wrapped bandage over the hair, and a patch on its strap
    az = np.linspace(-180, 180, 73); tilt = lambda a: 19 + 5 * np.cos(np.radians(a - 25))
    for turn_, (lo_, hi_) in enumerate([(-7, 5), (-2, 10)]):
        rows_ = np.concatenate([s.at(az, tilt(az + 40 * turn_) + lo_ + (hi_ - lo_) * f, .155 + .012 * turn_ - .03 * abs(f - .5)) for f in np.linspace(0, 1, 5)])
        parts.append(Part("worn", "bandage", "linen", rows_, grid(5, 73), np.stack([np.tile(az / 180, 5), np.repeat([.25, .55, .6, .6, .45], 73)], 1)))
    from face import front
    up, low = c["lids"]; mid = (up.mean(0) + low.mean(0)) / 2; ang = np.linspace(0, 2 * np.pi, 25)[:-1]; disc = []
    for f in (.02, .35, .7, 1.0):
        x_, y_ = abs(mid[0]) + .19 * f * np.cos(ang), mid[1] + .01 + .16 * f * np.sin(ang) * (1 - .15 * np.cos(ang))
        q = front(c, x_, y_); q[:, 2] = np.maximum(q[:, 2], mid[2] - .02) + .05 * (1 - f ** 2) + .025; disc.append(q)
    parts.append(Part("worn", "patch", "leather", np.concatenate(disc), grid(4, 24, loop=True), np.stack([np.zeros(96), np.repeat([.6, .55, .5, .3], 24)], 1), rigid=True))
    a_ = np.linspace(-180, 180, 61); across = np.where(a_ > 20, np.interp(a_, [20, 100, 180], [-8, -10, 4]), np.degrees(np.arctan(-1.25 * np.sin(np.radians(a_ - 26)))) )     # up over the forehead on the side of the good eye
    across = np.where(a_ < -150, np.interp(a_, [-180, -150], [4, across[np.argmin(abs(a_ + 150))]]), across)
    parts.append(Part("worn", "patch", "leather", *ribbon(s.at(a_, across, .045), unit(s.at(a_, across, .045) - s.at(a_, across, -.4)), .022), line=.6))
    return parts


def finer(p, t, n):
    """Every triangle in four, so cuts and folds come out round."""
    p, n, seen, out = list(p), list(n), {}, []
    def half(a, b):
        k = (min(a, b), max(a, b))
        if k not in seen: seen[k] = len(p); p.append((p[a] + p[b]) / 2); n.append(unit(n[a] + n[b]))
        return seen[k]
    for a, b, c in t:
        x, y, z = half(a, b), half(b, c), half(c, a); out += [[a, x, z], [x, b, y], [z, y, c], [x, y, z]]
    return np.array(p), np.array(out), np.array(n)


def chain(e):
    """Edges into runs of points."""
    nxt = {}
    for a, b in e: nxt.setdefault(a, []).append(b); nxt.setdefault(b, []).append(a)
    left, out = set(nxt), []
    while left:
        a = next((i for i in left if len(nxt[i]) == 1), next(iter(left))); run = [a]; left.discard(a)
        while True:
            n = [b for b in nxt[run[-1]] if b in left]
            if not n: break
            run.append(n[0]); left.discard(n[0])
        if len(run) > 2 and run[0] in nxt[run[-1]]: run.append(run[0])
        out.append(np.array(run))
    return out
