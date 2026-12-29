"""The hero of hero_stance.py at twice the pixels, with a face large enough to feel something.
Hair and skin are shapes; eyes, brows and mouths are set pixel by pixel, one set per mood."""
import sys
from pathlib import Path
from PIL import Image
sys.path.insert(0, str(Path(__file__).parent))
from hero_tall import *
import hero_stance as stance

K = 2
PAL = {"L": INK, "l": PLUM, "w": "fffaf2", "g": "c9bccb", "A": "7a3418", "a": "d9761f", "y": "ffc24a", "H": "ffffff", "d": S1, "s": S2, "f": S3,
       "m": "6b2434", "t": "e8f6ff", "u": "8fc3dc", "b": PLUM2, "k": "f0a08c"}
# mood: left eye, right eye, left brow, right brow, mouth, extras. Points are pixels from the chin.
MOODS = {
    "calm": (["..LLLLLLL..", "LLLLLLLLLL.", ".LgAALAgLL.", "..wAHLAw.L.", "..waaaaw...", "...ayya....", "....ss....."],
             [".LLLLLL.", "LLLLLLLL", "LgAALAgL", ".wAHLAw.", ".waaaa..", "..ayy...", "..ss...."],
             [(-14,-27),(-9,-29),(-3,-28)], [(4,-28),(8,-29),(12,-27)], ["dmmmmmd.", "..sss..."], []),
    "warm": (["...LLLLL...", ".LLLLLLLL..", "LLL....LLL.", "L........L.", "..kkkk.....", "...kk......"],
             ["..LLLL..", ".LLLLLL.", "LL...LLL", "L......L", "..kkkk..", "...kk..."],
             [(-14,-29),(-9,-32),(-3,-30)], [(4,-30),(8,-32),(12,-29)], ["m......m", "dmmmmmmd", ".dwwwwd.", "..ddd..."], []),
    "smirk": (["LLL........", ".LLLLLL....", "LLLLLLLLL..", ".LgAALALLL.", "..waaLaw...", "...ayya....", "....ss....."],
              ["......LL", "...LLLLL", ".LLLLLLL", "LLgAALAL", ".waaLa..", "..ayy...", "..ss...."],
              [(-14,-28),(-8,-27),(-3,-24)], [(4,-25),(8,-29),(12,-31)], [".......m", "d....mmd", "mmmmmm..", ".sss...."], []),
    "furious": (["LL.........", "LLLLL......", ".LLLLLLL...", ".LwwALLLLL.", "..wwaLwwLL.", "..lwyawwl..", "...llll...."],
                [".......L", "....LLLL", "..LLLLLL", "LLLLALwL", "LwwaLww.", ".lwyawl.", "..lll..."],
                [(-14,-29),(-8,-26),(-2,-21)], [(3,-21),(7,-26),(12,-30)], ["..mmmmm.", ".mwwwwwm", "mmmmmmmm", "mdddddm.", ".mmmmm.."], []),
    "afraid": (["...LLLLL...", ".LLLLLLLL..", "LLwwwwwwLL.", ".LwwAAwwwL.", "..wwALwww..", "..wwwwwww..", "...lllll..."],
               ["..LLLL..", ".LLLLLL.", "LwwwwwLL", "LwwAAwwL", ".wwALww.", ".wwwwww.", "..llll.."],
               [(-14,-25),(-9,-29),(-3,-32)], [(4,-32),(8,-29),(12,-25)], [".dmmmmd.", "mmmmmmmm", "mm.mm.mm"], [(8, -15, [".t.", ".t.", "ttu", "ttu", ".u."])]),
    "grieving": (["...........", "..LLLLLLL..", "LLLLLLLLLL.", ".LgaaLagLL.", "..taayyt...", "..uttttu...", "...tt.kk...", "...tt......", "...ut......", "...ut......", "...tt......", "....tt....."],
                 ["........", ".LLLLLL.", "LLLLLLLL", "LgaaLagL", ".taayyt.", ".uttttu.", ".kk.tt..", "....tt..", "....tu..", "....tu..", "...tt..."],
                 [(-14,-24),(-9,-27),(-3,-31)], [(4,-31),(8,-27),(12,-24)], ["..mmmm..", ".mddddm.", "md....dm"], []),
}


def face(mood):
    left, right, lb, rb, mouth, extra = MOODS[mood]

    def paint(s):
        mv = s.move
        cx, cy = (round(v) for v in mv(77, 32))
        s.part([(67,15),(83,14),(85,19),(84.5,24),(81,29.5),(77.5,32),(73,30),(68.5,25)], S3,
            [(S2, [(66,14),(84,13),(85,17),(76,18.5),(70,19),(71,24),(74,29),(77,32.5),(68,30)]), (S1, [(66,20),(69,22.5),(72,28),(76,32),(68,31)])], S1, "d")
        P = lambda x, y, rows: s.stamp(cx + x, cy + y, rows, PAL)
        P(4, -13, ["s.", "ss", "dd"])
        P(-2, -7, mouth)
        # crown and fringe, clump over clump
        s.part([(74,6),(82,7),(88,12),(93,16,1),(89,18),(92,25,1),(87,22),(87,30,1),(84.5,24),(83.5,18.5),(81.5,21.5,1),(79,17),(76.5,22,1),(74,17),(71,19),(68.6,24),(68.6,31),(70,38,1),(66,33),(64,25),(64,15),(68,9)], H2,
            [(H1, [(64,14),(69,8),(73,6),(69,14),(67,22),(67.5,30),(70,39,1),(64,34)]),
             (H3, [(72,13),(77,9),(83,10),(87,15),(87,20),(84,20),(81.5,21.5,1),(79,16),(76.5,22,1),(74,16),(71,20)]),
             (H1, [(86,12),(93,16,1),(89,18),(92,25,1),(87,22),(87,30,1),(85,23),(86,17)]), (H2, [(88,14),(91.5,16,1),(88,16.5)]), (H2, [(87.5,19),(90.5,23,1),(87,21)])])
        s.part([(73,8),(77,8),(79,12),(80,17),(78,16),(76.5,21,1),(75,15),(73,17.5),(70.5,20),(70.5,15)], H3, [(H4, [(74,10),(77,10),(78.5,14),(78,16),(76.5,20,1),(75.5,14),(73.5,14)]), (H2, [(70,14),(72,11),(72.5,17),(71,23)])], H1, "r")
        s.part([(79,9),(83,11),(86,16),(86,21,1),(83.5,17),(82,20.5,1),(80.5,15)], H3, [(H4, [(80.5,11),(83,13),(84.5,17),(82.5,15.5),(81.5,18,1)]), (H2, [(84,12),(86.5,16),(86,22,1),(84.8,17)])], H1, "l")
        s.part([(66,12),(69,10),(68,17),(66.8,24),(67.8,31),(70,38,1),(66,33),(64.8,24)], H2, [(H3, [(66.6,13),(67.6,12),(66.6,20),(66,26),(67.5,32),(65.6,28)])], H1, "r")
        s.brush = 1
        s.line([(75,7),(73,11),(71.5,16)], H1); s.line([(77.5,8),(80,11),(81,14)], H2); s.line([(70.5,9),(68.5,13),(67.5,18)], PLUM2)
        s.line([(66,30),(68,34),(70,37)], H1); s.line([(76,11),(75.6,15),(76.2,18)], H3)
        s.part([(75,7),(74,3),(78,1),(84,2,1),(79,3.5),(78,7)], H2, [(H4, [(75,4),(78,1),(84,2,1),(79,2.6)])])
        # eyes and brows show through the fringe, as in most comics
        s.move = None
        P(-13, -23, left); P(3, -23, right)
        for b in (lb, rb):
            s.line([(cx + x, cy + y) for x, y in b], PLUM)
            s.line([(cx + x, cy + y + 1) for x, y in b[1:]] if b is lb else [(cx + x, cy + y + 1) for x, y in b[:-1]], PLUM2)
        for x, y, rows in extra:
            P(x, y, rows)
        s.move = mv
    return paint


if __name__ == "__main__":
    out = sys.argv[1]
    grey = (192, 192, 192)

    def flat(im):
        b = Image.new("RGB", im.size, grey)
        b.paste(im, (0, 0), im)
        return b
    sheet = Image.new("RGB", (3 * 640 + 40, 2 * 640 + 30), grey)
    for n, m in enumerate(MOODS):
        im = stance.draw(None, K, face(m))
        im.save(f"{out}/hero_{m}.png")
        sheet.paste(flat(im).crop((118, 58, 198, 138)).resize((640, 640), 0), (10 + n % 3 * 650, 10 + n // 3 * 650))
    sheet.save(out + "/moods.png")
    old = stance.draw()
    im = stance.draw(None, K, face("smirk"))
    o = Image.new("RGB", (im.width * 2, im.height), grey)
    o.paste(flat(old).resize(im.size, 0), (0, 0))
    o.paste(flat(im), (im.width, 0))
    o.resize((o.width * 3, o.height * 3), 0).save(out + "/before_after.png")
    show = [flat(stance.draw(f, K, face("smirk"))).resize((im.width * 2, im.height * 2), 0) for f in range(stance.FRAMES)]
    show[0].save(out + "/hero_idle.gif", save_all=True, append_images=show[1:], duration=120, loop=0)
