"""Takes the two CC0 heads apart: VRoid project's HairSample_Male and HairSample_Female (licenceName CC0 in both files).
python3 take.py <folder with the .vrm files>   writes man.npz, woman.npz and the pictures the atlas is painted from.
Points are in metres, x to the person's left, y behind the face, z up, the same way Blender and kit.py see a person."""
import json,struct,sys,io,os
import numpy as np
from PIL import Image
H=os.path.dirname(os.path.abspath(__file__)); SRC=sys.argv[1]
KINDS=[("FaceMouth","mouth"),("EyeWhite","white"),("FaceEyeline","line"),("FaceEyelash","lash"),("FaceBrow","brow"),("EyeIris","iris"),("EyeHighlight","light"),("Face_00","skin")]
WANT=dict(blink="EYE_Close",angry="ALL_Angry",sad="ALL_Sorrow",wide="ALL_Surprised",joy="ALL_Joy",smile="ALL_Fun",brow_down="BRW_Angry",brow_sad="BRW_Sorrow",brow_up="BRW_Surprised",blink_l="EYE_Close_L",open="MTH_A",grim="MTH_Angry",down="MTH_Sorrow",up="MTH_Fun")
for f,out in(("HairSample_Male.vrm","man"),("HairSample_Female.vrm","woman")):
    b=open(os.path.join(SRC,f),"rb").read(); n=struct.unpack("<I",b[12:16])[0]; j=json.loads(b[20:20+n]); B=b[28+n:]
    assert j["extensions"]["VRM"]["meta"]["licenseName"]=="CC0"
    def acc(i):
        a=j["accessors"][i]; c={"SCALAR":1,"VEC2":2,"VEC3":3,"VEC4":4}[a["type"]]; t={5126:"<f4",5125:"<u4",5123:"<u2",5121:"u1"}[a["componentType"]]
        if "bufferView" not in a: r=np.zeros((a["count"],c),np.float32)
        else:
            v=j["bufferViews"][a["bufferView"]]; o=v.get("byteOffset",0)+a.get("byteOffset",0); st=v.get("byteStride",0); sz=np.dtype(t).itemsize*c
            r=np.frombuffer(B,t,a["count"]*c,o).reshape(-1,c) if st in(0,sz) else np.array([np.frombuffer(B,t,c,o+k*st) for k in range(a["count"])])
        if "sparse" in a:
            r=r.copy(); s=a["sparse"]; vi=j["bufferViews"][s["indices"]["bufferView"]]; vv=j["bufferViews"][s["values"]["bufferView"]]
            ids=np.frombuffer(B,{5123:"<u2",5125:"<u4",5121:"u1"}[s["indices"]["componentType"]],s["count"],vi.get("byteOffset",0)+s["indices"].get("byteOffset",0)); r[ids]=np.frombuffer(B,"<f4",s["count"]*c,vv.get("byteOffset",0)+s["values"].get("byteOffset",0)).reshape(-1,c)
        return r
    turn=lambda p:np.stack([-p[:,0],p[:,2],p[:,1]],1)
    me=j["meshes"][0]; names=me.get("extras",me["primitives"][0].get("extras"))["targetNames"]; pick={k:next(i for i,q in enumerate(names) if q.endswith("Fcl_"+w)) for k,w in WANT.items()}
    data={}; seen={}
    for q in me["primitives"]:
        m=j["materials"][q["material"]]["name"]; k=next((b_ for a_,b_ in KINDS if a_ in m),None)
        if k is None: continue
        p=turn(acc(q["attributes"]["POSITION"])); uv=acc(q["attributes"]["TEXCOORD_0"]); tri=acc(q["indices"]).reshape(-1,3); used=np.unique(tri); new=np.zeros(len(p),int); new[used]=np.arange(len(used)); i=seen.get(k,0); seen[k]=i+1; key=f"{k}{i}"
        data[key+"_p"]=p[used].astype(np.float32); data[key+"_uv"]=uv[used].astype(np.float32); data[key+"_t"]=new[tri].astype(np.int32)
        for t,w in pick.items(): data[f"{key}_m_{t}"]=turn(acc(q["targets"][w]["POSITION"]))[used].astype(np.float32)
        print(out,key,m,len(used),len(tri),p[used].min(0).round(3),p[used].max(0).round(3))
    nd={q.get("name"):q for q in j["nodes"]}; np.savez_compressed(os.path.join(H,out+".npz"),**data)
    for im in j["images"]:
        k=next((b_ for a_,b_ in KINDS if im["name"].endswith(a_+"_00") or a_=="Face_00" and im["name"].endswith("Face_00")),None) or ("hair" if im["name"].endswith(("Hair_00","Hair_00_01")) else None)
        if k: v=j["bufferViews"][im["bufferView"]]; o=v.get("byteOffset",0); Image.open(io.BytesIO(B[o:o+v["byteLength"]])).save(os.path.join(H,f"{out}_{k}.png"),optimize=True)
