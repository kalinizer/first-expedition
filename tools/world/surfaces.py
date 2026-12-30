#!/usr/bin/env python3
"""Writes assets/world/surfaces/*.tres, one preset a row. Change a colour here, run this, and every world has it."""
import os
# name: layer, tint, metres, rough, metal, relief, wear, moss, vary, glow, dirt, picture
T = """
ashlar      ashlar   8f877a 2.56 1    0   1.1 .5 .45 .5  0 .6
wall        ashlar   8a8276 2.56 1    0   1.1 .5 .5  .5  0 .7
wall_top    blocks   a59b88 2.56 1    0   .8  .5 .4  .4  0 .3
trim        blocks   aa9e88 2.56 .95  0   .7  .6 .35 .4  0 .5
castle      masonry  98928a 3.2  1    0   1.2 .4 .5  .4  0 .7
masonry     masonry  a89c8a 2.8  1    0   1.2 .4 .5  .4  0 .7
mortar      dirt     5d564c 2.56 1    0   .6  0  .4  .1  0 .4
blocks      blocks   cdbf9f 2.56 .9   0   .8  .5 .2  .4  0 .5
stone_fine  gravel   a8a59c 2.0  .9   0   .6  .5 .1  .2  0 .2
marble      plaster  e2dccf 2.56 .45  0   .3  .3 .1  .15 0 .4
moss_wall   mossy    8d9078 2.56 1    0   1   .4 .9  .5  0 .6
ancient     cracked  a29a86 2.56 1    0   1.2 .6 .8  .5  0 .7
cracked     cracked  a08d78 2.56 1    0   1.2 .5 .4  .4  0 .5
rock        rock     8f867a 3.0  1    0   1.4 .4 .6  .4  0 .3
cliff       rock     857a6c 3.6  1    0   1.5 .4 .6  .3  0 .2
cobble      cobble   86807a 2.56 .9   0   1.2 0  .5  .1  0 0
flag        flag     978b78 3.0  .9   0   1   .3 .35 .1  0 0
slate       slate    5f7089 2.56 .8   0   1.1 .5 .4  .6  0 0
shingle     beam     8f6d4c 1.6  1    0   1   .5 .4  .7  0 0
tile        plaster_worn a04a30 1.8 .85 0 .7  .5 .3  .7  0 0
roof        tile     b4553a 2.0  .85  0   1.2 .4 .3  .4  0 0
thatch      thatch   c69f58 1.7  1    0   1.4 .2 .3  .3  0 0
hay         thatch   d9b45c 1.4  1    0   1.4 .1 .1  .4  0 0
brick       plaster_worn a5614a 1.6 1  0  .8  .5 .2  .7  0 .5
brick_wall  brick    a4604a 2.56 1    0   1.1 .3 .3  .3  0 .6
plaster     plaster_worn e4d4b4 3.6 1  0  .5  .2 .15 .15 0 .8
stucco      plaster  ecdcbe 2.56 1    0   .8  .2 .1  .15 0 .8
clay        plaster  c07a50 1.6  .9   0   .5  .4 .1  .3  0 .2
beam        beam     8a6242 1.8  1    0   1.1 .6 .25 .5  0 .4
beam_dark   beam     5f4330 1.8  1    0   1.1 .6 .25 .4  0 .4
dark_wood   beam     5c4030 1.8  1    0   1.1 .6 .2  .4  0 .4
logs        bark     7d5f45 1.8  1    0   1.2 .2 .3  .4  0 .3
log         beam     96704a 1.5  1    0   1.1 .5 .1  .5  0 .3
shaft       polished 9a6f42 1.4  .8   0   .5  .5 0   .4  0 0
planks      beam     a87c50 1.7  1    0   1.1 .5 .12 .6  0 .3
floor_wood  planks   a47a50 2.56 .9   0   1   .3 .05 .2  0 0
planks_dark planks   6d4e36 2.2  1    0   1   .4 .1  .4  0 .3
polished    polished 8c5a34 2.0  .45  0   .5  .5 0   .4  0 0
painted     painted  4f7f86 2.0  .9   0   .9  .9 .05 .3  0 .3
painted_red painted  a8402f 2.0  .9   0   .9  .9 .05 .3  0 .2
nailed      nailed   6b4b34 2.2  1    0   1.2 .4 .05 .3  0 .3
bark        bark     77604a 1.6  1    0   1.3 .1 .5  .4  0 .2
iron        metal    4c4c50 1.0  1    .85 .9  .9 0   .4  0 .2
steel       metal    b4bac2 1.0  .75  1   .5  .7 0   .3  0 0
bronze      metal    a9793f 1.0  .85  1   .8  .7 0   .3  0 0
copper      metal    b46a43 1.2  .9   .9  1   .8 .25 .4  0 .1
gold        metal    e0ac46 1.0  .7   1   .7  .5 0   .2  0 0
rust        rust     8c5636 1.6  1    .2  1   .3 .1  .4  0 .2
coal        rock     24211f 1.2  .7   0   1.3 .5 0   .5  0 0
ember       rock     b0401a 1.0  1    0   1   0  0   .8  2.4 0
hot         metal    ff8a3a 1.0  1    0   .4  0  0   0   2.6 0
flame       metal    ff9a40 1.0  1    0   0   0  0   0   2.4 0
lampglass   metal    ffd58a 1.0  .5   0   0   0  0   0   1.3 0
grass       grass    6f8f3c 3.0  1    0   1   0  0   0   0 0
meadow      meadow   86a04a 2.8  1    0   1   0  0   0   0 0
field_green meadow   6d9a48 2.8  1    0   1   0  0   0   0 0
field_gold  meadow   c4a350 2.8  1    0   1   0  0   0   0 0
dirt        dirt     98764f 2.56 1    0   1   0  .2  .1  0 0
fresh_earth mud      6b4a33 2.4  1    0   1.2 0  0   .2  0 0
mud         mud      6a5240 2.8  .8   0   1.2 0  .1  .1  0 0
path        gravel   c0a478 2.56 1    0   1   0  .1  .1  0 0
gravel      gravel   a59a88 2.2  1    0   1.1 0  .2  .1  0 0
sand        sand     dcc08a 3.0  1    0   .9  0  0   .1  0 0
snow        snow     e6ecf4 3.0  .7   0   .7  0  0   0   0 0
forest      leaves   5f7440 2.8  1    0   1   0  0   .2  0 0
bone        sand     d8ceb8 2.2  .8   0   .8  .3 .1  .2  0 .2
water       metal    2f6f80 3.0  .15  0   .5  0  0   0   0 0
leaf        linen    6c9a3a 1.0  .8   0   .2  0  0   .9  0 0
leaf_deep   linen    3f6428 1.0  1    0   .2  0  0   .3  0 0
leaf_gold   linen    d09a34 1.0  .8   0   .2  0  0   .9  0 0
needles     thatch   3f6a42 1.2  1    0   1   0  .8  .5  0 0
ivy         leaves   54783a 1.6  1    0   1.2 0  .6  .3  0 0
petal       linen    e8708a 1.0  .8   0   0   0  0   1   0 0
canvas      linen    e6d6b2 1.6  1    0   1   .1 .05 .3  0 .4
canvas_red  linen    b8443a 1.6  1    0   1   .1 .05 .3  0 .4
linen       linen    ece4d2 1.4  1    0   1   0  0   .3  0 .2
rug         hessian  9c4438 1.4  1    0   1   0  0   .3  0 0
hessian     hessian  b99a68 1.0  1    0   1.1 .1 0   .4  0 .3
rope        hessian  a98c5c .6   1    0   1.2 0  0   .3  0 0
leather     leather  7a4c2c 1.2  .8   0   .9  .7 0   .4  0 .1
tatter      hessian  8a7a62 1.4  1    0   1   .1 0   .4  0 .5
parchment   linen    dcc898 1.4  1    0   .6  0  0   .3  0 0
banner      banner   b23a32 1    1    0   .6  0  0   .05 0 0 p
banner_red  banner   b23a32 1    1    0   .6  0  0   .05 0 0 p
banner_blue banner   2f5f96 1    1    0   .6  0  0   .05 0 0 p
window      window   8a9088 1    1    0   .8  0  0   0   0 0 p
books       books    8a7a64 1    1    0   .8  0  0   0   0 0 p
rune        rune     58c8f8 1    1    0   0   0  0   0   1.8 0 p
rune_violet rune     b070ff 1    1    0   0   0  0   0   1.8 0 p
rune_red    rune     ff4a48 1    1    0   0   0  0   0   1.8 0 p
crystal     crystal  7fd8e8 1.2  1    .1  1   .4 0   .3  .35 0
crystal_violet crystal a878f0 1.2 1   .1  1   .4 0   .3  .5 0
honey       plaster  d08a34 1.0  .5   0   .3  0  0   .4  0 0
bread       plaster  b87a3c 1.0  .9   0   .5  .4 0   .4  0 0
signal      metal    ff3a2c 1.0  1    0   0   0  0   0   1.6 0
cactus      plaster  4f8048 1.0  .9   0   .5  .3 0   .3  0 0
grass_blade linen    7a9a40 1.0  .9   0   .2  0  0   .8  0 0
banner_blue_plain linen 2f5f96 1.4 1  0   1   .1 0   .3  0 .1
rune_violet_plain metal b070ff 1.0 1  0   0   0  0   0   1.8 0
dark        dirt     1c1816 2.56 1    0   .3  0  0   0   0 0
"""
OUT = os.path.join(os.path.dirname(__file__), "../../assets/world/surfaces")
KEYS = ["metres", "rough", "metal", "relief", "wear", "moss", "vary", "glow", "dirt"]
os.makedirs(OUT, exist_ok=True); names = set()
for row in T.strip().splitlines():
    w = row.split(); names.add(w[0]); c = [int(w[2][i:i + 2], 16) / 255 for i in (0, 2, 4)]
    text = f'[gd_resource type="Resource" script_class="SurfacePreset" load_steps=2 format=3]\n\n[ext_resource type="Script" path="res://render/world/SurfacePreset.gd" id="1"]\n\n[resource]\nscript = ExtResource("1")\nlayer = "{w[1]}"\ntint = Color({c[0]:.4f}, {c[1]:.4f}, {c[2]:.4f}, 1)\n'
    text += "".join(f"{k} = {float(v)}\n" for k, v in zip(KEYS, w[3:12])) + ("picture = true\n" if w[-1] == "p" else "")
    open(f"{OUT}/{w[0]}.tres", "w").write(text)
for f in os.listdir(OUT):
    if f.endswith(".tres") and f[:-5] not in names: os.remove(f"{OUT}/{f}")
print(len(names), "surfaces")
