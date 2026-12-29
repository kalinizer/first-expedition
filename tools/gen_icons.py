#!/usr/bin/env python3
"""Interface icons. The small ones are 12x12, drawn as text so they are easy to edit, and stored twice as large.
Weapons are shown large beside people, so they are drawn on 24x24 with shapes (FINE). Needs numpy + Pillow.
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
    # Stage 1: the second row of systems
    "fire": ["............", "......r.....", ".....rr.....", "....rrr.r...", "...rrrr.rr..", "..rrryrrrr..", "..rryyyrrrr.", "..rryyyyrrr.", "..rryywyyrr.", "...ryywyrr..", "....yyyyr...", "............"],
    "water": ["............", ".....cc.....", ".....cc.....", "....cccc....", "....cccc....", "...cwccbb...", "..ccwcccbb..", "..cwcccbbb..", "..ccccbbbb..", "...cbbbbb...", "....bbbb....", "............"],
    "wind": ["............", "......eee...", ".....e...e..", ".........e..", ".eeeeeeee...", "............", ".eeeeeeeeee.", "...........e", "........e..e", ".ffffff..ee.", "......f.....", "....ff......"],
    "potion_blue": ["............", "....nnnn....", ".....ww.....", ".....ww.....", "....w..w....", "...w....w...", "..wccccccw..", "..wccwccbw..", "..wcwccbbw..", "..wccccbbw..", "...wwwwww...", "............"],
    "potion_red": ["............", "....nnnn....", ".....ww.....", "....w..w....", "....wrrw....", "....wrrw....", "....wrsw....", "....wrsw....", "....wrsw....", "....wrsw....", ".....ww.....", "............"],
    "barricade": ["............", ".t...tt...t.", ".nt..nn..tn.", "..nt.nn.tn..", "nnnnnnnnnnnn", "mmmmmmmmmmmm", "...nt.tn....", "....ntn.....", "nnnnnnnnnnnn", "mmmmmmmmmmmm", ".n...nn...n.", "............"],
    "gift": ["............", "...yy..yy...", "..y..yy..y..", "...yyyyyy...", ".rrrryyrrrr.", ".rrrryyrrrs.", ".ssssoossss.", "..rrryyrrs..", "..rrryyrrs..", "..rrryyrrs..", "..ssssssss..", "............"],
    "shovel": ["............", ".........nn.", "........nnn.", ".......nmn..", "......nm....", ".....nm.....", "..g.nm......", ".gwgm.......", ".gwwgg......", ".gwwwg......", ".ggggg......", "............"],
    "rank": ["............", "............", ".....yy.....", "....yyyy....", "....yoyo....", ".gggyyyy....", ".gwwggggddd.", ".gwwwwwwggd.", ".gwwwwwwggd.", ".gwwwwwwggd.", ".gggggggddd.", "............"],
    "duel": ["............", ".ww......ww.", ".www....www.", "..www..www..", "...wwwwww...", "....wwww....", "....wwww....", ".o.wwwwww.o.", "..owg..gwo..", "..no....on..", ".nn.o..o.nn.", "............"],
    "home": ["............", ".....gg.....", "....gggg....", "...gggggg...", "..gggggggg..", ".gggggggggg.", "..wwwwwwwd..", "..wnnwbbwd..", "..wnnwbbwd..", "..wnnwwwwd..", "..wnnwwwwd..", "............"],
    "anvil": ["............", "............", "............", ".gwwwwwwwww.", "..ggwwwwwgg.", "....gggggd..", ".....ggd....", ".....ggd....", "....ggggd...", "...gggggdd..", "...dddddddd.", "............"],
    "planet": ["............", "....vvvv....", "...vvwvvu...", "..vvwvvvuu..", "..vvvvvvuu.w", "..vvvvvuuww.", ".wwvvvuwwu..", "ww.wwwwuuu..", "..vvvvuuuu..", "...vuuuuu...", "....uuuu....", "............"],
    "sword": ["............", ".........ww.", "........wwg.", ".......wwg..", "......wwg...", ".....wwg....", "....wwg.....", ".o.wwg......", ".oowg.......", "..oo........", ".n.oo.......", "............"],
    "spear": ["............", ".........ww.", "........www.", ".......wwg..", "........g...", ".......n....", "......n.....", ".....n......", "....n.......", "...n........", "..n.........", "............"],
    "axe": ["............", "....ww.nn...", "...wwwwnn...", "..wwwggn....", "..wwgggn....", "...wg.nn....", "......n.....", ".....nn.....", ".....n......", "....nn......", "....n.......", "............"],
    "bow": ["............", "....nnn.....", "...g..nn....", "..g....nn...", ".g......n...", ".g......n...", ".g......n...", ".g......n...", "..g....nn...", "...g..nn....", "....nnn.....", "............"],
    "staff": ["............", ".......yy...", "......ywwy..", "......ywwy..", ".......yy...", "......nn....", "......n.....", ".....nn.....", "....nn......", "...nn.......", "..nn........", "............"],
    "shield": ["............", ".nnnnnnnnnn.", ".ntttggtttn.", ".nttwggwttn.", ".ntttggtttn.", ".nggggggggn.", ".nggggggggn.", ".ntttggtttn.", "..nttggttn..", "...ntggtn...", "....nnnn....", "............"],
    "cakes": ["............", "............", "....yyyy....", "...yoooyy...", "...tttttt...", "..tnnnnnnt..", "..tttttttt..", ".yyoyyyoyyy.", ".tttttttttt.", ".nnnnnnnnnn.", ".gwwwwwwwwg.", "............"],
    "whetstone": ["............", "............", "............", "......ggg...", "....ggwwgg..", "..ggwwwggd..", ".gwwwwggdd..", ".ggwggddd...", ".gggddd.....", "..ddd..bb...", "....bbbb....", "............"],
    "ink": ["............", ".........gw.", "........gww.", ".......gww..", "......gww...", ".....gww....", "..bbbgw.....", "..bkkkbb....", ".bkkkkkkb...", ".bkcckkkb...", ".bbbbbbbb...", "............"],
    "boots": ["............", "..nnn.......", "..nnm.nnn...", "..nnm.nnm...", "..nnm.nnm...", "..nnm.nnm...", "..nnnnnnm...", "..nnnnmnnnn.", "..mmmmmnnnnn", "......mmmmmm", "............", "............"],
    "ham": ["............", "............", "...rrrrr....", "..rrwrrrrs..", ".rrwrrrrrs..", ".rrrrrrrrss.", ".rrrrrrrss..", "..rrrrsss.w.", "...sssss.ww.", ".......www..", "........ww..", "............"],
    "gloves": ["............", "..n.n.n.....", "..n.n.n.....", "..nnnnn.n...", "..nnnnnnn...", "..nnnnnnm...", "..nnnnnm....", "...nnnm.....", "...yyyy.....", "...nnnm.....", "...nnnm.....", "............"],
    "chart": ["............", ".tttttttttt.", ".tbbbbbbbbt.", ".tbwbbbbwbt.", ".tbbbbbbbbt.", ".tbbbywbbbt.", ".tbbbbbbbbt.", ".tbwbbbbbbt.", ".tbbbbbwbbt.", ".tbbbbbbbbt.", ".tttttttttt.", "............"],
    "tools": ["............", ".gg......gg.", ".gwg....gwg.", "..gwg..gwg..", "...gwggwg...", "....gwwg....", "....nwwn....", "...nn..nn...", "..nn....nn..", ".nn......nn.", ".n........n.", "............"],
    "statue": ["............", "......oy....", ".....oyyy...", ".....yyoyy..", "....yyo.....", ".oyyyyo.....", ".yyyyyo.....", ".y.yyyy.....", "...yo.yo....", "...yo.yo....", ".gggggggg...", ".dddddddd..."],
    "feast": ["............", "............", "......w.....", "....wwww....", "...wwwggw...", "..wwwwwggw..", "..wwwwwwgg..", ".gggggggggg.", ".nnnnnnnnnn.", "..n......n..", "..n......n..", "............"],
    "library": ["............", ".rr.bb.ee.y.", ".rr.bb.ee.y.", ".rr.bb.ee.y.", ".rr.bb.ee.y.", ".nnnnnnnnnn.", ".v.oo.cc.rr.", ".v.oo.cc.rr.", ".v.oo.cc.rr.", ".v.oo.cc.rr.", ".nnnnnnnnnn.", "............"],
    "deed": ["............", "..tttttttt..", "..tnnnnnnt..", "..tttttttt..", "..tnnnnntt..", "..tttttttt..", "..tnnnttrr..", "..ttttttrrs.", "..tttttttss.", "........r.r.", "............", "............"],
    "book_gold": ["............", "..yyyyyyyy..", ".yoyyyyyyyy.", ".yoyyggggyy.", ".yoyygwwgyy.", ".yoyyggggyy.", ".yoyyyyyyyy.", ".yoyyyyyyyy.", ".yoyyyyyyyy.", ".yooooooooo.", "..wwwwwwww..", "............"],
    "book_green": ["............", "..eeeeeeee..", ".efeeeeeeee.", ".efeeggggee.", ".efeegwwgee.", ".efeeggggee.", ".efeeeeeeee.", ".efeeeeeeee.", ".efeeeeeeee.", ".efffffffff.", "..wwwwwwww..", "............"],
    "book_red": ["............", "..rrrrrrrr..", ".rsrrrrrrrr.", ".rsrrggggrr.", ".rsrrgwwgrr.", ".rsrrggggrr.", ".rsrrrrrrrr.", ".rsrrrrrrrr.", ".rsrrrrrrrr.", ".rsssssssss.", "..wwwwwwww..", "............"],
    "crate": ["............", ".nnnnnnnnnn.", ".ntttttttmn.", ".nnnnnnnnnn.", ".nttttttmtn.", ".ntttttmttn.", ".nttttmtttn.", ".ntttmttttn.", ".nttmtttttn.", ".nnnnnnnnnn.", ".mmmmmmmmmm.", "............"],
    "dagger": ["............"] * 12,        # both drawn in FINE below
    "armour": ["............"] * 12,
    "twin": ["............"] * 12,
    "crossbow": ["............"] * 12,
    "wand": ["............"] * 12,
    "fists": ["............"] * 12,
}

# Shapes on a 24 grid, painted in order, hard edges: (colour, [x, y, x, y, ...]) fills, ("l", colour, points, width) lines
STEEL, LIT, DIM, EDGE = "aebccd", "f1f5fa", "66758b", "2a3342"
WOOD, WOOD_LIT, WOOD_DIM = "8a5a34", "c08a55", "4b2f1c"
FINE = {
    "hammer": [("l", WOOD_DIM, [3, 22, 14, 9], 4), ("l", WOOD, [3, 22, 14, 9], 2), ("l", WOOD_LIT, [3, 21, 13, 9], 1),
        (EDGE, [8, 5, 14, 0, 23, 10, 17, 16]), (STEEL, [10, 5, 14, 2, 21, 10, 17, 14]), (LIT, [10, 5, 14, 2, 15, 3, 11, 7]), ("l", DIM, [17, 13, 20, 10], 2), ("l", "d9a441", [12, 8, 17, 4], 1)],
    "twin": [("l", EDGE, [4, 3, 13, 10, 19, 19], 4), ("l", STEEL, [4, 3, 13, 10, 18, 18], 2), ("l", LIT, [4, 3, 12, 9], 1), ("l", EDGE, [20, 3, 11, 10, 5, 19], 4), ("l", STEEL, [20, 3, 11, 10, 6, 18], 2), ("l", LIT, [19, 3, 11, 9], 1),
        ("l", "d9a441", [15, 20, 21, 16], 2), ("l", "d9a441", [3, 16, 9, 20], 2), ("l", WOOD, [19, 19, 21, 22], 2), ("l", WOOD, [5, 19, 3, 22], 2)],
    "crossbow": [("l", WOOD_DIM, [4, 21, 18, 7], 4), ("l", WOOD, [4, 21, 18, 7], 2), ("l", "cfd8e4", [6, 4, 11, 13, 20, 18], 1), ("l", EDGE, [6, 4, 13, 4, 19, 7, 21, 12, 20, 18], 4), ("l", STEEL, [6, 4, 13, 4, 19, 7, 21, 12, 20, 18], 2),
        ("l", LIT, [7, 4, 13, 4, 18, 6], 1), ("l", "e3c08c", [11, 14, 20, 5], 1), (LIT, [22, 2, 22, 6, 18, 2]), ("l", WOOD_LIT, [3, 20, 6, 23], 2)],
    "wand": [("l", WOOD_DIM, [4, 21, 15, 9], 4), ("l", WOOD_LIT, [4, 21, 15, 9], 2), ("l", "d9a441", [6, 17, 9, 20], 1), ("l", "d9a441", [11, 11, 14, 14], 1),
        ("1b5f86", [19, 1, 22, 5, 17, 10, 14, 7]), ("38bdf8", [19, 2, 21, 5, 17, 9, 15, 7]), ("d9f3ff", [19, 2, 19, 5, 16, 7]), ("l", "d9f3ff", [22, 9, 22, 11], 1), ("l", "d9f3ff", [12, 2, 12, 4], 1)],
    "fists": [(EDGE, [5, 7, 8, 3, 18, 3, 21, 7, 20, 14, 16, 17, 16, 23, 7, 23, 7, 16, 4, 13]), ("e3c08c", [7, 7, 9, 5, 17, 5, 19, 8, 18, 13, 14, 16, 9, 16, 6, 12]), ("b3324a", [8, 14, 15, 14, 14, 21, 9, 21]), ("f2607a", [8, 14, 11, 14, 11, 21, 9, 21]),
        ("b3324a", [6, 8, 19, 8, 18, 11, 6, 11]), (LIT, [8, 5, 10, 5, 9, 7]), (LIT, [12, 5, 14, 5, 13, 7]), (LIT, [16, 5, 18, 6, 16, 7])],
    "dagger": [(EDGE, [19, 2, 21, 2, 21, 6, 11, 16, 7, 12]), (STEEL, [19, 3, 20, 3, 20, 6, 11, 14, 9, 12]), (LIT, [19, 3, 9, 12, 10, 13]), ("l", EDGE, [5, 11, 12, 18], 3), ("l", "d9a441", [5, 11, 12, 18], 1),
        ("l", WOOD_DIM, [3, 20, 8, 15], 4), ("l", WOOD_LIT, [4, 19, 7, 16], 1), ("d9a441", [2, 20, 4, 20, 4, 22, 2, 22])],
    "armour": [(EDGE, [3, 3, 8, 1, 15, 1, 20, 3, 23, 9, 19, 11, 19, 22, 4, 22, 4, 11, 0, 9]), (STEEL, [4, 4, 8, 2, 11, 6, 12, 6, 15, 2, 19, 4, 21, 8, 18, 9, 17, 20, 6, 20, 5, 9, 2, 8]),
        (LIT, [4, 4, 8, 3, 10, 7, 9, 19, 6, 19, 6, 9, 3, 8]), ("l", DIM, [12, 7, 12, 20], 1), ("l", DIM, [6, 14, 17, 14], 1), ("l", "d9a441", [6, 18, 17, 18], 1), ("l", DIM, [18, 9, 17, 5], 1)],
    "sword": [(EDGE, [22, 0, 23, 1, 22, 6, 9, 19, 5, 15, 17, 2]), (STEEL, [22, 1, 21, 6, 9, 17, 7, 15, 17, 3]), (LIT, [22, 1, 17, 3, 7, 14, 8, 15]), ("l", DIM, [10, 14, 20, 4], 1),
        ("l", EDGE, [4, 12, 12, 20], 4), ("l", "d9a441", [4, 12, 12, 20], 2), ("l", "ffe08a", [4, 12, 7, 15], 1), ("l", WOOD_DIM, [2, 22, 7, 17], 3), ("l", WOOD_LIT, [3, 21, 6, 18], 1), (EDGE, [0, 21, 3, 21, 3, 23, 0, 23]), ("d9a441", [1, 21, 2, 21, 2, 22, 1, 22])],
    "spear": [("l", WOOD_DIM, [1, 22, 16, 7], 3), ("l", WOOD, [1, 22, 16, 7], 1), ("l", "b3324a", [13, 7, 17, 11], 3), ("l", "f2607a", [13, 7, 15, 9], 1),
        (EDGE, [23, 0, 23, 5, 17, 12, 12, 7, 18, 1]), (STEEL, [22, 1, 22, 5, 17, 10, 14, 7, 18, 2]), (LIT, [22, 1, 18, 2, 14, 7, 15, 8]), ("l", DIM, [16, 8, 21, 3], 1)],
    "axe": [("l", WOOD_DIM, [3, 22, 17, 3], 4), ("l", WOOD, [3, 22, 17, 3], 2), ("l", WOOD_LIT, [3, 21, 16, 3], 1),
        (EDGE, [15, 3, 7, 1, 2, 6, 3, 13, 8, 15, 13, 11]), (STEEL, [14, 4, 8, 3, 4, 7, 4, 12, 8, 13, 12, 10]), (LIT, [8, 2, 3, 6, 4, 12, 6, 13, 6, 7]), ("l", DIM, [11, 5, 10, 10], 1), ("l", "d9a441", [14, 4, 12, 10], 1)],
    "bow": [("l", "cfd8e4", [5, 3, 5, 20], 1), ("l", WOOD_DIM, [5, 1, 12, 3, 17, 8, 17, 15, 12, 20, 5, 22], 4), ("l", WOOD, [5, 1, 12, 3, 17, 8, 17, 15, 12, 20, 5, 22], 2), ("l", WOOD_LIT, [6, 1, 12, 3, 16, 7], 1),
        ("l", "b3324a", [17, 9, 17, 14], 4), ("l", "f2607a", [16, 9, 16, 12], 1), ("l", "e3c08c", [2, 11, 20, 11], 1), (LIT, [20, 9, 23, 11, 20, 13]), ("l", "f1f5fa", [1, 9, 4, 11], 1), ("l", "aebccd", [1, 13, 4, 11], 1)],
    "staff": [("l", WOOD_DIM, [3, 22, 15, 8], 4), ("l", WOOD, [3, 22, 15, 8], 2), ("l", WOOD_LIT, [3, 21, 14, 8], 1), ("l", "d9a441", [10, 12, 13, 15], 2),
        ("l", WOOD_DIM, [12, 9, 11, 3, 14, 1], 3), ("l", WOOD_DIM, [15, 11, 21, 11, 23, 8], 3), ("l", WOOD, [12, 9, 11, 3, 14, 1], 1), ("l", WOOD, [15, 11, 21, 11, 23, 8], 1),
        ("1b5f86", [17, 1, 22, 4, 20, 9, 15, 8, 14, 4]), ("38bdf8", [17, 2, 20, 4, 19, 8, 16, 7, 15, 4]), ("d9f3ff", [17, 2, 18, 4, 16, 6, 15, 4])],
    "shield": [(EDGE, [2, 2, 21, 2, 21, 13, 17, 19, 12, 23, 11, 23, 6, 19, 2, 13]), (WOOD, [4, 4, 19, 4, 19, 13, 16, 17, 12, 21, 11, 21, 7, 17, 4, 13]), (WOOD_LIT, [4, 4, 10, 4, 10, 19, 7, 17, 4, 13]),
        ("l", WOOD_DIM, [7, 4, 7, 16], 1), ("l", WOOD_DIM, [16, 4, 16, 16], 1), (STEEL, [10, 4, 13, 4, 13, 20, 10, 20]), (STEEL, [4, 9, 19, 9, 19, 11, 4, 11]), ("l", LIT, [10, 4, 10, 19], 1), ("l", LIT, [4, 9, 19, 9], 1), ("d9a441", [9, 8, 14, 8, 14, 12, 9, 12]), ("ffe08a", [9, 8, 11, 8, 11, 10, 9, 10])],
}


def fine(shapes):
    from PIL import ImageDraw
    im = Image.new("RGBA", (24, 24), (0, 0, 0, 0))
    d = ImageDraw.Draw(im)
    tint = lambda h: tuple(int(h[k:k + 2], 16) for k in (0, 2, 4)) + (255,)
    for s in shapes:
        if s[0] == "l":
            d.line(s[2], fill=tint(s[1]), width=s[3])
        else:
            d.polygon(s[1], fill=tint(s[0]))
    return np.array(im)


if __name__ == "__main__":
    n = len(ICONS)
    img = np.zeros((12, 12 * n, 4), np.uint8)
    for i, (name, rows) in enumerate(ICONS.items()):
        assert len(rows) == 12 and all(len(r) == 12 for r in rows), (name, [len(r) for r in rows])
        for y, r in enumerate(rows):
            for x, ch in enumerate(r):
                if PAL[ch]:
                    img[y, i * 12 + x] = [int(PAL[ch][k:k + 2], 16) for k in (0, 2, 4)] + [255]
    img = img.repeat(2, 0).repeat(2, 1)
    for i, name in enumerate(ICONS):
        if name in FINE:
            img[:, i * 24:i * 24 + 24] = fine(FINE[name])
    Image.fromarray(img).save(OUT / "icons.png")
    json.dump({name: i for i, name in enumerate(ICONS)}, open(OUT / "icons.json", "w"))
    print(n, "icons")


# ------------------------------------------------------------------ glyphs
# The client's own signs: one weight, square ends, drawn as lines on a 24 grid and tinted in the game.
# Things that exist in the world (gold, bread, swords) stay pixel art. Things the phone does are glyphs.
#   ("l", [points], closed)   a line          ("f", [points])   a filled shape
#   ("a", cx, cy, r, from, to) an arc, degrees  ("o", cx, cy, r)  a ring        ("d", cx, cy, r) a disc
GLYPHS = {
    "tower": [("l", [6, 21, 8, 9, 5, 9, 5, 3, 9, 3, 9, 6, 15, 6, 15, 3, 19, 3, 19, 9, 16, 9, 18, 21], 0), ("l", [3, 21, 21, 21], 0), ("l", [10, 21, 10, 16, 12, 14, 14, 16, 14, 21], 0)],
    "summon": [("a", 12, 17, 0, 0, 0), ("l", [12, 2, 12, 14], 0), ("l", [8, 5, 8, 11], 0), ("l", [16, 5, 16, 11], 0), ("e", 12, 17, 9, 4)],
    "build": [("l", [4, 4, 13, 4, 16, 7, 16, 10, 4, 10], 1), ("l", [10, 10, 10, 21], 0), ("l", [16, 7, 20, 7], 0)],
    "archive": [("l", [3, 4, 21, 4, 21, 9, 3, 9], 1), ("l", [5, 9, 5, 20, 19, 20, 19, 9], 0), ("l", [9, 13, 15, 13], 0)],
    "dawn": [("a", 12, 17, 5, 180, 360), ("l", [2, 17, 22, 17], 0), ("l", [12, 5, 12, 9], 0), ("l", [4, 9, 6.5, 11.5], 0), ("l", [20, 9, 17.5, 11.5], 0), ("l", [7, 21, 17, 21], 0)],
    "close": [("l", [6, 6, 18, 18], 0), ("l", [18, 6, 6, 18], 0)],
    "back": [("l", [14, 5, 7, 12, 14, 19], 0)],
    "next": [("l", [10, 5, 17, 12, 10, 19], 0)],
    "up": [("l", [5, 13, 12, 6, 19, 13], 0), ("l", [5, 19, 12, 12, 19, 19], 0)],
    "plus": [("l", [12, 5, 12, 19], 0), ("l", [5, 12, 19, 12], 0)],
    "check": [("l", [4, 12, 10, 18, 20, 6], 0)],
    "flare": [("f", [12, 2, 14, 9, 21, 7, 16, 12, 21, 17, 14, 15, 12, 22, 10, 15, 3, 17, 8, 12, 3, 7, 10, 9])],
    "exit": [("l", [13, 4, 4, 4, 4, 20, 13, 20], 0), ("l", [9, 12, 20, 12], 0), ("l", [16, 7, 21, 12, 16, 17], 0)],
    "drop": [("l", [4, 11, 20, 11, 20, 21, 4, 21], 1), ("l", [12, 2, 12, 8], 0), ("l", [8, 5, 12, 9, 16, 5], 0), ("l", [4, 16, 20, 16], 0)],
    "pause": [("f", [6, 5, 10, 5, 10, 19, 6, 19]), ("f", [14, 5, 18, 5, 18, 19, 14, 19])],
    "play": [("f", [7, 4, 20, 12, 7, 20])],
    "sound": [("l", [4, 9, 8, 9, 13, 5, 13, 19, 8, 15, 4, 15], 1), ("a", 13, 12, 4, -50, 50), ("a", 13, 12, 8, -50, 50)],
    "mute": [("l", [4, 9, 8, 9, 13, 5, 13, 19, 8, 15, 4, 15], 1), ("l", [16, 9, 22, 15], 0), ("l", [22, 9, 16, 15], 0)],
    "plan": [("l", [4, 19, 9, 11, 14, 14, 19, 6], 0), ("l", [14, 5, 20, 5, 20, 11], 0), ("o", 4.5, 19, 2)],
    "duel": [("l", [4, 4, 17, 17], 0), ("l", [20, 4, 7, 17], 0), ("l", [13, 19, 19, 13], 0), ("l", [11, 19, 5, 13], 0), ("l", [17, 17, 20, 20], 0), ("l", [7, 17, 4, 20], 0)],
    "gift": [("l", [4, 9, 20, 9, 20, 21, 4, 21], 1), ("l", [12, 9, 12, 21], 0), ("l", [12, 9, 7, 3, 5, 7, 12, 9, 17, 3, 19, 7, 12, 9], 0)],
    "bed": [("l", [3, 5, 3, 20], 0), ("l", [3, 16, 21, 16, 21, 20], 0), ("l", [21, 16, 21, 11, 10, 11, 10, 16], 0), ("d", 6.5, 12, 1.8)],
    "shovel": [("l", [20, 4, 11, 13], 0), ("l", [17, 2.5, 21.5, 7], 0), ("l", [8, 10, 14, 16, 9, 21, 3, 21, 3, 15], 1)],
    "pot": [("l", [4, 10, 20, 10, 18, 20, 6, 20], 1), ("l", [2, 10, 22, 10], 0), ("l", [9, 3, 9, 7], 0), ("l", [15, 3, 15, 7], 0)],
    "cross": [("l", [9, 3, 15, 3, 15, 9, 21, 9, 21, 15, 15, 15, 15, 21, 9, 21, 9, 15, 3, 15, 3, 9, 9, 9], 1)],
    "anvil": [("l", [2, 6, 20, 6, 20, 10, 14, 12, 14, 16, 18, 20, 6, 20, 10, 16, 10, 12, 5, 11], 1)],
    "flask": [("l", [9, 3, 15, 3], 0), ("l", [10, 3, 10, 9, 4, 20, 20, 20, 14, 9, 14, 3], 0), ("l", [7, 15, 17, 15], 0)],
    "stone": [("l", [12, 2, 19, 9, 12, 22, 5, 9], 1), ("l", [5, 9, 19, 9], 0), ("l", [12, 9, 12, 22], 0)],
    "yard": [("o", 12, 12, 9), ("o", 12, 12, 4), ("d", 12, 12, 1.2)],
    "crown": [("l", [3, 19, 3, 6, 8, 12, 12, 4, 16, 12, 21, 6, 21, 19], 1)],
    "star": [("f", [12, 2, 14.9, 8.9, 22, 9.5, 16.6, 14.2, 18.3, 21.3, 12, 17.4, 5.7, 21.3, 7.4, 14.2, 2, 9.5, 9.1, 8.9])],
    "skull": [("l", [5, 14, 4, 9, 7, 4, 17, 4, 20, 9, 19, 14, 16, 16, 16, 20, 8, 20, 8, 16], 1), ("d", 9, 11, 1.8), ("d", 15, 11, 1.8)],
    "alert": [("l", [12, 3, 22, 20, 2, 20], 1), ("l", [12, 9, 12, 14], 0), ("d", 12, 17, 1.2)],
    "person": [("o", 12, 8, 4.5), ("l", [4, 21, 4, 18, 8, 15, 16, 15, 20, 18, 20, 21], 0)],
    "world": [("o", 12, 12, 9), ("e", 12, 12, 4, 9), ("l", [3, 12, 21, 12], 0)],
    "rank": [("l", [4, 21, 4, 13, 9, 13, 9, 6, 15, 6, 15, 10, 20, 10, 20, 21], 0), ("l", [2, 21, 22, 21], 0)],
    "log": [("l", [4, 6, 20, 6], 0), ("l", [4, 12, 20, 12], 0), ("l", [4, 18, 14, 18], 0)],
    "again": [("a", 12, 13, 8, -45, 250), ("l", [18, 2, 18, 7.5, 12.5, 7.5], 0)],
    "wrench": [("l", [4, 20, 13, 11], 0), ("a", 16.5, 7.5, 5, 20, 290), ("l", [16, 8, 20, 4], 0)],
    "door": [("l", [5, 21, 5, 3, 19, 3, 19, 21], 0), ("l", [2, 21, 22, 21], 0), ("d", 15, 12, 1.4)],
    "eye": [("l", [2, 12, 7, 6, 17, 6, 22, 12, 17, 18, 7, 18], 1), ("o", 12, 12, 2.6)],
    "chain": [("l", [10, 8, 3, 8, 3, 16, 10, 16], 0), ("l", [14, 8, 21, 8, 21, 16, 14, 16], 0), ("l", [8, 12, 16, 12], 0)],
    # The client's mark: one strip, one twist, one side
    "gear": [("o", 12, 12, 3), ("l", [10, 2.5, 14, 2.5, 14.8, 5.6, 17.6, 7, 20.4, 5.8, 22, 9, 19.6, 11.2, 19.6, 13, 22, 15.2, 20.4, 18.4, 17.6, 17.2, 14.8, 18.6, 14, 21.5, 10, 21.5, 9.2, 18.6, 6.4, 17.2, 3.6, 18.4, 2, 15.2, 4.4, 13, 4.4, 11.2, 2, 9, 3.6, 5.8, 6.4, 7, 9.2, 5.6], 1)],
    "hand": [("l", [9, 21, 5, 15, 4, 11.5, 6, 11, 8, 14, 8, 4, 10.5, 4, 10.5, 10, 18, 11.5, 19, 13, 18, 18, 17, 21], 1), ("a", 9.2, 5, 6, 200, 340)],
    "mark": [("l", [2, 12, 6, 6, 10, 9, 14, 15, 18, 18, 22, 12, 18, 6, 14, 9], 0), ("l", [2, 12, 6, 18, 10, 15], 0)],
}


def draw_glyphs():
    from PIL import ImageDraw
    cell, over = 72, 4
    k = cell * over / 24.0
    names = list(GLYPHS)
    sheet = Image.new("RGBA", (cell * len(names), cell), (255, 255, 255, 0))
    for i, name in enumerate(names):
        m = Image.new("L", (cell * over, cell * over), 0)
        d = ImageDraw.Draw(m)
        w = 1.9 * k

        def stroke(pts, closed):
            if closed:
                pts = pts + [pts[0]]
            for a, b in zip(pts, pts[1:]):
                n = np.hypot(b[0] - a[0], b[1] - a[1]) or 1
                ux, uy = (b[0] - a[0]) / n * w / 2, (b[1] - a[1]) / n * w / 2
                d.polygon([(a[0] - uy, a[1] + ux), (b[0] - uy, b[1] + ux), (b[0] + uy, b[1] - ux), (a[0] + uy, a[1] - ux)], fill=255)
            inner = pts if closed else pts[1:-1]
            for p in inner:                       # a small round at each corner keeps the joint closed
                d.ellipse([p[0] - w / 2, p[1] - w / 2, p[0] + w / 2, p[1] + w / 2], fill=255)

        for s in GLYPHS[name]:
            if s[0] in "lf":
                p = [(s[1][j] * k, s[1][j + 1] * k) for j in range(0, len(s[1]), 2)]
                stroke(p, s[2]) if s[0] == "l" else d.polygon(p, fill=255)
            elif s[0] == "d":
                d.ellipse([(s[1] - s[3]) * k, (s[2] - s[3]) * k, (s[1] + s[3]) * k, (s[2] + s[3]) * k], fill=255)
            elif s[0] in "oea" and s[3] > 0:
                rx, ry = s[3], s[4] if s[0] == "e" else s[3]
                lo, hi = (s[4], s[5]) if s[0] == "a" else (0, 360)
                t = np.radians(np.linspace(lo, hi, 60))
                stroke([(float((s[1] + rx * np.cos(q)) * k), float((s[2] + ry * np.sin(q)) * k)) for q in t], 0)
        m = m.resize((cell, cell), Image.LANCZOS)
        white = Image.new("RGBA", (cell, cell), (255, 255, 255, 0))
        white.putalpha(m)
        sheet.paste(white, (i * cell, 0))
    sheet.save(OUT / "glyphs.png")
    (OUT / "glyphs.json").write_text(json.dumps({name: i for i, name in enumerate(names)}))
    print("glyphs", len(names))


if __name__ == "__main__":
    draw_glyphs()
