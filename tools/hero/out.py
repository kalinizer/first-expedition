"""Writes pieces onto the skeleton and the movements of assets/figures/man.glb, as one glb. Needs Blender as a module (bpy)."""
import bpy,os,json,tempfile
import numpy as np
from rig import Legs
from fit import WHO,back,back_n
HERE=os.path.dirname(os.path.abspath(__file__)); GAME=os.path.join(HERE,"../..")
class Out:
    def __init__(s,skeleton=f"assets/figures/{WHO}.glb"):
        s.legs=Legs(os.path.join(GAME,skeleton)); t=tempfile.NamedTemporaryFile(suffix=".glb",delete=False); t.write(s.legs.glb); t.close()
        bpy.ops.wm.read_factory_settings(use_empty=True); bpy.ops.import_scene.gltf(filepath=t.name); os.unlink(t.name)
        s.rig=[o for o in bpy.data.objects if o.type=="ARMATURE"][0]
        for o in [o for o in bpy.data.objects if o.type=="MESH"]: bpy.data.objects.remove(o)
        for m in list(bpy.data.meshes): bpy.data.meshes.remove(m)
        for m in list(bpy.data.materials): bpy.data.materials.remove(m)
        s.inv=np.array(s.rig.matrix_world.inverted())
    def add(s,name,v,tris,uv,weights,mat="m",color=None,morphs=None,nor=None,uv2=None):
        """v in the world (x left, y behind, z up); uv and colour for each point."""
        v=np.asarray(v,float); nor=back_n(v,np.asarray(nor)) if nor is not None else None; morphs={k:back(v+d)-back(v) for k,d in morphs.items()} if morphs else morphs; v=back(v); s.turned=getattr(s,'turned',{}); s.turned[name]=nor; v=s.legs.carry(v,weights)@s.inv[:3,:3].T+s.inv[:3,3]; d=bpy.data.meshes.new(name); d.from_pydata(v.tolist(),[],np.asarray(tris).tolist()); ix=np.array([l.vertex_index for l in d.loops])
        for nm,u in(("UVMap",uv),("UV2",uv2)):
            if u is None: continue
            l=d.uv_layers.new(name=nm); q=np.asarray(u,float)[ix].copy(); q[:,1]=1-q[:,1]; l.data.foreach_set("uv",q.ravel())
        if color is not None: a=d.color_attributes.new("Color","FLOAT_COLOR","POINT"); a.data.foreach_set("color",np.asarray(color,float).ravel()); d.color_attributes.active_color=a
        d.polygons.foreach_set("use_smooth",[True]*len(d.polygons))
        if nor is not None: d.normals_split_custom_set_from_vertices((np.asarray(nor)@s.inv[:3,:3].T).tolist())
        m=bpy.data.materials.get(mat) or bpy.data.materials.new(mat); d.materials.append(m)
        o=bpy.data.objects.new(name,d); bpy.context.scene.collection.objects.link(o); o.parent=s.rig; o.modifiers.new("a","ARMATURE").object=s.rig
        for n,w in weights.items():
            g=o.vertex_groups.new(name=n)
            for i in np.nonzero(w>.004)[0]: g.add([int(i)],float(w[i]),"REPLACE")
        if morphs:
            o.shape_key_add(name="Basis")
            for n,t in morphs.items(): k=o.shape_key_add(name=n); k.data.foreach_set("co",(v+np.asarray(t)@s.inv[:3,:3].T).ravel())
        return o
    def fewer(s,o,keep,nor):
        """Fewer triangles in one piece, with the light falling on it as before: each corner left takes the normal it had. nor: of the corners, in the world."""
        from scipy.spatial import cKDTree
        d=o.data; n0=len(d.vertices); old=np.zeros(n0*3); d.vertices.foreach_get("co",old); old=old.reshape(-1,3); nn=np.asarray(s.turned[o.name] if s.turned.get(o.name) is not None else nor)@s.inv[:3,:3].T; m=o.modifiers.new("d","DECIMATE"); m.ratio=keep; m.use_collapse_triangulate=True
        bpy.context.view_layer.objects.active=o; o.select_set(True); bpy.ops.object.modifier_move_to_index(modifier="d",index=0); bpy.ops.object.modifier_apply(modifier="d"); o.select_set(False); k=len(d.vertices); v=np.zeros(k*3); d.vertices.foreach_get("co",v); v=v.reshape(-1,3); f=np.zeros(k*3); d.vertices.foreach_get("normal",f); f=f.reshape(-1,3)
        w,i=cKDTree(old).query(v,k=6); fit=(nn[i]*f[:,None]).sum(2); g=np.where(fit>.2,1/(w+1e-5)**2,0); g[g.sum(1)==0]=1; r=(nn[i]*g[...,None]).sum(1); r/=np.maximum(np.linalg.norm(r,axis=1),1e-9)[:,None]; d.normals_split_custom_set_from_vertices(r.tolist())
    def save(s,path):
        bpy.ops.export_scene.gltf(filepath=path,export_format="GLB",export_yup=True,export_animations=True,export_animation_mode="ACTIVE_ACTIONS",export_morph_normal=False,export_vertex_color="ACTIVE",export_materials="PLACEHOLDER",export_skins=True,export_all_influences=False,export_optimize_animation_size=False,export_force_sampling=False)
