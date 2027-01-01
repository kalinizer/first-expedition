import sys; sys.path.insert(0,'.')
from fit import *; from out import Out; from cloth import *; from wear import Wear
from PIL import Image
S="/home/user/s/hd/"; m=Vrm("Sakurada_Fumiriya"); f=Fit(m); p=next(o for n,o in m.parts(["Body_00"]).items()); v=f.points(p["v"],p["bones"],p["w"]); w=f.weights(p["bones"],p["w"])
arm=[n for n in w if n.startswith(("upperarm","lowerarm","hand","index","middle","ring","pinky","thumb"))]; A=sum(w[n] for n in arm)
body=Body(v,p["tris"],w,without=arm); arms=Body(v,p["tris"],w,without=[n for n in w if n not in arm and not n.startswith("clav")]); W=Wear(body,arms); full=Body(v,p["tris"],w); W.b=full
more=[n for n in J if n.startswith(("skirt_","cape_"))]; full.names+=more; full.W=np.pad(full.W,((0,0),(0,len(more))))
import time; t=time.time(); todo=(sys.argv[1] if len(sys.argv)>1 else "under,coat,collar,sleeve:l,sleeve:r,trousers,boots,tails,halfcape,pauldron:l,bracer:r,strapl,belt,harness,knees,hands").split(",")
for k in todo: a=k.split(":"); (W.gloves(v,p["tris"],full.W,full.names) if k=="hands" else W.strap("bracer_l","arm_l",.80,.022,.021) if k=="strapl" else getattr(W,a[0])(*a[1:])); print(k,round(time.time()-t,1),W.A.y)
o=Out()
for n,M in W.out.items():
    vv,tt,uv,c,ww,nn=M.done(); o.add("wear_"+n,vv,tt,uv,{b:ww[:,i] for i,b in enumerate(full.names)},"wear",color=c,nor=nn); print(n,len(tt))
Image.fromarray((np.clip(W.A.p,0,1)*255).astype(np.uint8)).save(S+"wear.png"); Image.fromarray((np.clip(W.A.n*.5+.5,0,1)*255).astype(np.uint8)).save(S+"wear_n.png"); o.save(S+"wear.glb")
