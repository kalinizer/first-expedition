"""Builds assets/star (a man) or, with HERO=woman, assets/star/her: one finely made person with everything they can wear, on the game's own skeleton.
Run build.py, which starts this for both and then poses.py. HEROES_HANDOFF.md says how it all fits together."""
import sys,os,time; HERE=os.path.dirname(os.path.abspath(__file__)); sys.path.insert(0,HERE)
from fit import *; from face import grow,warp,paint,iris,CHOICES,EASY,KINDS,GROWN; from out import Out; from cloth import *; from wear import Wear; import flesh,hair
from PIL import Image
HER=WHO=="woman"; DEST=os.path.join(GAME,"assets/star/her/" if HER else "assets/star/"); os.makedirs(DEST,exist_ok=True); T=time.time()
m=Vrm("Sendagaya_Shino" if HER else "Sakurada_Fumiriya"); f=Fit(m); H=m.at[m.human["head"]]; o=Out(); HJ=f.trunk(H[None])[0]; head=lambda p: f.trunk(np.asarray(p)+H)
def finer(v,t,uv,n,morph,w):
    """Every triangle in four, bulging the way the corners say (Phong tessellation), so that no outline has corners."""
    e=np.sort(np.concatenate([t[:,[0,1]],t[:,[1,2]],t[:,[2,0]]]),1); u,ix=np.unique(e,axis=0,return_inverse=True); ix=ix.ravel().reshape(3,-1).T+len(v); a,b=u.T
    def mids(p):
        k=(p[a]+p[b])/2; pa=k-((k-p[a])*n[a]).sum(1)[:,None]*n[a]; pb=k-((k-p[b])*n[b]).sum(1)[:,None]*n[b]; return k*.3+(pa+pb)*.35
    nm=n[a]+n[b]; nm/=np.maximum(np.linalg.norm(nm,axis=1),1e-9)[:,None]; half=lambda q:(q[a]+q[b])/2
    tt=np.concatenate([np.stack([t[:,0],ix[:,0],ix[:,2]],1),np.stack([ix[:,0],t[:,1],ix[:,1]],1),np.stack([ix[:,2],ix[:,1],t[:,2]],1),ix]); return np.concatenate([v,mids(v)]),tt,np.concatenate([uv,half(uv)]),np.concatenate([n,nm]),{k:np.concatenate([x,half(x)]) for k,x in morph.items()},{k:np.concatenate([x,half(x)]) for k,x in w.items()}
save=lambda im,n: im.save(DEST+n+".png"); SMALL=[]; PICS={}          # SMALL: the same for the lighter copy that fights, (name, kind, share of the triangles to keep, what Out.add takes)
OTHER={b:Vrm(b) for b in {k.get("base") for k in KINDS.values()} if b}; OTHERS={b:(x.parts(["FACE","EYE","SKIN"]),x.at[x.human["head"]]) for b,x in OTHER.items()}
def kind(n,q,t,k,shape=None):
    """Where the points of this piece lie in one of the other faces. The same points, or it would be a crumpled paper."""
    k=dict(k); b=k.pop("base",None); how={**GROWN,**k}
    if b is None: return grow(q+(shape if shape is not None else 0),how)
    P,h=OTHERS[b]; c=[x for x in P if x==n] or [x for x in P if next(y for z,y in SHORT if z in x)==next(y for z,y in SHORT if z in n) and "EyeExtra" not in x]; assert len(c)==1,(n,b,c); x=P[c[0]]
    assert len(x["v"])==len(q) and (x["tris"]==t).all(),(n,b,len(x["v"]),len(q)); own=next((y for z,y in x["morph"].items() if shape is not None and z.endswith(EASY["blink"])),0); return grow(x["v"]-h+own,how)
SHORT=[("Brow","brow"),("Mouth","mouth"),("Iris","iris"),("Highlight","shine"),("White","white"),("lash","lash"),("line","line"),("_Face_00_SKIN","face"),("Body","body")]; 
for n,p in m.parts(["FACE","EYE","SKIN"]).items():
    if "EyeExtra" in n: continue
    k=next(b for a,b in SHORT if a in n); im=m.image(p["mat"]).convert("RGBA")
    if k=="body":
        hv=f.points(p["v"],p["bones"],p["w"]); ht=p["tris"]; hw=f.weights(p["bones"],p["w"]); huv=p["uv"]; SKIN=im.convert("RGB").resize((1024,1024),Image.LANCZOS); BUMP=m.image(p["mat"],"_BumpMap").convert("RGB").resize((1024,1024)); ok=(hv[:,2]>1.47)&(np.abs(hv[:,0])<.10); NK=ht[ok[ht].all(1)]; continue
    q=p["v"]-H; a=grow(q); base=f.trunk(a+H); mo={c:f.trunk(a+warp(c,a)+H)-base for c in CHOICES}; mo|={"kind_"+c:f.trunk(kind(n,q,p["tris"],x)+H)-base for c,x in KINDS.items()}; nn=normals(base,p["tris"])
    for c,t in EASY.items(): x=next((y for z,y in p["morph"].items() if z.endswith(t)),None); mo[c]=f.trunk(grow(q+x)+H)-base if x is not None else base*0
    x=next((y for z,y in p["morph"].items() if z.endswith(EASY["blink"])),None)
    for c,y in KINDS.items():                                # the lids of this kind meet somewhere else: what is missing from the one blink there is, when this kind shuts its eyes
        mo["shut_"+c]=f.trunk(kind(n,q,p["tris"],y,x)+H)-base-mo["kind_"+c]-mo["blink"] if x is not None else base*0
    if k=="mouth":          # the upper teeth stay with the skull when a mouth opens, so that they show under the lip
        up=(p["uv"][:,0]<.5)&(p["uv"][:,1]<.25)
        for c,z in dict(open=-.0028,angry=0 if HER else -.0020,joy=-.0035,wide=-.0028).items(): mo[c][up]+=[0,-.0012,z]
        q_=p["uv"][p["tris"]].mean(1); p["tris"]=p["tris"][np.argsort(np.where(q_[:,1]>.5,0,np.where(q_[:,0]>.5,1,np.where(q_[:,1]>.25,2,3))),kind="stable")]          # drawn from the back to the front: the hollow, the tongue, the teeth
    t,uv,w=p["tris"],p["uv"],{"head":np.ones(len(base))}
    if k=="iris": im=iris(im)
    if k=="face":
        im=paint(im)
        egg=(base-HJ-[0,.0,.055])/[.088,.105,.125]; egg/=np.linalg.norm(egg,axis=1)[:,None]; fr=np.clip((-(base[:,1]-HJ[1])-.005)/.04,0,1)[:,None]; nn2=nn*(1-.78*fr)+egg*.78*fr; nn2/=np.linalg.norm(nn2,axis=1)[:,None]
        r=normals(base,t); nl=r*(1-.78*fr)+egg*.78*fr; nl/=np.linalg.norm(nl,axis=1)[:,None]; SMALL.append(("face",9,1,(base,t,uv,w),dict(mo),nl))
        b2,t,uv,_,mo,w=finer(base,t,uv,nn,mo,w); e=(b2-HJ-[0,.0,.055])/[.088,.105,.125]; e/=np.linalg.norm(e,axis=1)[:,None]; fr=np.clip((-(b2[:,1]-HJ[1])-.005)/.04,0,1)[:,None]; r=normals(b2,t); nn=r*(1-.78*fr)+e*.78*fr; nn/=np.linalg.norm(nn,axis=1)[:,None]; base=b2; FV,FT=base,t; save(im.convert("RGB"),"face"); save(m.image(p["mat"],"_BumpMap").convert("RGB"),"face_n")
    elif k!="mouth": save(im.resize((512,512),Image.LANCZOS),k)
    else: save(im.convert("RGB").resize((256,256),Image.LANCZOS),k)
    if k not in("face","shine"): SMALL.append((k,{"white":13,"iris":12,"mouth":4,"lash":10,"line":10,"brow":15}[k],1,(base,t,uv,w),dict(mo),nn))
    if k=="white": WV,WT=base,t
    PICS[k]=im; o.add(k,base,t,uv,w,k,morphs=mo,nor=nn)
# ---- the body: flesh.py, with the head's own neck grown into it
P0,A0,w,T0=flesh.make(); v=fwd(flesh.settle(P0,A0,w,GJ)); v,t,hv=flesh.collar(v,T0,hv,NK); nn=normals(v,t,False); v,t,uv,ix=flesh.unwrap(v,t); w={n:x[ix] for n,x in w.items()}; nn=nn[ix]
tone=np.median(np.asarray(SKIN)[np.clip((huv[np.unique(NK)]*1024).astype(int),0,1023)[:,1],np.clip((huv[np.unique(NK)]*1024).astype(int),0,1023)[:,0]],0); pic=Image.new("RGB",(2048,1024)); pic.paste(SKIN,(0,0)); pic.paste(flesh.paint(v,t,uv,nn,J,tone),(1024,0)); save(pic,"skin"); pic=Image.new("RGB",(2048,1024),(128,128,255)); pic.paste(BUMP,(0,0)); save(pic,"skin_n"); uv=uv*[.5,1]+[.5,0]; huv=huv*[.5,1]
armn=[n for n in w if n.startswith(("upperarm","lowerarm","hand","index","middle","ring","pinky","thumb"))]
trunk=Body(v,t,w,without=armn); arms=Body(v,t,w,without=[n for n in w if n not in armn and not n.startswith("clav")]); full=Body(v,t,w); W=Wear(trunk,arms); W.b=full; more=[n for n in J if n.startswith(("skirt_","cape_"))]+[n for n in("head",) if n not in full.names]; full.names+=more; full.W=np.pad(full.W,((0,0),(0,len(more))))
W.J0=HJ; W.face=BVHTree.FromPolygons(np.concatenate([FV,WV]).tolist(),np.concatenate([FT,WT+len(FV)]).tolist()); W.headpts=FV; q=WV[WV[:,0]>0]; W.eye=(q.min(0)+q.max(0))/2; print('eye',(W.eye-HJ).round(4)); cp,ct,_=hair.sample("Sakurada_Fumiriya")[1]; cp=f.trunk(cp+H); sk=FT[~((np.abs(FV[FT][:,:,0])>HJ[0]+.0735)&(FV[FT][:,:,2]<HJ[2]+.056)).any(1)]; W.skull=BVHTree.FromPolygons(np.concatenate([FV,cp]).tolist(),np.concatenate([sk,ct+len(FV)]).tolist())
def skin(name,ok):
    q=t[ok[t].all(1)]; u=np.unique(q); mp=np.full(len(v),-1); mp[u]=np.arange(len(u)); ww={k:x[u] for k,x in w.items() if x[u].max()>.01}; a,b,c,d,_,e=finer(v[u],mp[q],uv[u],nn[u],{},ww) if name=="neck" else (v[u],mp[q],uv[u],nn[u],None,ww); SMALL.append(("skin_"+name,1,.18,(v[u],mp[q],uv[u],ww),None,None)); o.add("skin_"+name,a,b,c,e,"skin",nor=d)
hand=sum(w[n] for n in armn if not n.startswith(("upper","lower"))); low=sum(w[n] for n in armn if n.startswith("lower")); up=sum(w[n] for n in armn if n.startswith("upper")); tr=1-hand-low-up
skin("bust",(v[:,2]>1.562)&(np.abs(v[:,0])<.085)&(up<.2)); ok=(hv[:,2]>1.560)&(np.abs(hv[:,0])<np.interp(hv[:,2],[1.56,1.60],[.064,.12])); q=ht[ok[ht].all(1)]; u=np.unique(q); mp=np.full(len(hv),-1); mp[u]=np.arange(len(u)); a,b,c,d,_,e=finer(hv[u],mp[q],huv[u],normals(hv,ht)[u],{},{k:x[u] for k,x in hw.items() if x[u].max()>.01}); SMALL.append(("skin_neck",1,.5,(a,b,c,e),None,None)); o.add("skin_neck",a,b,c,e,"skin",nor=d); skin("hands",(hand+low>.5)&((hand>.02)|(np.abs(v[:,0])>.47))); skin("arms",(up+low>.2)&(hand<.5))
for k in "swords under vest coat collar sleeve:l sleeve:r trousers boots tails halfcape pauldron:l pauldron:r bracer:l bracer:r strapl belt harness knees hands extras patch".split():
    a=k.split(":")
    if k=="hands": W.gloves(v,t,full.W,full.names)
    elif k=="strapl": W.strap("sleeve_l","arm_l",.80,.022,.021)
    elif k=="extras": W.extras(lambda p: np.asarray(p)+HJ)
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
KEEP=dict(gloves=.13,belt=.16,harness=.22,knees=.10,earrings=.3,circlet=.5,eyepatch=1,sword_vigil=.16,sword_ember=.16,sword_reed=.16,collar=.14,coat=.085,vest=.14,tails=.10)
for n,(vv,tt,uu,c,ww,nr) in made.items():
    if not n.startswith("sword"): c[:,3]=ao(vv,nr)
    if n=="eyepatch": k=(nr[:,1]<-.05)&(np.linalg.norm(vv-W.eye,axis=1)<.045); q=nr[k].mean(0); nr[k]=nr[k]*.2+q/np.linalg.norm(q)*.8; nr[k]/=np.linalg.norm(nr[k],axis=1)[:,None]          # flat leather, not a lens
    ww={b:ww[:,i] for i,b in enumerate(full.names) if ww[:,i].max()>.004}; SMALL.append(("wear_"+n,0,KEEP.get(n,.11),(vv,tt,W.A.find(uu),ww,c),None,nr if n=="eyepatch" else None)); ob=o.add("wear_"+n,vv,tt,W.A.find(uu),ww,"wear",color=c,nor=nr)
    if len(tt)>1500: o.fewer(ob,FINE.get(n,.5),nr)
    print(f"{n} {len(tt)}",end=", ")
print("\nlight",round(time.time()-T),"s")
W.A.p[...,3]=1-W.A.p[...,3]; P=(np.clip(W.A.p,0,1)*255).astype(np.uint8);          # glow is kept upside down: most of it is 1, so nothing treats the rest as see-through
N=(np.clip(W.A.n*.5+.5,0,1)*255).astype(np.uint8); save(Image.fromarray(P),"wear"); save(Image.fromarray(N),"wear_n")
for n,(vv,tt,uu,c,ww,nr) in made.items():
    e=np.cross(vv[tt[:,1]]-vv[tt[:,0]],vv[tt[:,2]]-vv[tt[:,0]]); k=(e*nr[tt].mean(1)).sum(1); print(n,round(float((k<0).mean()),2),end=" ")
# hair, kept clear of the collar and of the back: every lock moves as a whole, so none is crushed
def lay(v):
    if not HER: return f.trunk(v+H)
    return v*np.stack([1+.16*smooth(.0,-.16,v[:,2]),1+.10*smooth(.0,-.16,v[:,2]),np.ones(len(v))],1)+HJ          # hers falls as it was drawn, a little wider over the shoulders
def clear(S):
    out=[]; c=np.array([0,.002])
    for v,t,u in S:
        p=lay(v); d=p[:,:2]-c; r=np.linalg.norm(d,axis=1)+1e-9; th=np.degrees(np.arctan2(d[:,0],-d[:,1])); z=p[:,2]
        if z.min()<1.575:
            need=np.interp(z,[1.47,1.50,1.60,1.66],[.05,.126,.122,0])*smooth(40,75,np.abs(th)); w=W.surf(np.clip(z,1.05,1.5),th,.05); need=np.maximum(need,np.linalg.norm(w[:,:2]-c,axis=1)*smooth(95,125,np.abs(th))*(z<1.50)); short=np.maximum(need-r,0); b=np.linspace(z.min(),z.max(),9); k=np.array([short[np.abs(z-q)<(b[1]-b[0])].max(initial=0) for q in b]); k=nd.gaussian_filter1d(np.maximum(k,nd.maximum_filter1d(k,3)*.8),.7,mode="nearest"); m=np.average(d,axis=0,weights=1e-3+np.clip(1.66-z,0,1)); m=m*[.30,1] if m[1]>.02 else m; m/=np.linalg.norm(m); p[:,:2]+=np.interp(z,b,k)[:,None]*m
        out.append((p,t,u))
    return out
for n,(S,cap) in (hair.styles_her() if HER else hair.styles()).items():
    a,b,c=hair.join(clear(S)); z=a[:,2]
    if HER: c[:,1]=.02+.96*np.clip((z.max()-z)/(z.max()-max(np.percentile(z,1),1.34)),0,1)          # one height for all where the second colour begins, as a dyer would do it
    down=np.clip((1.60-z)/.05,0,1); ww={"head":1-down}; zz=np.clip((1.60-z)/.153,0,1.99); ww["hair_0"]=down*(1-np.clip(zz,0,1)); ww["hair_1"]=down*(np.clip(zz,0,1)-np.clip(zz-1,0,1)); ww["hair_2"]=down*np.clip(zz-1,0,1); ww={k:x for k,x in ww.items() if x.max()>.004}
    SMALL.append(("hair_"+n,14,min(.5,3200/len(b)),(a,b,c,ww),None,None)); nh=normals(a,b); eg=(a-HJ-[0,.004,.085])/[1,1,1.15]; eg/=np.linalg.norm(eg,axis=1)[:,None]; nh=nh+.45*eg*np.clip((a[:,2]-1.62)/.05,0,1)[:,None]; nh/=np.maximum(np.linalg.norm(nh,axis=1),1e-9)[:,None]; o.add("hair_"+n,a,b,c,ww,"hair",nor=nh); print(n,len(b),end=", ")
ca,cb,cc=cap; cb=cb[~(((ca[:,1]<.012)&(ca[:,2]<.080))|((ca[:,1]<-.07)&(ca[:,2]<.155)))[cb].any(1)]; ca=f.trunk(ca+H); SMALL.append(("cap",3,.5,(ca,cb,cc,{"head":np.ones(len(ca))}),None,None)); o.add("cap",ca,cb,cc,{"head":np.ones(len(ca))},"cap",nor=normals(ca,cb)); o.save(DEST+"man.glb"); print("\nwritten",round(time.time()-T),"s",os.path.getsize(DEST+"man.glb")//1000,"kB")

# ---- the lighter copy, one picture for the clothes and one for everything else
import bpy
at_={"face":(0,0,512),"lash":(512,0,256),"line":(768,0,256),"iris":(512,256,128),"white":(640,256,128),"mouth":(768,256,128),"brow":(512,384,128),"cap":(896,256,128)}; art=Image.new("RGBA",(1024,512),(128,128,128,0)); PICS["cap"]=Image.open(os.path.join(GAME,"assets/star/cap.png")).convert("RGBA")
for k,(x,y,z) in at_.items(): art.paste(PICS[k].convert("RGBA").resize((z,z),Image.LANCZOS),(x,y))
save(art,"small_face"); save(Image.fromarray(P.reshape(1024,4,1024,4,4).mean((1,3)).astype(np.uint8)),"small_wear"); s=Out(); total={}
for n,kind,keep,(a,b,c,ww,*col),mo,nor in SMALL:
    col=col[0].copy() if col else np.ones((len(a),4)); col[:,2]=(kind+.5)/16; c=np.array(c,float)
    if n in at_: x,y,z=at_[n]; c=np.clip(c,.004,.996)*z/[1024,512]+[x/1024,y/512]
    if mo: mo={k:m_ for k,m_ in mo.items() if k in CHOICES or k.startswith(("kind_","shut_")) or k in("blink","angry","sad","wide","smile","grim")}
    ob=s.add(n,a,b,c,ww,"small",color=col,morphs=mo,nor=nor)
    if keep<1:
        d=ob.modifiers.new("d","DECIMATE"); d.ratio=keep; d.use_collapse_triangulate=True; bpy.context.view_layer.objects.active=ob; ob.select_set(True); bpy.ops.object.modifier_move_to_index(modifier="d",index=0); bpy.ops.object.modifier_apply(modifier="d"); ob.select_set(False)
    total[n]=len(ob.data.polygons)
print("light:",total); s.save(DEST+"star.glb"); print("written",round(time.time()-T),"s",os.path.getsize(DEST+"star.glb")//1000,"kB")

# When each movement begins lies in the same file the skeleton and the movements came from. Kept by hand it pointed at the wrong ones as soon as there were more
_said=json.load(open(DEST+"star.json")); _said["spans"]=json.load(open(os.path.join(GAME,"assets/figures/%s.json"%WHO)))["spans"]; json.dump(_said,open(DEST+"star.json","w"))
