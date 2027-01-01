"""Builds the live figures: one skeleton for each kind of body, and everything it can wear as a mesh of its own.
blender -b --python cast.py -- man|woman|goblin|hob|chief       (see build.sh; writes assets/live/<kind>.glb and .json)

Colours are not colours but ramps of the person's palette (tools/art/mats.py), written into the corners of the mesh:
red = ramp number, green = fixed step + 1 (0 = lit), blue = how the steps of light fall (PLAIN, STEEL, SOFT, LINED, DIM)."""
import sys,os,json; H=os.path.dirname(os.path.abspath(__file__)); sys.path[:0]=[H,H+"/../art"]; sys.dont_write_bytecode=True
KIND=sys.argv[sys.argv.index("--")+1]
import kit; from kit import *
import rig as moves, oldposes as old
from mats import RAMPS
OUT=os.path.join(H,"../../assets/figures"); RN=list(RAMPS); LORD=KIND in("statue","castellan"); SEX="man" if LORD else KIND; MAN,WOMAN,GOB,HOB,CHIEF=[SEX==x for x in("man","woman","goblin","hob","chief")]; HERO=MAN or WOMAN; BRUTE=HOB or CHIEF
PLAIN,STEEL,SOFT,LINED,DIM=range(5); up=bpy.context.view_layer.update; R=math.radians
# ---------- paint: a material only remembers which ramp it stands for
_p={}
def paint(ramp,how=None,flat=None):
    how=(SOFT if ramp=="hair" else PLAIN) if how is None else how; q=(ramp,how,flat)
    if q not in _p: m=bpy.data.materials.new("|".join(map(str,q))); _p[q]=m; m["c"]=[(0 if ramp=="ink" else RN.index(ramp)+1)/16,(0 if flat is None else flat+1)/16,how/16]
    return _p[q]
INK=lambda:paint("ink",0,0)
def named(col,shade=None,grain=0,**k):
    if isinstance(col,str) and col in RN: return paint(col)
    if col==(.012,.008,.014): return INK()
    if isinstance(col,tuple): return paint("skin",PLAIN,1)
    return paint({"8d93a0":"steel","5b3d2a":"lea","b9a98c":"under","6a5a4c":"under"}.get(col,"lea"))
kit.mat=named; kit.inkmat=INK; kit.ink=lambda o,w=1.0:o; _rgb=kit.rgb; kit.rgb=lambda h:(.5,.5,.5) if isinstance(h,str) and not all(q in "0123456789abcdef" for q in h) else _rgb(h)
# ---------- which part a thing belongs to
PART=["body"]; _mesh=kit.mesh
def tagged(name,v,f,m,smooth=True,line=0):
    o=_mesh(name,v,f,m,smooth,0); o["part"]=PART[0]; o["fine"]=1.0; return o
kit.mesh=mesh=tagged
def fine(o,x): o["fine"]=x; return o
# ---------- bodies
SAD={"eyebrows-left-down":.6,"eyebrows-right-down":.6}
if HERO:
    cfg=dict(sex="male" if MAN else "female",race="asian",build="max" if MAN else "average",weight="min",brow="thick" if MAN else "plain",tall=.25 if MAN else .30,mood=SAD)
    if LORD: cfg.update(size=1.15 if KIND=="statue" else 1.20,weight="average")
    if WOMAN: cfg["genes"]={"chin/chin-width-decr":.9,"chin/chin-bones-decr":.9,"chin/chin-prominent-decr":.3}
else:
    g={"ears/{lr}-ear-scale-decr":1.0,"ears/{lr}-ear-wing-decr":1.0,"eyebrows/eyebrows-trans-down":.8,"eyebrows/eyebrows-trans-forward":.9,"cheek/{lr}-cheek-bones-incr":1.2,"cheek/{lr}-cheek-inner-decr":.9,"eyes/{lr}-eye-corner2-up":1.0,"eyes/{lr}-eye-bag-incr":.8}
    if GOB: g.update({"nose/nose-hump-incr":1.5,"nose/nose-scale-depth-incr":1.7,"nose/nose-scale-vert-incr":1.2,"nose/nose-point-down":1.4,"nose/nose-scale-horiz-incr":.5,"chin/chin-prominent-incr":1.6,"chin/chin-width-decr":.8,"chin/chin-triangle":.7,"chin/chin-jaw-drop-incr":.6,"mouth/mouth-scale-horiz-incr":2.0,"mouth/mouth-angles-up":.8,"head/head-scale-vert-decr":.5,"head/head-fat-decr":1.0,"eyes/{lr}-eye-scale-incr":1.5,"arms/measure-lowerarm-length-incr":.8,"hands/{lr}-hand-scale-incr":1.2,"hands/{lr}-hand-fingers-length-incr":1.0})
    else: g.update({"nose/nose-scale-horiz-incr":1.6,"nose/nose-scale-depth-incr":.4,"nose/nose-hump-incr":.7,"nose/nose-compression-compress":.5,"chin/chin-prognathism-incr":1.5,"chin/chin-bones-incr":1.8,"chin/chin-width-incr":1.5,"chin/chin-height-incr":.6,"mouth/mouth-scale-horiz-incr":1.7,"mouth/mouth-angles-down":1.0,"neck/neck-scale-horiz-incr":1.0,"hands/{lr}-hand-scale-incr":.8})
    cfg=dict(sex="male",race="african",old=.75 if GOB else .45,build="max",weight="min" if GOB else "average" if HOB else "max",brow=None,size=.80 if GOB else 1.02 if HOB else 1.18,genes=g,mood={"eyebrows-left-down":1.2,"eyebrows-right-down":1.2,"nose-compression":.9,"mouth-open":.42 if GOB else .20,"mouth-upward-retraction":.8,"mouth-retraction":.7,"eye-left-slit":.35,"eye-right-slit":.35})
def person(hair=None,beard=None,**k):
    q=dict(shirt="cloth",trousers="under",boots="lea",accent="accent",skin="skin",haircol="hair",collar=False,sleeves=False); q.update(cfg); q.update(k); return Person(hair=hair,beard=beard,**q)
PART[0]="junk"; p=person(); arm=p.rig; PB=arm.pose.bones; k=p.H/1.75; W,w8,MAINB=p.W,p.w,p.main; BONES=p.bones; T=kit.T;
if not HERO: exec(open(H+"/sculpt.py").read())
J=lambda b:p.rest[b].translation; quads=kit._quads
for o in p.parts:
    n=o.name.split(".")[0]
    if n in("lash","crease","brow","mouth"): o["part"]="face"; o["fine"]=.6 if n!="brow" else 1.0
_t=base.triangles(quads["body"]); NB=base.normals(W,_t); NT=base.normals(W,base.triangles(quads["helper-tights"]))
def shell(ok,off,m,src="helper-tights",z=(-9,9),keep=None,fine_=.22,swell=None):
    """A layer over the body: the faces that hang on these bones, a little way out."""
    test=ok if callable(ok) else lambda b:b.startswith(tuple(ok)); q=[f for f in quads[src] if any(test(MAINB[i]) for i in f) and z[0]<=W[f][:,2].mean()<=z[1] and (keep is None or keep(W[f].mean(0)))]
    if not q: raise SystemExit("nothing for "+str(ok))
    ids=sorted(set(sum(q,[]))); nw={a:i for i,a in enumerate(ids)}; N=NB if src=="body" else NT; of=np.full((len(ids),1),float(off))
    if swell: of[:,0]+=[swell(W[i]) for i in ids]
    o=mesh("shell",W[ids]+N[ids]*of,[[nw[i] for i in f] for f in q],m); p._bind(o,w8[ids]); o["fine"]=fine_; return o
def on(bone,o): p.attach(o,bone); return o
def weights(o,f):
    """f(co) -> {bone: weight}. For what hangs loose."""
    for v in o.data.vertices:
        for b,x in f(v.co).items():
            if x>.004: (o.vertex_groups.get(b) or o.vertex_groups.new(name=b)).add([v.index],x,"REPLACE")
    o["loose"]=1; return o
def cone(a,b,r,m,n=6,bend=(0,0,0)):
    a,b=V(a),V(b); d=(b-a).normalized(); u=d.orthogonal().normalized(); w=d.cross(u); v=[]
    for t,s in((0,1),(.35,.86),(.7,.5),(1,.02)): c=a.lerp(b,t)+V(bend)*t*(1-t)*2; v+=[c+(u*math.cos(2*math.pi*i/n)+w*math.sin(2*math.pi*i/n))*r*s for i in range(n)]
    return mesh("cone",v,[(j*n+i,j*n+(i+1)%n,(j+1)*n+(i+1)%n,(j+1)*n+i) for j in range(3) for i in range(n)],m)
def ball(at,r,m,n=8,sq=(1,1,1)):
    o=lathe([(max(.0004,r*math.sin(math.pi*j/6)),-r*math.cos(math.pi*j/6)) for j in range(7)],m,n,at); o.scale=sq; return o
def along(a,b,prof,m,n=12):
    """Rings along a limb: prof = (how far along, radius)."""
    a,b=V(a),V(b); d=b-a; o=lathe([(r,t*d.length) for t,r in prof],m,n); o.location=a; o.rotation_euler=d.to_track_quat("Z","Y").to_euler(); return o
def plate(bone,at,r,sq=(1,1,1),rot=(0,0,0),m=None):
    o=lathe([(r*math.sin(t),-r*math.cos(t)*.75) for t in[math.pi*.5*(1+j/5) for j in range(6)]],m or paint("steel"),12,at,rot); o.scale=sq; return on(bone,o)
SIDES=(("r",-1),("l",1))
# ---------- the bones of everything that hangs loose
pz=J("pelvis").z+.055*k; b_=W[:13380][(abs(W[:13380][:,2]-pz)<.03)&(abs(W[:13380][:,0])<.24*k)]; c0=(b_.max(0)+b_.min(0))/2; hw=(b_.max(0)-b_.min(0))/2; BR=(hw[0]+.012,hw[1]+.016)
LONG=.62*k; RING=8; nk=J("neck_01"); b_=W[:13380][(W[:13380][:,2]>nk.z-.22*k)&(W[:13380][:,2]<nk.z-.06*k)&(abs(W[:13380][:,0])<.16*k)]; BACK=b_[:,1].max(); FRONT=b_[:,1].min()
CAPE=.98*k; CX=(-.15*k,0,.15*k); ctop=nk.z-.045*k
bpy.context.view_layer.objects.active=arm; bpy.ops.object.mode_set(mode="EDIT"); eb=arm.data.edit_bones
def chain(name,n,at,hold):
    q=eb[hold]
    for j in range(n): b=eb.new(f"{name}_{j}"); b.head=at(j/n); b.tail=at((j+1)/n); b.parent=q; q=b
for c in range(RING): a=2*math.pi*c/RING; chain(f"skirt_{c}",3,lambda u:V((c0[0]+(BR[0]+.11*k*u)*math.sin(a),c0[1]+(BR[1]+.13*k*u)*math.cos(a),pz-.02-LONG*u)),"pelvis")
for c in range(3): chain(f"cape_{c}",4,lambda u:V((CX[c]*(1+.55*u),BACK+.045*k+.10*k*u,ctop-CAPE*u)),"spine_03")
chain("scarf",4,lambda u:V((nk.x-.05*k,BACK+.035*k+.09*k*u,nk.z+.02-.42*k*u)),"spine_03")
hz=W[:13380][:,2].max(); hx=W[:13380]; hback=hx[hx[:,2]>hz-.12*k][:,1].max(); chain("hair",3,lambda u:V((0,hback+.012,hz-.13*k-.44*k*u)),"head")
# The mouth of a wide sleeve hangs from the forearm. Down is down with the arm as the model holds it
FALL=.27*k; SLV={}
for sd in "lr":
    e,h=J("lowerarm_"+sd),J("hand_"+sd); d=(h-e).normalized(); dn=V((0,0,-1)); dn=(dn-d*dn.dot(d)).normalized(); SLV[sd]=(e,h,d,dn)
    if HERO: chain("sleeve_"+sd,2,lambda u:e.lerp(h,.80)+dn*(.035*k+FALL*u),"lowerarm_"+sd)
bpy.ops.object.mode_set(mode="OBJECT")
def spread(u,n):                                                 # between two bones of a chain
    z=u*n-.5; j=max(0,min(n-1,int(math.floor(z)))); f=max(0,min(1,z-j)); return[(j,1-f),(min(n-1,j+1),f)]
def round_(t,u):                                                 # t: angle from the back, u: how far down LONG
    if u<=.02: return{"pelvis":1.0}
    c=(t%360)/(360/RING); i=int(c)%RING; f=c-int(c); o={}
    for q,x in((i,1-f),((i+1)%RING,f)):
        for j,y in spread(min(u,1),3): b=f"skirt_{q}_{j}"; o[b]=o.get(b,0)+x*y
    o["pelvis"]=max(0,.12-u)*4; s=sum(o.values()); return{a:b/s for a,b in o.items()}
def skirt(part,long,ramp,a=(-180,180),back=None,hem=None,fold=.022,torn=.03,flare=1.0,top=0.0,seg=None,out=0.0,how=None,step=0):
    """Cloth round the hips. long in parts of LONG; a: from where to where, 0 is behind."""
    PART[0]=part; n=seg or max(4,int((a[1]-a[0])/18)); rows=6; v=[]; at=[]
    for j in range(rows+1):
        for i in range(n+1):
            t=a[0]+(a[1]-a[0])*i/n; u=top+(long-top)*j/rows; x=R(t); f=(fold*math.sin(i*1.9)*u+step*(i%2))*k; e=torn*math.sin(i*2.3)*(j==rows)
            v.append((c0[0]+(BR[0]+out+(.11*flare*u)*k+f)*math.sin(x),c0[1]+(BR[1]+out+(.13*flare*u)*k+f)*math.cos(x),pz-.012-LONG*(u+e))); at.append((t,u))
    fs=[(j*(n+1)+i,j*(n+1)+i+1,(j+1)*(n+1)+i+1,(j+1)*(n+1)+i) for j in range(rows) for i in range(n)]
    o=mesh("skirt",v,fs,paint(ramp,LINED if back else how)); o["fine"]=1.0
    if hem: o.data.materials.append(paint(hem)); o.data.polygons.foreach_set("material_index",[int(j==rows-1) for j in range(rows) for i in range(n)])
    for i,(t,u) in enumerate(at):
        for b,x in round_(t,u).items():
            if x>.004: (o.vertex_groups.get(b) or o.vertex_groups.new(name=b)).add([i],x,"REPLACE")
    o["loose"]=1; return o
def cape(part,long,ramp,wide=1.0,hem=None,back=None,torn=.02,x0=-1.0,x1=1.0,high=0.0):
    PART[0]=part; n=10; rows=8; v=[]; at=[]
    for j in range(rows+1):
        for i in range(n+1):
            s=x0+(x1-x0)*i/n; u=long*j/rows; x=s*(.165+.115*u*wide)*k*(1+.0*u); w_=.018*math.sin(i*2.1)*u*k; y=BACK+.036*k+.10*k*u+w_-.055*k*s*s*(1-u); e=torn*math.sin(i*2.6)*(j==rows); v.append((x,y,ctop+high-.02*s*s-CAPE*(u+e))); at.append((s,u))
    o=mesh("cape",v,[(j*(n+1)+i,j*(n+1)+i+1,(j+1)*(n+1)+i+1,(j+1)*(n+1)+i) for j in range(rows) for i in range(n)],paint(ramp,LINED if back else None))
    if hem: o.data.materials.append(paint(hem)); o.data.polygons.foreach_set("material_index",[int(j==rows-1) for j in range(rows) for i in range(n)])
    for i,(s,u) in enumerate(at):
        c=max(0,min(1.999,s+1)); q=int(c); f=c-q; o_={}
        for a_,x in((q,1-f),(q+1,f)):
            for j,y in spread(u,4): o_[f"cape_{a_}_{j}"]=o_.get(f"cape_{a_}_{j}",0)+x*y
        if u<.03: o_={"spine_03":1.0}
        for b,x in o_.items():
            if x>.004: (o.vertex_groups.get(b) or o.vertex_groups.new(name=b)).add([i],x,"REPLACE")
    o["loose"]=1; return o
def scarf(part,ramp="accent"):
    PART[0]=part; v=[]
    for i in range(9): u=i/8; x=(.045*(1-.3*u)+.010)*k; q=(nk.x-.05*k,BACK+.035*k+.09*k*u,nk.z+.02-.42*k*u); v+=[(q[0]-x,q[1],q[2]),(q[0]+x,q[1]+.004,q[2])]
    o=mesh("scarf",v,[(2*i,2*i+1,2*i+3,2*i+2) for i in range(8)],paint(ramp)); o["loose"]=1
    for i in range(18):
        for j,x in spread(i//2/8,4):
            if x>.004: (o.vertex_groups.get(f"scarf_{j}") or o.vertex_groups.new(name=f"scarf_{j}")).add([i],x,"REPLACE")
    ring("neck_01",(nk.x,nk.y-.012*k,nk.z+.018*k),.074*k,.052*k,ramp)
def ring(bone,at,r,h,ramp,sq=(1,1,1),m=None,n=16):
    o=lathe([(r*.94,-h/2),(r*1.08,-h/4),(r*1.08,h/4),(r*.92,h/2)],m or paint(ramp),n,at); o.scale=sq; return on(bone,o)
def sleeves(part,ramp="cloth",inside="under",hem="gold",fall=1.0,a=-.12):
    """Wide sleeves: a tube that opens from the elbow on, and below the wrist a bag of cloth on strings of its own."""
    for sd in "lr":
        PART[0]=part; e,h,d,dn=SLV[sd]; L=(h-e).length; sw=d.cross(dn).normalized(); n=12; ts=(a,.18,.45,.70,.90,.96); v=[]; w=[]
        for t in ts:
            o=max(0,min(1,(t+.05)/1.0)); r=(.056+.014*o)*k; low=FALL*fall*o**1.7
            for i in range(n):
                q=2*math.pi*i/n; c,s=math.cos(q),math.sin(q); below=max(0,c)          # c=1 is straight down
                v.append(e+d*(L*t+.05*k*below*o)+dn*(r*c+low*below**.8)+sw*r*s*(1-.45*below*o)); u=low*below**.8/max(FALL,1e-6)
                m=min(1,u*2.2); g={"lowerarm_"+sd:1-m}
                for j,x in spread(min(u,1),2): g[f"sleeve_{sd}_{j}"]=g.get(f"sleeve_{sd}_{j}",0)+x*m
                w.append(g)
        fs=[(j*n+i,j*n+(i+1)%n,(j+1)*n+(i+1)%n,(j+1)*n+i) for j in range(len(ts)-1) for i in range(n)]
        o=mesh("sleeve",v,fs,paint(ramp,LINED)); o.data.materials.append(paint(hem)); o.data.polygons.foreach_set("material_index",[int(j==len(ts)-2) for j in range(len(ts)-1) for i in range(n)])
        bpy.context.view_layer.update(); mid=e+d*L*.3; f=o.data.polygons[n+3]
        if f.normal.dot(f.center-mid-d*(f.center-mid).dot(d))<0: o.data.flip_normals()
        for i,g in enumerate(w):
            for b,x in g.items():
                if x>.004: (o.vertex_groups.get(b) or o.vertex_groups.new(name=b)).add([i],x,"REPLACE")
        o["loose"]=1; o["fine"]=1.0
def on_front(x,z,off):
    b=W[:13380]; near=b[(abs(b[:,0]-x)<.022*k)&(abs(b[:,2]-z)<.022*k)]; return V((x,(near[:,1].min() if len(near) else FRONT)-off,z))
def lapels(ramp="under",edge=None,wide=.082,down=.36,out=.035):
    """Two edges of cloth that cross on the chest, the left over the right, each with a thickness."""
    for sg,more in((-1,0),(1,.008)):
        v=[]; n=8
        for i in range(n+1):
            u=i/n; x=sg*(.066-.114*u)*k; z=nk.z+(-.004-down*u)*k; s=V((sg*(.80-.45*max(0,1-u*4)),0,.60-.45*max(0,1-u*4)))*wide*k*.5
            for c,o_ in((-1,0),(-1,1),(1,1),(1,0)):
                p_=V((x,0,z))+s*c; q=on_front(p_.x,min(p_.z,nk.z-.045*k),out+more+.007*o_); back=max(0,(p_.z-(nk.z-.045*k))/(.09*k)); q.y+=back*.055*k; q.z=p_.z; v.append(q)
        fs=[(j*4+i,j*4+(i+1)%4,(j+1)*4+(i+1)%4,(j+1)*4+i) for j in range(n) for i in range(4)]
        o=mesh("lapel",v,fs,paint(ramp),False); f=o.data.polygons[1]
        if f.normal.y>0: o.data.flip_normals()
        b=W[:13380]; p._bind(o,w8[[int(np.argmin(((b-np.array(q))**2).sum(1))) for q in v]]); o["fine"]=1.0
def tails(part,ramp="accent",at=150,long=.95,hem="gold"):
    """The ends of a sash, off to one side."""
    skirt(part,long,ramp,(at,at+13),None,hem,out=.034,torn=0,flare=1.0,seg=2,fold=.012); skirt(part,long*.78,ramp,(at-15,at-3),None,hem,out=.042,torn=0,flare=1.0,seg=2,fold=.012)
def belt(ramp="lea",buckle="gold",h=.052,z=0,out=0):
    o=lathe([(1,-h/2*k),(1.03,0),(1,h/2*k)],paint(ramp),20,(c0[0],c0[1],pz+z)); o.scale=(BR[0]+.004+out,BR[1]+.004+out,1); on("pelvis",o)
    if buckle: on("pelvis",box((.055*k,.02,.055*k),paint(buckle),(0,c0[1]-BR[1]-.008-out,pz+z)))
def bracer(ramp="steel",a=.25,b=.88,r=.050):
    for sd,_ in SIDES: e,h=J("lowerarm_"+sd),J("hand_"+sd); on("lowerarm_"+sd,along(e,h,((a,r*1.04*k),(b,r*.86*k)),paint(ramp)))
def knees(ramp="steel",r=.062):
    for sd,_ in SIDES: plate("calf_"+sd,J("calf_"+sd)+V((0,-.045*k,0)),r*k,(1,1,1.15),(90,0,0),paint(ramp))
def cuffs(ramp,at=.60,r=.066,h=.035):
    for sd,_ in SIDES:
        f=J("foot_"+sd); z=J("calf_"+sd).z; q=[W[i] for i in range(13380) if MAINB[i]=="calf_"+sd and abs(W[i][2]-z*at)<.02]; c=np.mean(q,0); on("calf_"+sd,ring_free(c,r*k,h*k,ramp))
def ring_free(at,r,h,ramp): return lathe([(r,-h/2),(r*1.05,0),(r,h/2)],paint(ramp),12,tuple(at))
def shoulder(sd,ramp="steel",r=.092,layers=2,trim=None,spike=0):
    sg=-1 if sd=="r" else 1; s=J("upperarm_"+sd)
    for i in range(layers): plate("upperarm_"+sd,s+V((sg*(.018+.034*i)*k,0,(.012-.048*i)*k)),(r-.012*i)*k,(1,1.05,1-.12*i),(0,sg*(36+20*i),0),paint(ramp))
    if trim: o=lathe([(r*1.00*k,-.010*k),(r*1.05*k,0),(r*1.00*k,.010*k)],paint(trim),14,s+V((sg*(.018+.034*(layers-1))*k,0,(.004-.048*(layers-1))*k)),(0,sg*(36+20*(layers-1)),0)); on("upperarm_"+sd,o)
    for i in range(spike): a=R(-40+40*i); q=s+V((sg*.055*k,math.sin(a)*.05*k,.060*k)); on("upperarm_"+sd,cone(q,q+V((sg*.055*k,math.sin(a)*.06*k,.085*k)),.018*k,paint("steel"),5))
def hands(gloves=None):
    limb=lambda x:x.startswith(("hand","index","middle","ring","pinky","thumb"))
    shell(limb,.002 if gloves else 0,paint(gloves or "skin"),"body",fine_=.22)
def boots(kind="high",ramp="lea"):
    """Three kinds, so that legs alone tell people apart: high ones turned down at the top, low shoes with cloth wound round the shin, heavy ones with a sole."""
    zt=max(W[i][2] for i in range(13380) if MAINB[i].startswith("calf")); slim=lambda c:-.006*k*max(0,1-abs(c[2]/zt-.30)/.25)
    if kind=="high":
        shell(("foot","ball","calf"),.019*k,paint(ramp),z=(-9,zt*.74),fine_=.30,swell=slim); shins(.70,.018,.050,ramp,.016)
    elif kind=="wound":
        shell(("foot","ball","calf"),.015*k,paint(ramp),z=(-9,zt*.27),fine_=.30); [shins(z,.010,.030,"under") for z in(.34,.45,.56,.67)]
    elif kind=="heavy":
        shell(("foot","ball","calf"),.025*k,paint(ramp),z=(-9,zt*.52),fine_=.30); shins(.50,.026,.045,ramp,.004); shins(.30,.030,.022,"steel" if ramp=="lea" else "gold")
        for sd,_ in SIDES:
            f,b=J("foot_"+sd),J("ball_"+sd); on("foot_"+sd,box((.112*k,.20*k,.030*k),paint(ramp,DIM),(f.x,(f.y+b.y)/2+.015*k,.016*k))); on("ball_"+sd,box((.108*k,.10*k,.030*k),paint(ramp,DIM),(b.x,b.y-.035*k,.016*k)))
    else: shell(("foot","ball","calf"),.019*k,paint(ramp),z=(-9,zt*.35),fine_=.30)
def shins(at,out,h,ramp,flare=0.0):
    """A band round both shins, fitted to them: at a share of the height of the knee, so far out."""
    for sd,_ in SIDES:
        z=J("calf_"+sd).z*at; q=[W[i] for i in range(13380) if MAINB[i]=="calf_"+sd and abs(W[i][2]-z)<.02*k]; c=np.mean(q,0); r=np.percentile(np.hypot(np.array(q)[:,0]-c[0],np.array(q)[:,1]-c[1]),85)+out*k
        on("calf_"+sd,lathe([(r,-h/2*k),(r*1.04+flare*k*.5,0),(r+flare*k,h/2*k)],paint(ramp),12,tuple(c)))
TORSO=("spine","clavicle","pelvis"); ARMS=("upperarm","lowerarm"); LEGS=("thigh","calf","pelvis"); front=lambda c:c[1]<c0[1]; chest=lambda c:c[1]<c0[1]+.02 and abs(c[0])<.17*k
def body(name): PART[0]="body_"+name
def trousers(ramp,off,how=None,slack=.026):
    """Trousers with some cloth in them: loose from the thigh down, and gathered where the boot or the wrapping begins."""
    zt=max(W[i][2] for i in range(13380) if MAINB[i].startswith("calf"))
    shell(LEGS,off,paint(ramp,how),fine_=.24,swell=lambda c:slack*k*max(0,1-abs(c[2]/zt-.98)/.55)*(1+.22*math.sin(c[2]/k*46+c[0]*30)))
def chestskin(): shell(("spine_03","clavicle"),0,paint("skin"),"body",z=(nk.z-.10*k,9),fine_=.35)
# ---------- clothes. Every one fills the whole body but the head
def coat():
    body("coat"); shell(TORSO,.013,paint("cloth")); shell(ARMS,.012,paint("cloth")); trousers("under",.008); boots("high"); hands("lea"); chestskin(); bracer(); knees(); cuffs("gold")
    lapels("accent",wide=.074,down=.40); tails("body_coat",at=128,long=.62,hem=None); shoulder("r","steel",.100,3); shoulder("l","steel",.070,1); belt(); skirt("body_coat",1.10,"cloth",(-142,142),"accent","accent",fold=.034,flare=1.2); scarf("body_coat")
def robe():
    body("robe"); shell(TORSO,.014,paint("cloth")); shell(("upperarm",),.016,paint("cloth")); shell(("lowerarm",),.006,paint("under")); shell(LEGS,.006,paint("under")); boots("low"); hands(); chestskin()
    sleeves("body_robe"); lapels("under"); tails("body_robe")
    belt("accent","gold",.095); skirt("body_robe",1.05,"accent",(28,52),"under","gold",out=.034,torn=0,flare=1.15,seg=3); PART.__setitem__(0,"body_robe"); skirt("body_robe",1.28,"cloth",(-168,168),"under","gold",torn=0,flare=1.25,fold=.034)
def mail():
    body("mail"); shell(TORSO,.016,paint("steel",DIM)); shell(("upperarm",),.015,paint("steel",DIM)); shell(("lowerarm",),.010,paint("cloth")); trousers("under",.008); boots("heavy"); hands("lea"); knees(); bracer("lea",.40,.88); shoulder("l","steel",.088,2); on("upperarm_r",along(J("upperarm_r"),J("lowerarm_r"),((.50,.052*k),(.56,.060*k),(.66,.052*k)),paint("accent")))
    shell(("spine_01","spine_02","spine_03"),.026,paint("cloth"),keep=lambda c:abs(c[0])<.095*k); belt(); skirt("body_mail",.46,"steel",(-180,180),fold=.012,how=DIM,torn=0); skirt("body_mail",.72,"cloth",(152,208),"under","gold",out=.018,torn=0); skirt("body_mail",.72,"cloth",(-28,28),"under","gold",out=.018,torn=0); ring("neck_01",(nk.x,nk.y,nk.z),.070*k,.055*k,"steel",m=paint("steel",DIM))
def plated():
    body("plate"); shell(TORSO,.012,paint("under")); shell(("spine_02","spine_03","clavicle"),.028,paint("steel",PLAIN),fine_=.25); shell(("spine_01",),.020,paint("steel",DIM)); shell(("upperarm",),.018,paint("steel",PLAIN)); shell(("lowerarm",),.018,paint("steel",PLAIN)); shell(("thigh","pelvis"),.018,paint("steel",PLAIN)); shell(("calf",),.018,paint("steel",PLAIN)); boots("heavy","steel"); hands("steel")
    shoulder("l","steel",.112,3,"gold"); knees("gold",.058); belt("lea","gold",.05,out=.012); ring("neck_01",(nk.x,nk.y,nk.z-.004),.076*k,.06*k,"steel"); skirt("body_plate",.62,"accent",(-75,75),"under")
    for t in(-125,-180+360-0,125): skirt("body_plate",.34,"steel",(t-26,t+26),out=.022,fold=0,torn=0,seg=3)
    on("spine_03",box((.012*k,.014,.20*k),paint("gold"),(0,FRONT-.034,nk.z-.20*k)))
YOKE=((.078,.040),(.128,.018),(.196,-.040),(.214,-.080))
def yoke(ramp): on("spine_03",lathe([(a*k,b*k) for a,b in YOKE],paint(ramp),16,(0,(BACK+FRONT)/2,nk.z-.012*k)))
def tunic():
    body("tunic"); yoke("lea"); shell(TORSO,.014,paint("cloth")); shell(ARMS,.012,paint("cloth")); trousers("under",.007,slack=.032); boots("wound"); hands(); chestskin(); None
    belt(); skirt("body_tunic",.44,"cloth",(-180,180),"under","accent",torn=0); lapels("accent",wide=.060,down=.38); on("pelvis",box((.07*k,.05*k,.08*k),paint("lea"),(-BR[0]-.02*k,c0[1]-.03*k,pz-.05*k)))
def vest():
    body("vest"); shell(TORSO,.010,paint("under")); shell(("upperarm",),.010,paint("under")); shell(("lowerarm",),0,paint("skin"),"body"); trousers("cloth",.010,slack=.032); boots("wound"); hands(); chestskin(); shell(("spine_01","spine_02","spine_03","clavicle"),.024,paint("lea"),keep=lambda c:abs(c[0])>.028*k or c[1]>c0[1])
    belt("lea","gold",.06,out=.01); on("upperarm_l",along(J("upperarm_l"),J("lowerarm_l"),((.28,.056*k),(.34,.066*k),(.62,.064*k),(.68,.054*k)),paint("accent"))); on("pelvis",box((.06*k,.10*k,.13*k),paint("under"),(BR[0]+.03*k,c0[1]-.02*k,pz-.09*k))); skirt("body_vest",.24,"lea",(-160,160),torn=0,fold=.01)
    for sd,_ in SIDES: e,h=J("lowerarm_"+sd),J("hand_"+sd); on("lowerarm_"+sd,along(e,h,((-.02,.052*k),(.10,.052*k)),paint("under"))); on("lowerarm_"+sd,along(e,h,((.72,.040*k),(.92,.037*k)),paint("lea")))
def apron():
    body("apron"); shell(TORSO,.012,paint("cloth")); shell(("upperarm",),.013,paint("cloth")); shell(("lowerarm",),0,paint("skin"),"body"); trousers("cloth",.010,DIM); boots("heavy"); hands(); chestskin()
    shell(("spine_01","spine_02","spine_03"),.024,paint("lea"),keep=lambda c:c[1]<c0[1]-.02 and abs(c[0])<.115*k and c[2]<nk.z-.09*k); belt("lea",None,.05,out=.012); shoulder("l","lea",.082,1); on("pelvis",box((.03*k,.03*k,.20*k),paint("steel"),(-BR[0]-.03*k,c0[1],pz-.10*k),(0,6,0))); skirt("body_apron",.86,"lea",(118,242),"under",torn=0,out=.014,fold=.010); on("pelvis",box((.10*k,.02,.07*k),paint("under"),(.05*k,c0[1]-BR[1]-.06*k,pz-.14*k)))
    for sd,_ in SIDES: e,h=J("lowerarm_"+sd),J("hand_"+sd); on("lowerarm_"+sd,along(e,h,((-.03,.056*k),(.10,.056*k)),paint("cloth")))
def rags():
    body("rags"); shell(TORSO,.012,paint("under")); shell(ARMS,0,paint("skin"),"body"); trousers("lea",.009,slack=.034); boots("wound"); hands(); chestskin(); belt("lea",None,.045); skirt("body_rags",.30,"under",(-180,180),torn=.09); bracer("accent",.42,.92,.042)
    on("spine_03",lathe([(.080*k,.045*k),(.135*k,.015*k),(.215*k,-.055*k),(.235*k,-.105*k)],paint("cloth"),16,(0,(BACK+FRONT)/2,nk.z-.005*k))); cape("body_rags",.62,"cloth",.9,torn=.09); cuffs("cloth",.35,.060,.05)
def leather():
    body("leather"); shell(TORSO,.018,paint("lea")); shell(ARMS,.011,paint("cloth")); trousers("cloth",.009); boots("heavy"); hands("lea"); chestskin(); bracer("lea",.12,.90,.052); knees("lea"); belt("accent","gold",.07,out=.006); tails("body_leather",at=145,long=.66); PART.__setitem__(0,"body_leather")
    for t in(-120,-60,0,60,120,180): skirt("body_leather",.40,"lea",(t-25,t+25),out=.008,fold=0,torn=0,seg=3)
    shoulder("r","lea",.098,3); on("spine_03",box((.045*k,.016,.46*k),paint("accent"),(.0,FRONT-.034,nk.z-.23*k),(0,-40,0)))
    for z in(.14,.21,.28):
        for x in(-.05,.05): on("spine_02",ball((x*k,FRONT-.022,nk.z-z*k),.010*k,paint("gold"),5))
def dress():
    body("dress"); shell(TORSO,.013,paint("cloth")); shell(ARMS,.011,paint("cloth")); shell(LEGS,.006,paint("under")); boots(); hands(); chestskin()
    for sd,sg in SIDES: a,b=J("upperarm_"+sd),J("lowerarm_"+sd); on("upperarm_"+sd,along(a,b,((-.12,.040*k),(.05,.082*k),(.34,.086*k),(.52,.056*k)),paint("cloth"))); on("lowerarm_"+sd,along(J("lowerarm_"+sd),J("hand_"+sd),((.76,.044*k),(.92,.046*k)),paint("gold")))
    belt("accent","gold",.085); skirt("body_dress",.92,"cloth",(-180,180),"under","gold",torn=0,flare=1.5); skirt("body_dress",.60,"accent",(-60,-25),out=.02,torn=.05); on("spine_03",box((.06*k,.012,.16*k),paint("under"),(0,FRONT-.016,nk.z-.14*k),(5,0,0)))
exec(open(H+"/tailor.py").read())
if HERO:
    for part,ss in(("aura_rune","r"),("aura_rune_high","rl")):
        PART[0]=part
        for sd in ss:
            e,h=J("lowerarm_"+sd),J("hand_"+sd)
            for t in(.34,.52,.70): on("lowerarm_"+sd,along(e,h,((t,.064*k),(t+.05,.063*k)),paint("glow",PLAIN,3)))
            if part.endswith("high"): on("upperarm_"+sd,along(J("upperarm_"+sd),e,((.45,.078*k),(.51,.077*k)),paint("glow",PLAIN,3)))
    PART[0]="wraps_r"; q=lambda sd:[on("lowerarm_"+sd,along(J("lowerarm_"+sd),J("hand_"+sd),((t,.047*k),(t+.10,.045*k)),paint("accent"))) for t in(.45,.62,.80)]+[on("hand_"+sd,ball(J("middle_01_"+sd).lerp(J("hand_"+sd),.35),.052*k,paint("accent"),8,(.8,1,1)))]
    q("r"); PART[0]="wraps_l"; q("l")
    PART[0]="quiver"; o=lathe([(.034*k,-.22*k),(.044*k,.16*k)],paint("lea"),10,(.03*k,BACK+.075*k,nk.z-.20*k),(0,28,0)); on("spine_03",o)
    for i in range(4): a=V((.10*k+.018*k*i-.027*k,BACK+(.062+.02*(i%2))*k,nk.z-.06*k)); on("spine_03",along(a,a+V((.055,0,.105))*k,((0,.004*k),(1,.004*k)),paint("under"),4)); on("spine_03",box((.022*k,.004,.045*k),paint("accent"),tuple(a+V((.055,0,.10))*k),(0,28,0)))
    PART[0]="satchel"; on("pelvis",box((.09*k,.17*k,.15*k),paint("lea"),(BR[0]+.055*k,c0[1]+.01,pz-.10*k),(0,-8,0),jig=.006)); on("pelvis",box((.10*k,.18*k,.05*k),paint("under"),(BR[0]+.058*k,c0[1]+.01,pz-.04*k),(0,-8,0))); on("spine_03",box((.03*k,.014,.46*k),paint("lea"),(0,FRONT-.026,nk.z-.24*k),(0,38,0)))
else: exec(open(H+"/horde.py").read())
# ---------- heads
PART[0]="face"; heady=lambda x:x in("head","neck_01"); face=shell(heady,0,paint("skin",PLAIN if HERO else SOFT),"body",fine_=.35 if HERO else .85)
eye=(W[14598:14670].mean(0)+W[14670:14742].mean(0))/2; hc=V((0,eye[1]+.095*k,eye[2]+.035*k)); rr=random.Random(5)
h_=W[(W[:,2]>eye[2])&(abs(W[:,0])<.16*k)&(np.arange(len(W))<13380)]; TOP=h_[:,2].max()-hc.z; HW=abs(h_[:,0]).max()*.94 if HERO else abs(h_[h_[:,2]>eye[2]+.05*k][:,0]).max(); HD_=(h_[:,1].max()-h_[:,1].min())/2; hc.y=(h_[:,1].max()+h_[:,1].min())/2
ex=abs(W[14598:14670].mean(0)[0]); ef=W[14598:14670][:,1].min()
from mathutils.bvhtree import BVHTree
if HERO:
    face["part"]="junk"
    for o in C.objects:
        if o.get("part") in("face","eyes","shut","brows") and o!=arm: o["part"]="junk"
    exec(open(H+"/vhead.py").read()); PART[0]="face"
    exec(open(H+"/wardrobe.py").read()); WEARS=(coat,robe,mail,plated,tunic,vest,apron,rags,leather,dress,gears)
    if LORD: exec(open(H+"/lords.py").read()); WEARS=(statue,) if STATUE else (castellan,)
    for f in WEARS:
        if not os.environ.get('WEAR') or f.__name__ in os.environ['WEAR'].split(','): print("WEARS",f.__name__,flush=True); f()
else: _bv=BVHTree.FromPolygons([tuple(v.co) for v in face.data.vertices],[tuple(f.vertices) for f in face.data.polygons])
def skin_at(x,z,off=.0035,side=0):
    """The point of the face in front of (x,z), in head widths from between the eyes."""
    o=V((x*k,-2 if not side else 0,eye[2]+z*k)); h=_bv.ray_cast(o,V((0,1,0))); return h[0]+h[1]*off if h[0] else V((x*k,ef,eye[2]+z*k))
def decal(pts,m): v=[skin_at(*q) for q in pts]; return on("head",mesh("mark",v,[tuple(range(len(v)))],m,False))
def strip(a,b,w,m,n=5):
    a,b=V((*a,0)),V((*b,0)); d=(b-a).normalized(); s=V((-d.y,d.x,0))*w/2
    for i in range(n): p0,p1=a.lerp(b,i/n),a.lerp(b,(i+1)/n); decal([(p0+s)[:2],(p1+s)[:2],(p1-s)[:2],(p0-s)[:2]],m)
if HERO:
    def blob(cx,cz,rx,rz,m,rag=.0,off=.0045,dome=0.0,n=22,rows=4,seed=1,lean=0.0):
        """A patch with a soft outline that lies on the face."""
        q_=random.Random(seed); ph=[q_.uniform(0,6.28) for _ in range(4)]; v=[skin_at(cx,cz,off+dome)]
        for j in range(1,rows+1):
            for i in range(n): a=2*math.pi*i/n; r=j/rows*(1+rag*(math.sin(a*3+ph[0])*.5+math.sin(a*5+ph[1])*.35+math.sin(a*9+ph[2])*.25)); x,z=math.cos(a)*rx*r,math.sin(a)*rz*r; v.append(skin_at(cx+x*math.cos(lean)-z*math.sin(lean),cz+x*math.sin(lean)+z*math.cos(lean),off*(1 if j<rows else .35)+dome*(1-(j/rows)**2)))
        f=[(0,1+i,1+(i+1)%n) for i in range(n)]+[(1+j*n+i,1+(j+1)*n+i,1+(j+1)*n+(i+1)%n,1+j*n+(i+1)%n) for j in range(rows-1) for i in range(n)]; o=mesh("blob",v,f,m); q0=o.data.polygons[0]
        if q0.normal[1]>0: o.data.flip_normals()
        return on("head",o)
    PART[0]="mark_scar"; blob(.043,-.004,.0032,.062,paint("skin",PLAIN,1),.25,.0030,seed=4,n=26,rows=3,lean=-.20); [blob(.043+.010*t_*.9,-.004+.030*t_,.0085,.0016,paint("skin",PLAIN,1),.0,.0032,seed=9+t_,n=10,rows=2,lean=.35) for t_ in(-1,1)]
    PART[0]="mark_paint"; [blob(s*.044,-.026,.024,.0058,paint("accent",PLAIN,2),.12,.0032,seed=3,lean=-s*.26,rows=3) for s in(1,-1)]; blob(0,.052,.0055,.019,paint("accent",PLAIN,2),.12,.0032,seed=5,rows=3)
    PART[0]="mark_freckles"; [blob(x,z,.0021*r_,.0019*r_,paint("skin",PLAIN,1),.0,.0026,n=8,rows=1) for x,z,r_ in((.022,-.024,1),(.031,-.017,.8),(.039,-.026,1.1),(.049,-.020,.8),(.027,-.034,.7),(-.021,-.021,1),(-.030,-.028,.9),(-.038,-.018,1.1),(-.048,-.026,.8),(-.034,-.036,.7),(.007,-.019,.8),(-.006,-.024,.7),(.044,-.036,.6),(-.054,-.017,.6))]
    PART[0]="mark_burn"; blob(.050,-.034,.021,.031,paint("skin",PLAIN,1),.42,.0028,seed=8,rows=4,lean=.25); blob(.052,-.036,.013,.020,paint("skin",PLAIN,2),.55,.0040,seed=12,rows=3,lean=.2); blob(.036,-.066,.010,.008,paint("skin",PLAIN,1),.45,.0028,seed=6,rows=2)
    PART[0]="mark_ink"; [blob(-.050+.0105*i,-.034-.004*i,.0020,.019-.003*i,paint("hair",PLAIN,1),.0,.0030,seed=i,n=14,rows=2,lean=.16) for i in range(3)]; blob(-.040,-.010,.0032,.0032,paint("hair",PLAIN,1),.0,.0030,n=10,rows=1)
    PART[0]="mark_patch"; blob(-ex/k,-.001,.0265,.0245,paint("lea",PLAIN,0),.05,.0060,.0070,n=24,rows=5,seed=2); on("head",rope([skin_at(-ex/k+.0262*math.cos(t),-.001+.0242*math.sin(t),.0060) for t in[2*math.pi*i/26 for i in range(26)]],.0016*k,paint("lea",PLAIN,1),True,5)); o=lathe([(1,-.005),(1,.005)],paint("lea",PLAIN,0),28,(0,hc.y,eye[2]+.022*k),(0,16,0)); o.scale=(HW+.010,HD_+.010,1); on("head",o)
    # hair: grown lock by lock
    exec(open(H+"/locks.py").read()); exec(open(H+"/cuts.py").read())
    exec(open(H+"/hats.py").read())
    if LORD and not STATUE: frozen_crown()
    if not LORD: exec(open(H+"/folk.py").read())
else:
    exec(open(H+"/mhead.py").read())
    exec(open(H+"/crowns.py").read())
exec(open(H+"/moves.py").read())
