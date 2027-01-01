"""Builds assets/star: the first finely made hero with everything they can wear, on the game's own skeleton.
VROID=<folder with VRoid's CC0 samples> python3 hero.py      needs bpy, numpy, scipy and Pillow; takes about a minute"""
import sys,os,time; HERE=os.path.dirname(os.path.abspath(__file__)); sys.path.insert(0,HERE)
from fit import *; from face import grow,warp,CHOICES,EASY; from out import Out; from cloth import *; from wear import Wear; import hair
from PIL import Image
DEST=os.path.join(GAME,"assets/star/"); os.makedirs(DEST,exist_ok=True); T=time.time()
m=Vrm("Sakurada_Fumiriya"); f=Fit(m); H=m.at[m.human["head"]]; o=Out(); HJ=f.trunk(H[None])[0]; head=lambda p: f.trunk(np.asarray(p)+H)
def finer(v,t,uv,n,morph,w):
    """Every triangle in four, bulging the way the corners say (Phong tessellation), so that no outline has corners."""
    e=np.sort(np.concatenate([t[:,[0,1]],t[:,[1,2]],t[:,[2,0]]]),1); u,ix=np.unique(e,axis=0,return_inverse=True); ix=ix.ravel().reshape(3,-1).T+len(v); a,b=u.T
    def mids(p):
        k=(p[a]+p[b])/2; pa=k-((k-p[a])*n[a]).sum(1)[:,None]*n[a]; pb=k-((k-p[b])*n[b]).sum(1)[:,None]*n[b]; return k*.3+(pa+pb)*.35
    nm=n[a]+n[b]; nm/=np.maximum(np.linalg.norm(nm,axis=1),1e-9)[:,None]; half=lambda q:(q[a]+q[b])/2
    tt=np.concatenate([np.stack([t[:,0],ix[:,0],ix[:,2]],1),np.stack([ix[:,0],t[:,1],ix[:,1]],1),np.stack([ix[:,2],ix[:,1],t[:,2]],1),ix]); return np.concatenate([v,mids(v)]),tt,np.concatenate([uv,half(uv)]),np.concatenate([n,nm]),{k:np.concatenate([x,half(x)]) for k,x in morph.items()},{k:np.concatenate([x,half(x)]) for k,x in w.items()}
save=lambda im,n: im.save(DEST+n+".png")
SHORT=[("Brow","brow"),("Mouth","mouth"),("Iris","iris"),("Highlight","shine"),("White","white"),("lash","lash"),("line","line"),("_Face_00_SKIN","face"),("Body","body")]; body=None
for n,p in m.parts(["FACE","EYE","SKIN"]).items():
    if "EyeExtra" in n: continue
    k=next(b for a,b in SHORT if a in n); im=m.image(p["mat"]).convert("RGBA")
    if k=="body":
        v=f.points(p["v"],p["bones"],p["w"]); w=f.weights(p["bones"],p["w"]); nn=normals(v,p["tris"]); body=(v,p["tris"],w,p["uv"],nn); save(im.resize((1024,1024),Image.LANCZOS),"skin"); save(m.image(p["mat"],"_BumpMap").convert("RGB").resize((1024,1024)),"skin_n"); continue
    q=p["v"]-H; a=grow(q); base=f.trunk(a+H); mo={c:f.trunk(a+warp(c,a)+H)-base for c in CHOICES}; nn=normals(base,p["tris"])
    for c,t in EASY.items(): x=next((y for z,y in p["morph"].items() if z.endswith(t)),None); mo[c]=f.trunk(grow(q+x)+H)-base if x is not None else base*0
    t,uv,w=p["tris"],p["uv"],{"head":np.ones(len(base))}
    if k=="face":
        egg=(base-HJ-[0,.0,.055])/[.088,.105,.125]; egg/=np.linalg.norm(egg,axis=1)[:,None]; fr=np.clip((-(base[:,1]-HJ[1])-.005)/.04,0,1)[:,None]; nn2=nn*(1-.78*fr)+egg*.78*fr; nn2/=np.linalg.norm(nn2,axis=1)[:,None]
        b2,t,uv,_,mo,w=finer(base,t,uv,nn,mo,w); e=(b2-HJ-[0,.0,.055])/[.088,.105,.125]; e/=np.linalg.norm(e,axis=1)[:,None]; fr=np.clip((-(b2[:,1]-HJ[1])-.005)/.04,0,1)[:,None]; r=normals(b2,t); nn=r*(1-.78*fr)+e*.78*fr; nn/=np.linalg.norm(nn,axis=1)[:,None]; base=b2; FV,FT=base,t; save(im.convert("RGB"),"face"); save(m.image(p["mat"],"_BumpMap").convert("RGB"),"face_n")
    elif k!="mouth": save(im.resize((512,512),Image.LANCZOS),k)
    else: save(im.convert("RGB").resize((256,256),Image.LANCZOS),k)
    o.add(k,base,t,uv,w,k,morphs=mo,nor=nn)
v,t,w,uv,nn=body; armn=[n for n in w if n.startswith(("upperarm","lowerarm","hand","index","middle","ring","pinky","thumb"))]
trunk=Body(v,t,w,without=armn); arms=Body(v,t,w,without=[n for n in w if n not in armn and not n.startswith("clav")]); full=Body(v,t,w); W=Wear(trunk,arms); W.b=full; more=[n for n in J if n.startswith(("skirt_","cape_"))]+[n for n in("head",) if n not in full.names]; full.names+=more; full.W=np.pad(full.W,((0,0),(0,len(more))))
W.J0=HJ; W.face=BVHTree.FromPolygons([Vector(p) for p in FV],FT.tolist())
def skin(name,ok):
    q=t[ok[t].all(1)]; u=np.unique(q); mp=np.full(len(v),-1); mp[u]=np.arange(len(u)); ww={k:x[u] for k,x in w.items() if x[u].max()>.01}; a,b,c,d,_,e=finer(v[u],mp[q],uv[u],nn[u],{},ww) if name=="neck" else (v[u],mp[q],uv[u],nn[u],None,ww); o.add("skin_"+name,a,b,c,e,"skin",nor=d)
hand=sum(w[n] for n in armn if not n.startswith(("upper","lower"))); low=sum(w[n] for n in armn if n.startswith("lower")); up=sum(w[n] for n in armn if n.startswith("upper")); tr=1-hand-low-up
skin("neck",(v[:,2]>1.505)&(np.abs(v[:,0])<.085)&(up<.2)); skin("hands",(hand+low>.5)&((hand>.02)|(np.abs(v[:,0])>.47))); skin("arms",(up+low>.2)&(hand<.5))
for k in "swords under vest coat collar sleeve:l sleeve:r trousers boots tails halfcape pauldron:l pauldron:r bracer:l bracer:r strapl belt harness knees hands extras patch".split():
    a=k.split(":")
    if k=="hands": W.gloves(v,t,full.W,full.names)
    elif k=="strapl": W.strap("sleeve_l","arm_l",.80,.022,.021)
    elif k=="extras": W.extras(head)
    elif k=="patch": W.patch(FV,FT,None,None)
    else: getattr(W,a[0])(*a[1:])
W.A.lay(); print("clothes",round(time.time()-T),"s, picture full to",W.A.y)
# how open each corner is to the sky, with everything on
made={n:M.done() for n,M in W.out.items()}; on=[n for n in made if not n.startswith(("sword","eyepatch","circlet","bracer_l","shoulder_r","vest"))]; av=np.concatenate([made[n][0] for n in on]+[v]); k=0; at=[]
for n in on: at.append(made[n][1]+k); k+=len(made[n][0])
sky=BVHTree.FromPolygons(av.tolist(),np.concatenate(at+[t+k]).tolist()); g=np.random.default_rng(1); rays=g.standard_normal((18,3)); rays/=np.linalg.norm(rays,axis=1)[:,None]
def ao(p,n):
    out=np.zeros(len(p))
    for i in range(len(p)):
        c=0
        for r in rays: d=r if r@n[i]>0 else -r; c+=sky.ray_cast(Vector(p[i]+n[i]*.004+d*.002),Vector(d),.16)[0] is None
        out[i]=c/len(rays)
    return np.clip(.25+out*.95,0,1)
for n,(vv,tt,uu,c,ww,nr) in made.items():
    if not n.startswith("sword"): c[:,3]=ao(vv,nr)
    o.add("wear_"+n,vv,tt,W.A.find(uu),{b:ww[:,i] for i,b in enumerate(full.names) if ww[:,i].max()>.004},"wear",color=c,nor=nr); print(f"{n} {len(tt)}",end=", ")
print("\nlight",round(time.time()-T),"s")
P=(np.clip(W.A.p,0,1)*255).astype(np.uint8); N=(np.clip(W.A.n*.5+.5,0,1)*255).astype(np.uint8); save(Image.fromarray(P),"wear"); save(Image.fromarray(N),"wear_n")
for n,(vv,tt,uu,c,ww,nr) in made.items():
    e=np.cross(vv[tt[:,1]]-vv[tt[:,0]],vv[tt[:,2]]-vv[tt[:,0]]); k=(e*nr[tt].mean(1)).sum(1); print(n,round(float((k<0).mean()),2),end=" ")
# hair, kept clear of the collar and of the back: every lock moves as a whole, so none is crushed
def clear(S):
    out=[]; c=np.array([0,.002])
    for v,t,u in S:
        p=f.trunk(v+H); d=p[:,:2]-c; r=np.linalg.norm(d,axis=1)+1e-9; th=np.degrees(np.arctan2(d[:,0],-d[:,1])); z=p[:,2]
        if z.min()<1.575:
            need=np.interp(z,[1.47,1.50,1.60,1.66],[.05,.126,.122,0])*smooth(40,75,np.abs(th)); w=W.surf(np.clip(z,1.05,1.5),th,.05); need=np.maximum(need,np.linalg.norm(w[:,:2]-c,axis=1)*smooth(95,125,np.abs(th))*(z<1.50)); short=np.maximum(need-r,0); b=np.linspace(z.min(),z.max(),9); k=np.array([short[np.abs(z-q)<(b[1]-b[0])].max(initial=0) for q in b]); k=nd.gaussian_filter1d(np.maximum(k,nd.maximum_filter1d(k,3)*.8),.7,mode="nearest"); m=np.average(d,axis=0,weights=1e-3+np.clip(1.66-z,0,1)); m/=np.linalg.norm(m); p[:,:2]+=np.interp(z,b,k)[:,None]*m
        out.append((p,t,u))
    return out
for n,(S,cap) in hair.styles().items():
    a,b,c=hair.join(clear(S)); z=a[:,2]; down=np.clip((1.60-z)/.05,0,1); ww={"head":1-down}; zz=np.clip((1.60-z)/.153,0,1.99); ww["hair_0"]=down*(1-np.clip(zz,0,1)); ww["hair_1"]=down*(np.clip(zz,0,1)-np.clip(zz-1,0,1)); ww["hair_2"]=down*np.clip(zz-1,0,1); ww={k:x for k,x in ww.items() if x.max()>.004}
    o.add("hair_"+n,a,b,c,ww,"hair",nor=normals(a,b)); print(n,len(b),end=", ")
ca,cb,cc=cap; cb=cb[~((ca[:,1]<-.005)&(ca[:,2]<.045))[cb].any(1)]; ca=f.trunk(ca+H); o.add("cap",ca,cb,cc,{"head":np.ones(len(ca))},"cap",nor=normals(ca,cb)); o.save(DEST+"man.glb"); print("\nwritten",round(time.time()-T),"s",os.path.getsize(DEST+"man.glb")//1000,"kB")
