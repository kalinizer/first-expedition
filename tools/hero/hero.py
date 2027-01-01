"""Builds assets/star: the first finely made hero with everything they can wear, on the game's own skeleton.
VROID=<folder with VRoid's CC0 samples> MPFB_DATA=<the data folder of MPFB> python3 hero.py, then poses.py      needs bpy, numpy, scipy and Pillow; takes about a minute"""
import sys,os,time; HERE=os.path.dirname(os.path.abspath(__file__)); sys.path.insert(0,HERE)
from fit import *; import head as head_; from scipy.spatial import cKDTree; from out import Out; from cloth import *; from wear import Wear; import flesh,hair
from PIL import Image
DEST=os.path.join(GAME,"assets/star/"); os.makedirs(DEST,exist_ok=True); T=time.time()
m=Vrm("Sakurada_Fumiriya"); f=Fit(m); H=m.at[m.human["head"]]; o=Out(); HJ=f.trunk(H[None])[0]; head=lambda p: f.trunk(np.asarray(p)+H); CHOICES=head_.CHOICES
def finer(v,t,uv,n,morph,w):
    """Every triangle in four, bulging the way the corners say (Phong tessellation), so that no outline has corners."""
    e=np.sort(np.concatenate([t[:,[0,1]],t[:,[1,2]],t[:,[2,0]]]),1); u,ix=np.unique(e,axis=0,return_inverse=True); ix=ix.ravel().reshape(3,-1).T+len(v); a,b=u.T
    def mids(p):
        k=(p[a]+p[b])/2; pa=k-((k-p[a])*n[a]).sum(1)[:,None]*n[a]; pb=k-((k-p[b])*n[b]).sum(1)[:,None]*n[b]; return k*.3+(pa+pb)*.35
    nm=n[a]+n[b]; nm/=np.maximum(np.linalg.norm(nm,axis=1),1e-9)[:,None]; half=lambda q:(q[a]+q[b])/2
    tt=np.concatenate([np.stack([t[:,0],ix[:,0],ix[:,2]],1),np.stack([ix[:,0],t[:,1],ix[:,1]],1),np.stack([ix[:,2],ix[:,1],t[:,2]],1),ix]); return np.concatenate([v,mids(v)]),tt,np.concatenate([uv,half(uv)]),np.concatenate([n,nm]),{k:np.concatenate([x,half(x)]) for k,x in morph.items()},{k:np.concatenate([x,half(x)]) for k,x in w.items()}
save=lambda im,n: im.save(DEST+n+".png"); SMALL=[]; PICS={}          # SMALL: the same for the lighter copy that fights, (name, kind, share of the triangles to keep, what Out.add takes)
for n,p in m.parts(["SKIN"]).items():
    if "Body" in n: im=m.image(p["mat"]).convert("RGB").resize((1024,1024)); hv=f.points(p["v"],p["bones"],p["w"]); ok=(hv[:,2]>1.47)&(np.abs(hv[:,0])<.10); q=np.clip((p["uv"][ok]*1024).astype(int),0,1023); tone=np.median(np.asarray(im)[q[:,1],q[:,0]],0)          # the colour of skin everything is painted in
# ---- the head and the body, one mesh: head.py and flesh.py
h=head_.Head(J); D=h.shapes(); F,B_,pic=head_.skin(h,tone); print("skin tone",tone); nl=head_.soft(h,F); w0=h.W; w={n:x[F["ix"]] for n,x in w0.items() if x[F["ix"]].max()>.01}; mo={k:d[F["ix"]] for k,d in D.items()}; lo=F["v"][:,2]<HJ[2]-.071
for d in mo.values(): d[lo]=0
near=np.minimum(cKDTree(h.rim+h.H).query(F["v"])[0],cKDTree((h.rim+h.H)*[-1,1,1]).query(F["v"])[0]); col=np.ones((len(F["v"]),4)); col[:,3]=head_.st(.72,.95,h.ao)*head_.st(.006,.016,near)*head_.st(6,10,h.ring[F["ix"]])          # no line round hollows, lids and lips
o.add("face",F["v"],F["t"],F["uv"],w,"face",color=col,morphs=mo,nor=nl); save(pic,"face"); save(Image.new("RGB",(16,16),(128,128,255)),"face_n"); PICS["face"]=pic; FV,FT=F["v"],F["t"]
hold=np.clip(1-near/.012,0,1)*.9+np.clip(1-h.ring[F["ix"]]/11,0,1)*.6; a,b,c,nn,m2,get=head_.lighter(FV,FT,F["uv"],nl,{k:mo[k] for k in list(head_.CHOICES)+list(head_.LIGHT)},.36,np.clip(hold,0,.95)); SMALL.append(("face",9,1,(a,b,c,{k:get(x[:,None])[:,0] for k,x in w.items()}),m2,nn))
for k,i in head_.pictures().items(): save(i.convert("RGB") if k in("white","mouth") else i,k); PICS[k]=i
for k,(a,b,c,mm,nn) in h.parts(D).items():
    ww={"head":np.ones(len(a))}; o.add(k,a,b,c,ww,k,morphs=mm,nor=nn)
    if k!="shine": SMALL.append((k,{"white":13,"iris":12,"mouth":4,"lash":10,"line":10,"brow":15}[k],1,(a,b,c,ww),dict(mm),nn))
# ---- the body: flesh.py, with the head's own neck grown into it
v,t,uv,ix,nn=(B_[k] for k in("v","t","uv","ix","n")); w={n:x[ix] for n,x in w0.items()}; save(flesh.paint(v,t,uv,nn,J,tone),"skin"); save(Image.new("RGB",(16,16),(128,128,255)),"skin_n"); whole=np.concatenate([t,ix.shape[0]+FT]); wv=np.concatenate([v,FV]); ww0={n:np.concatenate([x[ix],x[F["ix"]]]) for n,x in w0.items()}
armn=[n for n in w if n.startswith(("upperarm","lowerarm","hand","index","middle","ring","pinky","thumb"))]
trunk=Body(wv,whole,ww0,without=armn); arms=Body(wv,whole,ww0,without=[n for n in w if n not in armn and not n.startswith("clav")]); full=Body(wv,whole,ww0); W=Wear(trunk,arms); W.b=full; more=[n for n in J if n.startswith(("skirt_","cape_"))]+[n for n in("head",) if n not in full.names]; full.names+=more; full.W=np.pad(full.W,((0,0),(0,len(more))))
W.J0=HJ; W.face=BVHTree.FromPolygons([Vector(p) for p in FV],FT.tolist())
def skin(name,ok):
    q=t[ok[t].all(1)]; u=np.unique(q); mp=np.full(len(v),-1); mp[u]=np.arange(len(u)); ww={k:x[u] for k,x in w.items() if x[u].max()>.01}; a,b,c,d,_,e=finer(v[u],mp[q],uv[u],nn[u],{},ww) if name=="neck" else (v[u],mp[q],uv[u],nn[u],None,ww); SMALL.append(("skin_"+name,1,.18,(v[u],mp[q],uv[u],ww),None,None)); o.add("skin_"+name,a,b,c,e,"skin",nor=d)
hand=sum(w[n] for n in armn if not n.startswith(("upper","lower"))); low=sum(w[n] for n in armn if n.startswith("lower")); up=sum(w[n] for n in armn if n.startswith("upper")); tr=1-hand-low-up
skin("bust",(v[:,2]>1.562)&(np.abs(v[:,0])<.085)&(up<.2))
for k in "swords under vest coat collar sleeve:l sleeve:r trousers boots tails halfcape pauldron:l pauldron:r bracer:l bracer:r strapl belt harness knees hands extras patch".split():
    a=k.split(":")
    if k=="hands": W.gloves(v,t,full.W[:len(v)],full.names)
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
FINE=dict(tails=.45,coat=.42,vest=.5,under=.3,trousers=.4,boots=.45,sleeve_l=.5,sleeve_r=.5,gloves=.8,knees=.55,cape=.5)          # of the detailed copy
KEEP=dict(gloves=.13,belt=.16,harness=.22,knees=.10,earrings=.3,circlet=.5,eyepatch=.35,sword_vigil=.16,sword_ember=.16,sword_reed=.16,collar=.14,coat=.085,vest=.14,tails=.10)
for n,(vv,tt,uu,c,ww,nr) in made.items():
    if not n.startswith("sword"): c[:,3]=ao(vv,nr)
    ww={b:ww[:,i] for i,b in enumerate(full.names) if ww[:,i].max()>.004}; SMALL.append(("wear_"+n,0,KEEP.get(n,.11),(vv,tt,W.A.find(uu),ww,c),None,None)); ob=o.add("wear_"+n,vv,tt,W.A.find(uu),ww,"wear",color=c,nor=nr)
    if len(tt)>1500: o.fewer(ob,FINE.get(n,.5),nr)
    print(f"{n} {len(tt)}",end=", ")
print("\nlight",round(time.time()-T),"s")
W.A.p[...,3]=1-W.A.p[...,3]; P=(np.clip(W.A.p,0,1)*255).astype(np.uint8);          # glow is kept upside down: most of it is 1, so nothing treats the rest as see-through
N=(np.clip(W.A.n*.5+.5,0,1)*255).astype(np.uint8); save(Image.fromarray(P),"wear"); save(Image.fromarray(N),"wear_n")
for n,(vv,tt,uu,c,ww,nr) in made.items():
    e=np.cross(vv[tt[:,1]]-vv[tt[:,0]],vv[tt[:,2]]-vv[tt[:,0]]); k=(e*nr[tt].mean(1)).sum(1); print(n,round(float((k<0).mean()),2),end=" ")
# hair was combed for another skull: every point keeps its height above the skin, a little less of it, on the new one
OLD=[]; n_=0
for v_,t_ in [(f.trunk(p["v"]),p["tris"]) for n,p in m.parts(["SKIN"]).items() if "Face" in n]+[(f.trunk(hair.sample("Sakurada_Fumiriya")[1][0]+H),hair.sample("Sakurada_Fumiriya")[1][1])]: OLD.append((v_,t_+n_)); n_+=len(v_)
OLD=BVHTree.FromPolygons(np.concatenate([a for a,_ in OLD]).tolist(),np.concatenate([b for _,b in OLD]).tolist()); NEW=BVHTree.FromPolygons(FV.tolist(),FT[(np.abs(FV[FT][:,:,0])<.0745).all(1)].tolist())
def refit(p,less=.80):
    z=p[:,2]-HJ[2]; c=np.stack([np.zeros(len(p)),np.full(len(p),HJ[1]+.022),HJ[2]+np.clip(z,-.02,.072)],1); d=p-c; d[:,2]*=(z>.072); r=np.linalg.norm(d,axis=1)+1e-9; u=d/r[:,None]; out=p.copy()
    hit=lambda tr,c,u: next((x[3] for x in [tr.ray_cast(Vector(c+u*.4),Vector(-u),.4)] if x[0] is not None),None)
    for i in range(len(p)):
        a,b=hit(OLD,c[i],u[i]),hit(NEW,c[i],u[i])
        if a is None or b is None: continue
        a,b=.4-a,.4-b; out[i]=p[i]+u[i]*(b-a+(less-1)*max(r[i]-a,0)*np.clip((z[i]+.03)/.05,0,1))
    return out
# hair, kept clear of the collar and of the back: every lock moves as a whole, so none is crushed
def clear(S):
    out=[]; c=np.array([0,.002])
    for v,t,u in S:
        p=refit(f.trunk(v+H)); d=p[:,:2]-c; r=np.linalg.norm(d,axis=1)+1e-9; th=np.degrees(np.arctan2(d[:,0],-d[:,1])); z=p[:,2]
        if z.min()<1.575:
            need=np.interp(z,[1.47,1.50,1.60,1.66],[.05,.126,.122,0])*smooth(40,75,np.abs(th)); w=W.surf(np.clip(z,1.05,1.5),th,.05); need=np.maximum(need,np.linalg.norm(w[:,:2]-c,axis=1)*smooth(95,125,np.abs(th))*(z<1.50)); short=np.maximum(need-r,0); b=np.linspace(z.min(),z.max(),9); k=np.array([short[np.abs(z-q)<(b[1]-b[0])].max(initial=0) for q in b]); k=nd.gaussian_filter1d(np.maximum(k,nd.maximum_filter1d(k,3)*.8),.7,mode="nearest"); m=np.average(d,axis=0,weights=1e-3+np.clip(1.66-z,0,1)); m/=np.linalg.norm(m); p[:,:2]+=np.interp(z,b,k)[:,None]*m
        out.append((p,t,u))
    return out
for n,(S,cap) in hair.styles().items():
    a,b,c=hair.join(clear(S)); z=a[:,2]; down=np.clip((1.60-z)/.05,0,1); ww={"head":1-down}; zz=np.clip((1.60-z)/.153,0,1.99); ww["hair_0"]=down*(1-np.clip(zz,0,1)); ww["hair_1"]=down*(np.clip(zz,0,1)-np.clip(zz-1,0,1)); ww["hair_2"]=down*np.clip(zz-1,0,1); ww={k:x for k,x in ww.items() if x.max()>.004}
    SMALL.append(("hair_"+n,14,min(.35,2600/len(b)),(a,b,c,ww),None,None)); o.add("hair_"+n,a,b,c,ww,"hair",nor=normals(a,b)); print(n,len(b),end=", ")
ca,cb,cc=cap; cb=cb[~(((ca[:,1]<.012)&(ca[:,2]<.080))|((ca[:,1]<-.07)&(ca[:,2]<.155)))[cb].any(1)]; ca=refit(f.trunk(ca+H),.5); SMALL.append(("cap",3,.5,(ca,cb,cc,{"head":np.ones(len(ca))}),None,None)); o.add("cap",ca,cb,cc,{"head":np.ones(len(ca))},"cap",nor=normals(ca,cb)); o.save(DEST+"man.glb"); print("\nwritten",round(time.time()-T),"s",os.path.getsize(DEST+"man.glb")//1000,"kB")

# ---- the lighter copy, one picture for the clothes and one for everything else
import bpy
at_={"face":(0,0,512),"lash":(512,0,256),"line":(768,0,256),"iris":(512,256,128),"white":(640,256,128),"mouth":(768,256,128),"brow":(512,384,128),"cap":(896,256,128)}; art=Image.new("RGBA",(1024,512),(128,128,128,0)); PICS["cap"]=Image.open(DEST+"cap.png").convert("RGBA")
for k,(x,y,z) in at_.items(): art.paste(PICS[k].convert("RGBA").resize((z,z),Image.LANCZOS),(x,y))
save(art,"small_face"); save(Image.fromarray(P.reshape(1024,4,1024,4,4).mean((1,3)).astype(np.uint8)),"small_wear"); s=Out(); total={}
for n,kind,keep,(a,b,c,ww,*col),mo,nor in SMALL:
    col=col[0].copy() if col else np.ones((len(a),4)); col[:,2]=(kind+.5)/16; c=np.array(c,float)
    if n in at_: x,y,z=at_[n]; c=np.clip(c,.004,.996)*z/[1024,512]+[x/1024,y/512]
    if mo: mo={k:m_ for k,m_ in mo.items() if k in CHOICES or k in("blink","angry","sad","wide","smile","grim")}
    ob=s.add(n,a,b,c,ww,"small",color=col,morphs=mo,nor=nor)
    if keep<1:
        d=ob.modifiers.new("d","DECIMATE"); d.ratio=keep; d.use_collapse_triangulate=True; bpy.context.view_layer.objects.active=ob; ob.select_set(True); bpy.ops.object.modifier_move_to_index(modifier="d",index=0); bpy.ops.object.modifier_apply(modifier="d"); ob.select_set(False)
    total[n]=len(ob.data.polygons)
print("light:",total); s.save(DEST+"star.glb"); print("written",round(time.time()-T),"s",os.path.getsize(DEST+"star.glb")//1000,"kB")
