import sys; sys.argv=[sys.argv[0]]+sys.argv[1:]
from ink import *
import rig, people, held, monsters, anime, anime_gob
from canvas import Canvas
HERO=["1a1420","b06a4a","e8a878","ffd9b0","5a2320","a83a34","d8574a","27466e","3b6ea5","6aa3d6","4a3b33","d9c7a0","5a6472","b9c4cf","6b4a2f","fbbf24"]
GIRL=["1a1420","a8624a","e6a184","ffdcc0","3a2a52","5d4a86","8a76b8","5e2b46","9a4468","cf7894","3b3340","e4d2ac","5a6472","b9c4cf","6b4a2f","fbbf24"]
def fig(parts,pal,st,f,back,detail=2,eye='3f7fd0'):
    cell=80*detail
    img=np.zeros((cell,cell,4),np.uint8)
    for fn in parts:
        p=rig.pose(st,f)
        if back: p=rig.turned(p,st)
        c=Canvas(cell,p["rot"],(rig.CX,rig.FOOT),(p["shift"][0]+8,p["shift"][1]+14),float(detail))
        fn(c,p,back); c.tidy()
        if not getattr(fn,"bare",False): c.outline()
        px=colour(c.pixels(),pal,eye); m=px[...,3]>0; img[m]=px[m]
    return img
def sheet(rows,path,scale=4,bg=(84,92,84)):
    h=max(i.shape[0] for r in rows for i in r)
    W=max(sum(i.shape[1] for i in r) for r in rows)
    out=np.zeros((h*len(rows),W,3),np.uint8); out[:]=bg
    for y,r in enumerate(rows):
        x=0
        for i in r:
            m=i[...,3]>0; out[y*h:y*h+i.shape[0],x:x+i.shape[1]][m]=i[...,:3][m]; x+=i.shape[1]
    Image.fromarray(out).resize((W*scale,h*len(rows)*scale),0).save(path)
