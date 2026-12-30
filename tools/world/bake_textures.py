#!/usr/bin/env python3
"""Turns the CC0 photographs listed in docs/licenses.md into the two texture arrays of the world.

    python3 tools/world/bake_textures.py <folder with <asset>_Diffuse.jpg, _nor_gl.jpg, _arm.jpg, _Displacement.jpg>

world_color.png  rgb = surface, evened out to one average brightness so that a preset's tint IS the colour; a = height
world_shape.png  rg = normal, b = roughness, a = occlusion
Both are sheets of 8 x 5 pictures of 512; Godot reads them as texture arrays. The order is LAYERS, which render/world/Surfaces.gd repeats.
"""
import sys, os
from multiprocessing import Pool
import numpy as np
from PIL import Image, ImageDraw, ImageFilter

N, W, H = 512, 8, 5
OUT = os.path.join(os.path.dirname(__file__), "../../assets/world")
# name: source, how much of its own colour it keeps, contrast, how strongly hollows darken and edges catch light, median
LAYERS = [
    ("ashlar", "medieval_blocks_03", .55, 1.15, .9, 5), ("masonry", "castle_brick_broken_06", .10, 1.0, 1.0, 5), ("cobble", "cobblestone_floor_08", .8, 1.0, 1.0, 5), ("flag", "pavement_02", .30, 1.0, .9, 5),
    ("mossy", "mossy_rock", .9, 1.0, .8, 5), ("rock", "rock_face_03", .45, 1.2, 1.1, 5), ("cracked", "rock_boulder_cracked", .4, 1.1, 1.0, 3), ("blocks", "marble_01", .5, 1.0, .5, 3),
    ("brick", "castle_brick_07", .75, 1.0, 1.0, 3), ("brick_fine", "medieval_red_brick", .6, 1.0, 1.0, 3), ("plaster", "plastered_wall_02", .6, 1.6, .9, 3), ("plaster_worn", "damaged_plaster", .9, 1.0, .9, 5),
    ("beam", "rough_wood", .6, 1.2, .8, 3), ("planks", "weathered_planks", .7, 1.3, .9, 3), ("boards", "beam_wall_01", .5, 1.0, .9, 3), ("polished", "wood_table_worn", .7, 1.1, .2, 3),
    ("painted", "blue_painted_planks", .15, .9, .9, 3), ("bark", "bark_brown_02", .7, 1.0, 1.0, 3), ("nailed", "medieval_wood", .5, 1.1, 1.0, 3), ("metal", None, 0, 1, 0, 0),
    ("rust", "rusty_metal_02", 1.0, .8, .4, 5), ("tile", "roof_tiles_14", .55, .9, 1.1, 3), ("slate", "roof_slates_02", .4, 1.1, 1.1, 3), ("thatch", "thatch_roof_angled", .4, 1.3, 1.2, 3),
    ("grass", "rocky_terrain_02", .55, 1.3, .8, 3), ("meadow", "forrest_ground_01", .8, .9, .7, 3), ("dirt", "dirt_floor", .5, 1.1, .8, 5), ("mud", "brown_mud_03", .5, .9, 1.0, 5),
    ("gravel", "gravelly_sand", .5, 1.4, .8, 3), ("sand", "sand_01", .5, .9, .6, 3), ("snow", "snow_02", .3, .5, .5, 5), ("leaves", "brown_mud_leaves_01", .9, .9, .8, 3),
    ("hessian", "hessian_230", .5, .9, .6, 0), ("linen", "rough_linen", .1, 1.4, .7, 0), ("leather", "brown_leather", .5, 1.4, .8, 3), ("window", None, 0, 1, 0, 0),
    ("books", None, 0, 1, 0, 0), ("banner", None, 0, 1, 0, 0), ("rune", None, 0, 1, 0, 0), ("crystal", None, 0, 1, 0, 0),
]


def to_lin(c): return np.where(c <= .04045, c / 12.92, ((c + .055) / 1.055) ** 2.4)
def to_srgb(c): c = np.clip(c, 0, 1); return np.where(c <= .0031308, c * 12.92, 1.055 * c ** (1 / 2.4) - .055)


def soft(a, r):
    """Blur that wraps round, by Fourier."""
    f = np.fft.fftfreq(a.shape[0])[:, None] ** 2 + np.fft.fftfreq(a.shape[1])[None] ** 2
    g = np.exp(-2 * (np.pi * r) ** 2 * f)
    if a.ndim == 2: return np.real(np.fft.ifft2(np.fft.fft2(a) * g))
    return np.stack([soft(a[..., i], r) for i in range(a.shape[2])], -1)


def noise(seed, r, n=N):
    a = soft(np.random.default_rng(seed).standard_normal((n, n)), r); return (a - a.mean()) / a.std()


def shape_of(h, k):
    """Normal (OpenGL, y up) from a height picture that wraps."""
    dx = (np.roll(h, -1, 1) - np.roll(h, 1, 1)) * k; dy = (np.roll(h, -1, 0) - np.roll(h, 1, 0)) * k
    n = np.stack([-dx, dy, np.ones_like(h)], -1); return n / np.linalg.norm(n, axis=-1, keepdims=True)


def load(src, name, what, mode, med=0):
    im = Image.open(f"{src}/{name}_{what}.jpg").convert(mode)
    if med: im = im.filter(ImageFilter.MedianFilter(med))
    return np.asarray(im.resize((N, N), Image.LANCZOS), np.float32) / 255


def photo(src, name, chroma, contrast, relief, med):
    c = to_lin(load(src, name, "Diffuse", "RGB", med)); arm = load(src, name, "arm", "RGB"); h = load(src, name, "Displacement", "L"); n = load(src, name, "nor_gl", "RGB") * 2 - 1
    lum = c @ np.array([.3, .59, .11]) + 1e-3
    tone = c / lum[..., None]; mean = tone.mean((0, 1)); tone = 1 + (tone / mean - 1) * 1.0 * chroma            # hue differences inside the surface stay, its average goes
    broad = soft(lum, 60); lum = lum / broad ** .8                                                                # what gives tiling away
    lum = (lum / lum.mean()) ** contrast
    edge = h - soft(h, 5); edge /= edge.std() + 1e-4                                                              # stylised: hollows fall away, rims catch light
    lum *= np.clip(1 + .13 * relief * np.clip(edge, -3, 2), .35, 1.6) * (1 - .5 * relief * (1 - arm[..., 0]))
    lum = np.clip(lum / lum.mean(), .08, 3.2)
    out = lum[..., None] * tone; out /= (out @ np.array([.3, .59, .11])).mean()
    h = (h - h.min()) / (np.ptp(h) + 1e-4)
    return out * .25, h, n, arm[..., 1], arm[..., 0]


def drawn(name):
    y, x = np.mgrid[0:N, 0:N] / N; one = np.ones((N, N)); rough = one * .5; k = 6.
    if name == "metal":                                          # beaten by hand: overlapping dents, fine scratches
        rng = np.random.default_rng(3); h = np.zeros((N, N)); p = rng.random((420, 2)); d = np.full((N, N), 9.)
        for q in p:
            e = np.hypot((x - q[0] + .5) % 1 - .5, (y - q[1] + .5) % 1 - .5); d = np.minimum(d, e)
        h = d / d.max(); s = noise(5, .6) * .03 + noise(6, 14) * .12; c = one * .25 * (1 + .25 * (h - h.mean()) + s); rough = .38 + .10 * noise(7, 18) * .5 + .1 * h
        return np.repeat(c[..., None], 3, -1), h, shape_of(h, 2.4), np.clip(rough, .15, .8), one
    if name == "crystal":
        rng = np.random.default_rng(8); p = rng.random((26, 2)); g = rng.standard_normal((26, 2)); best = np.full((N, N), 9.); h = np.zeros((N, N))
        for q, v in zip(p, g):
            dx = (x - q[0] + .5) % 1 - .5; dy = (y - q[1] + .5) % 1 - .5; e = np.abs(dx) + np.abs(dy) * .45; m = e < best; h = np.where(m, dx * v[0] + dy * v[1], h); best = np.minimum(best, e)
        c = .25 * (1 + 1.6 * h); return np.repeat(np.clip(c, .05, 1)[..., None], 3, -1), .5 + h, shape_of(h, 6), one * .12, one
    im = Image.new("RGB", (N, N)); d = ImageDraw.Draw(im); hi = Image.new("L", (N, N), 128); dh = ImageDraw.Draw(hi); glow = None
    if name == "window":                                         # leaded diamond panes in a wooden cross
        d.rectangle([0, 0, N, N], fill=(150, 170, 165)); rng = np.random.default_rng(1); s = 64
        for i in range(-1, N // s + 2):
            for j in range(-1, 2 * N // s + 2):
                cx, cy = i * s + (j % 2) * s // 2, j * s // 2; v = int(rng.integers(-28, 28)); d.polygon([(cx, cy - s // 2), (cx + s // 2, cy), (cx, cy + s // 2), (cx - s // 2, cy)], fill=(160 + v, 182 + v, 172 + v // 2), outline=(34, 32, 34), width=4)
        for r in ([0, 0, N, 26], [0, N - 26, N, N], [0, 0, 26, N], [N - 26, 0, N, N], [N // 2 - 13, 0, N // 2 + 13, N], [0, N // 2 - 13, N, N // 2 + 13]): d.rectangle(r, fill=(92, 62, 40)); dh.rectangle(r, fill=230)
        rough = np.where(np.asarray(hi) > 200, .8, .15)
    elif name == "books":
        rng = np.random.default_rng(2); cols = [(134, 52, 42), (48, 82, 108), (74, 98, 58), (164, 122, 58), (92, 58, 92), (188, 172, 140), (56, 50, 56)]
        for r in range(4):
            y0 = r * 128; d.rectangle([0, y0, N, y0 + 128], fill=(24, 17, 14)); xx = 0
            while xx < N:
                w = int(rng.integers(16, 36)); t = y0 + int(rng.integers(12, 46)); c = cols[int(rng.integers(0, 7))]; d.rectangle([xx, t, xx + w - 3, y0 + 116], fill=c); dh.rectangle([xx + 3, t, xx + w - 6, y0 + 116], fill=210)
                for q in (12, 60): d.rectangle([xx + 2, t + q, xx + w - 5, t + q + 4], fill=(214, 180, 96))
                xx += w
            d.rectangle([0, y0 + 116, N, y0 + 128], fill=(104, 70, 44)); dh.rectangle([0, y0 + 116, N, y0 + 128], fill=255)
    elif name == "banner":                                       # white field that the preset dyes, a pale border and a sign of our own: a door under a rising path
        d.rectangle([0, 0, N, N], fill=(150, 150, 150)); gold = (255, 240, 200)
        for m in (26, 44): d.rectangle([m, m - 20, N - m, N - m], outline=gold, width=7)
        d.ellipse([146, 126, 366, 346], outline=gold, width=16); d.polygon([(256, 160), (312, 236), (312, 300), (200, 300), (200, 236)], fill=gold); d.rectangle([240, 246, 272, 300], fill=(120, 120, 120)); d.polygon([(256, 372), (300, 420), (256, 468), (212, 420)], fill=gold)
    elif name == "rune":
        d.rectangle([0, 0, N, N], fill=(8, 8, 8)); w = (255, 255, 255)
        for r, t in ((214, 9), (186, 4), (104, 7)): d.ellipse([256 - r, 256 - r, 256 + r, 256 + r], outline=w, width=t)
        for i in range(12):
            a = i * np.pi / 6; u = np.array([np.cos(a), np.sin(a)]); v = np.array([-u[1], u[0]]); m = 256 + u * 146
            f = lambda p, q: tuple(m + u * p + v * q)
            for s in ([(-24, 0), (24, 0)], [(24, 0), (6, 16 if i % 2 else -16)], [(-4, 0), (-20, 14 if i % 3 else -14)]): d.line([f(*s[0]), f(*s[1])], fill=w, width=7)
        for i in range(3):
            a = i * 2 * np.pi / 3 - np.pi / 2; b = a + 2 * np.pi / 3; d.line([(256 + 104 * np.cos(a), 256 + 104 * np.sin(a)), (256 + 104 * np.cos(b), 256 + 104 * np.sin(b))], fill=w, width=7)
        c = np.asarray(im, np.float32) / 255; return to_lin(c), c[..., 0], np.dstack([one * 0, one * 0, one]), one * .5, one
    c = to_lin(np.asarray(im.filter(ImageFilter.GaussianBlur(.8)), np.float32) / 255); h = np.asarray(hi.filter(ImageFilter.GaussianBlur(2)), np.float32) / 255
    if name == "banner":
        weave = 1 + .10 * noise(9, .8) * .5 + .05 * noise(10, 20); c = c * weave[..., None]; rough = one * .92; h = h + .02 * noise(9, .8)
    return c, h, shape_of(h, k), rough, one


def one(job):
    src, (name, pic, *how) = job
    c, h, n, r, ao = photo(src, pic, *how) if pic else drawn(name)
    b = lambda a: np.clip(np.asarray(a) * 255 + .5, 0, 255).astype(np.uint8)
    return np.dstack([b(to_srgb(c)), b(h)]), np.dstack([b(n[..., 0] * .5 + .5), b(n[..., 1] * .5 + .5), b(r), b(ao)])


def main(src):
    assert len(LAYERS) == W * H
    col = Image.new("RGBA", (W * N, H * N)); shp = Image.new("RGBA", (W * N, H * N))
    with Pool(6) as pool:
        for i, (c, s) in enumerate(pool.map(one, [(src, l) for l in LAYERS])):
            col.paste(Image.fromarray(c), (i % W * N, i // W * N)); shp.paste(Image.fromarray(s), (i % W * N, i // W * N))
    os.makedirs(OUT, exist_ok=True); col.save(f"{OUT}/world_color.png"); shp.save(f"{OUT}/world_shape.png")


if __name__ == "__main__":
    main(sys.argv[1])
