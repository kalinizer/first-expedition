"""People with the game's own faces and hair on whole bodies, and how they are posed. Used by cast.py. Needs Blender 5.3 with MPFB."""
import bpy, json, math, os, sys, random
import numpy as np
from mathutils import Vector as V, Quaternion as Q, Matrix as M, Euler
HERE=os.path.dirname(os.path.abspath(__file__)); LOB=os.path.join(HERE,"../.."); sys.path.insert(0,os.path.join(LOB,"tools/people"))
import base
bpy.ops.wm.read_factory_settings(use_empty=True)
import addon_utils; addon_utils.enable("bl_ext.user_default.mpfb",default_set=False)
from bl_ext.user_default.mpfb.services.humanservice import HumanService
S=bpy.context.scene; C=S.collection
LOOK=dict(lit=(1,1,1),dark=(.42,.40,.55),fog=(.05,.06,.12),near=6,far=40,cut=.18,ink=.0022)
def rgb(h):
    if not isinstance(h,str): return tuple(h)[:3]
    return tuple((c/12.92 if c<=.04045 else ((c+.055)/1.055)**2.4) for c in (int(h[i:i+2],16)/255 for i in (0,2,4)))
_m={}
def mat(col,shade=None,grain=0,scale=(6,6,6),glow=0,fog=True,soft=False):
    key=(str(col),str(shade),grain,scale,glow,fog,soft)
    if key in _m: return _m[key]
    m=bpy.data.materials.new("p"); m.use_nodes=True; n=m.node_tree.nodes; l=m.node_tree.links; n.clear()
    c=rgb(col); L=LOOK
    out=n.new("ShaderNodeOutputMaterial"); em=n.new("ShaderNodeEmission"); l.new(em.outputs[0],out.inputs[0])
    def mix(a,b,f,mode="MIX"):
        x=n.new("ShaderNodeMix"); x.data_type="RGBA"; x.blend_type=mode
        for s,v in ((x.inputs[0],f),(x.inputs[6],a),(x.inputs[7],b)):
            if hasattr(v,"links"): l.new(v,s)
            else: s.default_value=v if not isinstance(v,tuple) else (*v[:3],1)
        return x.outputs[2]
    col_=c; grain*=.55; scale=tuple(x*1.7 for x in scale)
    if grain:
        t=n.new("ShaderNodeTexCoord"); mp=n.new("ShaderNodeMapping"); mp.inputs[3].default_value=scale; l.new(t.outputs[3],mp.inputs[0])
        no=n.new("ShaderNodeTexNoise"); no.inputs["Scale"].default_value=1; no.inputs["Detail"].default_value=3; l.new(mp.outputs[0],no.inputs["Vector"])
        r=n.new("ShaderNodeValToRGB"); r.color_ramp.interpolation="CONSTANT"; e=r.color_ramp.elements; e[0].color=(0,0,0,1); e[1].position=.56; e[1].color=(1,1,1,1); q=e.new(.64); q.color=(.3,.3,.3,1)
        l.new(no.outputs[0],r.inputs[0]); mm=n.new("ShaderNodeMath"); mm.operation="MULTIPLY"; mm.inputs[1].default_value=grain; l.new(r.outputs[0],mm.inputs[0])
        col_=mix(c,tuple(x*.35 for x in c),mm.outputs[0])
    if glow: lit=mix(col_,(glow,)*3,1.0,"MULTIPLY"); fin=lit
    else:
        d=n.new("ShaderNodeBsdfDiffuse"); d.inputs[0].default_value=(1,1,1,1); s=n.new("ShaderNodeShaderToRGB"); l.new(d.outputs[0],s.inputs[0])
        bw=n.new("ShaderNodeRGBToBW"); l.new(s.outputs[0],bw.inputs[0]); r=n.new("ShaderNodeValToRGB"); e=r.color_ramp.elements
        e[0].position=L["cut"]; e[0].color=(0,0,0,1); e[1].position=L["cut"]+(.25 if soft else .012); e[1].color=(1,1,1,1); l.new(bw.outputs[0],r.inputs[0])
        a=mix(col_,L["lit"],1.0,"MULTIPLY"); b=tuple(min(x*y/z,1) for x,y,z in zip(rgb(shade),L["dark"],(.40,.38,.50))) if shade else mix(col_,L["dark"],1.0,"MULTIPLY"); fin=mix(b,a,r.outputs[0])
    if fog:
        cd=n.new("ShaderNodeCameraData"); mr=n.new("ShaderNodeMapRange"); mr.inputs[1].default_value=L["near"]; mr.inputs[2].default_value=L["far"]; l.new(cd.outputs[2],mr.inputs[0]); fin=mix(fin,L["fog"],mr.outputs[0])
    l.new(fin,em.inputs[0]) if hasattr(fin,"links") else setattr(em.inputs[0],"default_value",(*fin,1)); _m[key]=m; return m
def inkmat():
    m=_m.get("ink")
    if not m:
        m=bpy.data.materials.new("ink"); m.use_nodes=True; n=m.node_tree.nodes; l=m.node_tree.links; n.clear(); o=n.new("ShaderNodeOutputMaterial"); g=n.new("ShaderNodeNewGeometry"); t=n.new("ShaderNodeBsdfTransparent"); e=n.new("ShaderNodeEmission"); e.inputs[0].default_value=(.008,.006,.012,1); x=n.new("ShaderNodeMixShader")
        l.new(g.outputs["Backfacing"],x.inputs[0]); l.new(e.outputs[0],x.inputs[1]); l.new(t.outputs[0],x.inputs[2]); l.new(x.outputs[0],o.inputs[0]); m.surface_render_method="DITHERED"; m.use_backface_culling=True; m.use_backface_culling_shadow=True; _m["ink"]=m
    return m
def ink(o,w=1.0):
    o.data.materials.append(inkmat()); s=o.modifiers.new("ink","SOLIDIFY"); s.thickness=LOOK["ink"]*w; s.offset=1; s.use_flip_normals=True; s.use_rim=False; s.material_offset=len(o.data.materials)-1; return o
def mesh(name,v,f,m,smooth=True,line=1.0):
    d=bpy.data.meshes.new(name); d.from_pydata([tuple(map(float,p)) for p in v],[],[tuple(map(int,q)) for q in f]); d.materials.append(m); o=bpy.data.objects.new(name,d); C.objects.link(o)
    if smooth: d.polygons.foreach_set("use_smooth",[True]*len(d.polygons))
    if line: ink(o,line)
    return o
def put(o,at=(0,0,0),rot=(0,0,0),size=1,to=None):
    o.location=at; o.rotation_euler=[math.radians(a) for a in rot]; o.scale=(size,)*3 if isinstance(size,(int,float)) else size
    if to: o.parent=to
    return o
def box(sz,m,at=(0,0,0),rot=(0,0,0),line=1.0,to=None,jig=0,seed=0):
    r=random.Random(seed or hash((round(at[0],2),round(at[1],2),round(sz[0],2)))); x,y,z=[a/2 for a in sz]; v=[(sx*x+r.uniform(-jig,jig),sy*y+r.uniform(-jig,jig),sz_*z+r.uniform(-jig,jig)) for sx in(-1,1) for sy in(-1,1) for sz_ in(-1,1)]
    return put(mesh("box",v,[(0,1,3,2),(4,6,7,5),(0,4,5,1),(2,3,7,6),(0,2,6,4),(1,5,7,3)],m,False,line),at,rot,1,to)
def lathe(prof,m,seg=32,at=(0,0,0),rot=(0,0,0),line=1.0,to=None,smooth=True):
    v=[(r*math.cos(2*math.pi*k/seg),r*math.sin(2*math.pi*k/seg),z) for r,z in prof for k in range(seg)]
    f=[(i*seg+k,i*seg+(k+1)%seg,(i+1)*seg+(k+1)%seg,(i+1)*seg+k) for i in range(len(prof)-1) for k in range(seg)]
    return put(mesh("lathe",v,f,m,smooth,line),at,rot,1,to)
def empty(at=(0,0,0),rot=(0,0,0),to=None):
    o=bpy.data.objects.new("e",None); C.objects.link(o); return put(o,at,rot,1,to)
def key(o,f,at=None,rot=None,size=None):
    if at is not None: o.location=at; o.keyframe_insert("location",frame=f)
    if rot is not None: o.rotation_euler=[math.radians(a) for a in rot]; o.keyframe_insert("rotation_euler",frame=f)
    if size is not None: o.scale=(size,)*3 if isinstance(size,(int,float)) else size; o.keyframe_insert("scale",frame=f)
# ---------- people
_pts,_quads=base.load(); _N=len(_pts)
STYLE=[("eyes/{lr}-eye-scale-incr",.75),("eyes/{lr}-eye-height2-incr",.3),("eyes/{lr}-eye-height1-incr",.2),("eyes/{lr}-eye-height3-incr",.2),("nose/nose-scale-horiz-decr",.35),("nose/nose-volume-decr",.25),("chin/chin-width-decr",.45),("chin/chin-bones-decr",.35),("head/head-fat-decr",.55),("cheek/{lr}-cheek-volume-decr",.3),("head/head-scale-horiz-decr",.25),("mouth/mouth-scale-horiz-decr",.15),("mouth/mouth-scale-depth-decr",.55),("mouth/mouth-trans-backward",.45),("chin/chin-prominent-incr",.3),("head/head-scale-vert-incr",.1),("neck/neck-scale-horiz-decr",.3)]
FULL=dict(STYLE); FULL["eyes/{lr}-eye-scale-incr"]=1.15; FULL["eyes/{lr}-eye-height2-incr"]=.38; FULL["eyes/{lr}-eye-height1-incr"]=.25; FULL["eyes/{lr}-eye-height3-incr"]=.25; FULL["mouth/mouth-angles-up"]=.35; FULL["neck/neck-scale-horiz-decr"]=.55; FULL["neck/neck-scale-depth-decr"]=.25
def T(n):
    if "{lr}" in n: return T(n.replace("{lr}","l"))+T(n.replace("{lr}","r"))
    return base.target(n,_N)
PJ=json.load(open(os.path.join(LOB,"assets/people/parts.json"))); PB=open(os.path.join(LOB,"assets/people/parts.bin"),"rb").read()
def arr(a,k): return np.frombuffer(PB,k,a[1],a[0])
_sty=_pts+sum(T(a)*b for a,b in FULL.items()); _b=arr(PJ["base"],"<f4").reshape(-1,3)
OLD=np.array([int(np.argmin(((_sty-p)**2).sum(1))) for p in _b])
_fit=np.abs(_sty[OLD]-_b).max()
G=lambda p: np.stack([p[:,0],-p[:,2],p[:,1]],1)*.1
class Person:
    def __init__(s,sex="male",race="asian",old=0.0,build="average",weight="average",tall=0.0,genes={},hair="crop",beard=None,brow="plain",skin="d8a27e",haircol="2a2024",eye="4a3426",shirt="6b5a48",trousers="3a3438",boots="2c2220",tunic=None,length=.62,extra=None,accent="8a4030",wear=None,mood={},mood2=None,gloves=None,collar=True,at=(0,0,0),turn=0,size=1.0,sleeves=True,apron=None):
        P=_pts+sum(T(a)*b for a,b in STYLE)
        for a,w in (("young",1-old),("old",old)):
            if w<=0: continue
            P=P+w*(T(f"macrodetails/{race}-{sex}-{a}")+T(f"macrodetails/universal-{sex}-{a}-{build}muscle-{weight}weight")+.7*T(f"macrodetails/proportions/{sex}-{a}-{build}muscle-{weight}weight-idealproportions"))
        if tall: P=P+abs(tall)*T(f"macrodetails/height/{sex}-young-{build}muscle-{weight}weight-{'max' if tall>0 else 'min'}height")
        for g,w in {**genes,**{"expression/units/caucasian/"+k:v for k,v in mood.items()}}.items(): P=P+w*T(g)
        P2=P.copy()
        for k,v in (mood2 or {}).items(): P2=P2+v*T("expression/units/caucasian/"+k)
        D2=G(P2)-G(P); D2*=size
        W=G(P); W[:,2]-=W[:,2][np.array(sorted(set(sum(_quads["body"],[]))))].min(); W*=size
        b=HumanService.create_human(mask_helpers=False)
        if b.data.shape_keys: b.shape_key_clear()
        b.data.vertices.foreach_set("co",W.ravel()); b.data.update()
        r=HumanService.add_builtin_rig(b,"game_engine"); s.rig=r; r.hide_render=True; b.hide_render=True
        names=[g.name for g in b.vertex_groups]; bones=[x.name for x in r.data.bones]; bi={n:i for i,n in enumerate(bones)}
        w=np.zeros((_N,len(bones)))
        for v in b.data.vertices:
            for g in v.groups:
                if names[g.group] in bi: w[v.index,bi[names[g.group]]]=g.weight
        main=w.argmax(1); bn=np.array(bones); s.W=W; s.w=w; s.main=bn[main]; s.bones=bones; s.parts=[]; s.faces=[]
        dom=lambda q:[bn[main[i]] for i in q]
        def cut(name,quads,ok,m,off,sub=0,z=None):
            q=[f for f in quads if any(ok(x) for x in dom(f)) and (z is None or min(W[f][:,2])>z)]
            ids=sorted(set(sum(q,[]))); nw={a:i for i,a in enumerate(ids)}; t=base.triangles(quads); nor=base.normals(W,t)
            of_=np.full((len(ids),1),off)
            if name=="shirt" and tunic: of_[np.isin(main[ids],[bi["pelvis"],bi["spine_01"],bi["spine_02"]])]=-.004
            o=mesh(name,W[ids]+nor[ids]*of_,[[nw[i] for i in f] for f in q],m)
            if mood2 and name=="skin": s._second(o,D2[ids])
            s._bind(o,w[ids]); return o
        limb=lambda x:x.startswith(("hand","index","middle","ring","pinky","thumb"))
        body=_quads["body"]; tights=_quads["helper-tights"]
        sk=mat(skin,tuple(a*b for a,b in zip(rgb(skin),(.45,.26,.30))))
        cut("skin",body,lambda x:x in("head","neck_01") or (limb(x) and not gloves) or (not sleeves and x.startswith("lowerarm")),sk,0)
        if gloves: cut("gloves",body,lambda x:limb(x),mat(gloves),.002)
        cut("chest",[f for f in body if W[f][:,2].min()>W[:,2][main==bi["clavicle_l"]].min()-.05],lambda x:x in("spine_03","clavicle_l","clavicle_r"),sk,0)
        top=lambda x:x.startswith(("spine","clavicle","upperarm","pelvis")) or (sleeves and x.startswith("lowerarm"))
        cut("shirt",tights,top,mat(shirt,grain=.16,scale=(26,26,5)),.011)
        cut("legs",tights,lambda x:x.startswith(("thigh","calf","pelvis")),mat(trousers,grain=.16,scale=(30,30,5)),.008)
        kz=W[main==bi["calf_l"]][:,2].max()*.62
        cut("boots",[f for f in tights if W[f][:,2].max()<kz],lambda x:x.startswith(("foot","ball","calf")),mat(boots),.019)
        if tunic: cut("tunic",_quads["helper-skirt"],lambda x:True,mat(tunic,grain=.16,scale=(26,26,4)),.024,z=length*W[:,2].max()*.6)
        if collar:
            zc=r.data.bones["neck_01"].head_local.z+.012; ring=[]
            nb=np.array(sorted(set(sum(body,[])))); nb=nb[(np.abs(W[nb][:,2]-zc)<.03)&(np.abs(W[nb][:,0])<.068*size)]; c0=(W[nb].max(0)+W[nb].min(0))/2; h=(W[nb].max(0)-W[nb].min(0))/2
            vv=[(c0[0]+(h[0]*k1)*math.cos(t),c0[1]+(h[1]*k1)*math.sin(t),zc+dz-.02*(-math.sin(t))) for k1,dz in((1.62,-.05),(1.36,-.012),(1.20,.022),(1.08,.024),(1.02,-.03)) for t in[2*math.pi*k/28 for k in range(28)]]
            o=mesh("collar",vv,[(i*28+k,i*28+(k+1)%28,(i+1)*28+(k+1)%28,(i+1)*28+k) for i in range(4) for k in range(28)],mat(accent,grain=.16,scale=(26,26,5))); ww=np.zeros((len(vv),len(bones))); ww[:,bi["neck_01"]]=.4; ww[:,bi["spine_03"]]=.6; s._bind(o,ww)
        # face, hair and what is worn on the head: the game's own parts
        pts=P[OLD]; sw=w[OLD]; hb=bi["head"]
        H=mat(haircol,tuple(a*.35 for a in rgb(haircol))); I=mat((.012,.008,.014)); slot=dict(ink=I,crease=mat(tuple(a*.5 for a in rgb(skin))),brow=mat(haircol),hair=H,cloth=mat(shirt,grain=.3),accent=mat(accent,grain=.3),under=mat("b9a98c",grain=.2),leather=mat("5b3d2a",grain=.4),steel=mat("8d93a0","2e3344"),fur=mat("6a5a4c",grain=.5),linen=mat("cfc3a8"))
        def part(kind,name):
            for p in PJ["parts"][kind][name]:
                to=arr(p["to"],"<u2").reshape(-1,3).astype(int); ho=arr(p["hold"],"<f4").reshape(-1,3); of=arr(p["off"],"<f4").reshape(-1,3); tr=arr(p["tris"],"<i4").reshape(-1,3)
                at=G((pts[to]*ho[...,None]).sum(1)+of); at[:,2]+=s.lift; at*=size
                o=mesh(kind,at,tr,slot[p["slot"]],True,1.0 if kind in("hair","beard","body","extra","hat","worn") else 0)
                if mood2 and kind in('lash','crease','brow','mouth','beard'): s._second(o,(D2[OLD][to]*ho[...,None]).sum(1))
                ww=np.zeros((len(at),len(bones))); ww[:,hb]=1
                if kind in("body","extra"): ww=(sw[to]*ho[...,None]).sum(1)
                s._bind(o,ww)
                if kind=="body":
                    d=o.modifiers.new("out","DISPLACE"); d.strength=.014; d.mid_level=0; o.modifiers.move(len(o.modifiers)-1,0)
        s.lift=(W[OLD[0],2]/size)-G(P)[OLD[0],2]
        for k,n in (("lash","fine" if sex=="male" else "heavy"),("crease","near"),("brow",brow),("mouth","line"),("hair",hair),("beard",beard),("extra",extra),("body",wear)):
            if n: part(k,n)
        s.eyes=[]
        for a in (14598,14670):
            e=W[a:a+72]; c=(e.max(0)+e.min(0))/2; rad=(e[:,2].max()-e[:,2].min())/2
            m=bpy.data.materials.new("eye"); m.use_nodes=True; n=m.node_tree.nodes; l=m.node_tree.links; n.clear(); o=n.new("ShaderNodeOutputMaterial"); em=n.new("ShaderNodeEmission"); t=n.new("ShaderNodeTexCoord"); dt=n.new("ShaderNodeVectorMath"); dt.operation="DOT_PRODUCT"; dt.inputs[1].default_value=(0,-1,0); rr=n.new("ShaderNodeValToRGB"); el=rr.color_ramp; el.interpolation="CONSTANT"
            wh=[.62*a_*b_ for a_,b_ in zip((1,.97,.92),LOOK["lit"])]; el.elements[0].color=(*wh,1); el.elements[1].position=.865; el.elements[1].color=(.01,.008,.012,1)
            for ps,cc in ((.885,rgb(eye)),(.965,(.006,.004,.008))): x=el.elements.new(ps); x.color=(*cc,1)
            l.new(t.outputs["Normal"],dt.inputs[0]); l.new(dt.outputs["Value"],rr.inputs[0]); l.new(rr.outputs[0],em.inputs[0]); l.new(em.outputs[0],o.inputs[0])
            ball=lathe([(rad*math.sin(math.pi*k/20)+1e-5,-rad*math.cos(math.pi*k/20)) for k in range(21)],m,28,line=0); g=empty(); ball.parent=g
            g.parent=r; g.parent_type="BONE"; g.parent_bone="head"; g.matrix_world=M.Translation(V(c)); s.eyes.append(g)
        bpy.data.objects.remove(b); s.rest={x.name:x.matrix_local.copy() for x in r.data.bones}; s.H=W[:,2].max()
        r.location=at; r.rotation_euler=(0,0,math.radians(turn))
        for p in r.pose.bones: p.rotation_mode="QUATERNION"
    def _second(s,o,d):
        o.shape_key_add(name="a"); k=o.shape_key_add(name="b"); k.value=0
        for i,x in enumerate(d): k.data[i].co=k.data[i].co+V(map(float,x))
        s.faces.append(k)
    def feel(s,f,v):
        for k in s.faces: k.value=v; k.keyframe_insert("value",frame=f)
    def attach(s,o,bone):
        bpy.context.view_layer.update(); m=o.matrix_world.copy(); o.parent=s.rig; o.parent_type="BONE"; o.parent_bone=bone; o.matrix_world=m; bpy.context.view_layer.update(); return o
    def at(s,bone,tail=False):
        bpy.context.view_layer.update(); p=s.rig.pose.bones[bone]; return s.rig.matrix_world@(p.tail if tail else p.head)
    def loc(s,p): bpy.context.view_layer.update(); return s.rig.matrix_world.inverted()@V(p)
    def _bind(s,o,w):
        for i,n in enumerate(s.bones):
            ids=np.where(w[:,i]>.004)[0]
            if len(ids)==0: continue
            g=o.vertex_groups.new(name=n)
            for j in ids: g.add([int(j)],float(w[j,i]),"REPLACE")
        a=o.modifiers.new("arm","ARMATURE"); a.object=s.rig; o.modifiers.move(len(o.modifiers)-1,0); o.parent=s.rig; s.parts.append(o)
    # poses: everything in the person's own space, facing -Y, metres
    def pose(s,f,hips=(0,0,0),lean=0,side=0,turn=0,head=(0,0,0),hand_l=None,hand_r=None,el_l=(.5,.6,-.6),el_r=(-.5,.6,-.6),foot_l=None,foot_r=None,grip_l=.35,grip_r=.35,dir_l=None,dir_r=None,roll_l=0,roll_r=0,point_r=False,point_l=False,gaze=(0,0),knee=(0,-1,.1),tilt=0,hipturn=0,stretch=.998):
        r=s.rig; pb=r.pose.bones; up=bpy.context.view_layer.update
        for p in pb: p.matrix_basis=M()
        up()
        def tw(n,q):
            p=pb[n]; m=p.matrix.copy(); h=m.translation.copy(); p.matrix=M.Translation(h)@q.to_matrix().to_4x4()@M.Translation(-h)@m; up()
        def aim(n,d): 
            p=pb[n]; tw(n,(p.tail-p.head).rotation_difference(V(d)))
        p=pb["pelvis"]; m=p.matrix.copy(); m.translation+=V(hips); p.matrix=m; up()
        X,Y,Z=V((1,0,0)),V((0,1,0)),V((0,0,1)); R=math.radians
        if tilt or hipturn: tw("pelvis",Q(Z,R(hipturn))@Q(Y,R(tilt)))          # one hip higher than the other: what makes a stance out of standing
        for n in("spine_01","spine_02","spine_03"): tw(n,Q(Z,R(turn/3))@Q(X,R(lean/3))@Q(Y,R(side/3)))
        for n in("neck_01","head"): tw(n,Q(Z,R(head[1]/2))@Q(X,R(head[0]/2))@Q(Y,R(head[2]/2)))
        def two(a,b,end,t,pole,most=.998):
            A=pb[a].head.copy(); la=(pb[b].head-A).length; lb=(pb[end].head-pb[b].head).length; t=V(t); d=t-A; L=min(max(d.length,.05),(la+lb)*most); u=d.normalized(); x=(la*la-lb*lb+L*L)/(2*L); h=math.sqrt(max(la*la-x*x,0)); q=V(pole); q=(q-u*q.dot(u)).normalized(); E=A+u*x+q*h
            tw(a,(pb[b].head-A).rotation_difference(E-A)); tw(b,(pb[end].head-pb[b].head).rotation_difference(A+u*L-pb[b].head))
        for sd,t,po,g,dr,ro,pt in(("l",hand_l,el_l,grip_l,dir_l,roll_l,point_l),("r",hand_r,el_r,grip_r,dir_r,roll_r,point_r)):
            if t is None: t=((.24 if sd=="l" else -.24)*s.H/1.7,-.04,.83*s.H/1.7+hips[2])
            two("upperarm_"+sd,"lowerarm_"+sd,"hand_"+sd,t,po,stretch)
            hd=pb["hand_"+sd]; mid=pb["middle_01_"+sd]
            tw("hand_"+sd,(mid.head-hd.head).rotation_difference(V(dr) if dr else pb["hand_"+sd].head-pb["lowerarm_"+sd].head))
            if ro: tw("hand_"+sd,Q((mid.head-hd.head).normalized(),R(ro)))
            for fi in("index","middle","ring","pinky"):
                gg=.02 if pt and fi=="index" else g
                for k,a in((1,60),(2,85),(3,55)):
                    nm=f"{fi}_0{k}_{sd}"; f1=(pb["middle_01_"+sd].head-pb["hand_"+sd].head).normalized(); ac=(pb["index_01_"+sd].head-pb["pinky_01_"+sd].head).normalized()
                    tw(nm,Q(ac,R(a*gg)*(-1 if sd=="l" else 1)*s.curl))
            ac=(pb["middle_01_"+sd].head-pb["hand_"+sd].head).normalized()
            for k,a in((2,25),(3,45)): tw(f"thumb_0{k}_{sd}",Q(ac,R(a*g)*(1 if sd=="l" else -1)))
        for sd,t in(("l",foot_l),("r",foot_r)):
            if t is None: 
                q=s.rest["foot_"+sd].translation; t=(q.x,q.y,q.z)
            keep=(pb["ball_"+sd].head-pb["foot_"+sd].head).copy(); two("thigh_"+sd,"calf_"+sd,"foot_"+sd,t[:3],knee)
            if len(t)>3 and isinstance(t[3],(int,float)):      # a foot flat on the floor, its toes turned this many degrees
                p=pb["foot_"+sd]; p.matrix=M.Translation(p.head.copy())@(Q(Z,R(t[3])).to_matrix()@s.rest["foot_"+sd].to_3x3()).to_4x4(); up()
            else: tw("foot_"+sd,(pb["ball_"+sd].head-pb["foot_"+sd].head).rotation_difference(keep if len(t)<4 else V(t[3])))
        for p in pb: p.keyframe_insert("rotation_quaternion",frame=f)
        pb["pelvis"].keyframe_insert("location",frame=f)
    curl=1
    def look(s,f,yaw,pitch):
        for g in s.eyes:
            if not hasattr(s,"_e"): s._e={}
            b=s._e.setdefault(g.name,g.matrix_basis.to_quaternion()); g.rotation_mode="QUATERNION"; 
            q=(g.matrix_parent_inverse.to_quaternion()) ; g.rotation_quaternion=b@Euler((math.radians(pitch),0,math.radians(yaw))).to_quaternion(); g.keyframe_insert("rotation_quaternion",frame=f)
    def hold(s,o,side,at=(0,0,0),rot=(0,0,0)):
        """fasten a thing to a hand: at and rot in the hand's own axes"""
        o.parent=s.rig; o.parent_type="BONE"; o.parent_bone="hand_"+side; o.location=at; o.rotation_euler=[math.radians(a) for a in rot]
