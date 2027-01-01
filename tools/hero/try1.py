import sys; sys.path.insert(0,'.')
from fit import *; from face import *; from out import Out
import face
S="/home/user/s/hd/"; os.makedirs(S,exist_ok=True)
m=Vrm(sys.argv[1] if len(sys.argv)>1 else "Sakurada_Fumiriya"); f=Fit(m); H=m.at[m.human["head"]]; o=Out()
for n,p in m.parts().items():
    if "CLOTH" in n or "EyeExtra" in n: continue
    short="brow" if "Brow" in n else "mouth" if "Mouth" in n else "iris" if "Iris" in n else "shine" if "Highlight" in n else "white" if "White" in n else "lash" if "lash" in n else "line" if "line" in n else "face" if "_Face_00_SKIN" in n else "body" if "Body" in n else "back" if "Back" in n else n[-7:].lower()
    v=p["v"]; isface=short in("brow","mouth","iris","shine","white","lash","line","face")
    mo={}
    if isface:
        q=v-H; a=grow(q); base=f.points(a+H,p["bones"],p["w"])
        for k in CHOICES: mo[k]=f.points(a+warp(k,a)+H,p["bones"],p["w"])-base
        for k,t in EASY.items(): mo[k]=f.points(grow(q+p["morph"]["Face.M_F00_000_00_Fcl_"+t] if "Face.M_F00_000_00_Fcl_"+t in p["morph"] else q+next(x for y,x in p["morph"].items() if y.endswith(t)))+H,p["bones"],p["w"])-base
    else: base=f.points(v,p["bones"],p["w"])
    im=m.image(p["mat"]); im.convert("RGBA").save(S+short+".png")
    if m.image(p["mat"],"_BumpMap"): m.image(p["mat"],"_BumpMap").convert("RGB").save(S+short+"_n.png")
    o.add(short,base,p["tris"],p["uv"],f.weights(p["bones"],p["w"]),short,morphs=mo,nor=normals(base,p["tris"])); print(short,len(p["tris"]),im.size,m.vrm["materialProperties"][p["mat"]]["vectorProperties"].get("_Color"))
o.save(S+"try.glb")
