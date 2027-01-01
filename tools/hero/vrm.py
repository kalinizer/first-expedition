"""Reads VRoid project's sample people, which VRoid released under CC0 (licenseName CC0 stands in each file, and take() refuses any other).
x to the person's left, y behind them, z up, in metres: the way Blender sees somebody who looks at us."""
import json,struct,os,io
import numpy as np
SRC=os.environ.get("VROID",os.path.join(os.path.dirname(os.path.abspath(__file__)),".cache/vroid"))          # filled by setup.py
CT={5126:"<f4",5125:"<u4",5123:"<u2",5121:"u1"}; NC={"SCALAR":1,"VEC2":2,"VEC3":3,"VEC4":4,"MAT4":16}
turn=lambda p: np.stack([-p[:,0],p[:,2],p[:,1]],1) if p.shape[1]==3 else p      # VRM 0 looks along -z
class Vrm:
    def __init__(s,name):
        b=open(os.path.join(SRC,name+".vrm"),"rb").read(); n=struct.unpack("<I",b[12:16])[0]; s.j=json.loads(b[20:20+n]); s.B=b[28+n:]; j=s.j
        s.vrm=j["extensions"]["VRM"]; assert s.vrm["meta"]["licenseName"]=="CC0",name
        par={c:i for i,x in enumerate(j["nodes"]) for c in x.get("children",[])}
        def w(i): t=np.array(j["nodes"][i].get("translation",[0,0,0]),float); return t+(w(par[i]) if i in par else 0)
        s.par=par; s.names=[x.get("name","") for x in j["nodes"]]; s.at={x:turn(w(i)[None])[0] for i,x in enumerate(s.names)}
        s.human={h["bone"]:s.names[h["node"]] for h in s.vrm["humanoid"]["humanBones"]}
        s.skin_of={x["mesh"]:x.get("skin") for x in j["nodes"] if "mesh" in x}
    def acc(s,i):
        a=s.j["accessors"][i]; c=NC[a["type"]]; t=CT[a["componentType"]]
        if "bufferView" not in a: r=np.zeros((a["count"],c),np.float32)
        else:
            v=s.j["bufferViews"][a["bufferView"]]; o=v.get("byteOffset",0)+a.get("byteOffset",0); z=np.dtype(t).itemsize*c; st=v.get("byteStride",0) or z
            r=np.lib.stride_tricks.as_strided(np.frombuffer(s.B,"u1",(a["count"]-1)*st+z,o),(a["count"],z),(st,1)).copy().view(t).reshape(-1,c)
        if "sparse" in a:
            r=r.copy(); q=a["sparse"]; vi=s.j["bufferViews"][q["indices"]["bufferView"]]; vv=s.j["bufferViews"][q["values"]["bufferView"]]
            ix=np.frombuffer(s.B,CT[q["indices"]["componentType"]],q["count"],vi.get("byteOffset",0)+q["indices"].get("byteOffset",0)); r[ix]=np.frombuffer(s.B,t,q["count"]*c,vv.get("byteOffset",0)+q["values"].get("byteOffset",0)).reshape(-1,c)
        return r
    def image(s,mat,slot="_MainTex"):
        from PIL import Image
        m=s.vrm["materialProperties"][mat]; t=m["textureProperties"].get(slot); 
        if t is None: return None
        v=s.j["bufferViews"][s.j["images"][s.j["textures"][t]["source"]]["bufferView"]]; return Image.open(io.BytesIO(s.B[v.get("byteOffset",0):v.get("byteOffset",0)+v["byteLength"]]))
    def parts(s,want=None):
        """One piece for each picture it is painted with: {name: dict(v, n, uv, tris, bones, w, morph, mat)}; hair stays cut into its strands (strand)."""
        out={}
        for mi,me in enumerate(s.j["meshes"]):
            jo=s.j["skins"][s.skin_of[mi]]["joints"]; done={}
            for k,p in enumerate(me["primitives"]):
                mat=p["material"]; name=s.j["materials"][mat]["name"]; A=p["attributes"]
                if want and not any(x in name for x in want): continue
                f=s.acc(p["indices"]).ravel().astype(int).reshape(-1,3); key=(name,A["POSITION"]); o=out.setdefault(name,dict(v=[],n=[],uv=[],tris=[],bones=[],w=[],strand=[],morph={},mat=mat,count=0))
                if key not in done:
                    done[key]=o["count"]; v=turn(s.acc(A["POSITION"])); N=len(v); o["v"].append(v); o["n"].append(turn(s.acc(A["NORMAL"]))); o["uv"].append(s.acc(A["TEXCOORD_0"])); o["bones"].append(np.array(jo)[s.acc(A["JOINTS_0"]).astype(int)]); o["w"].append(s.acc(A["WEIGHTS_0"])); o["strand"].append(np.full(N,-1)); o["count"]+=N
                    tn=(me.get("extras") or {}).get("targetNames") or (p.get("extras") or {}).get("targetNames") or []
                    for a,t in zip(tn,p.get("targets",[])): o["morph"].setdefault(a,[]).append(turn(s.acc(t["POSITION"])))
                base=done[key]; o["tris"].append(f+base); 
                st=np.concatenate(o["strand"]); st[np.unique(f)+base]=k; o["strand"]=[st]
        for n,o in out.items():
            for k in("v","n","uv","bones","w","tris","strand"): o[k]=np.concatenate(o[k])
            o["morph"]={a:np.concatenate(x) for a,x in o["morph"].items()}
            use=np.unique(o["tris"]); m=np.full(len(o["v"]),-1); m[use]=np.arange(len(use)); o["tris"]=m[o["tris"]]
            for k in("v","n","uv","bones","w","strand"): o[k]=o[k][use]
            o["morph"]={a:x[use] for a,x in o["morph"].items()}
        return out
if __name__=="__main__":
    for n in ["Sakurada_Fumiriya","HairSample_Male"]:
        m=Vrm(n); print(n,{k:tuple(np.round(m.at[v],3)) for k,v in m.human.items() if k in("hips","spine","chest","upperChest","neck","head","leftUpperArm","leftLowerArm","leftHand","leftIndexProximal","leftUpperLeg","leftLowerLeg","leftFoot","leftToes")})
        for k,o in m.parts().items(): print(" ",k,len(o["v"]),len(o["tris"]),np.round(o["v"].min(0),3),np.round(o["v"].max(0),3),len(o["morph"]))
