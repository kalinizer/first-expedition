"""Builds the live figures: one skeleton for each kind of body, and everything it can wear as a mesh of its own.
blender -b --python cast.py -- man|woman|goblin|hob|chief       (see build.sh; writes assets/live/<kind>.glb and .json)

Colours are not colours but ramps of the person's palette (tools/art/mats.py), written into the corners of the mesh:
red = ramp number, green = fixed step + 1 (0 = lit), blue = how the steps of light fall (PLAIN, STEEL, SOFT, LINED, DIM)."""
import sys,os,json; H=os.path.dirname(os.path.abspath(__file__)); sys.path[:0]=[H,H+"/../art"]; sys.dont_write_bytecode=True
KIND=sys.argv[sys.argv.index("--")+1]
import kit; from kit import *
import rig as moves, oldposes as old
from mats import RAMPS
OUT=os.path.join(H,"../../assets/live"); RN=list(RAMPS); MAN,WOMAN,GOB,HOB,CHIEF=[KIND==x for x in("man","woman","goblin","hob","chief")]; HERO=MAN or WOMAN; BRUTE=HOB or CHIEF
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
    if WOMAN: cfg["genes"]={"chin/chin-width-decr":.9,"chin/chin-bones-decr":.9,"chin/chin-prominent-decr":.3}
else:
    g={f"ears/{s}-ear-scale-decr":1.0 for s in "lr"}
    if GOB: g.update({"nose/nose-hump-incr":1.6,"nose/nose-scale-depth-incr":2.4,"nose/nose-scale-vert-incr":1.0,"nose/nose-point-down":1.2,"chin/chin-prognathism-incr":1.6,"chin/chin-bones-incr":1.0,"chin/chin-width-incr":.8,"mouth/mouth-scale-horiz-incr":2.0,"head/head-scale-vert-decr":1.0,"head/head-scale-depth-incr":.8})
    else: g.update({"nose/nose-scale-horiz-incr":1.4,"nose/nose-scale-depth-incr":.8,"nose/nose-hump-incr":.8,"chin/chin-prognathism-incr":1.8,"chin/chin-bones-incr":1.6,"chin/chin-width-incr":1.6,"mouth/mouth-scale-horiz-incr":1.4,"head/head-scale-vert-decr":.6})
    cfg=dict(sex="male",race="african",old=.5 if GOB else .25,build="max",weight="min" if GOB else "average" if HOB else "max",brow="thick",size=.80 if GOB else 1.02 if HOB else 1.18,genes=g,mood={"eyebrows-left-down":1,"eyebrows-right-down":1})
def person(hair=None,beard=None,**k):
    q=dict(shirt="cloth",trousers="under",boots="lea",accent="accent",skin="skin",haircol="hair",collar=False,sleeves=False); q.update(cfg); q.update(k); return Person(hair=hair,beard=beard,**q)
PART[0]="junk"; p=person(); arm=p.rig; PB=arm.pose.bones; k=p.H/1.75; W,w8,MAINB=p.W,p.w,p.main; BONES=p.bones; J=lambda b:p.rest[b].translation; quads=kit._quads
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
    body("dress"); shell(TORSO,.013,paint("cloth")); shell(ARMS,.011,paint("cloth")); shell(LEGS,.006,paint("under")); boots("low"); hands(); chestskin()
    for sd,sg in SIDES: a,b=J("upperarm_"+sd),J("lowerarm_"+sd); on("upperarm_"+sd,along(a,b,((-.12,.040*k),(.05,.082*k),(.34,.086*k),(.52,.056*k)),paint("cloth"))); None
    sleeves("body_dress",fall=.72); lapels("under"); tails("body_dress",at=-165,long=.80)
    belt("accent","gold",.085); skirt("body_dress",.92,"cloth",(-180,180),"under","gold",torn=0,flare=1.5); skirt("body_dress",.60,"accent",(-60,-25),out=.02,torn=.05)
if HERO:
    for f in(coat,robe,mail,plated,tunic,vest,apron,rags,leather,dress): f()
    # rank: it changes the outline
    PART[0]="gear_2"; shoulder("r","lea",.094,2); on("spine_03",box((.035*k,.014,.42*k),paint("lea"),(.0,FRONT-.030,nk.z-.22*k),(0,-38,0)))
    PART[0]="gear_3"; shoulder("r","steel",.102,3); bracer("steel",.20,.88,.056)
    def breast(trim=None):
        shell(("spine_02","spine_03","clavicle"),.034,paint("steel"),fine_=.22,z=(-9,nk.z-.03*k))
        if trim: on("spine_03",box((.014*k,.016,.24*k),paint(trim),(0,FRONT-.040,nk.z-.20*k))); ring("neck_01",(nk.x,nk.y,nk.z-.010*k),.082*k,.045*k,trim)
    PART[0]="gear_4"; breast(); [shoulder(s,"steel",.104,3) for s in "rl"]; bracer("steel",.16,.90,.057)
    PART[0]="gear_5"; breast("gold"); [shoulder(s,"steel",.112,3,"gold") for s in "rl"]; bracer("steel",.12,.90,.058); [skirt("gear_5",.36,"steel",(t-24,t+24),out=.026,fold=0,torn=0,seg=3,hem="gold") for t in(-118,118)]
    PART[0]="gear_6"; breast("glow"); [shoulder(s,"steel",.120,3,"gold",3) for s in "rl"]; bracer("steel",.08,.92,.061); [skirt("gear_6",.42,"steel",(t-24,t+24),out=.026,fold=0,torn=0,seg=3,hem="glow") for t in(-118,118)]; knees("gold",.066)
    PART[0]="cape_4"; cape("cape_4",.56,"accent",.8,back="under",x0=-.1,x1=1.15); PART[0]="cape_5"; cape("cape_5",.92,"accent",1.2,"gold","under"); PART[0]="cape_6"; cape("cape_6",1.0,"accent",1.5,"glow","under",torn=.05)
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
else:
    bare=lambda:(shell(TORSO,0,paint("skin"),"body",fine_=.20),shell(ARMS,0,paint("skin"),"body",fine_=.20),shell(LEGS,0,paint("skin"),"body",fine_=.20),shell(("foot","ball"),0,paint("skin"),"body",fine_=.20),hands(),cuffs("lea",.42,.052 if GOB else .078,.10),bracer("lea",.55,.88,.042 if GOB else .062))
    if GOB:
        body("goblin"); bare(); belt("lea",None,.05); skirt("body_goblin",.34,"cloth",(-60,60),torn=.08); skirt("body_goblin",.42,"cloth",(140,220),torn=.08); shoulder("r","lea",.090,1)
        body("goblin_leather"); bare(); shell(("spine",),.014,paint("cloth")); belt("lea","gold",.05); skirt("body_goblin_leather",.36,"lea",(-180,180),torn=.06); on("spine_03",box((.03*k,.014,.42*k),paint("lea"),(0,FRONT-.026,nk.z-.22*k),(0,-38,0))); o=lathe([(.034*k,-.20*k),(.044*k,.16*k)],paint("lea"),8,(.05*k,BACK+.07*k,nk.z-.18*k),(0,28,0)); on("spine_03",o)
        for i in range(3): a=V((.12*k+.018*k*i-.02*k,BACK+.07*k,nk.z-.05*k)); on("spine_03",box((.024*k,.006,.09*k),paint("accent"),tuple(a),(0,28,0)))
        body("goblin_raider"); bare(); shell(("spine",),.012,paint("under")); belt("lea","steel",.055); skirt("body_goblin_raider",.46,"cloth",(-180,180),torn=.07); shoulder("r","steel",.105,2,None,3); knees("steel",.056); bracer("steel",.30,.88,.046)
        body("goblin_robe"); bare(); shell(TORSO,.014,paint("cloth")); shell(("upperarm",),.014,paint("cloth")); belt("accent","gold",.06); skirt("body_goblin_robe",1.12,"cloth",(-172,172),"under",torn=.09,flare=1.1); on("spine_03",lathe([(.080*k,.045*k),(.135*k,.015*k),(.215*k,-.055*k),(.235*k,-.105*k)],paint("cloth"),14,(0,(BACK+FRONT)/2,nk.z)))
        for i in range(7): a=R(200+23*i); on("spine_03",ball((.13*k*math.cos(a),FRONT-.01-.03*k+.05*k*(1+math.sin(a)),nk.z-.02*k+.07*k*math.sin(a)),.014*k,paint("under",PLAIN,4),5))
    if HOB:
        for nm in("hob","hob_warlord","hob_overlord"):
            body(nm); bare(); shell(("spine",),.022,paint("steel")); belt("lea","gold",.07,out=.01); skirt("body_"+nm,.52,"cloth" if nm=="hob" else "accent",(-180,180),"under",None if nm=="hob" else "gold",torn=.06); shoulder("r","steel",.120,3,None if nm=="hob" else "gold",3); shoulder("l","steel",.112,2,None if nm=="hob" else "gold",3 if nm!="hob" else 0)
            shell(("calf",),.022,paint("steel")); knees("steel",.080); bracer("steel",.22,.90,.066)
            if nm!="hob": cape("body_"+nm,.92 if nm=="hob_warlord" else 1.0,"accent",1.3,"gold" if nm=="hob_overlord" else None,"under",torn=.05)
            if nm=="hob_overlord":
                for i in range(9): a=R(190+20*i); on("spine_03",ball((.17*k*math.cos(a),FRONT-.05*k+.05*k*(1+math.sin(a)),nk.z-.03*k+.12*k*math.sin(a)),.020*k,paint("gold"),6))
    if CHIEF:
        body("chief"); bare(); shell(("spine_01","spine_02"),.016,paint("lea")); belt("lea","gold",.10,out=.02); skirt("body_chief",.56,"under",(-180,180),torn=.08); skirt("body_chief",.70,"accent",(150,210),torn=.06,out=.03); shoulder("r","steel",.135,3,None,3); shoulder("l","lea",.120,2)
        on("spine_03",box((.05*k,.016,.52*k),paint("lea"),(0,FRONT-.050,nk.z-.26*k),(0,-40,0))); [on("pelvis",ball((x*k,c0[1]-BR[1]-.05,pz-.07*k),.036*k,paint("under",PLAIN,4),7,(1,.8,1.1))) for x in(-.13,.14)]
        cape("body_chief",.50,"hair",1.3,torn=.08); on("spine_03",lathe([(.10*k,.05*k),(.18*k,.03*k),(.27*k,-.04*k),(.26*k,-.10*k)],paint("hair"),14,(0,(BACK+FRONT)/2,nk.z-.02*k)))
# ---------- heads
PART[0]="face"; heady=lambda x:x in("head","neck_01"); face=shell(heady,0,paint("skin"),"body",fine_=.35)
eye=(W[14598:14670].mean(0)+W[14670:14742].mean(0))/2; hc=V((0,eye[1]+.095*k,eye[2]+.035*k)); rr=random.Random(5)
h_=W[(W[:,2]>eye[2])&(abs(W[:,0])<.16*k)&(np.arange(len(W))<13380)]; TOP=h_[:,2].max()-hc.z; HW=abs(h_[:,0]).max()*.94; HD_=(h_[:,1].max()-h_[:,1].min())/2; hc.y=(h_[:,1].max()+h_[:,1].min())/2
ex=abs(W[14598:14670].mean(0)[0]); ef=W[14598:14670][:,1].min()
for sg in(1,-1):
    B=lambda sz,m,dx,dy,dz:on("head",box(tuple(v*hs for v in sz),m,tuple(f+V((sg*dx,dy,dz))*hs),(0,tilt,yaw)))
    if HERO:
        hs=k; f=V((sg*ex,ef-.015*hs,eye[2])); tilt=sg*-9; yaw=sg*14; lid=.040 if MAN else .043
        PART[0]="eyes"; B((.032,.016,.013),paint("skin",PLAIN,4),0,.004,-.004); B((.015,.018,.013),INK(),-.001,.001,-.004)
        PART[0]="shut"; B((.036,.016,.005),INK(),0,.002,-.006); PART[0]="face"; B((lid,.020,.010 if MAN else .012),INK(),.002,.003,.007)
        PART[0]="brows"; B((.052 if MAN else .046,.022,.013 if MAN else .009),paint("hair",PLAIN,0),.003,.003,.031)
    else:
        hs=k*(1.05 if GOB else .92); f=V((sg*ex,ef-.018*hs,eye[2])); tilt=sg*-14; yaw=sg*14
        PART[0]="eyes"; B((.036,.010,.019),paint("glow",PLAIN,3),0,0,-.003); B((.012,.012,.017),paint("glow",PLAIN,1),-.004,-.004,-.003); PART[0]="face"; B((.052,.026,.014),INK(),0,-.006,.013); B((.060,.032,.018),paint("skin"),0,-.002,.028)
from mathutils.bvhtree import BVHTree
_bv=BVHTree.FromPolygons([tuple(v.co) for v in face.data.vertices],[tuple(f.vertices) for f in face.data.polygons])
def skin_at(x,z,off=.0035,side=0):
    """The point of the face in front of (x,z), in head widths from between the eyes."""
    o=V((x*k,-2 if not side else 0,eye[2]+z*k)); h=_bv.ray_cast(o,V((0,1,0))); return h[0]+h[1]*off if h[0] else V((x*k,ef,eye[2]+z*k))
def decal(pts,m): v=[skin_at(*q) for q in pts]; return on("head",mesh("mark",v,[tuple(range(len(v)))],m,False))
def strip(a,b,w,m,n=5):
    a,b=V((*a,0)),V((*b,0)); d=(b-a).normalized(); s=V((-d.y,d.x,0))*w/2
    for i in range(n): p0,p1=a.lerp(b,i/n),a.lerp(b,(i+1)/n); decal([(p0+s)[:2],(p1+s)[:2],(p1-s)[:2],(p0-s)[:2]],m)
if HERO:
    PART[0]="mark_scar"; strip((.050,.050),(.030,-.055),.007,paint("accent",PLAIN,3)); PART[0]="mark_paint"; [strip((s*.022,-.018),(s*.066,-.030),.014,paint("accent",PLAIN,2)) for s in(1,-1)]; strip((0,.070),(0,.030),.012,paint("accent",PLAIN,2),3)
    PART[0]="mark_freckles"; [strip((x,z),(x+.006,z),.006,paint("skin",PLAIN,1),1) for x,z in((.024,-.026),(.036,-.020),(.048,-.030),(-.024,-.024),(-.037,-.031),(-.049,-.021),(.008,-.022))]
    PART[0]="mark_burn"; [strip((.030+i*.008,.012-i*.004),(.026+i*.008,-.060+i*.010),.011,paint("skin",PLAIN,1),4) for i in range(5)]; PART[0]="mark_ink"; [strip((-.050+.009*i,-.014),(-.058+.007*i,-.060),.005,paint("hair",PLAIN,1),3) for i in range(3)]
    PART[0]="mark_patch"; on("head",ball((-ex,ef-.012,eye[2]),.030*k,paint("lea",PLAIN,0),8,(1,.5,1))); o=lathe([(1,-.006),(1,.006)],paint("lea",PLAIN,0),20,(0,hc.y,eye[2]+.022*k),(0,16,0)); o.scale=(HW+.010,HD_+.010,1); on("head",o)
    # hair: the same pieces the portraits wear
    chinz=eye[2]-.10*k; hang=lambda co:{f"hair_{j}":x for j,x in spread(max(0,min(1,(hz-.13*k-co.z)/(.44*k))),3)} if co.y>hc.y+.02 and co.z<chinz+.03*k else {"head":1.0}
    PJ=kit.PJ["parts"]
    for n,loose in(("crop",0),("shag",0),("open",0),("spiky",0),("undercut",0),("curly",0),("topknot",0),("pony",1),("bun",0),("bob",0),("long",1),("half",1),("braid",1),("curtains",0),("wolf",0),("swept",0),("waves",1),("hime",1),("lob",0),("receding",0),("under",0)):
        PART[0]="hair_"+n; before=set(C.objects); q=person(hair=n); tri=sum(len(o.data.polygons) for o in q.parts if o.name.startswith("hair"))
        for o in set(C.objects)-before:
            if o.type=="MESH" and o.name.startswith("hair"):
                o["fine"]=min(1.0,(1500 if n in("curly","waves","hime","wolf") else 1250)/max(tri,1)); o["part"]=PART[0]
                if loose: o.vertex_groups.clear(); [m for m in o.modifiers if o.modifiers.remove(m)]; weights(o,hang)
            elif o.get("part")==PART[0]: o["part"]="junk"
    trail=lambda co:{f"hair_{j}":x for j,x in spread(max(0,min(1,(hz-.13*k-co.z)/(.44*k))),3)}
    knot=V((0,hback+.030*k,hz-.075*k)); PART[0]="hair_pony"; pts=[(0,.0,.0,.026),(0,.045,.012,.036),(0,.060,-.09,.044),(0,.050,-.20,.040),(0,.040,-.31,.030),(0,.045,-.42,.006)]
    for dx in(-.018,.018): o=mesh("tail",[knot+V((dx*(1+j*.35)+r_*math.cos(2*math.pi*i/7),y+r_*.8*math.sin(2*math.pi*i/7),z))*k for j,(_,y,z,r_) in enumerate(pts) for i in range(7)],[(j*7+i,j*7+(i+1)%7,(j+1)*7+(i+1)%7,(j+1)*7+i) for j in range(5) for i in range(7)],paint("hair")); weights(o,trail)
    on("head",ball(knot+V((0,.004*k,.004*k)),.027*k,paint("accent"),7))
    PART[0]="hair_braid"
    for j in range(9):
        r_=(.036-.0022*j)*k; q=V(((.012 if j%2 else -.012)*k,hback+(.050+.030*math.sin(j*.4))*k,hz-.19*k-.040*k*j)); v=[q+V((r_*math.sin(t)*math.cos(a),r_*.8*math.sin(t)*math.sin(a),r_*.85*math.cos(t))) for t in[.02,.8,1.57,2.35,3.12] for a in[2*math.pi*i/6 for i in range(6)]]
        weights(mesh("braid",v,[(l*6+i,(l+1)*6+i,(l+1)*6+(i+1)%6,l*6+(i+1)%6) for l in range(4) for i in range(6)],paint("hair")),trail)
    o=mesh("tie",[V((.024*k*math.cos(a),hback+.060*k+.022*k*math.sin(a),hz-.19*k-.040*k*8.6+dz*k)) for dz in(-.012,.012) for a in[i*1.047 for i in range(6)]],[(i,(i+1)%6,6+(i+1)%6,6+i) for i in range(6)],paint("accent")); weights(o,trail)
    for n in("goatee","short","full"):
        PART[0]="beard_"+n; before=set(C.objects); q=person(beard=n)
        for o in set(C.objects)-before:
            if o.type=="MESH": o["part"]="beard_"+n if o.name.startswith("beard") else "junk"; o["fine"]=min(1.0,600/max(len(o.data.polygons),1))
    def cap(m,grow=.014,down=.60,tip=10,lift=.004):
        o=lathe([(max(.001,math.sin(q)),math.cos(q)) for q in[math.pi*down*(1-j/9) for j in range(10)]],m,18); o.scale=(HW+grow,HD_+grow,TOP+grow); o.location=hc+V((0,.006,lift)); o.rotation_euler=(R(tip),0,0); return on("head",o)
    PART[0]="hat_bandana"; cap(paint("accent"),.020,.50,16,.012); [on("head",cone(hc+V((s*.01,HD_+.008,.02)),hc+V((s*.05,HD_+.13*k,-.05*k+s*.02)),.020*k,paint("accent"),4,(0,0,.03))) for s in(1,-1)]
    PART[0]="hat_hood"
    v=[];n=14
    for j in range(8):
        u=j/7; r=(1.0+.30*u)*(HW+.030); yb=HD_+.030+.05*u*k; z=hc.z+TOP+.030-(TOP+.030+.235*k)*u**1.15
        for i in range(n+1): a=R(-142+284*i/n); s=math.sin(min(1,u*2.2+.10)*math.pi/2); v.append((r*s*math.sin(a),hc.y+(yb*s*math.cos(a) if math.cos(a)>0 else (HD_+.012)*s*math.cos(a))+.035*(1-u),z))
    on("head",mesh("hood",v,[(j*(n+1)+i,j*(n+1)+i+1,(j+1)*(n+1)+i+1,(j+1)*(n+1)+i) for j in range(7) for i in range(n)],paint("cloth",LINED)))
    PART[0]="hat_helm"; cap(paint("steel"),.024,.52,4,.010); o=lathe([(1,-.016*k),(1.03,0),(1,.016*k)],paint("gold"),18,tuple(hc+V((0,.004,.018*k)))); o.scale=(HW+.028,HD_+.028,1); on("head",o); on("head",box((.016*k,.018,.075*k),paint("steel"),(0,hc.y-HD_-.028,eye[2]+.004*k)))
    [on("head",box((.012,.07*k,.10*k),paint("steel"),(s*(HW+.018),hc.y-.02*k,eye[2]-.035*k),(0,0,s*6))) for s in(1,-1)]
    for i in range(7): a=R(-55+27*i); on("head",cone(hc+V((0,math.sin(a)*(HD_+.02),math.cos(a)*(TOP+.028))),hc+V((0,math.sin(a)*(HD_+.085*k)+.03*k,math.cos(a)*(TOP+.100*k)+.01)),.026*k,paint("accent"),5))
else:
    PART[0]="face"; big=1.0 if GOB else .80
    for sg in(1,-1):                                               # ears like torn leaves
        b=V((sg*(.062 if GOB else .078)*k,eye[1]+.10*k,eye[2]-.01)); o_=[(0,-.030,-.05),(0,.03,-.045),(0,.035,.05),(0,-.022,.055),(.10,.045,-.015),(.115,.055,.075),(.24,.11,.10)]; o_=[tuple(x*k*big for x in q) for q in o_]
        v=[b+V((sg*x,y+dy,z)) for dy in(0,.016) for x,y,z in o_]; fc=[(0,4,3),(4,5,3),(4,6,5)]; fs=fc+[tuple(i+7 for i in q[::-1]) for q in fc]+[(0,4,11,7),(4,6,13,11),(6,5,12,13),(5,3,10,12)]
        if sg<0: fs=[q[::-1] for q in fs]
        on("head",mesh("ear",v,fs,paint("skin"),False)); q=[b+V((sg*x,y-.004,z))*1.0 if 0 else b+V((sg*x*k*big,(y-.004)*k*big,z*k*big)) for x,y,z in((.012,-.020,-.026),(.014,-.012,.030),(.10,.050,.034),(.185,.085,.074),(.095,.044,.004))]; on("head",mesh("in",q,[(0,1,2,3,4) if sg>0 else(4,3,2,1,0)],paint("accent",DIM),False))
    my=eye[2]-.080*k; jw=1.15 if GOB else 1.45
    jaw=lathe([(.001*k,-.030*k),(.040*k,-.022*k),(.056*k,0),(.052*k,.010*k),(.001*k,.012*k)],paint("skin"),14,(0,eye[1]-.012*k,my-.012*k),(8,0,0)); jaw.scale=(jw,1.1,1.15 if GOB else 1.5); on("head",jaw)
    gum=lathe([(.001*k,0),(.050*k,0),(.052*k,.014*k),(.001*k,.014*k)],paint("accent",DIM),14,(0,eye[1]-.013*k,my+.002*k),(8,0,0)); gum.scale=(jw,1.12,1); on("head",gum)
    for i in range(6): t=R(-70+28*i); tall=(.034 if i%2 else .024) if GOB else (.060 if i in(1,4) else .018); q=V((math.sin(t)*.057*jw*k,eye[1]-.013*k-math.cos(t)*.064*k,my+.004*k)); on("head",cone(q,q+V((0,-.004,tall))*k,(.011 if GOB else .013)*k,paint("skin",PLAIN,4),5))
    if GOB: on("head",cone((0,eye[1]-.010*k,eye[2]-.004*k),(0,eye[1]-.105*k,eye[2]-.040*k),.019*k,paint("skin"),7,(0,0,.02)))
    else: on("head",ball((0,eye[1]-.040*k,eye[2]-.040*k),.030*k,paint("skin"),8,(1.25,1,.85)))
    def crest(m,n=5,h=.040):
        for i in range(n): on("head",cone(hc+V((rr.uniform(-.010,.010),(-.045+.030*i),TOP/k-.012-.010*abs(i-1.5)))*1.0*1 if 0 else V((hc.x+rr.uniform(-.01,.01)*k,hc.y+(-.045+.030*i)*k,hc.z+TOP-(.012+.010*abs(i-1.5))*k)),V((hc.x,hc.y+(-.03+.050*i)*k,hc.z+TOP+h*k)),.013*k,m,5))
    def horn(sg,m,x=.070,out=.10,high=.15,r=.024,z=.6):
        a=V((sg*x*k,hc.y,hc.z+TOP*z)); m1=a+V((sg*out,-.01,.03))*k; e=a+V((sg*out*1.15,-.03,high))*k; on("head",along(a,m1,((0,r*k),(1,r*.80*k)),m,7)); on("head",cone(m1,e,r*.82*k,m,7,(sg*.02,0,0)))
    def lid(m,grow=.018,down=.48,tip=8):
        o=lathe([(max(.001,math.sin(q)),math.cos(q)) for q in[math.pi*down*(1-j/8) for j in range(9)]],m,16); o.scale=(HW+grow*k,HD_+grow*k,TOP+grow*k); o.location=hc+V((0,.006,.006)); o.rotation_euler=(R(tip),0,0); return on("head",o)
    if GOB:
        PART[0]="head_goblin"; crest(paint("hair")); PART[0]="head_goblin_cap"; lid(paint("cloth"),.016,.56,14); on("head",cone(hc+V((0,HD_*.6,TOP*.7)),hc+V((0,HD_+.14*k,TOP*.55)),.040*k,paint("cloth"),6,(0,0,.03)))
        PART[0]="head_goblin_raider"; lid(paint("steel"),.018,.46); on("head",cone(hc+V((0,0,TOP)),hc+V((0,.02*k,TOP+.075*k)),.018*k,paint("steel"),6)); [strip((s*.02,-.012),(s*.062,-.045),.013,paint("accent",PLAIN,3)) for s in(1,-1)]
        PART[0]="head_goblin_skull"; bone=paint("under",PLAIN,4); lid(paint("under"),.022,.44); on("head",cone(hc+V((0,-HD_*.75,TOP*.62)),V((0,eye[1]-.135*k,eye[2]-.010*k)),.044*k,paint("under"),7)); [on("head",ball((s*.036*k,eye[1]-.050*k,eye[2]+.030*k),.013*k,INK(),6)) for s in(1,-1)]
        for s in(1,-1):
            a=V((s*.045*k,hc.y,hc.z+TOP*.85)); pts=[a,a+V((s*.06,.02,.08))*k,a+V((s*.075,.03,.17))*k]
            for i in(0,1): on("head",along(pts[i],pts[i+1],((0,.013*k),(1,.010*k)),paint("lea"),6))
            on("head",cone(pts[1],pts[1]+V((s*.075,-.03,.05))*k,.010*k,paint("lea"),5)); on("head",cone(pts[2],pts[2]+V((-s*.02,0,.08))*k,.010*k,paint("lea"),5)); on("head",cone(pts[2],pts[2]+V((s*.07,0,.05))*k,.009*k,paint("lea"),5))
    else:
        nm="hob" if HOB else "chief"
        def tail(): lid(paint("hair"),.010,.34); on("head",ball(tuple(hc+V((0,HD_*.35,TOP+.012*k))),.034*k,paint("hair"),8)); [on("head",cone(hc+V((0,HD_*.45,TOP+.016*k)),hc+V((s*.03*k,HD_+.12*k,TOP-.02*k)),.022*k,paint("hair"),5,(0,0,.05))) for s in(-1,0,1)]
        def helm(m,h): lid(paint(m),.022,.50); on("head",box((.022*k,.020,.10*k),paint(m),(0,hc.y-HD_-.022*k,eye[2]-.002*k))); [horn(s,paint("under"),.080,.11,h,.030) for s in(1,-1)]; o=lathe([(1,-.014*k),(1.04,0),(1,.014*k)],paint("gold"),16,tuple(hc+V((0,.004,.012*k)))); o.scale=(HW+.026*k,HD_+.026*k,1); on("head",o)
        PART[0]="head_hob" if HOB else "head_chief_bare"; tail(); PART[0]="head_hob_helm" if HOB else "head_chief"; helm("steel",.17 if HOB else .20)
        if HOB:
            PART[0]="head_hob_crown"; lid(paint("lea"),.016,.44); [horn(s,paint("under"),.082,.13,.23,.034,.5) for s in(1,-1)]
            for i in range(9): a=R(-120+30*i); on("head",cone(hc+V((math.sin(a)*(HW+.020*k),-math.cos(a)*(HD_+.020*k),.045*k)),hc+V((math.sin(a)*(HW+.034*k),-math.cos(a)*(HD_+.034*k),(.125 if i%2==0 else .10)*k)),.020*k,paint("gold"),4))
            o=lathe([(1,-.020*k),(1.03,0),(1,.020*k)],paint("gold"),16,tuple(hc+V((0,0,.045*k)))); o.scale=(HW+.022*k,HD_+.022*k,1); on("head",o)
exec(open(H+"/moves.py").read())
