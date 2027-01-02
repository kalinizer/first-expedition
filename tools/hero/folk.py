"""Builds assets/star/folk.glb and folk_light.glb (HERO=woman: in her/): what people wear where they come from, see folkwear.py. Files of their own, so that
building them never touches man.glb, star.glb or their pictures. HERO=man|woman python tools/hero/folk.py [robe ...]     (see build.py for what it needs)
The lighter copy has only the good side of the cloth. Its UV.x is 1 or 2 more than the place in the picture: that means the second picture, folk_small.png,
and with 2 that the back is painted as the lining (see star_fight.gdshader)."""
import os,sys,tempfile,time
HERE=os.path.dirname(os.path.abspath(__file__)); sys.path.insert(0,HERE); BEGAN=time.time()
# the same body as hero.py makes, with its own neck: everything up to where the clothes begin. What it draws on the way goes nowhere
_src=open(os.path.join(HERE,"hero.py")).read().split('for k in "swords under vest coat')[0]; _tmp=tempfile.mkdtemp()+"/"
_src=_src.replace('DEST=os.path.join(GAME,"assets/star/her/" if HER else "assets/star/")','DEST=%r'%_tmp).replace('save=lambda im,n: im.save(DEST+n+".png")','save=lambda im,n: None').replace("W=Wear(trunk,arms)","W=Folk(trunk,arms)").replace('n.startswith(("skirt_","cape_"))','n.startswith(("skirt_","cape_","sleeve_"))')
from folkwear import Folk,PIECES
import folkwear
exec(compile(_src,os.path.join(HERE,"hero.py"),"exec")); os.rmdir(_tmp); print("body",round(time.time()-BEGAN),"s")
DEST=os.path.join(GAME,"assets/star/her/" if HER else "assets/star/"); what=[a for a in sys.argv[1:] if a in PIECES] or list(PIECES)
for k in what: [getattr(W,f)() for f in PIECES[k]]; print(k,round(time.time()-BEGAN),"s",flush=True)
W.A.lay(); print("picture full to",W.A.y); made={n:M.done() for n,M in W.out.items()}; g=np.random.default_rng(1); rays=g.standard_normal((14,3)); rays/=np.linalg.norm(rays,axis=1)[:,None]; o=Out(); light=Out() if False else None; LIGHT=[]
def sky_of(k):
    ns=[n for n in made if n.split("_")[0]==k]; at=[];c=0
    for n in ns: at.append(made[n][1]+c); c+=len(made[n][0])
    return BVHTree.FromPolygons(np.concatenate([made[n][0] for n in ns]+[v]).tolist(),np.concatenate(at+[t+c]).tolist())
def ao(sky,p,n):
    out=np.zeros(len(p))
    for i in range(len(p)):
        c=0
        for r in rays: d=r if r@n[i]>0 else -r; c+=sky.ray_cast(Vector(p[i]+n[i]*.004+d*.002),Vector(d),.16)[0] is None
        out[i]=c/len(rays)
    return np.clip(.25+out*.95,0,1)
skies={k:sky_of(k) for k in {n.split("_")[0] for n in made}}
def part(n,vv,tt,uv_,ww,c):
    """For the lighter copy: the good sides alone."""
    role=np.concatenate(W.out[n].role); q=tt[(role[tt]>0).all(1)]; i=np.unique(q); mp=np.full(len(vv),-1); mp[i]=np.arange(len(i)); LIGHT.append((n,0,vv[i],mp[q],uv_[i]+np.stack([role[i],0*role[i]],1),{b:x[i] for b,x in ww.items()},c[i],None))
for n,(vv,tt,uu,c,ww,nr) in made.items():
    c[:,3]=ao(skies[n.split("_")[0]],vv,nr); ww={b:ww[:,i] for i,b in enumerate(full.names) if ww[:,i].max()>.004}; uv_=W.A.find(uu); part(n,vv,tt,uv_,ww,c); ob=o.add("folk_"+n,vv,tt,uv_,ww,"wear",color=c,nor=nr)
    if len(tt)>1500: o.fewer(ob,folkwear.FINE_KEEPS.get(n,.27),nr)
    print(f"{n} {len(tt)}",end=", ")
for n,ok in getattr(W,"bare",{}).items():          # skin that only such a neck shows
    q=t[ok(v)[t].all(1)]; u_=np.unique(q); mp=np.full(len(v),-1); mp[u_]=np.arange(len(u_)); ww={k:x[u_] for k,x in w.items() if x[u_].max()>.01}; ob=o.add("skin_"+n,v[u_],mp[q],uv[u_],ww,"skin",nor=nn[u_]); o.fewer(ob,.5,nn[u_]) if len(q)>1500 else None; LIGHT.append(("skin_"+n,1,v[u_],mp[q],uv[u_],ww,None,nn[u_]))
P,N=W.A.p,W.A.n; half=lambda a,k: a.reshape(a.shape[0]//k,k,a.shape[1]//k,k,-1).mean((1,3)).astype(np.uint8)
Image.fromarray(P).save(DEST+"folk_wear.png",optimize=True); Image.fromarray(N).save(DEST+"folk_wear_n.png",optimize=True); Image.fromarray(half(P,2)).save(DEST+"folk_small.png",optimize=True)
def slim(path):
    """Weights and dyes as bytes instead of long numbers: a quarter less to keep."""
    import json,struct
    raw=open(path,"rb").read(); k=struct.unpack("<I",raw[12:16])[0]; j=json.loads(raw[20:20+k]); data=raw[28+k:]; views=j["bufferViews"]; new=b""; what={p["attributes"][a]:a for m in j["meshes"] for p in m["primitives"] for a in p["attributes"] if a in("WEIGHTS_0","COLOR_0")}; of={a["bufferView"]:i for i,a in enumerate(j["accessors"])}
    for i,b in enumerate(views):
        d=data[b.get("byteOffset",0):b.get("byteOffset",0)+b["byteLength"]]; a=of.get(i); kind=what.get(a)
        if kind:
            c=j["accessors"][a]; q=np.frombuffer(d,{5126:np.float32,5123:np.uint16}[c["componentType"]]).reshape(-1,4); f=q/65535. if q.dtype==np.uint16 else q.astype(float); r=np.round(f*255).astype(int)
            if kind=="WEIGHTS_0": r[np.arange(len(r)),r.argmax(1)]+=255-r.sum(1)
            d=r.astype(np.uint8).tobytes(); c["componentType"]=5121; c["normalized"]=True; c.pop("min",None); c.pop("max",None)
        new+=b"\0"*(-len(new)%4); b["byteOffset"]=len(new); b["byteLength"]=len(d); new+=d
    new+=b"\0"*(-len(new)%4); j["buffers"][0]["byteLength"]=len(new); t=json.dumps(j,separators=(",",":")).encode(); t+=b" "*(-len(t)%4); out=struct.pack("<III",0x46546C67,2,28+len(t)+len(new))+struct.pack("<II",len(t),0x4E4F534A)+t+struct.pack("<II",len(new),0x004E4942)+new; open(path,"wb").write(out); return len(out)
def write(o,path):
    o.rig.animation_data_clear(); bpy.ops.export_scene.gltf(filepath=path,export_format="GLB",export_yup=True,export_animations=False,export_vertex_color="ACTIVE",export_materials="PLACEHOLDER",export_skins=True,export_all_influences=False); print("\nwritten",os.path.basename(path),slim(path)//1000,"kB")
import bpy; write(o,DEST+"folk.glb"); o=Out(); total={}
for n,kind,a,b,c,ww,col,nor in LIGHT:
    col=col.copy() if col is not None else np.ones((len(a),4)); col[:,2]=(kind+.5)/16; name=n if n.startswith("skin_") else "folk_"+n; ob=o.add(name,a,b,c,ww,"small",color=col,nor=nor); d=ob.modifiers.new("d","DECIMATE"); d.ratio=KEEPS.get(n,KEEPS.get(n.split("_")[0],.15)) if (KEEPS:=getattr(folkwear,"KEEPS",{})) is not None else .15; d.use_collapse_triangulate=True; bpy.context.view_layer.objects.active=ob; ob.select_set(True); bpy.ops.object.modifier_move_to_index(modifier="d",index=0); bpy.ops.object.modifier_apply(modifier="d"); ob.select_set(False); total[name]=len(ob.data.polygons)
print("light:",total); write(o,DEST+"folk_light.glb"); print("DONE",WHO,round(time.time()-BEGAN),"s")
