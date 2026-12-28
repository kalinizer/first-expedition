"""Goblin faces in the anime style. Fine pixels, like anime.py."""
from rig import CX
from anime import AHead, KEY

GOB_NEAR = {"open": ["KK..........", ".KKKK.......", "..KGGKKKK...", "..KgGGKGGKK.", "...gGGKGGgK.", "...lgGKGg...", "....lggl....", "............"],
            "shut": ["............", "............", "KK..........", ".KKKKK......", "...KKKKKK...", "............", "............", "............"]}
GOB_FAR = {"open": ["......KK", "...KKKK.", ".KKGGGK.", "KGGKGGK.", ".gGKGg..", "..gKgl..", "...ll...", "........"],
           "shut": ["........", "........", "......KK", "...KKKK.", ".KKKK...", "........", "........", "........"]}
KEY.update({"G": "G2", "g": "G1", "l": "G3", "S": "S3", "T": "T4"})


def goblin_head(kind):
    drop = {"plain": 9.0, "cap": 8.0, "skull": 8.0, "raider": 5.0}[kind]

    def draw(c, p, back):
        h = AHead(c, p, back)
        h.x = round((CX + p["lean"] * 1.1 + p["hx"] + (1.4 if not back else 0.4)) * 2) / 2
        h.y = round((23.5 + p["bob"] + p["hy"] + drop) * 2) / 2
        f = p["sway"] * 1.4
        # ears first: long blades with a notch and a ring
        for s, tone, inside in ((-1, "S2", "S0"), (1, "S1", "S0")):
            if back:
                tone = "S1" if s > 0 else "S2"
            tip = (s * 34.0, -16.0 - f * s)
            c.blob([(s * 11, -7), (s * 20, -13), tip, (s * 25, -3), (s * 21, 0), (s * 11, 6)], tone, edge="K")
            if not back:
                c.poly([(s * 13, -3), (s * 21, -9), (s * 29, -12.6 - f * s), (s * 22, -3), (s * 13, 3)], inside, only="S")
        h.stamp(-24, -1, [".TT.", "T..T", "T..T", ".TT."])
        if back:
            c.blob([(-15, -2), (-12, -13), (0, -17), (13, -12), (16, -2), (11, 9), (0, 13), (-11, 9)], "S2", edge="K")
            c.poly([(-14, -2), (-10, -12), (0, -16), (-2, -10), (-9, -3), (-11, 5)], "S3", only="S")
            c.poly([(4, -16), (18, -8), (16, 8), (4, 14), (9, 2)], "S1", only="S")
        else:
            c.blob([(-15, -3), (-12, -13), (0, -17), (12, -13), (16.6, -3), (15.6, 5), (9, 11.6), (3, 13.6), (-6, 11), (-13, 5)], "S3", edge="K")
            c.poly([(-15, 2), (-9, 4), (-3, 9), (8, 10), (17, 5), (9, 14), (-6, 13), (-15, 6)], "S2", only="S")
            c.poly([(-15, -18), (18, -18), (17, -8), (6, -7), (-4, -8), (-15, -4)], "S2", only="S")
            c.poly([(-2, -17), (9, -15), (11, -11), (3, -10), (-2, -12)], "S3", only="S")
            shut = p["blink"]
            h.stamp(-8, -6, GOB_NEAR["shut" if shut else "open"])
            h.stamp(7, -6, GOB_FAR["shut" if shut else "open"])
            h.stamp(3, 1, ["..S.", ".SSb", "bbbb"])
            if p["mouth"]:
                h.stamp(-5, 5, ["KKKKKKKKKKKKKKK", "KwKKwKKwKKwKKwK", ".KrKKrrrrKrrKK.", ".KKrrrrrrrrKwK.", "..KwKKwKKwKKK..", "...KKKKKKKK...."])
            else:
                h.stamp(-6, 6, ["K..............K", ".KKKKKKKKKKKKKK.", "..KwKKwKKwKKwK..", "...w..KKKK..w...", "................"])
        if kind == "plain":
            for a, t in ((-6, (-14 - f, -26)), (0, (-4 - f, -31)), (6, (7 - f, -26))):
                h.spike((a - 3.4, -14.6), (a + 3.4, -15), t, "K1", 1.6)
            c.blob([(-5, -14), (5, -14.6), (4, -18.6), (-4, -18)], "X1", edge="K")
    return draw
