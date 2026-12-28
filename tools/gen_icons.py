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
