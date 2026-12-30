"""Stands in for skia-python where it is not installed. Only what flat painting needs (Pen.flat: hard edges, plain colours), drawn with
cairo. Blur, gradients and blend modes are ignored, so title.py still needs the real thing. bake.py finds this folder by itself."""
import bisect, math
import cairo
import numpy as np

kRGBA_8888_ColorType = 'rgba'; kNormal_BlurStyle = 0; kPNG = 'png'; ColorTRANSPARENT = None


class Color4f:
    def __init__(s, r, g, b, a=1.0):
        s.v = (r, g, b, a)

    def toColor(s):
        return s


class Point:
    def __init__(s, x, y):
        s.p = (x, y)

    def x(s):
        return s.p[0]

    def y(s):
        return s.p[1]


class PathFillType:
    kWinding = 0


class PathOp:
    kDifference_PathOp = 0


class ClipOp:
    kDifference = 0


class BlendMode:
    kPlus = 'plus'; kClear = 'clear'


class MaskFilter:
    MakeBlur = staticmethod(lambda *a: None)


class GradientShader:
    MakeLinear = staticmethod(lambda *a: None); MakeRadial = staticmethod(lambda *a: None)


class Path:
    def __init__(s, other=None):
        s.ops = list(other.ops) if other else []; s.minus = other.minus if other else None

    def moveTo(s, x, y):
        s.ops.append(('M', x, y))

    def lineTo(s, x, y):
        s.ops.append(('L', x, y))

    def cubicTo(s, *a):
        s.ops.append(('C', *a))

    def close(s):
        s.ops.append(('Z',))

    def addPoly(s, pts, closed):
        for i, p in enumerate(pts):
            s.ops.append(('L' if i else 'M', *p.p))
        if closed:
            s.ops.append(('Z',))

    def addCircle(s, x, y, r):
        k = r * .5523
        s.ops += [('M', x + r, y), ('C', x + r, y + k, x + k, y + r, x, y + r), ('C', x - k, y + r, x - r, y + k, x - r, y),
                  ('C', x - r, y - k, x - k, y - r, x, y - r), ('C', x + k, y - r, x + r, y - k, x + r, y), ('Z',)]

    def setFillType(s, t):
        pass

    def offset(s, dx, dy):
        s.ops = [(o[0], *(v + (dy if i % 2 else dx) for i, v in enumerate(o[1:]))) for o in s.ops]

    def trace(s, c):
        for o in s.ops:
            {'M': c.move_to, 'L': c.line_to, 'C': c.curve_to, 'Z': c.close_path}[o[0]](*o[1:])

    def flat(s, n=14):
        """The first outline as a list of points."""
        t = np.linspace(0, 1, n + 1)[1:, None]; out = []
        for o in s.ops:
            if o[0] == 'M':
                if out:
                    break
                out.append(np.array([o[1:]], float))
            elif o[0] == 'L':
                out.append(np.array([o[1:]], float))
            elif o[0] == 'C':
                a, b, c, d = out[-1][-1], *np.array(o[1:], float).reshape(3, 2)
                out.append(a * (1 - t) ** 3 + b * 3 * t * (1 - t) ** 2 + c * 3 * t * t * (1 - t) + d * t ** 3)
            else:
                out.append(out[0][:1]); break
        return np.concatenate(out)


def Op(a, b, kind):
    q = Path(a); q.minus = b
    return q


class PathMeasure:
    def __init__(s, path, closed):
        p = path.flat(); d = np.hypot(*np.diff(p, axis=0).T); keep = np.concatenate([[True], d > 1e-6])
        s.p = p[keep]; s.d = np.diff(s.p, axis=0); s.l = np.hypot(*s.d.T); s.at = np.concatenate([[0], np.cumsum(s.l)]).tolist()

    def getLength(s):
        return s.at[-1]

    def getPosTan(s, t):
        if not len(s.l):
            return None
        i = min(max(bisect.bisect_right(s.at, t) - 1, 0), len(s.l) - 1); u = s.d[i] / s.l[i]; q = s.p[i] + u * (t - s.at[i])
        return Point(float(q[0]), float(q[1])), Point(float(u[0]), float(u[1]))


class Paint:
    kStroke_Style = 1; kRound_Cap = 1; kRound_Join = 1

    def __init__(s, AntiAlias=False, Color4f=None, **k):
        s.col = Color4f; s.k = k; s.mode = k.get('BlendMode')

    def setShader(s, x): pass
    def setMaskFilter(s, x): pass
    def setBlendMode(s, m): s.mode = m

    def getFillPath(s, line, out):
        p = line.flat(); r = s.k.get('StrokeWidth', 1) / 2
        for a, b in zip(p, p[1:]):
            v = b - a; v = v / max(math.hypot(*v), 1e-6) * r; n = (v[1], -v[0])
            out.addPoly([Point(a[0] + n[0], a[1] + n[1]), Point(a[0] - n[0], a[1] - n[1]), Point(b[0] - n[0], b[1] - n[1]), Point(b[0] + n[0], b[1] + n[1])], True)
        for a in p:
            out.addCircle(float(a[0]), float(a[1]), r)


class Canvas:
    def __init__(s, c):
        s.c = c

    def save(s): s.c.save()
    def restore(s): s.c.restore()
    def translate(s, x, y): s.c.translate(x, y)
    def rotate(s, a): s.c.rotate(math.radians(a))
    def scale(s, x, y): s.c.scale(x, y)
    def clear(s, col): pass

    def without(s, path):
        """Clips to everything that is not inside path."""
        big = 1e5; m = s.c.get_matrix(); area = 0.0; p = path.flat(3); area = float(np.sum(p[:, 0] * np.roll(p[:, 1], -1) - np.roll(p[:, 0], -1) * p[:, 1]))
        s.c.new_path(); s.c.set_fill_rule(cairo.FILL_RULE_EVEN_ODD); s.c.rectangle(-big, -big, 2 * big, 2 * big); path.trace(s.c); s.c.clip(); s.c.set_fill_rule(cairo.FILL_RULE_WINDING)

    def clipPath(s, path, *a, **k):
        if ClipOp.kDifference in [v for v in a if v is not True and v is not False]:
            s.without(path); return
        s.c.new_path(); path.trace(s.c); s.c.clip()

    def drawPath(s, path, paint):
        r, g, b, a = paint.col.v
        if a < .5:
            return
        s.c.save()
        if path.minus is not None:
            s.without(path.minus)
        s.c.new_path(); path.trace(s.c); s.c.set_operator(cairo.OPERATOR_CLEAR if paint.mode == 'clear' else cairo.OPERATOR_OVER); s.c.set_source_rgb(r, g, b); s.c.fill(); s.c.restore()


class Surface:
    def __init__(s, w, h):
        s.im = cairo.ImageSurface(cairo.FORMAT_ARGB32, w, h); s.ctx = cairo.Context(s.im); s.ctx.set_antialias(cairo.ANTIALIAS_NONE); s.ctx.set_tolerance(.3)

    def getCanvas(s):
        return Canvas(s.ctx)

    def makeImageSnapshot(s):
        s.im.flush(); return s

    def toarray(s, colorType=None):
        a = np.ndarray((s.im.get_height(), s.im.get_width(), 4), np.uint8, s.im.get_data(), strides=(s.im.get_stride(), 4, 1))
        return a[..., [2, 1, 0, 3]]
