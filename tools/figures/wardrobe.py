"""What people wear, by the names the game knows. Every one fills the whole body but the head. Run by cast.py after tailor.py."""
CHESTZ=nk.z-.20*k; HIPS=("pelvis",); hem_z=pz-.02*k
def base_legs(ramp="under",fold=.0050): return suit(LEGS,.005*k,ramp,fold=fold,relax=2,z=(JN("calf_l")[2]*.42,9),thick=0,fine_=.60)
CHIN=min(q[2] for q in HEADP if q[1]<HX[1]+.03*SC)
def bare_neck():
    """The top of the chest, and a neck that runs up inside the head."""
    shell(("spine_03","clavicle"),0,paint("skin"),"body",z=(nk.z-.13*k,nk.z+.012*k),fine_=.9,keep=lambda c:abs(c[0])<.13*k)
    lo=np.array([nk.x,nk.y-.004*k,nk.z-.030*k]); hi=np.array([0,HX[1]+.080*SC,CHIN+.072*SC]); R_=(.0600 if MAN else .0490)*k; seg=20; v=[];ws=[]
    for j in range(7):
        u=j/6; c=lerp(lo,hi,u); r=R_*(1.12-.20*math.sin(min(1,u*1.5)*math.pi/2)+(.16 if j==0 else 0)-.26*step_(.55,1,u))
        for i in range(seg): a=R(360*i/seg); cord=.05*(bump(a,.55,.22)+bump(a,2*math.pi-.55,.22))*math.sin(math.pi*min(1,u*1.2)); v.append(c+np.array([math.sin(a)*r*(1+cord),-math.cos(a)*r*(1.08+cord),0])); ws.append({"spine_03":max(0,.5-u*2),"neck_01":1-max(0,.5-u*2)-max(0,u*1.6-.6),"head":max(0,u*1.6-.6)})
    o=mesh("neck",v,[(j*seg+i,j*seg+(i+1)%seg,(j+1)*seg+(i+1)%seg,(j+1)*seg+i) for j in range(6) for i in range(seg)],paint("skin")); fix(o); o["fine"]=1.0
    for i,w in enumerate(ws):
        for b_,x in w.items():
            if x>.004: (o.vertex_groups.get(b_) or o.vertex_groups.new(name=b_)).add([i],x,"REPLACE")
    m=o.modifiers.new("arm","ARMATURE"); m.object=p.rig; o.parent=p.rig; return o
def palms(gloves=None): 
    limb=lambda x:x.startswith(("hand","index","middle","ring","pinky","thumb")); shell(limb,.0030*k if gloves else 0,paint(gloves or "skin"),"body",fine_=.42)
def glove(ramp="lea",flare=.016): palms(ramp); [tube_(JN("lowerarm_"+sd),JN("hand_"+sd),[.70,.82,.96],[.020+flare,.017,.010],ramp,"lowerarm_"+sd,14,ramp,None,.0036) for sd in "rl"]
def body_top(ramp,off=.013,fold=.0050,sleeves=True,z=(pz-.045*k,9),keep=None,**k_): return suit(TORSO+(("upperarm","lowerarm") if sleeves is True else ("upperarm",) if sleeves=="short" else ()),off*k,ramp,fold=fold,relax=3,z=z,keep=keep,fine_=.72,**k_)
def coat():
    body("coat"); PART[0]="body_coat"; bare_neck(); t=body_top("cloth",.015,.0055); base_legs(); boot(); glove(); T=layer(t)
    # the front: two borders from the collar to the belt, a row of buttons on each side, and a crossed strap
    for s in(1,-1): strap(T,[(s*13,nk.z-.035*k),(s*13,nk.z-.12*k),(s*15,CHESTZ),(s*13,pz+.10*k),(s*9,pz)],.020,"gold",.002*k,.0035); [stud(*surf(T,s*24,nk.z-(.13+.075*i)*k,.002*k),.0125) for i in range(4)]
    strap(T,[(0,nk.z-.05*k),(0,CHESTZ),(0,pz)],.044,"accent",.001*k,.004)
    collar("cloth",.062,.012,.016,"gold",58,"both"); collar("under",.046,.002,.004,None,0)
    o=strap(T,[(-62,nk.z-.075*k),(-40,nk.z-.13*k),(0,nk.z-.27*k),(35,pz+.13*k),(72,pz+.05*k),(110,pz+.07*k),(150,pz+.17*k),(188,nk.z-.23*k),(222,nk.z-.09*k)],.036,"lea",.005*k,.006,edge=None); buckle(T,-22,nk.z-.195*k,.034,.036,"gold","spine_03",.012)
    [lames(s,"steel",3,.078,"gold") for s in "rl"]; vambrace("steel",.20,.74,"gold"); knee("steel","gold",.054)
    drape("body_coat",1.02,"cloth",(-150,150),hem="gold",pleat=.9,out=.006,hemw=.035,cut=.05); PART[0]="body_coat"; girdle(T,pz+.012*k,.054); pouch(T,-62,pz-.050*k); pouch(T,70,pz-.045*k,.8)
def robe():
    body("robe"); PART[0]="body_robe"; bare_neck(); t=body_top("cloth",.017,.0060,"short"); suit(("lowerarm",),.006*k,"under",fold=.004,fine_=.6); base_legs("under",.004); boot(top=.52,straps=1); palms(); T=layer(t)
    for sd,_ in SIDES: e,h=JN("lowerarm_"+sd),JN("hand_"+sd); tube_(e,h,[-.12,.10,.35,.60,.82,1.0],[.017,.020,.026,.036,.048,.060],"cloth","lowerarm_"+sd,18,"gold",None,.0050,both=False); tube_(e,h,[.88,.99],[.055,.062],"accent","lowerarm_"+sd,18,"gold",None,.0035)
    [strap(T,[(s*30,nk.z-.02*k),(s*22,nk.z-.14*k),(s*13,CHESTZ-.05*k),(s*8,pz)],.034,"gold",.002*k,.005) for s in(1,-1)]; strap(T,[(0,nk.z-.05*k),(0,CHESTZ),(0,pz)],.085,"under",-.002*k,.004)
    for i in range(3): stud(*surf(T,0,nk.z-(.13+.07*i)*k,.004*k),.013,"glow" if i==0 else "gold")
    drape("body_robe",1.16,"under",(150,210),hem="gold",out=.000,pleat=.5,hemw=.05); drape("body_robe",1.30,"cloth",(-160,160),hem="gold",flare=1.22,pleat=1.1,out=.008,hemw=.075); PART[0]="body_robe"
    o=girdle(T,pz+.022*k,.085,"accent",None,tail=False,edge="gold"); stud(*surf(T,0,pz+.022*k,.010*k),.026,"gold","pelvis"); 
    q,n_=surf(T,18,pz+.0*k,.016*k); [band(np.array([q+np.array([.018*s*j/6+.01*s,0,-.040*j])*k+n_*k*(.003*j) for j in range(8)]),np.array([n_]*8),.034,.004,"accent",bone="pelvis") for s in(0,1.0)]
    collar("cloth",.060,.014,.020,"gold",70,"both"); collar("under",.046,.002,.004,None,0)
    v=[];n=20                                                                      # a hood let down over the shoulders
    for j in range(5):
        u=j/4
        for i in range(n+1): a=R(62+236*i/n); d=np.array([math.sin(a),-math.cos(a),0]); rr_=(.085+.115*math.sin(u*math.pi*.62)); v.append(np.array([nk.x,nk.y+.010*k,nk.z+(.030-.105*u+.012*math.sin(i*1.3)*u)*k])+d*rr_*np.array([1.12,1.0,0])*k)
    o=mesh("hoodrest",v,[(j*(n+1)+i,j*(n+1)+i+1,(j+1)*(n+1)+i+1,(j+1)*(n+1)+i) for j in range(4) for i in range(n)],paint("cloth",LINED)); fix(o); sewn(o,("spine_03","clavicle","neck")); 
def mail():
    body("mail"); PART[0]="body_mail"; bare_neck(); t=suit(TORSO+("upperarm",),.015*k,"steel",how=DIM,fold=.003,relax=3,fine_=.72); suit(("lowerarm",),.009*k,"cloth",fold=.0045,fine_=.6); base_legs(); boot(); glove(); T=layer(t)
    c=suit(("spine_01","spine_02","spine_03","clavicle","pelvis"),.024*k,"cloth",keep=lambda c:abs(c[0])<.128*k,relax=5,fold=.004,trim="gold",bead=.005,fine_=.8); T=layer(t,c)
    [tube_(JN("upperarm_"+sd),JN("lowerarm_"+sd),[.60,.72,.84],[.020,.024,.028],"steel","upperarm_"+sd,16,"steel",DIM,.006) for sd in "rl"]; vambrace("lea",.16,.80,"steel",straps="under"); knee("steel",None,.056); [lames(s,"steel",2,.080) for s in "rl"]
    drape("body_mail",.50,"steel",(-180,180),how=DIM,pleat=.45,rows=7); drape("body_mail",.80,"cloth",(146,214),hem="gold",out=.016,pleat=.7,hemw=.05); drape("body_mail",.80,"cloth",(-34,34),hem="gold",out=.016,pleat=.7,hemw=.05); PART[0]="body_mail"
    girdle(T,pz+.012*k,.056); pouch(T,64,pz-.045*k,.9); collar("steel",.060,.010,.010,None,0,"neck_01",how=DIM); collar("under",.075,.002,.004)
    stud(*surf(T,0,nk.z-.21*k,.004*k),.030); 
def plated():
    body("plate"); PART[0]="body_plate"; u=suit(TORSO+ARMS,.009*k,"under",fold=.003,fine_=.35); base_legs("under",.003); boot("steel",.30,0,straps=0,how=None); palms("steel"); a,b=harness_chest(); T=layer(u,a,*b)
    for sd,_ in SIDES: s,e=JN("upperarm_"+sd),JN("lowerarm_"+sd); tube_(s,e,[.34,.40,.60,.80,.86],[.018,.014,.014,.015,.019],"steel","upperarm_"+sd,16,"steel")
    [lames(s,"steel",4,.086,"gold") for s in "rl"]; elbow("steel","gold",.046); vambrace("steel",.14,.92,"gold",.020); cuisse("steel","steel"); knee("steel","gold",.060); greave("steel","gold")
    for t in(180-40,180+40,180-98,180+98): tasset("body_plate",t,.44 if abs(t-180)<60 else .36,"steel",46,trim="gold")
    tasset("body_plate",0,.26,"steel",70); drape("body_plate",.66,"accent",(148,212),hem="gold",out=.004,pleat=.6); PART[0]="body_plate"; girdle(T,pz+.012*k,.050,"lea","gold",out=.006,tail=False); collar("steel",.070,.016,.016,"gold",0,"neck_01"); collar("steel",.03,.030,.030,"gold",0,"both",-.042)
    [stud(*surf(T,x,nk.z-z*k,.003*k),.008) for x,z in((38,.09),(-38,.09),(52,.22),(-52,.22),(30,.285),(-30,.285))]
def yoke2(ramp,trim=None,low=.125,off=.024): return suit(("spine_03","clavicle","upperarm"),off*k,ramp,z=(nk.z-low*k,nk.z-.020*k),relax=8,trim=trim or ramp,bead=.005,keep=lambda c:abs(c[0])<.235*k,fine_=.9)
def tunic():
    body("tunic"); PART[0]="body_tunic"; bare_neck(); t=body_top("cloth",.016,.0060,"short"); suit(("lowerarm",),.009*k,"under",fold=.005,fine_=.6); base_legs(); boot(top=.58); palms(); y=yoke2("lea",None); T=layer(t,y)
    [tube_(JN("upperarm_"+sd),JN("lowerarm_"+sd),[.62,.74,.86],[.020,.024,.030],"cloth","upperarm_"+sd,16,"accent",None,.0055,both=False) for sd in "rl"]; vambrace("lea",.38,.92,"lea",.020)
    strap(T,[(0,nk.z-.045*k),(0,nk.z-.17*k)],.052,"under",.001*k,.003); [strap(T,[(-6 if i%2 else 6,nk.z-(.060+.026*i)*k),(6 if i%2 else -6,nk.z-(.078+.026*i)*k)],.007,"accent",.005*k,.003) for i in range(4)]
    strap(T,[(58,nk.z-.085*k),(36,nk.z-.14*k),(0,nk.z-.28*k),(-40,pz+.10*k),(-75,pz+.03*k),(-112,pz+.05*k),(-150,pz+.16*k),(-190,nk.z-.22*k),(-226,nk.z-.095*k)],.034,"lea",.004*k,.006)
    drape("body_tunic",.46,"cloth",(-180,180),hem="accent",pleat=1.0,rows=8,hemw=.055,back=False); PART[0]="body_tunic"; girdle(T,pz+.014*k,.050); pouch(T,-58,pz-.045*k); collar("under",.044,.004,.010,None,46)
def vest():
    body("vest"); PART[0]="body_vest"; bare_neck(); s_=body_top("under",.012,.0065,"short",keep=lambda c:not(c[1]<c0[1] and abs(c[0])<.050*k and c[2]>nk.z-.15*k)); shell(("lowerarm",),0,paint("skin"),"body",fine_=.7); base_legs("cloth",.0065); boot(); palms()
    [tube_(JN("lowerarm_"+sd),JN("hand_"+sd),[-.10,.02,.12,.20],[.018,.022,.020,.016],"under","lowerarm_"+sd,16,"under",None,.005) for sd in "rl"]
    v=suit(("spine_01","spine_02","spine_03","clavicle"),.024*k,"lea",keep=lambda c:(abs(c[0])>.052*k or c[1]>c0[1]) and abs(c[0])<.175*k,relax=6,trim="lea",bead=.005,fine_=.85); T=layer(s_,v)
    for i in range(5): z=nk.z-(.20+.055*i)*k; [stud(*surf(T,s*19,z,.002*k),.0085) for s in(1,-1)]; strap(T,[(-19,z),(19,z-.018*k)],.008,"accent",.005*k,.004); strap(T,[(19,z),(-19,z-.018*k)],.008,"accent",.006*k,.004)
    drape("body_vest",.20,"lea",(-140,140),back=False,pleat=.25,rows=5,out=.010); PART[0]="body_vest"; girdle(T,pz+.030*k,.085,"accent",None,tail=False); q,n_=surf(T,-40,pz+.02*k,.014*k); [band(np.array([q+np.array([-.010*s*j,0,-.034*j])*k+n_*k*.004*j for j in range(7)]),np.array([n_]*7),.040,.004,"accent",bone="pelvis") for s in(0,1)]; girdle(T,pz+.004*k,.034,"lea","gold",out=.009); [vambrace("lea",.72,.95,None,.008)]; collar("under",.050,.006,.022,None,84,"both")
def apron():
    body("apron"); PART[0]="body_apron"; bare_neck(); t=body_top("cloth",.014,.0060,"short"); shell(("lowerarm",),0,paint("skin"),"body",fine_=.7); base_legs("under"); boot(); [tube_(JN("lowerarm_"+sd),JN("hand_"+sd),[-.12,.02,.12,.22],[.018,.023,.021,.017],"cloth","lowerarm_"+sd,16,"cloth",None,.0055) for sd in "rl"]; glove("lea",.020)
    b=suit(("spine_01","spine_02","spine_03"),.024*k,"lea",keep=lambda c:c[1]<c0[1]-.02 and abs(c[0])<.120*k and c[2]<nk.z-.11*k,relax=8,trim="lea",bead=.005,fine_=.9); T=layer(t,b)
    for s in(1,-1): strap(T,[(s*26,nk.z-.125*k),(s*38,nk.z-.06*k)],.030,"lea",.003*k,.006); strap(T,[(180-s*30,nk.z-.05*k),(180+s*12,nk.z-.22*k),(180+s*38,pz+.05*k)],.030,"lea",.003*k,.006); stud(*surf(T,s*26,nk.z-.135*k,.004*k),.013)
    drape("body_apron",.92,"lea",(112,248),out=.012,pleat=.30,back=True,hem="lea",hemw=.03); PART[0]="body_apron"; girdle(T,pz+.010*k,.048,"lea","steel",out=.010); pouch(T,34,pz-.06*k,1.1,"under","gold"); collar("cloth",.045,.006,.014,None,60)
    o=lathe([(.006*k,-.15*k),(.006*k,.02*k)],paint("under"),6); facing(o,surf(T,-78,pz-.03*k,.03*k)[0],surf(T,-78,pz)[1]); on("pelvis",o); o=rbox((.05*k,.022*k,.028*k),"steel",(0,0,.03*k)); facing(o,surf(T,-78,pz-.03*k,.03*k)[0],surf(T,-78,pz)[1]); on("pelvis",o)
def rags():
    body("rags"); PART[0]="body_rags"; bare_neck(); t=body_top("under",.013,.0070,False); shell(ARMS,0,paint("skin"),"body",fine_=.7); base_legs("lea",.007); boot("under",.46,0,straps=3,metal="lea"); palms(); [tube_(JN("lowerarm_"+sd),JN("hand_"+sd),[.40+.13*i,.50+.13*i],[.006,.0065],"accent","lowerarm_"+sd,14,None) for sd in "rl" for i in range(4)]; T=layer(t)
    m=suit(("spine_03","clavicle","upperarm"),.030*k,"cloth",z=(nk.z-.20*k,nk.z-.005*k),relax=10,fold=.007,shape=lambda q,nr:.012*np.sin(q[:,0]*70+q[:,1]*40)*np.clip((nk.z-.10*k-q[:,2])/(.08*k),0,1)*k,fine_=.9); T=layer(t,m)
    drape("body_rags",.34,"under",(-180,180),torn=.16,back=False,rows=7); drape("body_rags",.42,"cloth",(100,175),torn=.20,out=.010,back=False,rows=7); mantle("body_rags",.60,"cloth",.95,torn=.14,collar="cloth",n=14,rows=9); PART[0]="body_rags"; girdle(T,pz+.010*k,.030,"lea",None,out=.006,tail=False); girdle(T,pz+.032*k,.020,"under",None,tilt=.012,out=.008); collar("cloth",.070,.016,.022,None,0,"both",-.020)
def leather():
    body("leather"); PART[0]="body_leather"; bare_neck(); t=body_top("lea",.018,.0028,False); suit(ARMS,.011*k,"cloth",fold=.0055,fine_=.65); base_legs("cloth",.0055); boot(top=.68); glove(); T=layer(t)
    c=suit(("spine_02","spine_03","clavicle"),.027*k,"lea",z=(nk.z-.33*k,nk.z-.045*k),relax=9,trim="accent",bead=.005,keep=lambda c:abs(c[0])<.18*k,fine_=.85,how=DIM); T=layer(t,c)
    for i in range(4): [stud(*surf(T,a,nk.z-(.105+.062*i)*k,.002*k),.0078,"steel") for a in range(-60,61,20)]
    for i in range(3): z=nk.z-(.13+.085*i)*k; strap(T,[(66,z),(92,z),(116,z)],.022,"under",.004*k,.005); strap(T,[(-66,z),(-92,z),(-116,z)],.022,"under",.004*k,.005)
    [lames(s,"lea",3,.078,"accent") for s in "rl"]; vambrace("lea",.12,.80,"accent",.014,straps="under"); knee("lea","under",.054,False)
    for t_ in(-130,-85,-40,0,40,85,130,180): tasset("body_leather",t_,.36,"lea",42,out=.012,trim="under",bands=2)
    PART[0]="body_leather"; girdle(T,pz+.014*k,.054,"accent","gold",out=.006); pouch(T,-62,pz-.045*k); pouch(T,-92,pz-.045*k,.8); collar("cloth",.060,.008,.018,None,40,"both")
def dress():
    body("dress"); PART[0]="body_dress"; bare_neck(); t=body_top("cloth",.014,.0040); base_legs("under",.003); boot(top=.55,straps=1); palms(); T=layer(t)
    for sd,sg in SIDES: a,b=JN("upperarm_"+sd),JN("lowerarm_"+sd); tube_(a,b,[-.10,.02,.18,.34,.44,.50],[.012,.034,.044,.038,.020,.012],"cloth","upperarm_"+sd,20,"gold",None,.0045,both=False); e,h=b,JN("hand_"+sd); tube_(e,h,[.62,.72,.86,.98],[.012,.015,.022,.034],"under","lowerarm_"+sd,18,"gold",None,.004)
    c=suit(("spine_01","spine_02","spine_03"),.021*k,"accent",z=(pz+.01*k,nk.z-.215*k),relax=8,trim="gold",bead=.005,fine_=.9); T=layer(t,c)
    for i in range(5): z=nk.z-(.235+.045*i)*k; strap(T,[(-9,z),(9,z-.02*k)],.007,"under",.004*k,.004); strap(T,[(9,z),(-9,z-.02*k)],.007,"under",.005*k,.004)
    strap(T,[(0,nk.z-.05*k),(0,nk.z-.20*k)],.075,"under",.001*k,.004,edge="gold"); stud(*surf(T,0,nk.z-.075*k,.006*k),.016,"glow")
    drape("body_dress",.98,"under",(150,210),out=.0,pleat=.8,hem="gold"); drape("body_dress",1.02,"cloth",(-155,155),flare=1.75,pleat=1.35,hem="gold",hemw=.07,waves=11); PART[0]="body_dress"; girdle(T,pz+.012*k,.030,"lea","gold",tilt=.014); pouch(T,-60,pz-.055*k,.8); collar("cloth",.045,.006,.012,"gold",50)
def gears():
    PART[0]="gear_2"; T=layer(suit(TORSO,.030*k,paint("lea"),fine_=1)); [o_.__setitem__("part","junk") for o_ in C.objects if o_.get("part")=="gear_2"]; lames("r","lea",3,.090,"under"); strap(T,[(-64,nk.z-.075*k),(-40,nk.z-.13*k),(0,nk.z-.26*k),(40,pz+.12*k),(85,pz+.10*k),(135,pz+.20*k),(185,nk.z-.20*k),(222,nk.z-.085*k)],.038,"lea",.003*k,.006); stud(*surf(T,-20,nk.z-.19*k,.010*k),.016)
    PART[0]="gear_3"; lames("r","steel",3,.094,None); vambrace("steel",.14,.92,None,.020)
    PART[0]="gear_4"; harness_chest("steel","steel",.034); [lames(s,"steel",3,.094,None) for s in "rl"]; vambrace("steel",.14,.92,None,.020)
    PART[0]="gear_5"; harness_chest("steel","gold",.034); [lames(s,"steel",4,.098,"gold") for s in "rl"]; vambrace("steel",.12,.92,"gold",.021); collar("steel",.045,.022,.026,"gold",0,"both",-.030); [tasset("gear_5",t,.40,"steel",46,out=.030,trim="gold") for t in(180-72,180+72)]
    PART[0]="gear_6"; harness_chest("steel","gold",.036); [lames(s,"steel",4,.104,"gold",spike=3) for s in "rl"]; vambrace("steel",.10,.92,"gold",.023); collar("steel",.075,.022,.030,"gold",70,"both",-.030); [tasset("gear_6",t,.46,"steel",48,out=.030,trim="gold") for t in(180-72,180+72)]; PART[0]="gear_6"; stud((0,FRONT-.058*k,nk.z-.17*k),(0,-1,.1),.030,"gold","spine_03"); stud((0,FRONT-.066*k,nk.z-.17*k),(0,-1,.1),.020,"glow","spine_03"); knee("steel","gold",.066)
    mantle("cape_4",.58,"accent",.8,"under",x0=-.15,x1=1.0); mantle("cape_5",.94,"accent",1.15,"gold"); mantle("cape_6",1.0,"accent",1.4,"gold",collar=None); fur("cape_6","under")
