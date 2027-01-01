"""The bare body: MakeHuman's base mesh (CC0), shaped as a tall, trained man, with the joints and weights MakeHuman gives it."""
import json,os,sys
import numpy as np
HERE=os.path.dirname(os.path.abspath(__file__)); sys.path.append(os.path.join(HERE,"../people"))
import base
RIGS=os.path.join(base.DATA,"rigs/standard")
SHAPE={"macrodetails/caucasian-male-young":.5,"macrodetails/asian-male-young":.5,"macrodetails/universal-male-young-averagemuscle-averageweight":.55,"macrodetails/universal-male-young-maxmuscle-averageweight":.45,
       "macrodetails/proportions/male-young-averagemuscle-averageweight-idealproportions":.55,"macrodetails/proportions/male-young-maxmuscle-averageweight-idealproportions":.45,
       "torso/torso-vshape-incr":.45,"torso/measure-waist-circ-decr":.25,"hip/hip-scale-horiz-decr":.25}
WHO=os.environ.get("HERO","man")
if WHO=="woman":
    SHAPE={"macrodetails/caucasian-female-young":.35,"macrodetails/asian-female-young":.65,"macrodetails/universal-female-young-averagemuscle-averageweight":.55,"macrodetails/universal-female-young-maxmuscle-averageweight":.30,"macrodetails/universal-female-young-averagemuscle-minweight":.15,
       "macrodetails/proportions/female-young-averagemuscle-averageweight-idealproportions":.70,"macrodetails/proportions/female-young-maxmuscle-averageweight-idealproportions":.30,
       "breast/female-young-averagemuscle-averageweight-averagecup-maxfirmness":.6,"breast/nipple-point-decr":1.0,"breast/nipple-size-decr":1.0}
def full(n): return full(n.replace("{lr}","l"))+full(n.replace("{lr}","r")) if "{lr}" in n else base.target(n,N)
PTS,QUADS=base.load(); N=len(PTS)
def shape(more={}):
    P=PTS.copy()
    for n,w in {**SHAPE,**more}.items(): P+=w*full(n)
    return plain(P) if WHO=="woman" else P
def plain(P):
    """A dressmaker's figure: under clothes, and without clothes too, the chest is one smooth form."""
    global _nb
    if "_nb" not in globals():
        q=np.array(QUADS["body"]); e=np.unique(np.sort(np.concatenate([q[:,[0,1]],q[:,[1,2]],q[:,[2,3]],q[:,[3,0]]]),1),axis=0); _nb=(np.concatenate([e[:,0],e[:,1]]),np.concatenate([e[:,1],e[:,0]]))
    a,b=_nb; c=np.maximum(np.bincount(a,minlength=N),1)[:,None]; d=full("breast/nipple-size-incr"); d=np.linalg.norm(d,axis=1); at=[P[(d>d.max()*.3)&(PTS[:,0]*f>0)].mean(0) for f in(1,-1)]; P=P.copy()
    for p in at:
        k=np.clip(1-np.linalg.norm(P-p,axis=1)/.55,0,1)[:,None]; k=np.minimum(k*2.5,1)
        for _ in range(14): L=np.stack([np.bincount(a,P[b,i],minlength=N) for i in range(3)],1)/c; P=P+k*.6*(L-P); L=np.stack([np.bincount(a,P[b,i],minlength=N) for i in range(3)],1)/c; P=P-k*.42*(L-P)
    return P
def make(more={},by=None):
    """by: what to do to the points before they are turned upright and the joints are found"""
    P=shape(more)
    if by: P=by(P)
    P=np.stack([P[:,0],-P[:,2],P[:,1]],1)*.1; body=np.unique(np.concatenate([np.array(q) for q in QUADS["body"]])); P[:,2]-=P[body,2].min()
    rig=json.load(open(os.path.join(RIGS,"rig.game_engine.json"))); rig=rig.get("bones",rig); J={}
    for n,b in rig.items():
        h=b["head"]
        if h["strategy"]=="CUBE": J[n]=P[np.unique(np.concatenate([np.array(q) for q in QUADS[h["cube_name"]]]))].mean(0)
        elif h["strategy"]=="MEAN": J[n]=P[h["vertex_indices"]].mean(0)
        elif h["strategy"]=="VERTEX": J[n]=P[h["vertex_index"]]
        else: print("joint?",n,h)
    W={}
    for n,l in json.load(open(os.path.join(RIGS,"weights.game_engine.json")))["weights"].items():
        a=np.zeros(N); i=np.array([x[0] for x in l],int); a[i]=[x[1] for x in l]; W[n]=a
    tot=sum(W.values()); W={n:a/np.maximum(tot,1e-9) for n,a in W.items()}
    return P,J,W,base.triangles(QUADS["body"])
def settle(P,A,W,B,girth=1.03,wide=(1.0,)):
    """Lengthens that body bone by bone until its joints are those of the game (B). Thickness changes by `girth` alone, so muscles keep their shape."""
    from fit import least,unit,about; from scipy.interpolate import PchipInterpolator
    out=np.zeros_like(P); V={}
    z=["ground","thigh_l","spine_01","spine_02","spine_03","upperarm_l","clavicle_l","neck_01","head"]; za=[A["thigh_l"][2]-.3]+[A[k][2] for k in z[1:]]; zb=[B["thigh_l"][2]-.3*girth]+[B[k][2] for k in z[1:]]
    o=np.argsort(za); za,zb=np.array(za)[o],np.array(zb)[o]; za=np.append(za,za[-1]+.4); zb=np.append(zb,zb[-1]+.4*girth)
    ya=np.interp(za,sorted([A[k][2] for k in("thigh_l","spine_02","upperarm_l","neck_01","head")]),[A[k][1] for k in("thigh_l","spine_02","upperarm_l","neck_01","head")]); yb=np.interp(zb,sorted([B[k][2] for k in("thigh_l","spine_02","upperarm_l","neck_01","head")]),[B[k][1] for k in("thigh_l","spine_02","upperarm_l","neck_01","head")])
    sx=B["upperarm_l"][0]/A["upperarm_l"][0]; gx=np.interp(za,[A["spine_03"][2],A["upperarm_l"][2],A["neck_01"][2]],[girth,sx,girth])
    V["trunk"]=np.stack([P[:,0]*np.interp(P[:,2],za,gx),(P[:,1]-np.interp(P[:,2],za,ya))*girth+np.interp(P[:,2],za,yb),PchipInterpolator(za,zb,extrapolate=True)(P[:,2]) if WHO=="woman" else np.interp(P[:,2],za,zb)],1)
    T={}
    for l in "lr":
        for chain in (["upperarm_","lowerarm_","hand_"],["thigh_","calf_","foot_"]):
            for a,b in zip(chain,chain[1:]):
                d0,d1=A[b+l]-A[a+l],B[b+l]-B[a+l]; T[a+l]=(A[a+l],B[a+l],least(d0,d1),unit(d0),np.linalg.norm(d1)/np.linalg.norm(d0),girth)
        T["hand_"+l]=(A["hand_"+l],B["hand_"+l],least(A["middle_01_"+l]-A["hand_"+l],B["middle_01_"+l]-B["hand_"+l]),unit(A["middle_01_"+l]-A["hand_"+l]),np.linalg.norm(B["middle_01_"+l]-B["hand_"+l])/np.linalg.norm(A["middle_01_"+l]-A["hand_"+l]),girth)
        for f in("thumb","index","middle","ring","pinky"):
            for i in(1,2,3):
                a=f"{f}_0{i}_{l}"; b=f"{f}_0{i+1}_{l}" if i<3 else None; d0,d1=(A[b]-A[a],B[b]-B[a]) if b else (d0,d1); T[a]=(A[a],B[a],least(d0,d1),unit(d0),np.linalg.norm(d1)/np.linalg.norm(d0),girth)
        for a in("foot_","ball_"): T[a+l]=(A[a+l],B[a+l],np.eye(3),np.array([0,0,1.]),B["foot_"+l][2]/A["foot_"+l][2],girth)
    for n,w in W.items():
        k=w>0
        if not k.any(): continue
        if n in T: a,b,R,x,s,r=T[n]; d=P[k]-a; along=(d@x)[:,None]*x; q=(along*s+(d-along)*r)@R.T+b
        else: q=V["trunk"][k]
        out[k]+=w[k,None]*q
    rest=sum(W.values())<.5; out[rest]=V["trunk"][rest]; return out
def collar(v,t,hv,ht,low=1.515,high=1.575,cut=1.598):
    """Brings the top of the neck to the neck of the head it gets, and ends the body there. Returns points, the triangles that stay, and the points of the head's own neck, as thick as the body wants it."""
    from mathutils.bvhtree import BVHTree; from mathutils import Vector
    axis=lambda z: np.stack([np.zeros_like(z),np.interp(z,[1.44,1.52,1.60],[.002,-.018,-.028]),z],1); ray=lambda tr,c,d,far=.16: tr.ray_cast(Vector(c),Vector(d),far)[3]
    own=BVHTree.FromPolygons(v.tolist(),t.tolist()); hv=hv.copy(); used=np.unique(ht); used=used[(hv[used,2]<1.66)&(hv[used,2]>1.46)]
    C=axis(hv[used,2]); D=hv[used]-C; R=np.linalg.norm(D,axis=1); thick=np.clip((1.625-hv[used,2])/.05,0,1)*np.clip((hv[used,1]+.085)/.03+np.clip((1.585-hv[used,2])/.02,0,1),0,1)      # the head's own slim neck swells to the body's on its way down
    for i,c,d,r,u in zip(used,C,D,R,thick):
        h=ray(own,c,d/r); 
        if h is not None and u>0: hv[i]=c+d/r*(r*(1-u)+min(h,r*1.5)*u)
    tree=BVHTree.FromPolygons(hv.tolist(),ht.tolist()); v=v.copy(); k=np.where((v[:,2]>low)&(v[:,2]<1.68)&(np.abs(v[:,0])<.075)&(np.abs(v[:,1]+.02)<.10))[0]; C=axis(v[k,2]); D=v[k]-C; R=np.linalg.norm(D,axis=1)
    z_=v[:,2].copy(); fr=np.clip((-.035-v[:,1])/.02,0,1)
    for i,c,d,r in zip(k,C,D,R):
        h=ray(tree,c,d/max(r,1e-6))
        if h is None or r>h*1.5: continue
        u=np.clip((v[i,2]-low)/(high-low),0,1); u=u*u*(3-2*u); v[i]=c+d/r*(r*(1-u)+(h+np.interp(v[i,2],[1.55,1.578,1.594],[.0008,.0008,-.006])-.006*np.clip((z_[i]-1.560)/.014,0,1)*fr[i])*u)
    gone=(z_>cut)|((z_>1.53)&(v[:,1]<-.088))|((z_>1.578)&(v[:,1]<-.045)); return v,t[~gone[t].any(1)],hv
def unwrap(v,t):
    """One point for each place in the picture: points, triangles, where in the picture, and which point each was."""
    pairs={}; uvs=[]
    for l in open(os.path.join(base.DATA,"3dobjs/base.obj")):
        if l.startswith("vt "): a=l.split(); uvs.append((float(a[1]),1-float(a[2])))
    faces=[]; group=None
    for l in open(os.path.join(base.DATA,"3dobjs/base.obj")):
        if l.startswith("g "): group=l.split()[1]
        elif l.startswith("f ") and group=="body": faces.append([tuple(int(y)-1 for y in x.split("/")[:2]) for x in l.split()[1:]])
    of={}
    for f in faces:
        for k in((0,1,2),(0,2,3)) if len(f)==4 else((0,1,2),): of[tuple(f[i][0] for i in k)]=[f[i] for i in k]
    ids={}; out=[[ids.setdefault(c,len(ids)) for c in of[tuple(q)]] for q in t.tolist()]; c=np.array(list(ids)); return v[c[:,0]],np.array(out),np.array(uvs)[c[:,1]],c[:,0]
def paint(v,t,uv,n,J,tone,size=1024):
    """Skin: one colour, warmer where blood is close (knuckles, elbows, knees, fingertips), deeper in the hollows."""
    from scipy.spatial import cKDTree; from scipy import ndimage as nd; from PIL import Image
    _,a=np.unique(np.round(v,5),axis=0,return_inverse=True); a=a.ravel(); e=np.concatenate([t[:,[0,1]],t[:,[1,2]],t[:,[2,0]]]); m=a.max()+1; lap=np.zeros((m,3)); c=np.zeros(m); P=np.zeros((m,3)); P[a]=v; np.add.at(lap,a[e[:,0]],P[a[e[:,1]]]-P[a[e[:,0]]]); np.add.at(c,a[e[:,0]],1); hollow=((lap/np.maximum(c,1)[:,None])[a]*n).sum(1)
    for _ in range(6): s=np.zeros(m); np.add.at(s,a[e[:,0]],hollow[e[:,1]]); hollow=.4*hollow+.6*(s/np.maximum(c,1))[a]
    hollow*=np.clip(np.abs(v[:,2]-1.572)/.03,0,1); warm=np.zeros(len(v))          # the head begins there, with the plain colour
    for k,p in J.items():
        r=.030 if k.startswith(("lowerarm","calf")) else .011 if "_02_" in k or "_03_" in k else .014 if "_01_" in k and not k.startswith("sp") else 0
        if r: warm=np.maximum(warm,np.exp(-(np.linalg.norm(v-p,axis=1)/(r*1.5))**2)*(.7 if r>.02 else 1))
    tone=np.array(tone)/255; k=np.clip(hollow/.0012,-1,1)[:,None]; col=tone*(1-.5*np.array([.05,.16,.17])*np.clip(k,0,1)+.05*np.clip(-k,0,1)); col=col*(1-warm[:,None]*np.array([.0,.13,.13])); im=np.zeros((size,size,3)); got=np.zeros((size,size),bool); q=uv*size-.5
    for f in t:
        p=q[f]; x0,y0=np.floor(p.min(0)).astype(int); x1,y1=np.ceil(p.max(0)).astype(int)+1; x0,y0=max(x0,0),max(y0,0); X,Y=np.meshgrid(np.arange(x0,min(x1,size)),np.arange(y0,min(y1,size)))
        if X.size==0: continue
        d=(p[1,0]-p[0,0])*(p[2,1]-p[0,1])-(p[2,0]-p[0,0])*(p[1,1]-p[0,1])
        if abs(d)<1e-9: continue
        b=((X-p[0,0])*(p[2,1]-p[0,1])-(p[2,0]-p[0,0])*(Y-p[0,1]))/d; g=((p[1,0]-p[0,0])*(Y-p[0,1])-(X-p[0,0])*(p[1,1]-p[0,1]))/d; ok=(b>=-.02)&(g>=-.02)&(b+g<=1.02); im[Y[ok],X[ok]]=(1-b-g)[ok][:,None]*col[f[0]]+b[ok][:,None]*col[f[1]]+g[ok][:,None]*col[f[2]]; got[Y[ok],X[ok]]=True
    i=nd.distance_transform_edt(~got,return_distances=False,return_indices=True); return Image.fromarray((np.clip(im[i[0],i[1]],0,1)*255).astype(np.uint8))
