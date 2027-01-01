"""The hero's own legs: the skeleton and every movement of assets/figures/man.glb, with longer shins. Everything is made on the game's bones and carried over here at the end."""
import json,struct,os
import numpy as np
LONG={"calf_l":1.025,"calf_r":1.025,"foot_l":1.10,"foot_r":1.10}          # how much further a bone sits from the one above it
SWAP=np.array([[1,0,0],[0,0,-1],[0,1,0.]])                                  # from y up to z up
def _m(q,p,s):
    x,y,z,w=np.array(q,float)/np.linalg.norm(q); m=np.eye(4); m[:3,:3]=np.array([[1-2*(y*y+z*z),2*(x*y-z*w),2*(x*z+y*w)],[2*(x*y+z*w),1-2*(x*x+z*z),2*(y*z-x*w)],[2*(x*z-y*w),2*(y*z+x*w),1-2*(x*x+y*y)]])*s; m[:3,3]=p; return m
class Legs:
    def __init__(s,glb):
        raw=bytearray(open(glb,"rb").read()); k=struct.unpack("<I",raw[12:16])[0]; j=json.loads(raw[20:20+k]); data=bytearray(raw[28+k:]); N=j["nodes"]; par={c:i for i,n in enumerate(N) for c in n.get("children",[])}; joints=j["skins"][0]["joints"]
        def world():
            W={}
            def w(i):
                if i not in W: n=N[i]; W[i]=(w(par[i]) if i in par else np.eye(4))@_m(n.get("rotation",[0,0,0,1]),n.get("translation",[0,0,0]),n.get("scale",[1,1,1]))
                return W[i]
            return {N[i]["name"]:w(i) for i in joints}
        def view(i):
            a=j["accessors"][i]; v=j["bufferViews"][a["bufferView"]]; c={"SCALAR":1,"VEC3":3,"MAT4":16}[a["type"]]; o=v.get("byteOffset",0)+a.get("byteOffset",0); return np.ndarray((a["count"],c),np.float32,data,o)
        old=world(); by={n.get("name"):i for i,n in enumerate(N)}
        for n,f in LONG.items(): N[by[n]]["translation"]=[x*f for x in N[by[n]]["translation"]]
        s.up=old["foot_l"][1,3]-world()["foot_l"][1,3]; f=1+s.up/(old["pelvis"][1,3]-old["foot_l"][1,3]); low=old["foot_l"][1,3]; lift=lambda p: low+(p-low)*f; pv=by["pelvis"]; t=N[pv]["translation"]; Rt=old["Root"] if "Root" in old else np.eye(4); R=Rt[:3,:3]; o=Rt[:3,3]
        def raised(p): w=p@R.T+o; w[...,1]=lift(w[...,1]); w[...,[0,2]]*=1+(f-1)*.5; return (w-o)@np.linalg.inv(R).T
        N[pv]["translation"]=raised(np.array(t,float)).tolist(); new=world(); done=set()
        for an in j["animations"]:
            for c in an["channels"]:
                if c["target"]["path"]!="translation": continue
                n=N[c["target"]["node"]].get("name"); i=an["samplers"][c["sampler"]]["output"]
                if n=="pelvis" or n in LONG: assert i not in done; done.add(i); q=view(i); q[:]=raised(q.astype(float)) if n=="pelvis" else q*LONG[n]
        ib=view(j["skins"][0]["inverseBindMatrices"]); s.old={}; s.new={}
        for i,k_ in enumerate(joints):
            n=N[k_]["name"]; b=ib[i].reshape(4,4).T.astype(float); ib[i]=(np.linalg.inv(new[n])@old[n]@b).T.ravel(); s.old[n]=SWAP@old[n][:3,3]; s.new[n]=SWAP@new[n][:3,3]
        h=json.dumps(j,separators=(",",":")).encode(); h+=b" "*(-len(h)%4); s.glb=struct.pack("<III",0x46546C67,2,28+len(h)+len(data))+struct.pack("<II",len(h),0x4E4F534A)+h+struct.pack("<II",len(data),0x004E4942)+bytes(data)
    def carry(s,v,w):
        """Points of something resting on the game's bones, to where they rest on the longer ones. w: {bone: weight of each point}"""
        out=np.zeros_like(v,dtype=float); tot=np.zeros(len(v))
        for n,k in w.items():
            k=np.broadcast_to(k,len(v)); a=s.old[n]; b=s.new[n]; d=v-a; e={"thigh_":"calf_","calf_":"foot_"}.get(n[:-1])
            if e: x=s.old[e+n[-1]]-a; L=np.linalg.norm(x); x/=L; f=np.linalg.norm(s.new[e+n[-1]]-b)/L; al=d@x; d=d+np.outer((np.clip(al,0,L)+np.maximum(al-L,0)-al)+np.clip(al,0,L)*(f-1),x)
            out+=k[:,None]*(d+b); tot+=k
        return out/np.maximum(tot,1e-9)[:,None]
