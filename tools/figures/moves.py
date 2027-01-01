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
def strike(hand,off,blade,hips,lean,turn,fl,fr,head=(0,0,0),two=False,side=0,blade_l=None,tilt=0,hipturn=0,gap=.24,el=None,nod=.35,open_=.35,fy=None,exact=False,**_):
    """Hands, feet and hips in metres of a man 1.75 tall, facing -Y. blade: where the weapon points."""
    low=(0,.10,-.19) if GOB else (0,.02,-.03) if BRUTE else (0,0,0); hand,off=V(hand),V(off)
    if GOB: hand=hand+V((-.03,-.20,-.27)); off=off+V((.04,-.20,-.30))
    elif BRUTE: hand=hand+V((-.05,-.06,-.03)); off=off+V((.05,-.06,-.03))
    b=V(blade).normalized()
    if two: off=hand-b*.17+V((.03,0,0)) if two==1 else hand+b*gap+V((.03,0,0))
    bl=b if two else V(blade_l or (.05,-.40,.90)).normalized()
    q=dict(hand_r=s3(hand),hand_l=s3(off),hips=s3([x+y for x,y in zip(hips,low)]),lean=lean+LEAN,turn=turn,side=side,tilt=tilt,hipturn=hipturn,foot_l=(fl[0]*k,fl[1]*k,Z+fl[2]*k),foot_r=(fr[0]*k,fr[1]*k,Z+fr[2]*k),head=(head[0]+HD-lean*nod,head[1]-turn*.8-16,head[2]),grip_l=open_ if open_!=.35 else .9 if two or blade_l else .35,grip_r=.9,el_l=el or (.7,.5,-.5),el_r=(-el[0],*el[1:]) if el else (-.7,.5,-.5))
    if exact:                                                 # elbows go round with the chest, or they flip over in the middle of a cut
        q["stretch"]=.97                                      # an elbow that locks for one drawing jumps, and the importer throws the jump half away
        for sd,sx in(("l",1),("r",-1)): e_=V((sx*.8,.35,-.5)); e_.rotate(Q((0,0,1),R(turn+hipturn))); q["el_"+sd]=tuple(e_)
    if fy:                                                    # where the toes point, or they would swing round with the hips
        for sd,a_ in zip("lr",fy): x_,y_,z_=q["foot_"+sd]; q["foot_"+sd]=(x_,y_,z_+max(0,p.rest["foot_"+sd].translation.z+.02*k-Z),a_)    # flat, and no sole under the floor
    want={}
    for sd,at,ax,sx in(("r",hand,b,-1),("l",off,bl,1)):
        fore=(V(s3(at))-V((sx*.18*k,0,1.35*k))).normalized(); d=fore-ax*fore.dot(ax); d=d.normalized() if d.length>.15 else V((0,-1,0)); q["dir_"+sd]=tuple(d); want[sd]=(d,ax)
    p.pose(1,**q)
    if exact:                   # the weapon points exactly where it was told: the hand goes on from the forearm as nearly as that allows
        up()
        for sd,(d,ax) in want.items():
            hd=(PB["middle_01_"+sd].head-PB["hand_"+sd].head).normalized(); c=fist(sd).to_3x3().col[2].normalized().dot(hd)     # a fist does not hold quite square
            fore=(PB["hand_"+sd].head-PB["lowerarm_"+sd].head).normalized(); d=fore-ax*fore.dot(ax)
            for other in((0,0,-1),(0,-1,0)):                   # the weapon goes on from the arm: then the knuckles go down
                if d.length<.45: d=d+(V(other)-ax*V(other).dot(ax))*(.45-d.length)*2
            d=d.normalized()*math.sqrt(1-c*c)+ax*c; q["dir_"+sd]=tuple(d); want[sd]=(d,ax)
        p.pose(1,**q)
    for sd,(d,ax) in want.items():
        ac=PB["index_01_"+sd].head-PB["pinky_01_"+sd].head
        if exact: ac=V(fist(sd).to_3x3().col[2]); ax=(ax-d*ax.dot(d)).normalized()
        ac=(ac-d*ac.dot(d)).normalized(); q["roll_"+sd]=math.degrees(math.atan2(d.dot(ac.cross(ax)),ac.dot(ax)))
    p.pose(1,**q); up()
    for _i in range(4 if two else 0):               # what has to be on the shaft is the fist, not the wrist, and the shaft does not point quite where it was told
        to=fist("r").translation+fist("r").to_3x3()@V((0,0,1))*(-.17 if two==1 else gap)*k; q["hand_l"]=tuple(V(q["hand_l"])+to-fist("l").translation); p.pose(1,**q); up()
# ---------- blows: 8 drawings, contact on the fifth. Each differs from the others in the path of the point over the ground and in how low the body is.
def K(hand,off,blade,hips,lean,chest,hipturn,fl,fr,side=0,fy=(0,0)):
    """One key pose. chest and hipturn: which way shoulders and hips face, minus to the right; fy: which way the toes of the left and right foot point."""
    return dict(hand=hand,off=off,blade=blade,hips=hips,lean=lean,chest=chest,hipturn=hipturn,fl=fl,fr=fr,side=side,fy=fy,tilt=0)
A1,B1=(.17,-.30,0),(-.20,.30,0); A2,B2=(.18,-.52,0),(-.17,.40,0)
BLOWS=dict(
 weapon_swing=[                                                  # the right cut: a level arc from behind the right shoulder, across, to behind the left
    K((-.46,-.06,1.28),(.22,-.36,1.18),(-.50,.40,.70),(0,.04,-.12),3,-40,-12,A1,B1,-3,(0,-35)),
    K((-.56,.12,1.38),(.16,-.46,1.24),(-.55,.80,.15),(-.02,.07,-.13),-2,-58,-20,A1,B1,-6,(-5,-48)),
    K((-.58,-.36,1.28),(.30,-.34,1.18),(-.95,-.30,.05),(0,-.08,-.16),7,-30,6,(.18,-.48,.04),(-.17,.36,0),0,(8,-35)),
    K((-.10,-.82,1.20),(.40,.00,1.08),(.12,-.99,0),(0,-.20,-.19),12,12,20,A2,B2,4,(15,-20)),
    K((.28,-.74,1.18),(.40,.20,1.04),(.93,-.36,-.02),(.02,-.22,-.20),14,40,28,A2,B2,6,(20,-5)),
    K((.42,-.28,1.14),(.30,.32,1.02),(.80,.58,-.05),(.02,-.21,-.19),13,58,32,A2,B2,6,(22,0)),
    K((.40,-.18,1.12),(.26,.30,1.02),(.52,.84,0),(.02,-.18,-.17),11,54,28,A2,B2,5,(22,0))],
 back_cut=[                                                      # the backhand: coiled where the right cut ends, and the right foot comes through
    K((.22,-.36,1.22),(.34,.04,1.02),(.85,-.05,.35),(0,-.02,-.12),7,28,12,(.17,-.32,0),(-.18,.28,0),3,(10,-20)),
    K((.38,-.14,1.32),(.36,.18,1.02),(.70,.70,.12),(.02,.02,-.15),6,58,28,(.17,-.30,0),(-.17,.20,0),5,(20,0)),
    K((.28,-.52,1.28),(.40,.08,1.04),(.97,-.24,.05),(0,-.10,-.14),9,26,2,(.18,-.10,0),(-.14,-.14,.10),0,(25,-5)),
    K((-.12,-.86,1.20),(.38,.24,1.06),(-.15,-.99,0),(0,-.20,-.20),12,-6,-14,(.19,.34,0),(-.15,-.50,0),-3,(35,-5)),
    K((-.48,-.50,1.24),(.38,.16,1.06),(-.92,-.38,.02),(-.02,-.22,-.20),11,-34,-26,(.19,.34,0),(-.15,-.50,0),-6,(30,-10)),
    K((-.64,-.10,1.28),(.30,-.24,1.10),(-.84,.53,.10),(-.02,-.20,-.19),8,-52,-32,(.19,.34,0),(-.15,-.50,0),-6,(25,-15)),
    K((-.62,.02,1.22),(.28,-.28,1.10),(-.60,.80,.05),(-.02,-.18,-.17),8,-50,-28,(.19,.34,0),(-.15,-.50,0),-5,(25,-15))],
 low_cut=[                                                       # at the knee, and the body goes down with it
    K((-.46,-.06,.98),(.22,-.38,1.08),(-.60,.45,.20),(0,.02,-.22),14,-36,-10,(.19,-.32,0),(-.21,.31,0),-3,(0,-35)),
    K((-.52,.10,.82),(.24,-.44,1.04),(-.60,.74,-.22),(0,.05,-.29),20,-52,-18,(.20,-.34,0),(-.23,.33,0),-7,(0,-48)),
    K((-.54,-.34,.68),(.34,-.28,1.00),(-.93,-.28,-.24),(0,-.10,-.34),28,-24,6,(.20,-.52,.04),(-.21,.38,0),-2,(8,-35)),
    K((-.10,-.82,.60),(.46,.06,.98),(.20,-.94,-.28),(0,-.22,-.37),34,12,16,(.21,-.56,0),(-.20,.42,0),3,(15,-20)),
    K((.22,-.60,.60),(.44,.24,.98),(.92,-.34,-.20),(.02,-.23,-.37),33,36,22,(.21,-.56,0),(-.20,.42,0),6,(20,-5)),
    K((.38,-.32,.66),(.36,.30,.96),(.84,.53,-.12),(.02,-.21,-.34),29,50,28,(.21,-.56,0),(-.20,.42,0),6,(22,0)),
    K((.38,-.24,.70),(.34,.28,.96),(.66,.75,-.06),(.02,-.19,-.31),26,48,26,(.21,-.56,0),(-.20,.42,0),5,(22,0))],
 stab=[                                                          # side-on and long: drawn back with the other hand pointing, then the whole body behind it
    K((-.32,.04,1.14),(.18,-.52,1.22),(.04,-1,.04),(0,.05,-.14),4,-38,-12,(.17,-.30,0),(-.19,.30,0),-3,(0,-35)),
    K((-.34,.22,1.16),(.12,-.60,1.28),(.03,-1,.03),(-.02,.11,-.18),2,-56,-22,(.17,-.30,0),(-.19,.30,0),-5,(0,-48)),
    K((-.24,-.34,1.22),(.28,-.28,1.16),(.02,-1,.03),(0,-.14,-.17),11,-4,14,(.17,-.24,0),(-.15,-.24,.09),0,(25,-15)),
    K((-.08,-1.20,1.26),(.34,.40,1.14),(0,-1,0),(0,-.36,-.26),20,66,42,(.17,.38,0),(-.10,-.74,0),5,(60,0)),
    K((-.08,-1.25,1.25),(.34,.42,1.12),(0,-1,0),(0,-.38,-.27),22,68,44,(.17,.38,0),(-.10,-.74,0),5,(60,0)),
    K((-.08,-1.21,1.25),(.34,.40,1.10),(0,-1,0),(0,-.37,-.26),21,66,42,(.17,.38,0),(-.10,-.74,0),5,(60,0)),
    K((-.16,-.84,1.20),(.32,.24,1.10),(.02,-1,.02),(0,-.28,-.22),15,42,30,(.17,.38,0),(-.10,-.74,0),3,(55,0))],
 chop=[                                                          # the short line: up behind the head, straight down in front, nothing turns
    K((-.14,-.02,1.66),(0,0,0),(.02,.40,.92),(0,.04,-.06),-5,-8,-3,(.17,-.32,0),(-.17,.28,0)),
    K((-.14,.08,1.88),(0,0,0),(0,.82,.35),(0,.08,-.02),-14,-7,-4,(.17,-.32,0),(-.17,.28,0)),
    K((-.12,-.38,1.82),(0,0,0),(0,-.15,.99),(0,-.08,-.07),6,0,2,(.17,-.48,.05),(-.17,.38,0)),
    K((-.08,-.82,1.08),(0,0,0),(0,-.99,-.12),(0,-.22,-.22),30,6,3,(.17,-.50,0),(-.17,.40,0)),
    K((-.06,-.62,.76),(0,0,0),(0,-.80,-.60),(0,-.23,-.29),41,6,3,(.17,-.50,0),(-.17,.40,0)),
    K((-.06,-.56,.68),(0,0,0),(0,-.70,-.71),(0,-.21,-.29),42,6,3,(.17,-.50,0),(-.17,.40,0)),
    K((-.08,-.56,.76),(0,0,0),(0,-.80,-.56),(0,-.18,-.25),35,5,2,(.17,-.50,0),(-.17,.40,0))],
 pole_sweep=[                                                    # both hands, the point goes round a half circle at the waist
    K((.02,-.06,1.08),(0,0,0),(-.80,-.45,.12),(0,.02,-.16),8,-42,-14,(.22,-.32,0),(-.24,.34,0),-3,(0,-35)),
    K((.12,-.08,1.08),(0,0,0),(-.94,.34,0),(-.02,.05,-.19),9,-64,-24,(.22,-.32,0),(-.24,.34,0),-6,(-5,-48)),
    K((-.04,-.12,1.02),(0,0,0),(-.82,-.57,0),(0,-.08,-.22),13,-32,2,(.23,-.46,.03),(-.23,.37,0),-2,(8,-35)),
    K((-.20,-.18,1.02),(0,0,0),(0,-1,-.03),(0,-.20,-.24),17,0,16,(.23,-.48,0),(-.23,.39,0),3,(15,-20)),
    K((-.34,-.32,1.02),(0,0,0),(.76,-.65,0),(.02,-.20,-.24),17,26,26,(.23,-.48,0),(-.23,.39,0),5,(20,-5)),
    K((-.30,-.28,1.02),(0,0,0),(.97,.24,0),(.02,-.18,-.23),15,46,30,(.23,-.48,0),(-.23,.39,0),6,(22,0)),
    K((-.26,-.20,1.02),(0,0,0),(.80,.60,0),(.02,-.16,-.21),14,52,28,(.23,-.48,0),(-.23,.39,0),5,(22,0))],
 pole_high=[                                                     # both hands, drawn back by the ear and driven in at the face
    K((-.26,.08,1.36),(0,0,0),(.10,-1,.05),(0,.05,-.13),2,-44,-12,(.17,-.40,0),(-.20,.30,0),-2,(0,-35)),
    K((-.30,.22,1.56),(0,0,0),(.09,-1,.04),(-.02,.11,-.15),-3,-58,-20,(.17,-.40,0),(-.20,.30,0),-4,(0,-45)),
    K((-.26,-.10,1.60),(0,0,0),(.07,-1,.06),(0,-.10,-.14),7,-32,4,(.17,-.56,.05),(-.20,.32,0),0,(5,-35)),
    K((-.17,-.50,1.62),(0,0,0),(.04,-1,.07),(0,-.28,-.20),17,-12,16,(.17,-.72,0),(-.20,.36,0),3,(5,-25)),
    K((-.16,-.54,1.62),(0,0,0),(.04,-1,.06),(0,-.30,-.21),19,-10,18,(.17,-.72,0),(-.20,.36,0),3,(5,-25)),
    K((-.17,-.50,1.60),(0,0,0),(.04,-1,.05),(0,-.28,-.20),18,-12,16,(.17,-.72,0),(-.20,.36,0),3,(5,-25)),
    K((-.22,-.30,1.52),(0,0,0),(.06,-1,.04),(0,-.24,-.17),11,-26,6,(.17,-.72,0),(-.20,.36,0),0,(5,-30))])
HANDS_OF=dict(chop=1,pole_sweep=2,pole_high=2); GAPS=dict(pole_sweep=.34,pole_high=.34)
def mixed(a,b,t): return tuple(mixed(u,v,t) for u,v in zip(a,b)) if isinstance(a,(tuple,list)) else a+(b-a)*t
STEPS=("weapon_swing","low_cut","chop","pole_sweep","pole_high")          # the left foot steps in once; the right one stays where it stood in the stance
def toes(sd,at,yaw,back=False):
    """From the ankle to the ball of a foot turned this far, over the ground; back: from the ball to the ankle."""
    v=(p.rest["ball_"+sd].translation-p.rest["foot_"+sd].translation)/k; v.rotate(Q((0,0,1),R(yaw))); q=-1 if back else 1
    return (at[0]+q*v.x,at[1]+q*v.y)
def footing(st,i,m,y):
    """The ball of a standing foot does not move: the heel turns round it. The front foot travels only while it is off the floor."""
    r,x=moment("ready_pole" if HANDS_OF.get(st,0)==2 else "ready",0); h=x.get("hipturn",0); g=BLOWS[st][3]
    near=min(1,max(0,i/2)); yaw=h+(y["fy"][1]-h)*near                       # out of the stance as the blow is drawn back
    u=min(1,max(0,(i-2.2)/1.6)); w=min(1,max(0,(u-.2)/.6)); w=w*w*(3-2*w); turned=h+(g["fy"][0]-h)*w
    ball=mixed(toes("l",r[6],h),toes("l",g["fl"],g["fy"][0]),w); front=(*toes("l",ball,turned,True),.095*min(1,1.5*math.sin(math.pi*u)))
    rear=(*toes("r",toes("r",r[7],h),yaw,True),.016 if st=="pole_high" else 0)      # there the shin lies so flat that the heel would dip
    return (*m[:6],front,rear),{**y,"fy":(turned,yaw)}
def blow(st,i):
    m,y=between(st,i)
    return footing(st,i,m,y) if st in STEPS else (m,y)
def between(st,i):
    """i may lie between two drawings: the hands and feet are put there anew, or the joints would swing a foot through the floor."""
    j=int(i+1e-6)
    if i-j<1e-6: return drawn(st,j)
    (a,x),(b,y)=drawn(st,j),drawn(st,j+1); t=i-j
    return mixed(a,b,t),{n:mixed(x[n],y[n],t) if n in("side","tilt","hipturn","head","fy","gap") else x[n] for n in x}
def drawn(st,i):
    two=HANDS_OF.get(st,0)
    if i: q=BLOWS[st][i-1]
    else:                                                       # the first drawing is nearly the stance it starts from
        m,x=moment("ready_pole" if two==2 else "ready",0); g=BLOWS[st][0]
        r=dict(hand=m[0],off=m[1],blade=m[2],hips=m[3],lean=m[4],chest=m[5]+x.get("hipturn",0),hipturn=x.get("hipturn",0),fl=m[6],fr=m[7],side=x.get("side",0),tilt=x.get("tilt",0),fy=(0,0))
        q={n:mixed(r[n],g[n],.3) for n in r}
    y=dict(rot=0,shift=(0,0),exact=True,two=two,head=(0,-q["hipturn"],0),side=q["side"],tilt=q["tilt"],hipturn=q["hipturn"],fy=q["fy"])
    if two==2: y["gap"]=GAPS[st]
    hand=q["hand"]
    if (GOB or BRUTE) and st=="low_cut": hand=(hand[0],hand[1],hand[2]+(.30 if GOB else .22))          # a man's knee, whether they are low already or much taller
    if (GOB or BRUTE) and st=="low_cut": q={**q,"hips":(q["hips"][0],q["hips"][1],q["hips"][2]*.75)}
    return (hand,q["off"],q["blade"],q["hips"],q["lean"],q["chest"]-q["hipturn"],q["fl"],q["fr"]),y
BOW=[((.14,-.44,1.18),(.02,-.34,1.16)),((.08,-.62,1.38),(-.02,-.42,1.38)),((.05,-.68,1.44),(-.07,-.28,1.46)),((.04,-.70,1.46),(-.11,-.13,1.48)),((.04,-.70,1.46),(-.12,-.09,1.48)),((.04,-.70,1.45),(-.27,.10,1.46)),((.09,-.56,1.30),(-.24,-.08,1.24)),((.13,-.46,1.20),(-.08,-.26,1.16))]
FALLS=("death_front","death_side_l","death_side_r","death_knees"); LIKE=dict({f:"death" for f in FALLS},back_cut="weapon_swing",low_cut="weapon_swing",pole_sweep="weapon_swing",pole_high="weapon_swing",sit="idle",kneel="idle",ride="idle",ride_stab="attack",ready_pole="ready",ready_bow="ready",ready_open="ready",idle_pole="idle",stab="attack",shoot_cross="shoot"); TB=moves.TABLE["states"]
STATES=[s for s,_ in moves.STATES]+list(LIKE); row=lambda st:TB[LIKE.get(st,st)]
def moment(st,i):
    """hand, other hand, blade, hips, lean, turn, left foot, right foot; and what else"""
    if st in BLOWS: return blow(st,i)
    n=len(row(st)["drawings"]); f=row(st)["drawings"][i]; t=2*math.pi*i/n; c,s=math.cos(t),math.sin(t); x=dict(rot=0,shift=(0,0),two=False)
    A,B=(.17,-.30,0),(-.17,.26,0)
    if HERO:
        # Heroes stand like people who were taught: one leg carries, hips and shoulders go against each other, elbows away from the ribs, and the weapon is a slant.
        b_=.010*s; A_,B_=(.15,-.40,0),(-.18,.27,0); x.update(el=(.95,.20,-.35),nod=.75)
        if st=="ready": x.update(tilt=4,side=-7,hipturn=9,open_=.6,blade_l=(.15,.05,1)); return ((-.33,-.27,.98+b_),(.33,-.33,1.15+b_),(.34,-.66,.67),(.015,-.03,-.13+b_),6,-31,A_,B_),x
        if st=="ready_pole": x.update(two=2,gap=.46,tilt=4,side=-6,hipturn=10); return ((-.25,.02,.99+b_),(0,0,0),(.24,-.92,.30),(.01,-.03,-.13+b_),7,-40,(.17,-.44,0),(-.20,.30,0)),x
        if st=="ready_bow": x.update(tilt=3,side=-4,hipturn=8,blade_l=(-.45,-.25,.86)); return ((-.16,-.22,1.02+b_),(.20,-.43,1.10+b_),(.1,-.55,.8),(.01,-.02,-.11+b_),5,-32,A_,B_),x
        if st=="ready_open": x.update(tilt=-4,side=7,hipturn=7,open_=.08,blade_l=(.30,.42,.86)); return ((-.27,-.16,1.10+b_),(.22,-.50,1.27+b_),(.20,-.62,.76),(-.03,.05,-.11+b_),3,-27,(.09,-.33,.015),(-.14,.16,0)),x      # the weight behind, the front foot light
        if st in("idle","idle_pole"):
            x.update(tilt=-6,side=10,hipturn=-6); b_=.006*s; at=((.07,.03,0),(-.17,-.11,0))
            if st=="idle": x["blade_l"]=(-.2,-.55,-.8); return ((-.34,-.07,.86+b_),(.32,.03,.85+b_),(-.16,-.42,-.90),(.038,.01,-.012+.004*s),0,5,*at),x
            return ((-.34,-.24,1.16+b_),(.32,.03,.85+b_),(.06,-.06,1),(.038,.01,-.012+.004*s),0,5,*at),x
        x.pop("el"); x.pop("nod")
        if st=="attack": x["gap"]=.28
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
def stand(st,i):
    if st in FALLS: return fall(st,i)
    m,x=moment(st,i); strike(*m,**x); return x
# ---------- falls. The body is posed as if upright and the whole figure is tipped over; then it is set down so that its lowest point touches the floor.
def F(hips,lean,side,turn,head,hr,hl,fr,fl,rx=0,ry=0,at=(0,0),toe=0,knee=(0,-1,.1)): return dict(hips=hips,lean=lean,side=side,turn=turn,head=head,hr=hr,hl=hl,fr=fr,fl=fl,rx=rx,ry=ry,at=at,toe=toe,knee=knee)
# drawing (a tenth of a second) -> pose. They land on the fifth and lie still from the eighth.
TOPPLE=dict(
 death_front=[(0,F((0,0,-.08),8,0,0,(8,0,0),(-.30,-.20,.98),(.30,-.24,1.06),(-.18,.22,0),(.16,-.24,0),rx=2)),
    (2,F((0,-.06,-.22),20,4,8,(22,0,0),(-.34,-.34,1.02),(.36,-.30,1.00),(-.17,.20,0),(.16,-.18,0),rx=24,at=(0,.16))),
    (4,F((0,0,-.02),-6,0,0,(-22,20,0),(-.36,-.12,1.66),(.38,-.12,1.46),(-.20,.06,.14),(.20,.00,.12),rx=88,at=(0,.80),toe=1)),
    (5,F((0,0,-.01),-9,0,0,(-26,45,0),(-.40,-.02,1.78),(.40,-.06,1.40),(-.22,.04,.13),(.22,.00,.10),rx=91,at=(0,.82),toe=1)),
    (7,F((0,0,0),-3,0,0,(-6,70,0),(-.42,-.05,1.74),(.40,-.05,1.18),(-.24,.03,.10),(.24,.00,.09),rx=90,at=(0,.84),toe=1))],
 death_side_r=[(0,F((0,0,-.08),6,-4,-6,(6,0,-4),(-.32,-.18,1.00),(.30,-.22,1.08),(-.18,.14,0),(.17,-.16,0),ry=-3)),
    (2,F((-.08,0,-.20),14,-18,-12,(10,0,-14),(-.44,-.22,1.06),(.20,-.34,1.20),(-.18,.08,0),(.14,-.14,.06),ry=-28,at=(.14,0))),
    (4,F((0,0,-.02),10,6,-6,(8,0,12),(-.24,-.50,1.38),(-.02,-.42,1.16),(-.17,.05,.10),(-.02,-.36,.34),ry=-87,at=(.78,0),toe=1)),
    (5,F((0,0,-.01),14,8,-8,(14,0,16),(-.24,-.55,1.48),(-.06,-.44,1.06),(-.17,.08,.09),(-.04,-.42,.38),ry=-91,at=(.80,0),toe=1)),
    (7,F((0,0,0),12,7,-6,(12,0,14),(-.25,-.54,1.44),(-.17,-.40,1.04),(-.17,.07,.09),(-.08,-.40,.38),ry=-90,at=(.82,0),toe=1))],
 death_side_l=[(0,F((0,0,-.08),4,4,6,(6,0,4),(-.28,-.24,1.02),(.34,-.16,1.02),(-.18,.14,0),(.17,-.16,0),ry=3)),
    (2,F((.08,.02,-.18),-4,18,16,(-6,0,14),(-.24,-.34,1.32),(.46,-.14,1.14),(-.14,-.08,.08),(.18,.08,0),ry=28,at=(-.14,0))),
    (4,F((0,0,-.02),-8,-6,10,(-10,0,-12),(.02,-.34,1.24),(.24,-.46,1.52),(-.04,-.16,.26),(.17,.14,.10),ry=87,at=(-.78,0),toe=1)),
    (5,F((0,0,-.01),-10,-8,14,(-14,0,-18),(.10,-.28,1.12),(.24,-.40,1.70),(-.02,-.22,.28),(.17,.20,.10),ry=91,at=(-.80,0),toe=1)),
    (7,F((0,0,0),-8,-7,12,(-10,0,-14),(.14,-.28,1.10),(.24,-.34,1.72),(-.06,-.22,.24),(.17,.19,.09),ry=90,at=(-.82,0),toe=1))],
 death_knees=[(0,F((0,0,-.14),10,0,0,(14,0,0),(-.28,-.18,.96),(.28,-.20,.98),(-.16,.14,0),(.16,-.06,0))),
    (2,F((0,.06,-.50),6,-3,0,(26,0,-6),(-.28,-.12,.54),(.28,-.14,.56),(-.16,.42,.07),(.16,.36,.07),toe=1,knee=(0,-1,0))),
    (4,F((0,.02,-.48),24,14,14,(28,10,12),(-.10,-.30,.62),(.34,-.20,.52),(-.16,.42,.07),(.16,.36,.07),ry=42,at=(-.22,0),toe=1,knee=(0,-1,0))),
    (5,F((0,.02,-.30),30,6,14,(24,0,6),(-.02,-.46,.98),(.24,-.50,1.28),(-.14,.22,.16),(.16,.14,.12),ry=88,at=(-.62,0),toe=1,knee=(0,-1,0))),
    (7,F((0,.02,-.28),34,5,12,(22,0,-10),(-.04,-.44,.96),(.22,-.46,1.30),(-.14,.22,.16),(.16,.12,.12),ry=90,at=(-.66,0),toe=1,knee=(0,-1,0)))])
def mixf(a,b,t): return tuple(mixf(x,y,t) for x,y in zip(a,b)) if isinstance(a,tuple) else a+(b-a)*t
def fall(st,i):
    ks=TOPPLE[st]; j=min(i,ks[-1][0]); a=max((q for q in ks if q[0]<=j),key=lambda q:q[0]); b=min((q for q in ks if q[0]>=j),key=lambda q:q[0]); t=0 if a[0]==b[0] else (j-a[0])/(b[0]-a[0])
    q={n:mixf(a[1][n],b[1][n],t) for n in a[1]}; upright=max(0,1-j/4)                 # whoever crouches stops doing so on the way down
    crouch=V((0,.10,-.19) if GOB else (0,.02,-.03) if BRUTE else (0,0,0))*upright; reach=V((0,-.16,-.24) if GOB else (0,-.05,-.03) if BRUTE else (0,0,0))*upright
    feet={}
    for sd in "lr":
        at=q["f"+sd]; d=p.rest["ball_"+sd].translation-p.rest["foot_"+sd].translation
        if q["toe"]: d=d.lerp(V((0,.25*q["toe"],-1)).normalized()*d.length,q["toe"])      # toes stretched: lying, they would hold the body off the floor
        feet["foot_"+sd]=(at[0]*k,at[1]*k,Z+at[2]*k,tuple(d))
    args=dict(hips=s3(V(q["hips"])+crouch),lean=q["lean"]+LEAN*upright,side=q["side"],turn=q["turn"],head=(q["head"][0]+HD*upright,q["head"][1],q["head"][2]),hand_r=s3(V(q["hr"])+reach),hand_l=s3(V(q["hl"])+reach),
        el_l=(.9,.3,-.2),el_r=(-.9,.3,-.2),knee=q["knee"],grip_r=.75,grip_l=.35,**feet)
    p.pose(1,**args); tip=Euler((R(q["rx"]),R(q["ry"]),0)).to_matrix()
    if j>=3:                                                     # what is in the hand comes to lie along the floor
        n=tip.inverted()@V((0,0,1)); up()
        for sd in "rl":
            d=(PB["middle_01_"+sd].head-PB["hand_"+sd].head).normalized(); ac=PB["index_01_"+sd].head-PB["pinky_01_"+sd].head; ac=(ac-d*ac.dot(d)).normalized(); want=n.cross(d)
            if want.length<.2: continue
            want.normalize(); want=-want if want.dot(ac)<0 else want; args["roll_"+sd]=math.degrees(math.atan2(d.dot(ac.cross(want)),ac.dot(want)))
        p.pose(1,**args)
        start=args["head"]
        for _ in range(8):                                       # a big head bends out of the way, or the body would rest on it in the air
            low=lowest(tip,True)
            if low>=lowest(tip,False)-.01: break
            tries=[]
            for a_,d_ in((0,12),(0,-12),(1,18),(1,-18),(2,12),(2,-12)):
                h=list(args["head"]); h[a_]+=d_
                if abs(h[a_]-start[a_])>55: continue
                p.pose(1,**{**args,"head":tuple(h)}); tries.append((lowest(tip,True),tuple(h)))
            best=max(tries,default=(low,args["head"]))
            if best[0]<=low+.002: break
            args["head"]=best[1]
        p.pose(1,**args)
    return dict(rot=q["rx"],roll=q["ry"],shift=(0,0),at=(q["at"][0]*k,q["at"][1]*k,-lowest(tip)))
stand("ready",0); REL={"r":p.rest["hand_r"]@PB["hand_r"].matrix.inverted()@fist("r")}
A0=PB["lowerarm_l"].matrix.copy(); H0=PB["hand_l"].head.copy(); FACE=V((.30,-.95,.05)).normalized(); sx=V((0,0,1)).cross(FACE).normalized(); sz=FACE.cross(sx); SH=M(((sx.x,FACE.x,sz.x,H0.x+FACE.x*.075*k),(sx.y,FACE.y,sz.y,H0.y+FACE.y*.075*k),(sx.z,FACE.z,sz.z,H0.z-.02*k),(0,0,0,1))); REL["s"]=p.rest["lowerarm_l"]@A0.inverted()@SH
stand("ready_bow",0); REL["l"]=p.rest["hand_l"]@PB["hand_l"].matrix.inverted()@fist("l")
# ---------- weapons: the fist is at the origin, the business end up (+z), the edge toward +x
def slab(o,th,m):
    n=len(o); return mesh("bl",[(x,-th/2,z) for x,z in o]+[(x,th/2,z) for x,z in o],[tuple(range(n))[::-1],tuple(range(n,2*n))]+[(i,(i+1)%n,n+(i+1)%n,n+i) for i in range(n)],m,False)
WIDE=1.45 if HERO else 1.15
def blade(o,m=None):
    """A blade with a ridge: thin at the edges, thick in the middle."""
    o=[(x*WIDE,z) for x,z in o]; cz=[z for _,z in o]; mid=[(0,z) for z in(min(cz),max(cz))]; return slab(o,.016,m or paint("steel",STEEL))
rod=lambda a,b,r,m,n=7,at=(0,0),r2=None:lathe([(.001,a),(r,a),(r2 or r,b),(.001,b)],m,n,(at[0],at[1],0))
def tube(pts,r,m,n=6,r1=None): return [along(V(a),V(b),((0,r+((r1 or r)-r)*i/max(1,len(pts)-1)),(1,r+((r1 or r)-r)*(i+1)/max(1,len(pts)-1))),m,n) for i,(a,b) in enumerate(zip(pts,pts[1:]))]
ST,LE,GO,GL,AC,UN=[paint(q) for q in("steel","lea","gold","glow","accent","under")]; ST=paint("steel",PLAIN)
def grip(a=-.14,b=.09,g=None,pommel=True):
    rod(a,b,.021,LE)
    if pommel: ball((0,0,a-.02),.030,GO,8)
    if g: box((g*1.15,.046,.044),GO,(0,0,b))
def sword(L=1.02): blade([(-.040,.10),(.040,.10),(.034,L*.86),(0,L),(-.034,L*.86)]); box((.012,.024,L*.55),paint("steel",PLAIN,1),(0,0,.12+L*.275)); grip(g=.26)
def stub(): blade([(-.040,.10),(.040,.10),(.038,.30),(.012,.26),(-.004,.36),(-.038,.24)]); grip(g=.26)
def sabre(L=.80): blade([(-.022,.08),(.026,.08),(.050,.40),(.030,L*.92),(-.030,L+.04),(-.006,L*.75),(.006,.40)]); grip(g=.15); tube([(.06,0,.08),(.085,0,0),(.03,0,-.13)],.010,GO,5)
def knife(): blade([(-.020,.06),(.026,.06),(.030,.26),(-.010,.42),(-.020,.30)]); grip(-.10,.06,.10)
def greatsword(L=1.34): blade([(-.060,.14),(.060,.14),(.054,L*.86),(0,L),(-.054,L*.86)]); box((.018,.026,L*.58),paint("steel",PLAIN,1),(0,0,.16+L*.29)); grip(-.32,.13,.36); box((.10,.030,.06),AC,(0,0,.18))
def cleaver(s=1.0): slab([(-.025*s,.08*s),(.03*s,.08*s),(.10*s,.20*s),(.14*s,.42*s),(.12*s,.50*s),(.16*s,.58*s),(.05*s,.70*s),(-.035*s,.64*s)],.022*s,ST); rod(-.14*s,.09*s,.022*s,LE)
def pole(a,b,r=.023): rod(a,b,r,LE,8)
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
    if st.startswith("death") or st in("panicked","hit"): return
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
# ---------- the floor: the trunk, limbs and head of somebody in plain clothes, posed by hand here because the meshes are hidden while posing
import numpy as np
LOOSE=("skirt","cape","scarf","hair_","sleeve"); SOLID=[next((n for n in("body_leather","body_goblin","body_hob","body_chief") if n in PARTS),None),"face"]+sorted(n for n in PARTS if n in("head_goblin","head_hob","head_chief"))
PTS=[]; WTS={}
for nm in SOLID:
    for v,w in zip(*(PARTS[nm][0],PARTS[nm][2])) if nm in PARTS else []:
        if any(b.startswith(LOOSE) for b in w) or not w: continue
        top=sorted(w.items(),key=lambda q:-q[1])[:4]; s=sum(q[1] for q in top)
        for b,x in top: WTS.setdefault(b,[]).append((len(PTS),x/s))
        PTS.append((*v,1.0))
PTS=np.array(PTS); WTS={b:(np.array([i for i,_ in l]),np.array([x for _,x in l])) for b,l in WTS.items()}
ISHEAD=np.zeros(len(PTS),bool)
if "head" in WTS: ISHEAD[WTS["head"][0][WTS["head"][1]>.5]]=True
def lowest(tip,head=None):
    """The height of the lowest corner of the body, with the figure tipped over this far."""
    up(); z=np.zeros(len(PTS))
    for b,(i,x) in WTS.items():
        m=tip.to_4x4()@PB[b].matrix@(M.Scale(HEADS,4) if b=="head" else M())@arm.data.bones[b].matrix_local.inverted()      # heads are made bigger in the end
        z[i]+=x*(PTS[i]@np.array(m[2]))
    return float((z if head is None else z[ISHEAD if head else ~ISHEAD]).min())
# ---------- every movement on one line of time
for o in made: o.hide_viewport=True
at_f=1; spans={}; keyed=[]; prev={}
for st in STATES:
    r=row(st); n=len(r["drawings"]); ks=list(range(n))+([0] if r.get("loop") else []); st0=at_f; ps=[]
    if st in BLOWS: ks=[f*r["fps"]/FPS for f in range(int((n-1)*FPS/r["fps"])+1)]+[n-1]          # every frame of the file
    if CHIEF and st.startswith("pole") or LORD and (st in("shoot","ready_bow","sit","kneel","shoot_cross","idle_pole") or st.startswith("ride")) or st in("shoot","ready_bow") and not(HERO or GOB) or st.startswith("ride") and not GOB or st in("sit","kneel","ready_open") and not HERO: continue
    for j,i in enumerate(ks):
        x=stand(st,i); carry(st)
        if st=="death":                                      # thrown on their back as before, but no longer through the floor
            tip=Euler((R(x["rot"]),0,0)).to_matrix(); x["at"]=(0,-x["shift"][0]*k,max(x["shift"][1]*k+(.10 if abs(x["rot"])>70 else 0),-lowest(tip)))
        if "nock" in PB:
            PB["nock"].matrix_basis=M()
            if st=="shoot" and 1<=i<=4: a=fist("r").translation+fist("r").to_3x3()@V((.03*k,0,.02*k)); up(); d=fist("l").translation-a; m=d.to_track_quat("Y","Z").to_matrix().to_4x4(); m.translation=a; PB["nock"].matrix=m; up()
        ps.append((st0+(i if st in BLOWS else j)*FPS/r["fps"],{b.name:(b.rotation_quaternion.copy(),b.location.copy()) for b in PB if not b.name.startswith(LOOSE)},x))
    keyed.append((st,ps)); spans[st]=[(st0-1)/FPS,(n-1 if st in BLOWS else len(ks)-1)/r["fps"],bool(r.get("loop"))]; at_f=math.ceil(ps[-1][0])+4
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
        arm.rotation_euler=(R(x["rot"]),R(x.get("roll",0)),0); arm.location=x.get("at",(0,-x["shift"][0]*k,x["shift"][1]*k+(.10 if abs(x["rot"])>70 else 0))); arm.keyframe_insert("rotation_euler",frame=f); arm.keyframe_insert("location",frame=f)
S.frame_start=1; S.frame_end=at_f; S.render.fps=FPS
HANDS={}
for st,ps in keyed:
    if st in BLOWS or st in FALLS:
        f0=int(round(ps[0][0])); HANDS[st]=[]
        for f in range(f0,f0+int(spans[st][1]*FPS+1e-6)+1):
            S.frame_set(f); up(); m=arm.matrix_world; HANDS[st].append([list(m@PB["hand_"+sd].head) for sd in "rl"])
if os.environ.get("HANDS"): json.dump(HANDS,open(os.environ["HANDS"]+"/hands_"+KIND+".json","w"))
for o in made: o.hide_viewport=False
if KIND=="castellan":                                             # with both hands
    spans["weapon_swing"]=spans["stab"]=spans["chop"]; spans["ready"]=spans["ready_pole"]
arm.name=KIND; os.makedirs(OUT,exist_ok=True)
bpy.ops.export_scene.gltf(filepath=f"{OUT}/{KIND}.glb",export_format="GLB",export_yup=True,export_apply=False,export_animations=True,export_animation_mode="ACTIVE_ACTIONS",export_force_sampling=True,export_vertex_color="ACTIVE",export_all_vertex_colors=False,export_materials="EXPORT",export_morph=True,export_morph_normal=False,export_morph_animation=False,export_skins=True,export_def_bones=False,export_optimize_animation_size=True)
json.dump({"spans":spans,"tall":p.H,"parts":sorted(PARTS)},open(f"{OUT}/{KIND}.json","w")); print("DONE",KIND,at_f)
