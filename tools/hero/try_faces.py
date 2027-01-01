"""Tries several faces at once, without building anything: painted colours, flat light, from the front and from the side. About five seconds for each.
    HERO=woman MPFB_DATA=x tools/hero/.venv/bin/python tools/hero/try_faces.py out.png 'as_now={}' 'softer={"jaw_wide":0.5,"chin_sharp":-0.8}' 'other={"base":"Victoria_Rubin"}'
What can be named is in face.py (warp). "base" starts from another of the samples, "kind" is one of its KINDS, "look" is a haircut."""
import sys,json,math,os; sys.path.insert(0,os.path.dirname(os.path.abspath(__file__)))
import numpy as np,bpy; from PIL import Image; from multiprocessing import Pool
import face,hair; from vrm import Vrm
HER=os.environ.get("HERO")=="woman"
def one(a):
    how,view,look,base=a; m=Vrm(base); H=m.at[m.human["head"]]; g={**face.GROWN,**how}
    bpy.ops.wm.read_factory_settings(use_empty=True); s=bpy.context.scene; s.render.engine="CYCLES"; s.cycles.samples=24; s.cycles.max_bounces=1; s.cycles.transparent_max_bounces=12; s.render.resolution_x=s.render.resolution_y=460; s.view_settings.view_transform="Standard"; w=bpy.data.worlds.new("w"); s.world=w; w.color=(.10,.11,.14)
    pid=os.getpid()
    def put(v,t,uv,im,col=None):
        d=bpy.data.meshes.new("m"); d.from_pydata(v.tolist(),[],t.tolist()); d.polygons.foreach_set("use_smooth",[True]*len(d.polygons)); o=bpy.data.objects.new("o",d); s.collection.objects.link(o); mt=bpy.data.materials.new("m"); mt.use_nodes=True; n=mt.node_tree; n.nodes.clear(); out=n.nodes.new("ShaderNodeOutputMaterial"); em=n.nodes.new("ShaderNodeEmission")
        if col is not None: df=n.nodes.new("ShaderNodeBsdfDiffuse"); df.inputs[0].default_value=(*col,1); n.links.new(df.outputs[0],out.inputs[0])
        else:
            p=f"/tmp/hf{pid}_{len(bpy.data.images)}.png"; im.save(p); I=n.nodes.new("ShaderNodeTexImage"); I.image=bpy.data.images.load(p); I.image.pack(); l=d.uv_layers.new(); ix=np.zeros(len(d.loops),int); d.loops.foreach_get("vertex_index",ix); l.data.foreach_set("uv",np.stack([uv[ix][:,0],1-uv[ix][:,1]],1).ravel()); tr=n.nodes.new("ShaderNodeBsdfTransparent"); mx=n.nodes.new("ShaderNodeMixShader"); n.links.new(I.outputs[0],em.inputs[0]); n.links.new(I.outputs[1],mx.inputs[0]); n.links.new(tr.outputs[0],mx.inputs[1]); n.links.new(em.outputs[0],mx.inputs[2]); n.links.new(mx.outputs[0],out.inputs[0])
        d.materials.append(mt)
    for n,p in m.parts(["FACE","EYE","SKIN"]).items():
        if "EyeExtra" in n or "Highlight" in n or "Body" in n: continue
        im=m.image(p["mat"]).convert("RGBA")
        if "Iris" in n: q=np.asarray(face.iris(im)).astype(float)/255; c=np.array([.25,.55,.55]); rgb=np.clip(c*q[...,:1]*1.5,0,1); rgb=rgb*(1-q[...,1:2])+q[...,1:2]; im=Image.fromarray((np.concatenate([rgb,q[...,3:]],-1)*255).astype(np.uint8))
        if any(x in n for x in("Brow","lash","line")): q=np.asarray(im).copy(); q[...,:3]=(34,22,30); im=Image.fromarray(q)
        if "_Face_00_SKIN" in n: im=face.paint(im)
        v=face.grow(p["v"]-H,g); off=.0006 if "Brow" in n or "lash" in n or "line" in n else 0; v=v-np.array([0,off,0]); put(v,p["tris"],p["uv"],im)
    S,cap=(hair.styles_her() if HER else hair.styles())[look]; put(cap[0],cap[1],None,None,(.05,.04,.05)); v,t,_=hair.join(S); put(v,t,None,None,(.16,.09,.12))
    cam=bpy.data.cameras.new("c"); cam.lens=100; co=bpy.data.objects.new("c",cam); s.collection.objects.link(co); s.camera=co; an=math.radians(view); dist=.95; co.location=(math.sin(an)*dist,-math.cos(an)*dist,.055); co.rotation_euler=(math.pi/2,0,an)
    l=bpy.data.lights.new("l","SUN"); l.energy=3; lo=bpy.data.objects.new("l",l); s.collection.objects.link(lo); lo.rotation_euler=(.8,0,-.6)
    p=f"/tmp/hfr{pid}.png"; s.render.filepath=p; bpy.ops.render.render(write_still=True); return Image.open(p).convert("RGB").copy()
if __name__=="__main__":
    A=[x.partition("=") for x in sys.argv[2:]]; J=[]
    for n,_,j in A:
        h=json.loads(j); h={**face.KINDS.get(h.pop("kind",""),{}),**h}; look=h.pop("look","long" if HER else "fringe"); b=h.pop("base","Sendagaya_Shino" if HER else "Sakurada_Fumiriya"); J+=[(h,0,look,b),(h,32,look,b)]
    with Pool(2) as p: R=p.map(one,J,chunksize=1)
    c=3; o=Image.new("RGB",(920*c,460*math.ceil(len(A)/c)))
    for i,r in enumerate(R): o.paste(r,((i//2%c)*920+(i%2)*460,i//2//c*460))
    o.save(sys.argv[1])
