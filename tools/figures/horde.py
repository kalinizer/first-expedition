"""Goblins, hobgoblins and their chief: what they wear and what their heads carry. Run by cast.py after tailor.py. Heads are shaped by sculpt() before
anything is cut from the body."""
_paint=paint
def paint(r,how=None,step=None,*a):                                     # what these people call armour is black iron, not steel
    return _paint(r,DIM if r=="steel" and how is None else how,step,*a) if step is not None else _paint(r,DIM if r=="steel" and how is None else how)
BONE=lambda step=3:paint("under",PLAIN,step); HIDE=lambda:paint("skin",SOFT)
def fingers(r=.0085,long=.030,m=None):
    for sd,_ in SIDES:
        for f_ in FINGERS_: b=f"{f_}_03_{sd}"; e=arm.data.bones[b]; h,t=np.array(e.head_local),np.array(e.tail_local); d=unit(t-h); on(b,cone(t-d*.012*k,t+d*long*k+np.array([0,0,-.006*k]),r*k,m or BONE(2),6))
        q=[i for i in range(13380) if MAINB[i]=="ball_"+sd]; w_=W[q]; 
        for j in range(5): x0=lerp(w_[:,0].min(),w_[:,0].max(),(j+.5)/5); m_=w_[np.abs(w_[:,0]-x0)<.012*k]; c=m_[m_[:,1].argmin()]; on("ball_"+sd,cone(c+np.array([0,.010,.004])*k,c+np.array([0,-.024,-.004])*k,(.010 if j else .012)*k,m or BONE(2),6))
FINGERS_=("index","middle","ring","pinky","thumb")
def naked(top=True,legs=True):
    if top: suit(TORSO,0,HIDE(),"body",relax=0,sub=0,thick=0,fine_=.85)
    shell(ARMS,0,HIDE(),"body",fine_=.8)
    if legs: shell(LEGS,0,HIDE(),"body",fine_=.75); shell(("foot","ball"),0,HIDE(),"body",fine_=.45)
    limb=lambda x:x.startswith(("hand","index","middle","ring","pinky","thumb")); shell(limb,0,HIDE(),"body",fine_=.42); fingers()
def wrap(bones_,t0,t1,n,off=.007,ramp="lea",seg=13,how=None):
    for sd in "rl":
        a,b=JN(bones_[0]+sd),JN(bones_[1]+sd)
        for i in range(n): u=lerp(t0,t1,i/n); tube_(a,b,[u,u+(t1-t0)/n*.55,u+(t1-t0)/n*1.12],[off,off+.004,off+.001],ramp,bones_[0]+sd,seg,None,how)
def beads(T,line,n,r=.014,ramp=None,only="spine_03",tooth=0):
    for i in range(n):
        u=i/(n-1)*(len(line)-1); j=min(len(line)-2,int(u)); f=u-j; a=lerp(line[j][0],line[j+1][0],f); z=lerp(line[j][1],line[j+1][1],f); q,n_=surf(T,a,z,r*.8*k)
        if tooth and i%tooth==0: on(only,cone(q,q+n_*.010*k+np.array([0,0,-.055*k]),r*.85*k,BONE(3),6,(0,0,0)))
        else: on(only,ball(tuple(q),r*k*(.78 if i%2 else .62),paint("lea") if i%2 else (ramp or BONE(2)),10))
def goblin_scout():
    body("goblin"); naked(); T=layer(*[o for o in C.objects if o.get("part")=="body_goblin"])
    wrap(("lowerarm_","hand_"),.42,.90,4); wrap(("calf_","foot_"),.45,.90,4,.009)
    girdle(T,pz+.010*k,.046,"lea",None,tail=False); drape("body_goblin",.56,"cloth",(140,220),torn=.16,hem=None,out=.002,rows=7,pleat=.9); drape("body_goblin",.60,"cloth",(-42,42),torn=.18,rows=7,pleat=.9); drape("body_goblin",.30,"under",(-180,180),torn=.16,rows=5,out=-.002); PART[0]="body_goblin"
    pouch(T,-58,pz-.045*k,1.0,"under","lea"); beads(T,[(-64,nk.z-.06*k),(-34,nk.z-.125*k),(0,nk.z-.155*k),(34,nk.z-.125*k),(64,nk.z-.06*k)],11,.013,tooth=3)
    lames("r","lea",2,.082,"under"); strap(T,[(-64,nk.z-.08*k),(-34,nk.z-.16*k),(0,nk.z-.26*k),(44,pz+.13*k),(90,pz+.12*k),(140,pz+.18*k),(186,nk.z-.20*k),(222,nk.z-.09*k)],.030,"lea",.004*k,.005)
def goblin_bow():
    body("goblin_leather"); naked(False); t=suit(TORSO,.012*k,"cloth",fold=.006,relax=3,fine_=.7); v=suit(("spine_01","spine_02","spine_03","clavicle"),.021*k,"lea",relax=6,trim="under",bead=.0045,keep=lambda c:abs(c[0])<.17*k and c[2]<nk.z-.05*k,fine_=.8); T=layer(t,v)
    wrap(("lowerarm_","hand_"),.30,.90,3,.009,"lea"); wrap(("calf_","foot_"),.40,.90,4,.010,"under"); 
    for i in range(4): z=nk.z-(.15+.055*i)*k; strap(T,[(-9,z),(9,z-.018*k)],.007,"under",.004*k,.003); strap(T,[(9,z),(-9,z-.018*k)],.007,"under",.005*k,.003)
    drape("body_goblin_leather",.42,"cloth",(-180,180),torn=.14,rows=7); [tasset("body_goblin_leather",t_,.32,"lea",44,out=.012,trim="under",bands=2) for t_ in(-100,-50,130,180,-150,80)]; PART[0]="body_goblin_leather"; girdle(T,pz+.012*k,.048,"lea","gold"); pouch(T,60,pz-.04*k,.9)
    o=lathe([(.001,-.22*k),(.034*k,-.22*k),(.046*k,.15*k),(.050*k,.16*k),(.044*k,.17*k)],paint("lea"),12,(.05*k,BACK+.085*k,nk.z-.18*k),(0,28,0)); on("spine_03",o); o=lathe([(.049*k,.10*k),(.053*k,.115*k),(.049*k,.13*k)],paint("under"),12,(.05*k,BACK+.085*k,nk.z-.18*k),(0,28,0)); on("spine_03",o)
    for i in range(6): a=V((.115*k+.013*k*(i%3),BACK+(.070+.020*(i//3))*k,nk.z-.06*k)); on("spine_03",along(a,a+V((.055,0,.105))*k,((0,.004*k),(1,.004*k)),paint("under"),5)); [on("spine_03",box((.020*k,.0025,.050*k),paint("accent"),tuple(a+V((.055,0,.10))*k),(q_,28,0))) for q_ in(0,60,120)]
    strap(T,[(64,nk.z-.08*k),(34,nk.z-.17*k),(0,nk.z-.27*k),(-44,pz+.13*k),(-90,pz+.12*k),(-140,pz+.18*k),(-186,nk.z-.20*k),(-222,nk.z-.09*k)],.028,"lea",.005*k,.005); lames("l","lea",2,.078,"under")
def goblin_raider():
    body("goblin_raider"); naked(False); t=suit(TORSO,.012*k,"under",fold=.006,relax=3,fine_=.7); T=layer(t)
    c=suit(("spine_02","spine_03","clavicle"),.024*k,"steel",z=(nk.z-.30*k,nk.z-.04*k),relax=9,trim="lea",bead=.007,keep=lambda c:abs(c[0])<.165*k,fine_=.85,how=DIM,shape=lambda q,nr:.004*np.sin(q[:,0]*60+q[:,2]*35)*k); T=layer(t,c); [stud(*surf(T,a,z,.002*k),.010,"steel") for a in(-44,-15,15,44) for z in(nk.z-.085*k,nk.z-.27*k)]
    lames("r","steel",3,.094,"lea",spike=3); lames("l","lea",2,.080,"under"); vambrace("steel",.24,.88,"lea",.012); knee("steel","lea",.056,False); greave("steel","lea",.22,.80); wrap(("calf_","foot_"),.80,.98,2,.010,"lea")
    drape("body_goblin_raider",.62,"cloth",(-180,180),torn=.14,rows=8,hem=None); [tasset("body_goblin_raider",t_,.30,"steel",40,trim="lea",bands=2) for t_ in(118,-118)]; PART[0]="body_goblin_raider"; girdle(T,pz+.012*k,.056,"lea","steel"); beads(T,[(-40,pz-.01*k),(0,pz-.028*k),(40,pz-.01*k)],7,.013,only="pelvis",tooth=2)
def goblin_robe():
    body("goblin_robe"); naked(False,False); shell(("foot","ball","calf"),0,HIDE(),"body",fine_=.5,z=(-9,JN("calf_l")[2]*.40)); t=suit(TORSO+("upperarm",),.016*k,"cloth",fold=.007,relax=4,fine_=.7); T=layer(t)
    for sd in "rl": e,h=JN("lowerarm_"+sd),JN("hand_"+sd); tube_(JN("upperarm_"+sd),e,[.60,.80,1.02],[.022,.034,.050],"cloth","upperarm_"+sd,16,"accent",None,.005,both=False)
    wrap(("lowerarm_","hand_"),.35,.90,4,.007,"accent")
    m=suit(("spine_03","clavicle","upperarm"),.032*k,"under",z=(nk.z-.17*k,nk.z-.005*k),relax=10,fold=.006,shape=lambda q,nr:.014*np.sin(q[:,0]*80+q[:,1]*50)*np.clip((nk.z-.09*k-q[:,2])/(.07*k),0,1)*k,fine_=.9); T=layer(t,m)
    drape("body_goblin_robe",1.22,"cloth",(-168,168),torn=.10,flare=1.15,hem="accent",hemw=.06); drape("body_goblin_robe",1.05,"accent",(150,210),torn=.10,out=.0); PART[0]="body_goblin_robe"; girdle(T,pz+.014*k,.060,"accent","gold",out=.014); beads(T,[(-70,nk.z-.05*k),(-38,nk.z-.14*k),(0,nk.z-.20*k),(38,nk.z-.14*k),(70,nk.z-.05*k)],13,.017,tooth=2); [pouch(T,a,pz-.045*k,.8,"under","lea") for a in(-50,56)]
    [on("pelvis",cone(surf(T,a,pz-.02*k,.02*k)[0],surf(T,a,pz-.02*k,.03*k)[0]+np.array([0,0,-.16*k]),.013*k,BONE(3),6,(0,0,0))) for a in(-24,-18,26)]
def hob_armour(nm):
    lord=nm!="hob"; over=nm=="hob_overlord"; tr="gold" if lord else "lea"; body(nm); naked(False); PT="body_"+nm
    t=suit(TORSO,.010*k,"under",fold=.004,relax=3,fine_=.5); a,b=harness_chest("steel",tr,.028,.012,.31); T=layer(t,a,*b)
    [lames(s,"steel",4,.108,tr,spike=3 if s=="r" or lord else 0) for s in "rl"]; vambrace("steel",.16,.92,tr,.014); knee("steel",tr,.070); greave("steel",tr,.16,.88,.016); wrap(("calf_","foot_"),.88,1.0,1,.014,"lea"); elbow("steel",tr,.050); wrap(("upperarm_","lowerarm_"),.62,.86,2,.007,"lea")
    drape(PT,.66,"cloth" if not lord else "accent",(-180,180),torn=.10,hem=tr if lord else None,rows=9); [tasset(PT,t_,.44,"steel",46,out=.026,trim=tr) for t_ in(105,150,-105,-150)]; PART[0]=PT; girdle(T,pz+.014*k,.085,"lea","gold",out=.016); stud(*surf(T,0,nk.z-.15*k,.004*k),.030,tr)
    if lord: mantle(PT,.96 if not over else 1.0,"accent",1.35,"gold" if over else "under",torn=.06); fur(PT,"hair" if over else "under",22); PART[0]=PT; beads(T,[(-52,nk.z-.045*k),(-28,nk.z-.12*k),(0,nk.z-.17*k),(28,nk.z-.12*k),(52,nk.z-.045*k)],11,.020,paint("gold") if over else None,tooth=2)
    else: strap(T,[(-64,nk.z-.08*k),(-34,nk.z-.17*k),(0,nk.z-.28*k),(44,pz+.13*k),(90,pz+.12*k),(140,pz+.18*k),(186,nk.z-.20*k),(222,nk.z-.09*k)],.040,"lea",.006*k,.007)
def chief_():
    body("chief"); naked(); T=layer(*[o for o in C.objects if o.get("part")=="body_chief"]); b=suit(("spine_01","spine_02"),.018*k,"lea",relax=8,trim="under",bead=.007,fine_=.8); T=layer(b,*[o for o in C.objects if o.get("part")=="body_chief" and o!=b])
    lames("r","steel",4,.124,"lea",spike=3); lames("l","lea",3,.106,"under"); wrap(("lowerarm_","hand_"),.25,.92,5,.010,"lea"); wrap(("calf_","foot_"),.35,.92,5,.012,"under"); wrap(("upperarm_","lowerarm_"),.55,.72,1,.009,"accent")
    drape("body_chief",.66,"under",(-180,180),torn=.14,rows=8); drape("body_chief",.86,"accent",(148,212),torn=.12,out=.018,rows=9); [tasset("body_chief",t_,.40,"lea",44,out=.022,trim="steel",bands=2) for t_ in(108,-108)]; PART[0]="body_chief"; girdle(T,pz+.018*k,.110,"lea","gold",out=.018)
    strap(T,[(-64,nk.z-.08*k),(-34,nk.z-.17*k),(0,nk.z-.28*k),(44,pz+.15*k),(90,pz+.13*k),(140,pz+.18*k),(186,nk.z-.20*k),(222,nk.z-.09*k)],.056,"lea",.006*k,.008); [stud(*surf(T,-54+18*i,nk.z-(.11+.045*i)*k,.012*k),.013,"steel") for i in range(5)]
    for x in(-26,24): q=surf(T,x,pz-.075*k,.092*k)[0]; [on("pelvis",o_) for o_ in(ball(tuple(q),.040*k,BONE(3),9,(1,.9,1.1)),ball(tuple(q+np.array([.015,-.032,.004])*k),.011*k,INK(),6),ball(tuple(q+np.array([-.015,-.032,.004])*k),.011*k,INK(),6),ball(tuple(q+np.array([0,-.022,-.034])*k),.020*k,BONE(3),7))]
    beads(T,[(-56,nk.z-.045*k),(-28,nk.z-.13*k),(0,nk.z-.19*k),(28,nk.z-.13*k),(56,nk.z-.045*k)],11,.024,tooth=2); mantle("body_chief",.52,"hair",1.2,torn=.16,rows=8); fur("body_chief","hair",24)
if GOB: [f() for f in(goblin_scout,goblin_bow,goblin_raider,goblin_robe)]
elif HOB: [hob_armour(nm) for nm in("hob","hob_warlord","hob_overlord")]
else: chief_()
