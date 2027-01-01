"""Second half of cast.py: takes the pieces apart into skinned meshes, puts weapons into the fists, poses every movement and exports."""
FPS=30; HEADS=dict(man=1.06,woman=1.08,goblin=1.62,hob=1.22,chief=1.14,statue=1.02,castellan=1.04)[KIND]
for e in []:
    for b in e.children: b["part"]="face"; b["fine"]=.12; b.data.materials[0]=paint("skin",PLAIN,4) if HERO else paint("glow",PLAIN,3)
# ---------- pieces -> plain lists, at rest
PARTS={}                                                          # name -> [points, faces, weights, colours]
def take(o,mtx=None,bone=None):
    for m in list(o.modifiers):
        if m.type=="ARMATURE": o.modifiers.remove(m)
    if o.get("fine",1.0)<1.0: d=o.modifiers.new("less","DECIMATE"); d.ratio=o["fine"]
    up(); dg=bpy.context.evaluated_depsgraph_get(); me=bpy.data.meshes.new_from_object(o.evaluated_get(dg),preserve_all_data_layers=True,depsgraph=dg)
    if mtx is None:
        mtx=arm.matrix_world.inverted()@o.matrix_world
        if o.parent_type=="BONE": bone=o.parent_bone
    g=PARTS.setdefault(o["part"],[[],[],[],[]]); n=len(g[0]); fl=mtx.determinant()<0; nm=[q.name for q in o.vertex_groups]
    for v in me.vertices: g[0].append(tuple(mtx@v.co)); g[2].append({bone:1.0} if bone else {nm[q.group]:q.weight for q in v.groups if q.weight>.01})
    ms=o.data.materials
    for f in me.polygons: q=[n+i for i in f.vertices]; g[1].append(q[::-1] if fl else q); g[3].append(tuple(ms[f.material_index].get("c",(1/16,0,0))))
    bpy.data.meshes.remove(me)
for o in list(C.objects):
    if o.type=="MESH" and o.get("part","junk")=="junk": bpy.data.objects.remove(o)
arm.data.pose_position="REST"; up()
for o in [o for o in C.objects if o.type=="MESH"]: take(o)
if PARTS_:
    for nm,g_ in PARTS_.items():                                   # heads and hair, which bring their own pictures and shapes
        g=PARTS.setdefault(nm,[[],[],[],[]]); n0=len(g[0]); e=EXTRA[nm]=dict(EXTRA[nm]); e["n0"]=n0; g[0]+=g_[0]; g[1]+=[[i+n0 for i in f] for f in g_[1]]; g[2]+=g_[2]; g[3]+=g_[3]
else: EXTRA={}
if LORD:                                                           # one dress, and what goes with it under names of its own
    ren={"hat_helm":"own_helm"} if STATUE else {"hair_long":"own_hair","beard_full":"own_beard","own_crown":"own_crown"}
    PARTS={ren.get(n,n):g for n,g in PARTS.items() if n in("face","eyes","brows","body_"+KIND) or n in ren}; EXTRA={ren.get(n,n):e for n,e in EXTRA.items() if ren.get(n,n) in PARTS}
    GLOWS=paint("glow",PLAIN,3)["c"]; PARTS["eyes"][3]=[tuple(GLOWS)]*len(PARTS["eyes"][3])       # what looks out of them is not theirs
for o in list(C.objects):
    if o!=arm: bpy.data.objects.remove(o)
arm.data.pose_position="POSE"; PB=arm.pose.bones
# ---------- poses
Z=.085*k; LEAN=dict(goblin=46,hob=12,chief=16).get(KIND,0); HD=dict(goblin=-44,hob=-12,chief=-16).get(KIND,0); s3=lambda v:tuple(x*k for x in v)
def fist(sd):
    m=PB["middle_01_"+sd].head*.7+PB["hand_"+sd].head*.3; ax=(PB["index_01_"+sd].head-PB["pinky_01_"+sd].head).normalized(); d=(PB["middle_01_"+sd].head-PB["hand_"+sd].head).normalized(); ed=(d-ax*d.dot(ax)).normalized(); n=ax.cross(ed)
    return M(((ed.x,n.x,ax.x,m.x),(ed.y,n.y,ax.y,m.y),(ed.z,n.z,ax.z,m.z),(0,0,0,1)))
def strike(hand,off,blade,hips,lean,turn,fl,fr,head=(0,0,0),two=False,side=0,blade_l=None,**_):
    """Hands, feet and hips in metres of a man 1.75 tall, facing -Y. blade: where the weapon points."""
    low=(0,.10,-.19) if GOB else (0,.02,-.03) if BRUTE else (0,0,0); hand,off=V(hand),V(off)
    if GOB: hand=hand+V((-.03,-.20,-.27)); off=off+V((.04,-.20,-.30))
    elif BRUTE: hand=hand+V((-.05,-.06,-.03)); off=off+V((.05,-.06,-.03))
    b=V(blade).normalized()
    if two: off=hand-b*.17+V((.03,0,0)) if two==1 else hand+b*.24+V((.03,0,0))
    bl=b if two else V(blade_l or (.05,-.40,.90)).normalized()
    q=dict(hand_r=s3(hand),hand_l=s3(off),hips=s3([x+y for x,y in zip(hips,low)]),lean=lean+LEAN,turn=turn,side=side,foot_l=(fl[0]*k,fl[1]*k,Z+fl[2]*k),foot_r=(fr[0]*k,fr[1]*k,Z+fr[2]*k),head=(head[0]+HD-lean*.35,head[1]-turn*.8-16,head[2]),grip_l=.9 if two or blade_l else .35,grip_r=.9,el_l=(.7,.5,-.5),el_r=(-.7,.5,-.5))
    want={}
    for sd,at,ax,sx in(("r",hand,b,-1),("l",off,bl,1)):
        fore=(V(s3(at))-V((sx*.18*k,0,1.35*k))).normalized(); d=fore-ax*fore.dot(ax); d=d.normalized() if d.length>.15 else V((0,-1,0)); q["dir_"+sd]=tuple(d); want[sd]=(d,ax)
    p.pose(1,**q)
    for sd,(d,ax) in want.items(): ac=PB["index_01_"+sd].head-PB["pinky_01_"+sd].head; ac=(ac-d*ac.dot(d)).normalized(); q["roll_"+sd]=math.degrees(math.atan2(d.dot(ac.cross(ax)),ac.dot(ax)))
    p.pose(1,**q); up()
SW=[((-.30,-.24,1.12),(.26,-.24,1.12),(.10,-.40,.90),(0,0,-.09),5,-16,(.17,-.30,0),(-.17,.26,0)),
    ((-.36,.02,1.52),(.26,-.36,1.18),(.10,.35,.92),(0,.06,-.08),-6,-34,(.17,-.32,0),(-.17,.28,0)),
    ((-.28,.14,1.74),(.24,-.40,1.24),(.25,.85,.40),(0,.09,-.06),-11,-40,(.17,-.36,.03),(-.17,.30,0)),
    ((-.22,-.46,1.66),(.28,-.10,1.08),(.10,-.55,.80),(0,-.10,-.10),12,14,(.17,-.42,0),(-.16,.20,.05)),
    ((-.10,-.80,1.16),(.34,.14,1.02),(.06,-1,-.04),(0,-.22,-.20),26,30,(.18,-.52,0),(-.16,.44,.03)),
    ((-.02,-.72,.84),(.34,.18,1.00),(.20,-.80,-.60),(0,-.24,-.21),29,36,(.18,-.52,0),(-.16,.44,.03)),
    ((-.04,-.56,.86),(.30,-.04,1.02),(.20,-.90,-.40),(0,-.14,-.15),18,20,(.18,-.46,0),(-.17,.38,.01)),
    ((-.16,-.42,.98),(.28,-.18,1.08),(.14,-.80,.30),(0,-.06,-.11),12,2,(.17,-.36,0),(-.17,.30,0))]
CH=[((-.14,-.30,1.16),(.1,-.80,.60),(0,0,-.09),5,-8),((-.16,-.10,1.60),(.05,.25,.95),(0,.05,-.06),-4,-16),((-.14,.02,1.82),(.05,.85,.50),(0,.08,-.03),-12,-18),((-.12,-.44,1.70),(0,-.45,.90),(0,-.08,-.08),12,4),
    ((-.08,-.72,1.06),(0,-.97,-.15),(0,-.20,-.22),30,12),((-.08,-.66,.88),(0,-.85,-.50),(0,-.21,-.25),34,12),((-.10,-.54,.92),(0,-.95,-.10),(0,-.13,-.17),20,4),((-.13,-.38,1.06),(.05,-.85,.40),(0,-.06,-.12),11,-4)]
BOW=[((.14,-.44,1.18),(.02,-.34,1.16)),((.08,-.62,1.38),(-.02,-.42,1.38)),((.05,-.68,1.44),(-.07,-.28,1.46)),((.04,-.70,1.46),(-.11,-.13,1.48)),((.04,-.70,1.46),(-.12,-.09,1.48)),((.04,-.70,1.45),(-.27,.10,1.46)),((.09,-.56,1.30),(-.24,-.08,1.24)),((.13,-.46,1.20),(-.08,-.26,1.16))]
LIKE=dict(sit="idle",kneel="idle",ride="idle",ride_stab="attack",ready_pole="ready",ready_bow="ready",idle_pole="idle",stab="attack",shoot_cross="shoot"); TB=moves.TABLE["states"]
STATES=[s for s,_ in moves.STATES]+list(LIKE); row=lambda st:TB[LIKE.get(st,st)]
def moment(st,i):
    """hand, other hand, blade, hips, lean, turn, left foot, right foot; and what else"""
    n=len(row(st)["drawings"]); f=row(st)["drawings"][i]; t=2*math.pi*i/n; c,s=math.cos(t),math.sin(t); x=dict(rot=0,shift=(0,0),two=False)
    A,B=(.17,-.30,0),(-.17,.26,0)
    if st=="weapon_swing": return SW[i],x
    if st=="chop": h,b,hp,ln,tn=CH[i]; x["two"]=1; q=i in(3,4,5,6); return (h,h,b,hp,ln,tn,(.17,-.50 if q else -.32,0),(-.17,.40 if q else .28,.02*q)),x
    if st=="ready": return ((-.26,-.36,1.04+.012*s),(.30,-.28,1.12+.012*s),(.10,-.55,.80),(0,-.02,-.10+.010*s),9,-14,A,B),x
    if st=="ready_pole": x["two"]=2; return ((-.20,-.12,.98+.012*s),(0,0,0),(.30,-.90,.28),(0,-.02,-.11+.010*s),11,-26,A,B),x
    if st=="ready_bow": x["blade_l"]=(-.45,-.25,.86); return ((-.14,-.24,1.02+.012*s),(.16,-.42,1.08+.012*s),(.1,-.55,.8),(0,-.02,-.09+.010*s),8,-24,A,B),x
    if st=="idle": x["blade_l"]=(-.2,-.55,-.8); return ((-.32,-.04,.84+.006*s),(.31,-.02,.86+.006*s),(-.12,-.45,-.90),(0,0,.004*s),1,-6,(.13,-.08,0),(-.13,.07,0)),x
    if st=="idle_pole": return ((-.33,-.20,1.14+.006*s),(.31,-.02,.86+.006*s),(.02,-.04,1),(0,0,.004*s),1,-4,(.13,-.08,0),(-.13,.07,0)),x
    if st=="walk": x["blade_l"]=(-.1,-.62,-.45); return ((-.33,-.05+.17*c,.88),(.31,-.05-.22*c,.94),(-.1,-.62,-.45),(0,-.03,-.055+.022*math.cos(2*t)),7,9*c,(.10,-.33*c,max(0,s)*.15),(-.10,.33*c,max(0,-s)*.15)),x
    if st=="limp_walk": q=max(0,s); return ((-.30,-.06+.08*c,.80-.03*q),(.10,-.24,.98-.03*q),(-.05,-.5,-.75),(-.03,-.04,-.10-.05*q),17+8*q,5*c,(.10,-.26*c,q*.09),(-.12,.13*c,0)),x
    if st=="panicked": w=math.sin(2*t); return ((-.24,-.34-.06*c,1.38+.07*w),(.22,-.40+.06*c,1.46-.07*w),(-.35,-.20,.9),(0,-.06,-.07+.03*math.cos(2*t)),20,10*c,(.10,-.40*c,max(0,s)*.24),(-.10,.40*c,max(0,-s)*.24)),x
    if st=="shoot": l,r=BOW[i]; x["blade_l"]=(-.10,-.06,1); d=(0,.5,.8,1,1,.9,.5,.1)[i]; return (r,l,(0,-.15,1),(0,.02*d,-.07),-2*d,-14-34*d,(.16,-.34,0),(-.17,.26,0)),x
    if st=="shoot_cross": x["two"]=2; d=(0,.7,1,1,1,1.0,.6,.2)[i]; q=.09 if i==5 else 0; return ((-.12,-.26-.06*d+q,1.10+.28*d),(0,0,0),(.06,-1,.02+.12*(i==5)),(0,.02*d,-.08),4-5*d-3*(i==5),-20,(.16,-.32,0),(-.17,.26,0)),x
    if st=="stab": h=[(-.28,-.22,1.10),(-.32,.02,1.14),(-.33,.10,1.16),(-.20,-.50,1.24),(-.10,-.84,1.26),(-.11,-.80,1.24),(-.20,-.50,1.14),(-.26,-.32,1.08)][i]; q=(0,-.6,-.9,.6,1,.95,.5,.1)[i]; return (h,(.28,-.22+.22*q,1.12),(.05,-1,.10),(0,-.15*q,-.10-.07*abs(q)),6+16*q,-12+36*q,(.17,-.32-.18*max(q,0),0),(-.17,.26+.16*max(q,0),0)),x
    if st=="sit": return ((-.16,-.34,.62+.004*s),(.15,-.36,.62+.004*s),(.2,-.9,.05),(0,.10,-.43+.004*s),9,-3,(.12,-.42,0),(-.13,-.38,0)),x
    if st=="kneel": return ((-.10,-.36,.66+.004*s),(.12,-.40,.64+.004*s),(.2,-.9,.05),(0,.02,-.46+.004*s),16,-6,(.13,-.36,0),(-.13,.36,.05)),x
    if st in("ride","ride_stab"):
        q=0 if st=="ride" else (0,-.6,-.9,.6,1,.95,.5,.1)[i]; w=.012*s if st=="ride" else 0
        return ((-.26,-.12-.42*q,1.12+w),(.10,-.30,1.02+w),(.05,-1,.08),(0,-.05*q,-.10),-14+14*q,-8+24*q,(.30,-.16,.36),(-.30,-.16,.36)),x
    if st=="block": u=(0,.5,1,.9,.8,.7)[i]; x["blade_l"]=(.1,-.3,.95); return ((-.20,-.28-.06*u,1.12+.04*u),(.12,-.36-.08*u,1.18+.06*u),(.45,-.25,.86),(0,.04*u,-.11-.05*u),2-7*u,-26,(.17,-.32,0),(-.18,.32,0)),x
    o=old.pose(st,f); A_=.039; shz=1.42-o["bob"]*.016; ln=o["lean"]*5.5; fw=math.sin(R(ln))*.5; xs=32+o["lean"]; ys=33.2+o["bob"]; wa=R(o["wa"])
    hd=(-.24,-(fw+(o["mh"][0]-xs+5.6)*A_),shz-(o["mh"][1]-ys)*A_); of=(.24,-(fw+(o["oh"][0]-xs-5.4)*A_),shz-(o["oh"][1]-ys)*A_)
    x.update(rot=math.degrees(o["rot"]),shift=(o["shift"][0]*.034,-o["shift"][1]*.024),two=2 if st=="attack" else False)
    if st=="attack": hd=(-.12,hd[1]+.10,hd[2])
    return (hd,of,(.06,-math.cos(wa),-math.sin(wa)),(0,-math.sin(R(ln))*.14,-.03-o["bob"]*.022),ln,-8 if ln<=0 else 12,(.15,-(o["ff"][0]-32)*.036,o["ff"][1]*.028),(-.15,-(o["nf"][0]-32)*.036,o["nf"][1]*.028)),x
def stand(st,i): m,x=moment(st,i); strike(*m,**x); return x
stand("ready",0); REL={"r":p.rest["hand_r"]@PB["hand_r"].matrix.inverted()@fist("r")}
A0=PB["lowerarm_l"].matrix.copy(); H0=PB["hand_l"].head.copy(); FACE=V((.30,-.95,.05)).normalized(); sx=V((0,0,1)).cross(FACE).normalized(); sz=FACE.cross(sx); SH=M(((sx.x,FACE.x,sz.x,H0.x+FACE.x*.075*k),(sx.y,FACE.y,sz.y,H0.y+FACE.y*.075*k),(sx.z,FACE.z,sz.z,H0.z-.02*k),(0,0,0,1))); REL["s"]=p.rest["lowerarm_l"]@A0.inverted()@SH
stand("ready_bow",0); REL["l"]=p.rest["hand_l"]@PB["hand_l"].matrix.inverted()@fist("l")
# ---------- weapons: the fist is at the origin, the business end up (+z), the edge toward +x
def slab(o,th,m):
    n=len(o); return mesh("bl",[(x,-th/2,z) for x,z in o]+[(x,th/2,z) for x,z in o],[tuple(range(n))[::-1],tuple(range(n,2*n))]+[(i,(i+1)%n,n+(i+1)%n,n+i) for i in range(n)],m,False)
def blade(o,m=None):
    """A blade with a ridge: thin at the edges, thick in the middle."""
    cz=[z for _,z in o]; mid=[(0,z) for z in(min(cz),max(cz))]; return slab(o,.016,m or paint("steel",STEEL))
rod=lambda a,b,r,m,n=7,at=(0,0),r2=None:lathe([(.001,a),(r,a),(r2 or r,b),(.001,b)],m,n,(at[0],at[1],0))
def tube(pts,r,m,n=6,r1=None): return [along(V(a),V(b),((0,r+((r1 or r)-r)*i/max(1,len(pts)-1)),(1,r+((r1 or r)-r)*(i+1)/max(1,len(pts)-1))),m,n) for i,(a,b) in enumerate(zip(pts,pts[1:]))]
ST,LE,GO,GL,AC,UN=[paint(q) for q in("steel","lea","gold","glow","accent","under")]; ST=paint("steel",PLAIN)
def grip(a=-.14,b=.09,g=None,pommel=True):
    rod(a,b,.018,LE)
    if pommel: ball((0,0,a-.02),.030,GO,8)
    if g: box((g,.040,.034),GO,(0,0,b))
def sword(L=1.02): blade([(-.040,.10),(.040,.10),(.034,L*.86),(0,L),(-.034,L*.86)]); box((.012,.024,L*.55),paint("steel",PLAIN,1),(0,0,.12+L*.275)); grip(g=.26)
def stub(): blade([(-.040,.10),(.040,.10),(.038,.30),(.012,.26),(-.004,.36),(-.038,.24)]); grip(g=.26)
def sabre(L=.80): blade([(-.022,.08),(.026,.08),(.050,.40),(.030,L*.92),(-.030,L+.04),(-.006,L*.75),(.006,.40)]); grip(g=.15); tube([(.06,0,.08),(.085,0,0),(.03,0,-.13)],.010,GO,5)
def knife(): blade([(-.020,.06),(.026,.06),(.030,.26),(-.010,.42),(-.020,.30)]); grip(-.10,.06,.10)
def greatsword(L=1.34): blade([(-.060,.14),(.060,.14),(.054,L*.86),(0,L),(-.054,L*.86)]); box((.018,.026,L*.58),paint("steel",PLAIN,1),(0,0,.16+L*.29)); grip(-.32,.13,.36); box((.10,.030,.06),AC,(0,0,.18))
def cleaver(s=1.0): slab([(-.025*s,.08*s),(.03*s,.08*s),(.10*s,.20*s),(.14*s,.42*s),(.12*s,.50*s),(.16*s,.58*s),(.05*s,.70*s),(-.035*s,.64*s)],.022*s,ST); rod(-.14*s,.09*s,.022*s,LE)
def pole(a,b,r=.017): rod(a,b,r,LE,8)
def spear(): pole(-.72,1.02); blade([(-.018,1.0),(.018,1.0),(.050,1.10),(0,1.34),(-.050,1.10)]); ring_g(1.0); [cone((0,.01*s,.99),(.02*s,.05*s,.84),.022,AC,5) for s in(1,-1)]; cone((.02,0,.99),(.07,0,.82),.022,AC,5); rod(-.76,-.70,.022,ST)
def ring_g(z,r=.026,h=.022,m=None): rod(z-h,z+h,r,m or GO,8)
def fork(): pole(-.72,1.02); ring_g(1.0,.024,.03,ST); box((.20,.022,.026),ST,(0,0,1.05)); [cone((x,0,1.05),(x*1.15,0,1.32+(.04 if x==0 else 0)),.015,ST,5) for x in(-.09,0,.09)]
def staff():
    pole(-.72,.84,.019); [ring_g(z) for z in(-.16,.16,.66)]; c=(0,0,1.0); tube([(.01,0,.84),(.09,0,.90),(.125,0,1.0),(.10,0,1.10),(.05,0,1.16)],.017,GO,6,.008); tube([(-.01,0,.84),(-.09,0,.90),(-.125,0,1.0),(-.09,0,1.12)],.017,GO,6,.008)
    lathe([(.001,-.10),(.050,0),(.001,.12)],GL,6,(0,0,1.02)); box((.05,.006,.16),UN,(.045,0,.74))
def crook(): pole(-.72,.86,.018); tube([(0,0,.86),(.02,0,1.0),(.10,0,1.09),(.19,0,1.04),(.19,0,.93),(.12,0,.90)],.018,LE,6,.012); ring_g(.82)
def wand(): rod(-.08,.26,.013,LE,6,r2=.009); ring_g(.25,.018,.012); lathe([(.001,-.05),(.026,0),(.001,.06)],GL,5,(0,0,.31))
def axe(s=1.0): rod(-.22*s,.62*s,.018*s,LE); slab([(-.05*s,.46*s),(.03*s,.45*s),(.13*s,.36*s),(.20*s,.40*s),(.215*s,.52*s),(.19*s,.64*s),(.13*s,.66*s),(.03*s,.58*s),(-.05*s,.57*s)],.030*s,ST); ring_g(.40*s,.024*s,.012*s)
def pick(): rod(-.24,.62,.018,LE); tube([(-.22,0,.46),(-.11,0,.56),(0,0,.59),(.13,0,.55),(.25,0,.42)],.022,ST,5,.006); ring_g(.59,.032,.03,ST)
def hammer(s=1.0): rod(-.26*s,.60*s,.019*s,LE); box((.27*s,.14*s,.15*s),ST,(0,0,.58*s)); [box((.03*s,.155*s,.165*s),GO,(x*s,0,.58*s)) for x in(-.09,.09)]
def club():
    lathe([(.001,-.14),(.020,-.14),(.022,.10),(.050,.38),(.062,.54),(.040,.62),(.001,.63)],LE,9)
    for i in range(9): a=i*2.4; z=.36+.026*i; r=.046; q=V((math.cos(a),math.sin(a),0)); cone(q*r+V((0,0,z)),q*(r+.055)+V((0,0,z+.01)),.012,ST,4)
def bow():
    v=[(0,0,-.09),(.015,0,-.22),(.01,0,-.40),(-.06,0,-.58),(-.14,0,-.70),(-.12,0,-.76)]
    for s in(1,-1): tube([(x,0,z*s) for x,_,z in v],.020,LE,6,.009)
    rod(-.09,.09,.022,AC)
def string():
    for s in(1,-1):
        o=mesh("s",[(-.135,.0035,s*.70),(-.135,-.0035,s*.70),(-.14,-.0035,0),(-.14,.0035,0)],[(0,1,2,3)],UN,False); o["ends"]=1
def crossbow(): box((.045,.040,.46),LE,(-.03,0,.10)); [tube([(-.05,0,.32),(-.05,s*.15,.31),(-.05,s*.27,.22)],.014,ST,5,.008) for s in(1,-1)]; [tube([(-.05,s*.27,.22),(-.05,0,.12)],.004,UN,4) for s in(1,-1)]; rod(.08,.44,.006,UN,5,(-.062,0)); box((.02,.05,.05),GO,(-.03,0,.32))
def flask(): lathe([(.001,-.02),(.050,.01),(.066,.07),(.050,.12),(.020,.15),(.020,.19),(.001,.19)],GL,9); rod(.18,.225,.016,LE)
def pot(): lathe([(.001,-.04),(.060,-.01),(.088,.07),(.070,.14),(.040,.16),(.050,.19),(.001,.19)],LE,9); [cone((x,y,.18),(x*1.6,y,.30+.05*(x==0)),.026,GL,5) for x,y in((0,0),(.03,.015),(-.03,-.01))]
def standard(long=1.0): pole(-.72,1.24); cone((0,0,1.22),(0,0,1.40),.028,GO,6); rod(-.02,.46,.011,GO,5) if 0 else None; box((.46,.018,.018),GO,(.20,0,1.16)); slab([(0,1.15),(.42,1.15),(.44,.66),(.32,.74),(.22,.56),(.11,.72),(0,.62)],.010,AC); slab([(.16,.98),(.21,1.06),(.26,.98),(.21,.86)],.016,GO)
def banner(): pole(-.72,1.16); ball((0,0,1.18),.036,UN,6); box((.44,.02,.02),LE,(.19,0,1.10)); slab([(0,1.09),(.40,1.09),(.42,.70),(.30,.80),(.22,.62),(.12,.76),(0,.66)],.010,AC); slab([(.12,.98),(.18,1.02),(.28,1.0),(.24,.88),(.16,.88)],.016,UN)
# shields: x across, z up, +y toward the enemy
def dish(r,m,h=.05,n=16,sq=1): o=lathe([(.001,h),(r*.5,h*.80),(r*.96,.0),(r*.96,-.012),(.001,h-.02)],m,n,(0,0,0),(-90,0,0)); return o
def rim(r,m=None,w=.016,n=16): return lathe([(r*.95,-.014),(r*1.02,-.004),(r*1.02,.012),(r*.93,.012)],m or ST,n,(0,0,0),(-90,0,0))
def round_shield(): dish(.30,AC,.06); rim(.30); ball((0,.055,0),.060,ST,10); [slab([(0,.05),(.20,.13),(.13,.20)],.010,GO).__setattr__("location",(0,.045,0)) if 0 else on_face(a) for a in(0,90,180,270)]
def on_face(a): o=slab([(.075,-.04),(.26,-.075),(.26,.075),(.075,.04)],.008,GO); o.rotation_euler=(0,R(a),0); o.location=(0,.040,0); return o
def buckler(): dish(.18,paint("steel"),.05); rim(.18,GO); ball((0,.045,0),.045,GO,8)
def plank(o,th,m): q=slab(o,th,m); return q
KITE=[(-.20,.26),(0,.31),(.20,.26),(.21,.02),(.13,-.24),(0,-.44),(-.13,-.24),(-.21,.02)]
def kite(): plank([(x*1.10,z*1.07) for x,z in KITE],.026,ST); o=plank(KITE,.040,AC); q=plank([(0,.18),(.06,.05),(0,-.08),(-.06,.05)],.052,GO); q=plank([(-.13,-.02),(-.08,-.12),(0,-.17),(.08,-.12),(.13,-.02),(.08,-.22),(0,-.28),(-.08,-.22)],.050,GO)
def tower(): plank([(-.27,.50),(.27,.50),(.27,-.52),(-.27,-.52)],.026,ST); [plank([(-.245+.0985*i,.475),(-.155+.0985*i,.475),(-.155+.0985*i,-.495),(-.245+.0985*i,-.495)],.044,AC) for i in range(5)]; [box((.53,.060,.050),ST,(0,0,z)) for z in(.30,-.34)]; ball((0,.02,0),.070,ST,8)
def planks(s=1.0): rr_=random.Random(3); [plank([((-.20+.135*i)*s,(.32+rr_.uniform(-.05,.05))*s),((-.075+.135*i)*s,(.32+rr_.uniform(-.05,.05))*s),((-.075+.135*i)*s,(-.34+rr_.uniform(-.05,.05))*s),((-.20+.135*i)*s,(-.34+rr_.uniform(-.05,.05))*s)],.034*s,LE) for i in range(3)]; [box((.44*s,.055*s,.055*s),ST,(0,0,z*s)) for z in(.17,-.18)]; ball((0,.02*s,0),.060*s,ST,8)
def door(): [plank([(-.42+.17*i,.78),(-.262+.17*i,.78),(-.262+.17*i,-.70),(-.42+.17*i,-.70)],.06,LE) for i in range(5)]; [box((.90,.095,.09),ST,(0,0,z)) for z in(.50,-.44)]; [ball((x,.05,z),.032,ST,6) for z in(.50,-.44) for x in(-.34,-.12,.12,.34)]; lathe([(.075,-.012),(.095,0),(.075,.012)],GO,12,(.22,.06,.02),(90,0,0))
ARMS_R=dict(sword=sword,stub=stub,sabre=sabre,knife=knife,greatsword=greatsword,cleaver=cleaver,spear=spear,fork=fork,staff=staff,crook=crook,wand=wand,axe=axe,pick=pick,hammer=hammer,club=club,crossbow=crossbow,flask=flask)
if HERO: ARMS_R["standard"]=standard
if GOB: ARMS_R.update(banner=banner,pot=pot)
if HOB: ARMS_R={n:ARMS_R[n] for n in("greatsword","axe","hammer","cleaver","club","stub")}; ARMS_R["banner"]=banner
if CHIEF: ARMS_R=dict(cleaver=lambda:cleaver(1.55))
SHIELD=dict(round=round_shield,buckler=buckler,kite=kite,tower=tower) if HERO else dict(planks=planks) if GOB else dict(planks=lambda:planks(1.25)) if HOB else dict(door=door)
exec(open(H+"/smithy.py").read())
if LORD:
    def ice_blade(L=1.24): g=ICE_(); blade([(-.050,.12),(.050,.12),(.060,.34),(.044,L*.55),(.056,L*.74),(.020,L*.90),(0,L),(-.030,L*.86),(-.046,L*.62),(-.038,L*.40),(-.058,.26)],g,t=.017); wound(-.18,.10,.018,g); guard(.10,.30,.02,.013,_paint("under",PLAIN)); [shard("hand_r",(sx*.035,0,.13),(sx*.6,.1,1),.13,.016) for sx in(1,-1)]
    def great_maul(s=1.0):
        shaft(-.62,.86,.0195,((-.40,-.12),(-.02,.24))); g=_paint("gold"); loft([[(x,y*sq,.86+z*sq) for y,z in((-.085,-.085),(.085,-.085),(.105,0),(.085,.085),(-.085,.085),(-.105,0))] for x,sq in((-.21,1.0),(-.19,1.12),(-.13,1.12),(-.11,.84),(.11,.84),(.13,1.12),(.19,1.12),(.21,1.0))],ST)
        [loft([[(x,y*1.16,.86+z*1.16) for y,z in((-.085,-.085),(.085,-.085),(.105,0),(.085,.085),(-.085,.085),(-.105,0))] for x in(a,a+.016)],g) for a in(-.170,.154)]; ball((0,-.082,.86),.032,_paint("glow",PLAIN,3),10,(1,.5,1)); ball((0,.082,.86),.032,_paint("glow",PLAIN,3),10,(1,.5,1)); ring_g(.74,.030,.018); pommel(-.64,.030)
        for i in range(9): a=ir.uniform(-.17,.17); shard("hand_r",(a,ir.uniform(-.05,.05),.94),(a*2.2,ir.normal(0,.3),1),ir.uniform(.08,.22),ir.uniform(.016,.028))
        for i in range(5): x=-.18+.085*i; cone((x,0,.775),(x,0,.775-ir.uniform(.05,.14)),.014,ICE_(),6)
    ARMS_R=dict(own=ice_blade if STATUE else great_maul); SHIELD={}
size=M.Scale(k*(1.10 if GOB else 1.0),4); before=set(C.objects)
def forge(part,f,rel,bone):
    PART[0]=part; f(); up()
    for o in [o for o in C.objects if o not in before and o.type=="MESH"]:
        if o.get("ends"):                                          # the string: tips on the bow, middle on the fingers
            for v,b in((0,"hand_l"),(1,"hand_l"),(2,"nock"),(3,"nock")): (o.vertex_groups.get(b) or o.vertex_groups.new(name=b)).add([v],1.0,"REPLACE")
            take(o,rel@size@o.matrix_world.copy(),None)
        else: take(o,rel@size@o.matrix_world.copy(),bone)
        bpy.data.objects.remove(o)
for n,f in ARMS_R.items(): forge("own_weapon" if LORD else "main_"+n,f,REL["r"],"hand_r")
if HERO and not LORD: forge("of_lantern",lantern_,REL["r"],"hand_r")
for n,f in SHIELD.items(): forge("off_"+n,f,REL["s"],"shield")
if HERO and not LORD: forge("off_sabre",sabre,REL["l"],"hand_l")
bpy.context.view_layer.objects.active=arm; bpy.ops.object.mode_set(mode="EDIT"); b=arm.data.edit_bones.new("shield"); b.head=REL["s"].translation; b.tail=b.head+V((0,0,.2)); b.parent=arm.data.edit_bones["hand_l"]; bpy.ops.object.mode_set(mode="OBJECT"); PB=arm.pose.bones; PB["shield"].rotation_mode="QUATERNION"; up()
def carry(st):
    """A shield stays upright whatever the arm does: at the side while nobody attacks, before the body when they do."""
    q=PB["shield"]; q.matrix_basis=M()
    if st in("death","panicked","hit"): return
    side=st in("idle","idle_pole","walk","limp_walk"); n=V((.88,-.47,.04)) if side else V((.28,-.95,.05)); n=n.normalized(); x=V((0,0,1)).cross(n).normalized(); z=n.cross(x); h=PB["hand_l"].head+n*(.075 if not side else .06)*k
    w=M(((x.x,n.x,z.x,h.x),(x.y,n.y,z.y,h.y),(x.z,n.z,z.z,h.z),(0,0,0,1)))
    q.matrix=w@REL["s"].inverted()@arm.data.bones["shield"].matrix_local; up()
if (HERO or GOB) and not LORD:
    forge("main_bow",bow,REL["l"],"hand_l"); forge("main_bow",string,REL["l"],"hand_l")
    def arrow(): along((-.14,0,0),(.56,0,0),((0,.006),(1,.006)),UN,5); cone((.55,0,0),(.63,0,0),.016,ST,4); [box((.09,.003,.045),AC,(-.08,0,z)) for z in(.018,-.018)]
    forge("arrow",arrow,REL["l"],"nock")
    NOCK=REL["l"]@size@V((-.14,0,0)); TOWARD=(REL["l"].to_3x3()@V((1,0,0))).normalized()
    bpy.context.view_layer.objects.active=arm; bpy.ops.object.mode_set(mode="EDIT"); b=arm.data.edit_bones.new("nock"); b.head=NOCK; b.tail=NOCK+TOWARD*.1; b.parent=arm.data.edit_bones["hand_l"]; bpy.ops.object.mode_set(mode="OBJECT"); PB=arm.pose.bones; PB["nock"].rotation_mode="QUATERNION"; up()
# ---------- meshes with weights and colours
made=[]
from mathutils.bvhtree import BVHTree as _BT
RAYS=[V((math.sqrt(1-((i+.5)/24)**2)*math.cos(i*2.4),math.sqrt(1-((i+.5)/24)**2)*math.sin(i*2.4),(i+.5)/24)) for i in range(24)]
def shade(vs,nr,with_,reach=.22):
    """How open each corner is, 0 to 1, among the piece itself and what it is worn with."""
    trees=[_BT.FromPolygons(a,b) for a,b in with_]; out=[]
    for v,n in zip(vs,nr):
        n=V(n); q=n.to_track_quat("Z","Y"); o=V(v)+n*.004; open_=0; w=0
        for r in RAYS:
            d=q@r; hit=min((h[3] for h in (t.ray_cast(o,d,reach*k) for t in trees) if h[0] is not None),default=None); w+=r.z; open_+=r.z*(1 if hit is None else (hit/(reach*k))**.8)
        out.append(open_/w)
    return out
for nm,(vs,fs,ws,cs) in sorted(PARTS.items()):
    d=bpy.data.meshes.new(nm); d.from_pydata(vs,[],fs); o=bpy.data.objects.new(nm,d); C.objects.link(o); d.polygons.foreach_set("use_smooth",[True]*len(fs)); d.update()
    x_=EXTRA.get(nm); n0=x_["n0"] if x_ else 0; nr=[tuple(v.normal) for v in d.vertices]
    if x_: nr=nr[:n0]+[tuple(q) if q is not None else nr[n0+i] for i,q in enumerate(x_["nor"])]
    dark=[1.0]*len(vs)
    if nm.startswith(tuple((os.environ.get("AO") or "body_,gear_,face,head_,hat_,cape_").split(","))) and nm.startswith(("body_","gear_","face","head_","hat_","cape_")) and not os.environ.get("QUICK"):
        with_=[(vs,fs)]+([(PARTS["face"][0],PARTS["face"][1])] if nm.startswith("body_") else [])+([(PARTS["body_tunic"][0],PARTS["body_tunic"][1])] if nm.startswith("gear_") else [])
        dark=shade(vs,nr,with_)
    if x_ and "dark" in x_: dark=dark[:n0]+x_["dark"]
    at=d.color_attributes.new("Col","FLOAT_COLOR","CORNER"); d.color_attributes.active_color=at; col=[]
    for f,c in zip(d.polygons,cs):
        for i in f.vertices: col+=[*c,dark[i]]
    at.data.foreach_set("color",col); by={}
    if x_:
        uv=[(0,0)]*n0+list(x_["uv"]); l_=d.uv_layers.new(name="UV"); l_.data.foreach_set("uv",[q for lp in d.loops for q in(uv[lp.vertex_index][0],1-uv[lp.vertex_index][1])])
        d.normals_split_custom_set_from_vertices(nr)
        if x_["shapes"]:
            o.shape_key_add(name="rest")
            for sn,l in sorted(x_["shapes"].items()):
                kb=o.shape_key_add(name=sn); 
                for i,q in enumerate(l): kb.data[n0+i].co=V(vs[n0+i])+V(q)
    elif not nm.startswith("hair"): d.set_sharp_from_angle(angle=R(17 if nm.startswith(("main_","off_")) and nm!="off_satchel" else 48))
    for i,w in enumerate(ws):
        top=sorted(w.items(),key=lambda q:-q[1])[:4]; s=sum(q[1] for q in top)
        if s<=0: top=[("spine_03",1.0)]; s=1
        for b,x in top: by.setdefault(b,[]).append((i,x/s))
    for b,l in by.items():
        g=o.vertex_groups.new(name=b)
        for i,x in l: g.add([i],x,"REPLACE")
    m=bpy.data.materials.get("figure") or bpy.data.materials.new("figure"); o.data.materials.append(m); o.parent=arm; a=o.modifiers.new("arm","ARMATURE"); a.object=arm; made.append(o); print("PART",nm,sum(len(f)-2 for f in fs))
# ---------- every movement on one line of time
for o in made: o.hide_viewport=True
LOOSE=("skirt","cape","scarf","hair_"); at_f=1; spans={}; keyed=[]; prev={}
for st in STATES:
    r=row(st); n=len(r["drawings"]); ks=list(range(n))+([0] if r.get("loop") else []); st0=at_f; ps=[]
    if LORD and (st in("shoot","ready_bow","sit","kneel","shoot_cross","idle_pole") or st.startswith("ride")) or st in("shoot","ready_bow") and not(HERO or GOB) or st.startswith("ride") and not GOB or st in("sit","kneel") and not HERO: continue
    for j,i in enumerate(ks):
        x=stand(st,i); carry(st)
        if "nock" in PB:
            PB["nock"].matrix_basis=M()
            if st=="shoot" and 1<=i<=4: a=fist("r").translation+fist("r").to_3x3()@V((.03*k,0,.02*k)); up(); d=fist("l").translation-a; m=d.to_track_quat("Y","Z").to_matrix().to_4x4(); m.translation=a; PB["nock"].matrix=m; up()
        ps.append((st0+j*FPS/r["fps"],{b.name:(b.rotation_quaternion.copy(),b.location.copy()) for b in PB if not b.name.startswith(LOOSE)},x))
    keyed.append((st,ps)); spans[st]=[(st0-1)/FPS,(len(ks)-1)/r["fps"],bool(r.get("loop"))]; at_f=math.ceil(ps[-1][0])+4
arm.animation_data_clear()
for b in PB: b.matrix_basis=M()
arm.animation_data_create(); arm.animation_data.action=bpy.data.actions.new("all")
for st,ps in keyed:
    for f,q_,x in ps:
        for b,(q,l) in q_.items():
            if b in prev and q.dot(prev[b])<0: q.negate()
            prev[b]=q.copy(); PB[b].rotation_quaternion=q; PB[b].keyframe_insert("rotation_quaternion",frame=f)
            if b in("pelvis","nock","shield"): PB[b].location=l; PB[b].keyframe_insert("location",frame=f)
        PB["head"].scale=(HEADS,)*3; PB["head"].keyframe_insert("scale",frame=f)
        arm.rotation_euler=(R(x["rot"]),0,0); arm.location=(0,-x["shift"][0]*k,x["shift"][1]*k+(.10 if abs(x["rot"])>70 else 0)); arm.keyframe_insert("rotation_euler",frame=f); arm.keyframe_insert("location",frame=f)
S.frame_start=1; S.frame_end=at_f; S.render.fps=FPS
for o in made: o.hide_viewport=False
if KIND=="castellan":                                             # with both hands
    spans["weapon_swing"]=spans["stab"]=spans["chop"]; spans["ready"]=spans["ready_pole"]
arm.name=KIND; os.makedirs(OUT,exist_ok=True)
bpy.ops.export_scene.gltf(filepath=f"{OUT}/{KIND}.glb",export_format="GLB",export_yup=True,export_apply=False,export_animations=True,export_animation_mode="ACTIVE_ACTIONS",export_force_sampling=True,export_vertex_color="ACTIVE",export_all_vertex_colors=False,export_materials="EXPORT",export_morph=True,export_morph_normal=False,export_morph_animation=False,export_skins=True,export_def_bones=False,export_optimize_animation_size=True)
json.dump({"spans":spans,"tall":p.H,"parts":sorted(PARTS)},open(f"{OUT}/{KIND}.json","w")); print("DONE",KIND,at_f)
