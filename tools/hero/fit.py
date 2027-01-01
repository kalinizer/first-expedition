"""Puts one of VRoid's CC0 people on the bones of this game: same joints, same resting pose, so that every movement the game has fits them."""
import json,struct,os
import numpy as np
from vrm import Vrm
HERE=os.path.dirname(os.path.abspath(__file__)); GAME=os.path.join(HERE,"../..")
def joints(glb):
    b=open(glb,"rb").read(); k=struct.unpack("<I",b[12:16])[0]; j=json.loads(b[20:20+k]); par={c:i for i,n in enumerate(j["nodes"]) for c in n.get("children",[])}
    def loc(n):
        t=np.eye(4); x,y,z,w=n.get("rotation",[0,0,0,1]); t[:3,:3]=[[1-2*(y*y+z*z),2*(x*y-z*w),2*(x*z+y*w)],[2*(x*y+z*w),1-2*(x*x+z*z),2*(y*z-x*w)],[2*(x*z-y*w),2*(y*z+x*w),1-2*(x*x+y*y)]]; t[:3,:3]*=n.get("scale",[1,1,1]); t[:3,3]=n.get("translation",[0,0,0]); return t
    def w(i): return loc(j["nodes"][i]) if i not in par else w(par[i])@loc(j["nodes"][i])
    out={}
    for i in j["skins"][0]["joints"]:
        p=w(i)[:3,3]; out[j["nodes"][i]["name"]]=np.array([p[0],-p[2],p[1]])
    return out
WHO=os.environ.get("HERO","man"); GJ=joints(os.path.join(GAME,f"assets/figures/{WHO}.glb")); J=GJ          # the joints of the one being made
# A woman is made at the size of the man, height for height, and brought back to her own at the very end (back): so heads, hair and clothes are cut with one pattern, on a body of her own.
if WHO=="woman":
    from scipy.interpolate import PchipInterpolator
    _M=joints(os.path.join(GAME,"assets/figures/man.glb")); BIG=1.075; _z=[0,"foot_l","calf_l","thigh_l","spine_01","upperarm_l","head"]; _a=np.array([0]+[GJ[k][2] for k in _z[1:]]); _b=np.array([0]+[_M[k][2] for k in _z[1:]])
    _a=np.insert(_a,-1,_a[-1]-.062/BIG); _b=np.insert(_b,-1,_b[-1]-.062)          # the whole head, chin included, keeps its shape
    _a=np.r_[_a[0]-.1,_a,_a[-1]+np.array([.1,.3,.6])]; _b=np.r_[_b[0]-.1*BIG,_b,_b[-1]+np.array([.1,.3,.6])*BIG]; _up=PchipInterpolator(_a,_b); _down=PchipInterpolator(_b,_a)
    def fwd(p): p=np.asarray(p,float); return np.stack([p[...,0]*BIG,p[...,1]*BIG,_up(p[...,2])],-1)
    def back(p): p=np.asarray(p,float); return np.stack([p[...,0]/BIG,p[...,1]/BIG,_down(p[...,2])],-1)
    def back_n(p,n): q=np.stack([n[:,0]*BIG,n[:,1]*BIG,n[:,2]/_down.derivative()(p[:,2])],1); return q/np.maximum(np.linalg.norm(q,axis=1),1e-9)[:,None]
    J={k:fwd(p) for k,p in GJ.items()}
else: fwd=back=lambda p: np.asarray(p,float); back_n=lambda p,n: n
NAMES={"hips":"pelvis","spine":"spine_01","chest":"spine_02","upperChest":"spine_03","neck":"neck_01","head":"head"}
for s,l in(("left","l"),("right","r")):
    NAMES.update({s+"Shoulder":"clavicle_"+l,s+"UpperArm":"upperarm_"+l,s+"LowerArm":"lowerarm_"+l,s+"Hand":"hand_"+l,s+"UpperLeg":"thigh_"+l,s+"LowerLeg":"calf_"+l,s+"Foot":"foot_"+l,s+"Toes":"ball_"+l})
    for a,b in(("Thumb","thumb"),("Index","index"),("Middle","middle"),("Ring","ring"),("Little","pinky")):
        for i,c in enumerate(("Proximal","Intermediate","Distal")): NAMES[s+a+c]=f"{b}_0{i+1}_{l}"
def unit(v): return v/np.linalg.norm(v)
def least(a,b):
    a,b=unit(a),unit(b); v=np.cross(a,b); c=a@b; K=np.array([[0,-v[2],v[1]],[v[2],0,-v[0]],[-v[1],v[0],0]]); return np.eye(3)+K+K@K/(1+c)
def about(axis,t): a=unit(axis); K=np.array([[0,-a[2],a[1]],[a[2],0,-a[0]],[-a[1],a[0],0]]); return np.eye(3)+np.sin(t)*K+(1-np.cos(t))*K@K
TRUNK=("pelvis","spine_01","spine_02","spine_03","clavicle_l","clavicle_r","neck_01","head")
class Fit:
    """head: how large the head is beside what was drawn. Call .points(v, bones, weights) for positions, .turns(...) for normals."""
    def __init__(s,who,head=1.0,limb=1.13,at=J):
        s.m=who; s.J=at; h=who.human; s.of={h[k]:n for k,n in NAMES.items() if k in h}; A={NAMES[k]:who.at[h[k]] for k in NAMES if k in h}; s.A=A; s.T={}
        # anything else that hangs on a bone (strands of hair, ties) belongs to the bone above it
        ix={n:i for i,n in enumerate(who.names)}; s.bone=[]
        for i in range(len(who.names)):
            k=i
            while who.names[k] not in s.of and k in who.par: k=who.par[k]
            s.bone.append(s.of.get(who.names[k],"pelvis"))
        sh=(A["upperarm_l"]+A["upperarm_r"])/2; hp=(A["thigh_l"]+A["thigh_r"])/2; B=at
        ws=(hp[2]+sh[2])/2+.01; s.zs=[hp[2]-.30,hp[2],ws,sh[2]-.10,sh[2],A["neck_01"][2],A["head"][2],A["head"][2]+.5]; up=.5*head
        s.zt=[B["thigh_l"][2]-.29,B["thigh_l"][2],(B["thigh_l"][2]+B["upperarm_l"][2])/2+.01,B["upperarm_l"][2]-.107,B["upperarm_l"][2],B["neck_01"][2]-.006,B["head"][2]-.014,B["head"][2]-.014+up]
        s.xk=[1.14,1.12,1.06,1.22,B["upperarm_l"][0]/A["upperarm_l"][0]*.97,1.16,head,head]; s.yk=[1.12,1.12,1.02,1.20,1.20,1.18,head,head]; s.ys=[hp[1],hp[1],(hp[1]+sh[1])/2,sh[1],sh[1],A["neck_01"][1],A["head"][1],A["head"][1]]; s.yt=[-.004,-.004,-.006,-.012,-.012,-.012,-.030,-.030]
        if WHO=="woman":          # her chin lies below the joint of the head: it keeps the shape it was drawn with
            for q,x in((s.zs,A["head"][2]-.052),(s.zt,B["head"][2]-.066),(s.xk,head),(s.yk,head),(s.ys,A["head"][1]),(s.yt,-.030)): q.insert(6,x)
        for l in "lr":
            R=np.eye(3)
            for a,b in(("upperarm_","lowerarm_"),("lowerarm_","hand_")):
                d0=A[b+l]-A[a+l]; d1=B[b+l]-B[a+l]; R=least(R@d0,d1)@R; s.T[a+l]=(A[a+l],B[a+l],R,unit(d0),np.linalg.norm(d1)/np.linalg.norm(d0),limb)
            def palm(P):
                x=unit(P["middle_01_"+l]-P["hand_"+l]); n=unit(np.cross(P["index_01_"+l]-P["hand_"+l],P["pinky_01_"+l]-P["hand_"+l])); z=unit(n-x*(n@x)); return np.stack([x,np.cross(z,x),z],1)
            Rh=palm(B)@palm(A).T; x=unit(B["hand_"+l]-B["lowerarm_"+l]); a=s.T["lowerarm_"+l]; u=a[2]@np.array([0,0,1.]); v=Rh@np.array([0,0,1.]); u-=x*(u@x); v-=x*(v@x); tw=np.arctan2(np.cross(u,v)@x,u@v)
            s.T["lowerarm_"+l]=a+((x,tw),)
            k=np.linalg.norm(B["middle_01_"+l]-B["hand_"+l])/np.linalg.norm(A["middle_01_"+l]-A["hand_"+l]); s.T["hand_"+l]=(A["hand_"+l],B["hand_"+l],Rh,Rh.T@unit(B["middle_01_"+l]-B["hand_"+l]),k,1.12)
            for f in("thumb","index","middle","ring","pinky"):
                R=Rh
                for i in(1,2,3):
                    a=f"{f}_0{i}_{l}"; b=f"{f}_0{i+1}_{l}"
                    if i<3: d0=A[b]-A[a]; d1=B[b]-B[a]; R=least(R@d0,d1)@R; k=np.linalg.norm(d1)/np.linalg.norm(d0)
                    s.T[a]=(A[a],B[a],R,unit(d0),min(k,1.25),1.12)
            R=np.eye(3)
            for a,b in(("thigh_","calf_"),("calf_","foot_")):
                d0=A[b+l]-A[a+l]; d1=B[b+l]-B[a+l]; R=least(d0,d1); s.T[a+l]=(A[a+l],B[a+l],R,unit(d0),np.linalg.norm(d1)/np.linalg.norm(d0),limb)
            for a in("foot_","ball_"): s.T[a+l]=(A[a+l],B[a+l],about(np.array([0,0,1.]),(.10 if l=="l" else -.10)),np.array([0,0,1.]),.72,1.12)
    def trunk(s,v):
        z=v[:,2]; return np.stack([v[:,0]*np.interp(z,s.zs,s.xk),(v[:,1]-np.interp(z,s.zs,s.ys))*np.interp(z,s.zs,s.yk)+np.interp(z,s.zs,s.yt),np.interp(z,s.zs,s.zt)],1)
    def limb(s,n,v):
        a=s.T[n]; A,B,R,x,k,r=a[:6]; d=v-A; along=(d@x)[:,None]*x; q=(along*k+(d-along)*r)@R.T
        if len(a)>6:
            ax,tw=a[6]; L=np.linalg.norm(s.J["hand_"+n[-1]]-B); t=np.clip((q@ax)/L,0,1)*tw; c,si=np.cos(t)[:,None],np.sin(t)[:,None]; q=q*c+np.cross(ax,q)*si+ax*((q@ax)[:,None])*(1-c)
        return q+B
    def each(s,bones,w):
        names=np.array(s.bone)[bones]; return [(n,np.where(names==n,w,0).sum(1)) for n in np.unique(names)]
    def points(s,v,bones,w):
        out=np.zeros_like(v,dtype=float); tot=0; t=s.trunk(v)
        for n,k in s.each(bones,w): out+=k[:,None]*(t if n in TRUNK else s.limb(n,v)); tot=tot+k
        return out/tot[:,None]
    def weights(s,bones,w): return {n:k for n,k in s.each(bones,w) if k.max()>.01}
def normals(v,t,weld=True):
    k=np.cross(v[t[:,1]]-v[t[:,0]],v[t[:,2]]-v[t[:,0]])
    if weld: _,ix=np.unique(np.round(v,5),axis=0,return_inverse=True); ix=ix.ravel()
    else: ix=np.arange(len(v))
    n=np.zeros((ix.max()+1,3)); [np.add.at(n,ix[t[:,i]],k) for i in range(3)]; n/=np.maximum(np.linalg.norm(n,axis=1),1e-12)[:,None]; return n[ix]
