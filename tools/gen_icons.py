#!/usr/bin/env python3
"""12x12 interface icons, drawn as text so they are easy to edit. Needs numpy + Pillow.
    python3 tools/gen_icons.py
"""
import json
from pathlib import Path
import numpy as np
from PIL import Image

OUT = Path(__file__).resolve().parent.parent / "assets"
PAL = {".": None, "k": "0e1218", "w": "e8edf4", "g": "93a1b3", "d": "55637a", "y": "fbbf24", "o": "c98a1c", "c": "38bdf8", "b": "1f7fae",
       "e": "34d399", "f": "1e8c66", "r": "f43f5e", "s": "a3243c", "v": "a78bfa", "u": "6d54c4", "n": "a87346", "m": "6f4a2c", "t": "e3c08c"}
ICONS = {
    "gold": ["............", "...yyyyyy...", "..yyooooyy..", ".yyoyyyyoyy.", ".yoyyooyyoy.", ".yoyyoyyyoy.", ".yoyyyoyyoy.", ".yoyyooyyoy.", ".yyoyyyyoyy.", "..yyooooyy..", "...yyyyyy...", "............"],
    "gem": ["............", "............", "..yyyyyyyy..", ".ywyyoyyooy.", "yywyyyyyoooo", ".yyyyyyyooo.", "..yyyyyyoo..", "...yyyyoo...", "....yyoo....", ".....yo.....", "............", "............"],
    "ration": ["............", "............", "....tttt....", "..tttttttt..", ".tnttnttntt.", ".tttttttttn.", ".nttttttttn.", ".nnttttttnn.", "..nnnnnnnn..", "...mmmmmm...", "............", "............"],
    "scrap": ["............", "......gg....", ".....gwwg...", "....gwwg....", "...gwwg.gg..", "..ggwg.gwg..", ".gwgg.gwg...", ".gwwggwg....", "..gwwwg.....", "...ggg......", "............", "............"],
    "stone": ["............", ".....cc.....", "....ccbb....", "...ccccbb...", "...cwccbb...", "..ccwcccbb..", "..ccwcccbb..", "..cccccbbb..", "...ccccbb...", "....ccbb....", ".....bb.....", "............"],
    "bed": ["............", "............", ".n..........", ".n..........", ".nwwgggggg..", ".nwwggggggn.", ".nnnnnnnnnn.", ".n........n.", ".n........n.", "............", "............", "............"],
    "star": [".....yy.....", ".....yy.....", "....yyyy....", "....yyyy....", "yyyyyyyyyyyy", ".yyyyyyyyyo.", "..yyyyyyoo..", "..yyyyyyoo..", ".yyyyyyyooo.", ".yyyo..yooo.", ".yo......oo.", "............"],
    "star_off": [".....dd.....", ".....dd.....", "....d..d....", "....d..d....", "ddddd..ddddd", ".d........d.", "..d......d..", "..d......d..", ".d...dd...d.", ".d.dd..dd.d.", ".dd......dd.", "............"],
    "tower": ["..g.gg.g....", "..gggggg....", "..gwwggd....", "...gwgd.....", "...gkkd.....", "...gkkd.....", "...gwgd.....", "...gwgd.....", "..gwwggd....", "..gwkkgd....", ".gwwkkggd...", ".gggkkddd..."],
    "skull": ["............", "...wwwwww...", "..wwwwwwwg..", "..wwwwwwwg..", "..wkkwwkkg..", "..wkkwwkkg..", "..wwwkkwwg..", "...wwwwwg...", "...wkwkwg...", "...wkwkwg...", "............", "............"],
    "flare": ["............", ".....y......", ".....yy.....", "...y.yy.y...", "...yyyyyy...", "..yyywwyyy..", "..yyywwyyy..", "...yywwyy...", "....yooy....", ".....oo.....", ".....oo.....", "............"],
    "portal": ["............", "....eeee....", "...eeffee...", "..eef..fee..", "..ef....fe..", "..ef.ww.fe..", "..ef.ww.fe..", "..ef....fe..", "..eef..fee..", "...eeffee...", "....eeee....", "............"],
    "arrow": ["............", ".......cc...", ".......ccc..", "...ccccccccc", "..cccccccccc", ".ccc...ccc..", ".cc....cc...", ".cc.........", ".cc.........", "............", "............", "............"],
    "eye": ["............", "............", "....cccc....", "..cccccccc..", ".ccwwbbwwcc.", "ccwwbkkbwwcc", "ccwwbkkbwwcc", ".ccwwbbwwcc.", "..cccccccc..", "....cccc....", "............", "............"],
    "book": ["............", "..gggggggg..", "..gwwwwwwd..", "..gwggggwd..", "..gwwwwwwd..", "..gwgggwwd..", "..gwwwwwwd..", "..gwggggwd..", "..gwwwwwwd..", "..dddddddd..", "............", "............"],
    "moon": ["............", "....www.....", "...ww.......", "..www.......", "..www.......", "..www.......", "..wwww....w.", "...wwwwwww..", "...wwwwwww..", ".....www....", "............", "............"],
    "hammer": ["............", "...gggggg...", "..gwwwwwgg..", "..gwwwwwggd.", "...gggnggdd.", "......nm....", "......nm....", "......nm....", "......nm....", "......nm....", "......nm....", "............"],
    "crown": ["............", "............", ".y...yy...y.", ".yy..yy..yy.", ".yyyyyyyyyy.", ".yywyyyywyo.", ".yyyyyyyyyo.", ".yyyyyyyyoo.", ".oooooooooo.", "............", "............", "............"],
    "lock": ["............", "....gggg....", "...g....g...", "...g....g...", "..gggggggg..", "..gwwwwwgg..", "..gwwkkwgg..", "..gwwkkwgg..", "..gwwwwwgg..", "..gggggggg..", "............", "............"],
    "heart": ["............", "............", "..rrr..rrs..", ".rrwrrrrrss.", ".rwrrrrrrss.", ".rrrrrrrrss.", "..rrrrrrss..", "...rrrrss...", "....rrss....", ".....rs.....", "............", "............"],
}

if __name__ == "__main__":
    n = len(ICONS)
    img = np.zeros((12, 12 * n, 4), np.uint8)
    for i, (name, rows) in enumerate(ICONS.items()):
        assert len(rows) == 12 and all(len(r) == 12 for r in rows), (name, [len(r) for r in rows])
        for y, r in enumerate(rows):
            for x, ch in enumerate(r):
                if PAL[ch]:
                    img[y, i * 12 + x] = [int(PAL[ch][k:k + 2], 16) for k in (0, 2, 4)] + [255]
    Image.fromarray(img).save(OUT / "icons.png")
    json.dump({name: i for i, name in enumerate(ICONS)}, open(OUT / "icons.json", "w"))
    print(n, "icons")
