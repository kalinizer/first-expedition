"""What the enemies wear who have a body like ours: weed, coral and a bell for the drowned, eggshell and scales for the people of the nest, ice, feathers and a
lantern for the winter. Pieces called of_*, put over the ordinary clothes (ModularSpriteAssembler.OF says who wears which). Run by cast.py after hats.py."""
fr=np.random.default_rng(9); un_=lambda v:np.array(v,float)/max(1e-9,np.linalg.norm(v)); BN=lambda s=3:paint("under",PLAIN,s); NA=nk.z
_on=on; POT={}
def on(bone,o):
    """Hundreds of small things: poured into one mesh for each bone, because one by one they take minutes."""
    mt=o.matrix_basis; g=POT.setdefault((PART[0],bone),[[],[],[],[]]); n=len(g[0]); g[0]+=[tuple(mt@v.co) for v in o.data.vertices]; fl=mt.determinant()<0; ms=list(o.data.materials)
    for f in o.data.polygons:
        q=[n+i for i in f.vertices]; g[1].append(q[::-1] if fl else q); m=ms[f.material_index]
        if m not in g[2]: g[2].append(m)
        g[3].append(g[2].index(m))
    d=o.data; bpy.data.objects.remove(o); bpy.data.meshes.remove(d)
def pour():
    for (part,bone),(v,f,ms,mi) in POT.items():
        PART[0]=part; o=mesh("poured",v,f,ms[0]); [o.data.materials.append(m) for m in ms[1:]]; o.data.polygons.foreach_set("material_index",mi); _on(bone,o)
    POT.clear()
def base_layer(part,off=.034):
    PART[0]="junk"; o=suit(TORSO,off*k,paint("lea"),fine_=1); T_=layer(o); o["part"]="junk"; PART[0]=part; return T_
def weed(bone,at,long,w=.018,ramp="accent",out=(0,-1,0),sway=.012):
    """A ribbon of weed that hangs."""
    at=np.array(at,float); n=max(4,int(long/.035)); ph=fr.uniform(0,6); o_=un_(out); s=un_(np.cross(o_,[0,0,1.])); v=[]
    for j in range(n+1): u=j/n; c=at+np.array([0,0,-long*u*k])+s*math.sin(ph+u*7)*sway*k*u+o_*(.004+.006*math.sin(ph*2+u*9))*k; wd=w*k*(.7+.5*math.sin(u*math.pi*.8))*(1-u**3*.9); v+=[c-s*wd,c+o_*.004*k,c+s*wd]
    f=[q for j in range(n) for q in((j*3,j*3+1,j*3+4,j*3+3),(j*3+1,j*3+2,j*3+5,j*3+4))]; m=mesh("weed",v,f,paint(ramp,PLAIN,None if fr.random()<.6 else int(fr.integers(1,3)))); return on(bone,m)
def barnacles(bone,at,n_,n,r=.030,m=None):
    at=np.array(at,float); n_=un_(n_); a=un_(np.cross(n_,[.2,.3,1.])); b=np.cross(n_,a)
    for i in range(n): t=i*2.4; q=at+(a*math.cos(t)+b*math.sin(t))*r*k*math.sqrt(i/n); s=fr.uniform(.006,.013)*k; o=lathe([(s,0),(s*.62,s*.95),(s*.36,s*1.0),(s*.30,s*.55),(.0003,s*.5)],m or BN(int(fr.integers(2,5))),7); o.matrix_world=V(n_+fr.normal(0,.2,3)).to_track_quat("Z","Y").to_matrix().to_4x4(); o.location=V(q); on(bone,o)
def coral(bone,at,d,long,r,m,depth=2):
    at=np.array(at,float); d=un_(d); e=at+d*long*k; bend=fr.normal(0,.012,3)*k; on(bone,cone(at-d*r*k,e,r*k,m,7,tuple(bend)))
    if depth: 
        for i in range(3): u=fr.uniform(.30,.85); coral(bone,at+d*long*u*k,un_(d+fr.normal(0,.75,3)),long*fr.uniform(.38,.6),r*.68,m,depth-1)
def chain_(T_,line,r=.012,ramp="steel",how=DIM,out=.004):
    pts=[]; 
    for (a0,z0),(a1,z1) in zip(line,line[1:]): m=max(1,int(max(abs(a1-a0)/7,abs(z1-z0)/(.020*k)))); pts+=[surf(T_,a0+(a1-a0)*j/m,lerp(z0,z1,j/m),out*k) for j in range(m)]
    P_=[q[0] for q in pts]; L=[P_[0]]                                                    # links at even steps
    for q in P_[1:]:
        while np.linalg.norm(q-L[-1])>r*1.45*k: L.append(L[-1]+un_(q-L[-1])*r*1.45*k)
    for i,(c,c1) in enumerate(zip(L,L[1:])): d=un_(c1-c); nn=min(pts,key=lambda q:np.linalg.norm(q[0]-c))[1]; s=np.cross(d,nn) if i%2 else nn; o=rope([c+(d*math.cos(t)*1.35+s*math.sin(t)*.85)*r*k for t in[2*math.pi*j/8 for j in range(8)]],r*.30*k,paint(ramp,how),True,4); near_=[(abs(c[2]-J(b).z),b) for b in("spine_01","spine_02","spine_03","pelvis")]; on(min(near_)[1],o)
def crystal(bone,at,d,long,r,m=None):
    at=np.array(at,float); d=un_(d); u_=un_(np.cross(d,[.3,.2,1.0] if abs(d[2])<.9 else [1.0,.2,0])); w_=np.cross(d,u_); n=6; v=[at+d*long*t*k+(u_*math.cos(2*math.pi*i/n)+w_*math.sin(2*math.pi*i/n))*r*s*k for t,s in((-.12,.80),(.62,1.0),(.80,.72)) for i in range(n)]+[at+d*long*k]
    o=mesh("shard",v,[(j*n+i,j*n+(i+1)%n,(j+1)*n+(i+1)%n,(j+1)*n+i) for j in range(2) for i in range(n)]+[(2*n+i,2*n+(i+1)%n,3*n) for i in range(n)],m or paint("accent",PLAIN),False); fix(o); return on(bone,o)
SH=lambda sd:JN("upperarm_"+sd)
def drowned(part,heavy=False):
    T_=base_layer(part,.030); chain_(T_,[(-60,NA-.075*k),(-38,NA-.14*k),(0,NA-.27*k),(38,pz+.13*k),(75,pz+.06*k),(120,pz+.08*k),(160,pz+.18*k),(200,NA-.20*k),(232,NA-.08*k)],.015 if heavy else .012)
    for sd,sg in SIDES:
        s=SH(sd); barnacles("upperarm_"+sd,s+np.array([sg*.055,-.035,.045])*k,(sg*.6,-.6,.7),11 if sg<0 else 6,.040)
        for i in range(6): weed("upperarm_"+sd,s+np.array([sg*(.035+.012*(i%3)),-.05+.022*i,.058-.008*(i%2)])*k,fr.uniform(.14,.34),.014,out=(sg,-.35+.15*i,0))
    for i in range(12): a=fr.uniform(-75,75) if i<7 else fr.uniform(110,250); z=NA-(.075+.05*fr.random())*k; q,n_=surf(T_,a,z,.003*k); weed("spine_03",q,fr.uniform(.16,.40),.015,out=n_)
    for i in range(9): a=-150+40*i; q,n_=surf(T_,a,pz+.01*k,.012*k); weed("pelvis",q,fr.uniform(.18,.42),.016,out=n_)
    q,n_=surf(T_,52,NA-.23*k,.0); barnacles("spine_02",q,n_,9,.036); q,n_=surf(T_,-30,pz+.10*k,.0); barnacles("spine_01",q,n_,6,.028)
    CR=paint("glow",PLAIN,1) if False else paint("accent",PLAIN,3)
    coral("upperarm_l",SH("l")+np.array([.040,.018,.050])*k,(.45,.3,1),.13 if not heavy else .20,.014 if not heavy else .020,CR); 
    if heavy: coral("upperarm_l",SH("l")+np.array([.070,.0,.030])*k,(1,.1,.55),.15,.017,CR); coral("upperarm_r",SH("r")+np.array([-.045,.02,.050])*k,(-.5,.35,1),.13,.015,CR); coral("spine_03",(.03*k,BACK+.055*k,NA-.09*k),(.2,.8,1),.20,.020,CR)
def weed_head(part):                                                     # weed lies in the hair and over the shoulders
    PART[0]=part
    for i in range(22): a=fr.uniform(70,290); z=E_+fr.uniform(.030,.085)*SC; q=out_at(a,z,.030); weed("head",q,fr.uniform(.10,.24),.012,out=(math.sin(R(a)),-math.cos(R(a)),0),sway=.008)
    for s in(1,-1): weed("head",out_at(s*62,E_+.075*SC,.030),.15,.011,out=(s*.8,-.6,0))
    barnacles("head",out_at(38,E_+.062*SC,.014),(.6,-.8,.35),7,.022)
def bell_(part):
    T_=base_layer(part,.030); br=paint("gold",DIM); c=np.array([0,BACK+.155*k,NA-.40*k]); pr=[(.150,-.02),(.158,.00),(.138,.03),(.112,.09),(.100,.17),(.092,.23),(.070,.270),(.030,.290),(.0004,.292)]
    o=lathe([(a*k,b*k) for a,b in pr],br,24,tuple(c)); on("spine_03",o); o=lathe([(a*k*.93,b*k) for a,b in pr[1:]][::-1],INK(),20,tuple(c)); on("spine_03",o); [on("spine_03",lathe([(r_*k,(z-.005)*k),((r_+.007)*k,z*k),(r_*k,(z+.005)*k)],br,24,tuple(c))) for r_,z in((.106,.125),(.097,.200),(.142,.026))]
    on("spine_03",ball(tuple(c+np.array([0,0,-.035])*k),.030*k,paint("steel",DIM),10)); on("spine_03",rope([c+np.array([math.cos(t)*.030,0,.300+math.sin(t)*.030])*k for t in[2*math.pi*i/12 for i in range(12)]],.009*k,br,True,6))
    for s in(1,-1): strap(T_,[(180-s*14,NA-.12*k),(180-s*32,NA-.055*k)],.030,"lea",.003*k,.006); strap(T_,[(s*34,NA-.055*k),(s*30,NA-.16*k),(s*46,pz+.16*k),(s*95,pz+.12*k),(s*150,pz+.12*k)],.030,"lea",.004*k,.006)
    for a in(-24,24): q,n_=surf(T_,a,pz-.01*k,.024*k); on("pelvis",lathe([(.026*k,-.05*k),(.028*k,-.045*k),(.018*k,-.01*k),(.012*k,.006*k),(.0004,.010*k)],br,12,tuple(q))); on("pelvis",ball(tuple(q+np.array([0,0,-.052*k])),.007*k,INK(),6))
    for i in range(10): a=fr.uniform(90,270); q=c+np.array([math.sin(R(a))*.10,-math.cos(R(a))*.10,.20])*k; weed("spine_03",q,fr.uniform(.12,.30),.015,out=(math.sin(R(a)),-math.cos(R(a)),0))
def captain(part):
    """The hat of whoever ran the harbour, and what has grown on it."""
    PART[0]=part; low=lambda a:E_+(.052-.030*step_(30,150,abs(a)))*SC; o,e,_=fitted(paint("cloth"),.022,low,rows=7,tall=1.12); on("head",rope(e,.008*SC,paint("gold"),True,6)); n=36; v=[]
    for j in range(5):
        u=j/4
        for i in range(n): a=360*i/n; up_=.5-.5*math.cos(R(a*3+180)); q=out_at(a,low(a)+.004*SC,.020); d=np.array([math.sin(R(a)),-math.cos(R(a)),0]); v.append(q+d*(.012+.060*u*(1-.35*up_))*SC+np.array([0,0,(.085*up_*u+.006*math.sin(u*3))*SC]))
    o=mesh("brim",v,[(j*n+i,j*n+(i+1)%n,(j+1)*n+(i+1)%n,(j+1)*n+i) for j in range(4) for i in range(n)],paint("cloth",LINED)); fix(o); on("head",o); on("head",rope(v[-n:],.0052*SC,paint("gold"),True,5)); q=out_at(-38,low(-38)+.050*SC,.050); CR=paint("accent",PLAIN,3); coral("head",out_at(60,E_+.105*SC,.02),(.6,.2,1),.13,.013,CR); coral("head",out_at(-75,E_+.10*SC,.02),(-.7,.3,1),.10,.012,CR); barnacles("head",out_at(-30,low(0)+.022*SC,.03),(-.4,-1,.1),8,.026)
    for i in range(9): a=fr.uniform(100,260); weed("head",out_at(a,low(a),.05),fr.uniform(.12,.26),.014,out=(math.sin(R(a)),-math.cos(R(a)),0))
def eggshell(bone,at,r,way,cut=.42,seed=0,ramp="under",th=.0,speck=True):
    """A piece of a great egg: a bowl with a broken edge. way: where it bulges to."""
    q_=np.random.default_rng(seed); n=26; rows=7; v=[]; jag=q_.uniform(-.20,.16,n); way=un_(way); a_=un_(np.cross(way,[.1,.2,1.])); b_=np.cross(way,a_); at=np.array(at,float)
    for s_ in(1.0,.93):
        for j in range(rows+1):
            for i in range(n): t=(math.pi*cut*(1+jag[i]*(i%2*.8+.2)))*j/rows; v.append(at+(way*math.cos(t)*1.18+(a_*math.cos(2*math.pi*i/n)+b_*math.sin(2*math.pi*i/n))*math.sin(t))*r*s_*k)
    N=n*(rows+1); f=[]
    for s_ in(0,1): f+=[(s_*N+j*n+i,s_*N+j*n+(i+1)%n,s_*N+(j+1)*n+(i+1)%n,s_*N+(j+1)*n+i)[::1 if s_ else -1] for j in range(rows) for i in range(n)]
    f+=[(rows*n+i,rows*n+(i+1)%n,N+rows*n+(i+1)%n,N+rows*n+i)[::-1] for i in range(n)]; o=mesh("shell",v,f,BN(3)); q0=o.data.polygons[n*3]; 
    if (np.array(q0.normal)@(np.array(q0.center)-at))<0: o.data.flip_normals()
    on(bone,o)
    if speck:                                                                    # the spots of the egg
        for i in range(16): t=math.pi*cut*q_.uniform(.12,.80); p_=q_.uniform(0,6.28); d=way*math.cos(t)*1.18+(a_*math.cos(p_)+b_*math.sin(p_))*math.sin(t); on(bone,ball(tuple(at+d*r*1.0*k),q_.uniform(.006,.015)*k,paint("skin" if i%3==0 else "cloth",PLAIN,1),7,(1,1,1)))
def shell_(part):
    T_=base_layer(part,.030); eggshell("spine_03",np.array([0,c0[1]+.02*k,NA-.20*k]),.165,(0,-1,.06),.36,1); eggshell("spine_03",np.array([0,c0[1]-.02*k,NA-.20*k]),.185,(0,1,.05),.40,2)
    for sd,sg in SIDES: s=SH(sd); eggshell("upperarm_"+sd,s+np.array([sg*.012,0,-.022])*k,.098,(sg*.75,0,.75),.48,5+sg); e,h=JN("lowerarm_"+sd),JN("hand_"+sd); [on("lowerarm_"+sd,cone(e+(h-e)*u+np.array([sg*.030,.0,.020])*k,e+(h-e)*(u-.14)+np.array([sg*.085,.02,.055])*k,.013*k,paint("cloth",PLAIN),6)) for u in(.25,.45,.65)]
    for i in range(11): a=-50+10*i; q,n_=surf(T_,a,NA-(.090+.030*math.cos(R(a*1.6)))*k,.030*k); on("spine_03",cone(q,q+(n_*.018+np.array([0,0,-.052]))*k,.0085*k,BN(4),6)); 
    on("spine_03",rope([surf(T_,a,NA-(.086+.030*math.cos(R(a*1.6)))*k,.030*k)[0] for a in range(-70,71,10)],.0045*k,paint("lea"),False,5))
    for a in range(-150,181,30): scale_leaf("pelvis",surf(T_,a,pz-.0*k,.018*k),.17,.075,"skin")
def scale_leaf(bone,at,long,wide,ramp,tone=None,down=1.0):
    """One great scale: a keeled leaf that hangs."""
    q,n_=at; x=un_(np.cross([0,0,1.],n_)); d=un_(np.array([0,0,-1.])*down+n_*.30); v=[]
    for j in range(6): u=j/5; w=wide*k*.5*math.sin(math.pi*min(.985,.20+.80*u))**.75; c=q+d*long*k*u+n_*.010*k*math.sin(u*3); v+=[c-x*w,c+n_*.010*k*(1-u*.7),c+x*w]
    o=mesh("leaf",v,[t for j in range(5) for t in((j*3,j*3+1,j*3+4,j*3+3),(j*3+1,j*3+2,j*3+5,j*3+4))],paint(ramp,PLAIN,tone)); q0=o.data.polygons[2]
    if np.array(q0.normal)@n_<0: o.data.flip_normals()
    return on(bone,o)
def shellcap(part):
    PART[0]=part; low=lambda a:E_+(.052-.060*step_(35,130,abs(a))+(.012 if int(a/11)%2 else -.008))*SC; o,e,_=fitted(BN(3),.034,low,rows=8,n=34,tall=1.10); on("head",rope(e,.0052*SC,BN(2),True,5))
    for i in range(26): a=fr.uniform(-180,180); z=E_+fr.uniform(.06,.135)*SC; q=out_at(a,z,.034); on("head",ball(tuple(q),fr.uniform(.005,.012)*SC,paint("cloth",PLAIN,1),7))
    for s in(1,-1): q=out_at(s*72,E_+.062*SC,.03); on("head",cone(q,q+np.array([s*.055,.060,.105])*SC,.020*SC,paint("cloth",PLAIN),9,(s*.02*k,0,0))); q=out_at(s*105,E_+.045*SC,.03); on("head",cone(q,q+np.array([s*.050,.070,.050])*SC,.015*SC,paint("cloth",PLAIN),8))
def warden(part):
    T_=base_layer(part,.034)
    for r_ in range(4):                                                     # scales the great ones have shed, sewn into a cloak
        for i in range(17): a=-180+360*(i+.5*(r_%2))/17; f_=abs(a)<24+r_*7; q,n_=surf(T_,a,NA-(.030+.052*r_)*k,(.020+.008*r_)*k) if r_ else (np.array([nk.x+math.sin(R(a))*.105*k,nk.y+.004*k-math.cos(R(a))*.092*k,NA-.022*k]),np.array([math.sin(R(a)),-math.cos(R(a)),.35])); None if f_ else scale_leaf("spine_03",(q,un_(n_)),.105+.018*r_,.072,"cloth",[1,2,1,0][(i+r_)%4])
    for sd,sg in SIDES: s=SH(sd); [scale_leaf("upperarm_"+sd,(s+np.array([sg*(.052+.016*r_),(-.055+.036*i)*1.0,.055-.045*r_])*k,un_(np.array([sg,-.5+.32*i,.35]))),.120,.066,"cloth",[1,0,2][(i+r_)%3]) for r_ in range(2) for i in range(4)]
    for i in range(9): a=-48+12*i; q,n_=surf(T_,a,NA-(.115+.030*math.cos(R(a*1.6)))*k,.026*k); on("spine_03",cone(q,q+(n_*.02+np.array([0,0,-.070 if i%2 else -.05]))*k,.010*k,BN(4),6))
    q,n_=surf(T_,0,NA-.19*k,.026*k); on("spine_03",ball(tuple(q),.022*k,paint("glow",PLAIN,2),12)); [weed("pelvis",surf(T_,a,pz,.016*k)[0],.42,.018,"lea",surf(T_,a,pz)[1],.006) for a in(-34,-22,24,36)]
def horned(part):
    """A band with the horns of a young drake, and feathers down the back."""
    PART[0]=part; low=lambda a:E_+(.060-.020*step_(40,150,abs(a)))*SC; on("head",rope([out_at(a,low(a),.020) for a in range(-180,180,12)],.0085*SC,paint("lea"),True,6)); on("head",ball(tuple(out_at(0,low(0),.026)),.012*SC,paint("glow",PLAIN,2),10))
    for s in(1,-1):
        a0=out_at(s*62,low(62)+.012*SC,.012); pts=[a0+np.array([s*(.020*u+.075*math.sin(u*2.2)),.150*u,.040*u+.125*u*u])*SC for u in[j/12 for j in range(13)]]
        for j in range(12): on("head",along(pts[j],pts[j+1]+(pts[j+1]-pts[j])*.12,((0,.021*SC*(1-j/12*.92)*(1+.10*(j%2))),(1,.021*SC*(1-(j+1)/12*.92))),paint("under",PLAIN,2 if j%2 else 3),9))
        for i in range(4): scale_leaf("head",(out_at(s*(78+14*i),low(90)+.004*SC,.026),un_([s,-.2+.3*i,.1])),.10+.02*i,.036,"accent" if i%2 else "cloth")
def lamplit(part):
    """A hat so wide that nobody sees who holds the lantern."""
    PART[0]=part; low=E_+.050*SC; n=30; v=[]; prof=((.004,.170),(.030,.165),(.075,.090),(.110,.030),(.200,-.006),(.275,-.030),(.268,-.036),(.110,.018))
    for r_,z in prof: v+=[np.array([C0[0]+math.sin(2*math.pi*i/n)*r_*SC*(1+.05*math.sin(i*1.7)*(r_>.15)),C0[1]-math.cos(2*math.pi*i/n)*r_*SC,low+(z+.010*math.sin(i*1.3+1)*(r_>.15))*SC]) for i in range(n)]
    o=mesh("hat",v,[(j*n+i,j*n+(i+1)%n,(j+1)*n+(i+1)%n,(j+1)*n+i) for j in range(len(prof)-1) for i in range(n)],paint("cloth",PLAIN)); fix(o); on("head",o); on("head",lathe([(.090*SC,.045*SC),(.102*SC,.040*SC),(.112*SC,.022*SC),(.104*SC,.018*SC)],paint("accent"),24,(C0[0],C0[1],low)))
    for i in range(16): a=2*math.pi*i/16; q=np.array([C0[0]+math.sin(a)*.262*SC,C0[1]-math.cos(a)*.262*SC,low-.030*SC]); weed("head",q,fr.uniform(.05,.14),.010,"cloth",(math.sin(a),-math.cos(a),0),.004)
def lantern_():                                                          # hung on the end of the crook
    c=np.array([.145,0,.66]); fr_=paint("steel",DIM); rope([np.array([.150,0,.905]),np.array([.147,0,.86]),np.array([.145,0,.80])],.004,fr_,False,5); lathe([(.001,.13),(.020,.12),(.062,.085),(.066,.075)],fr_,8,tuple(c)); lathe([(.066,-.085),(.070,-.075),(.056,-.070),(.001,-.070)],fr_,8,tuple(c)); lathe([(.001,-.085),(.066,-.085)],fr_,8,tuple(c)); lathe([(.044,-.070),(.052,0),(.044,.078)],paint("glow",PLAIN,3),8,tuple(c)); [along(c+np.array([math.cos(t)*.062,math.sin(t)*.062,-.078]),c+np.array([math.cos(t)*.062,math.sin(t)*.062,.080]),((0,.0045),(1,.0045)),fr_,5) for t in[math.pi/4*i+.39 for i in range(8)]]
def furred(part,ramp="under",shards=0,step=None):
    """A thick collar of fur; and, for those the ice has taken into its service, crystals on the shoulders."""
    base_layer(part,.03); 
    for ring_ in range(4):
        n=30+ring_*7
        for i in range(n): a_=2*math.pi*(i+.5*(ring_%2))/n; d=np.array([math.sin(a_)*1.25,-math.cos(a_)*.92,0]); q=np.array([nk.x,nk.y+.014*k,NA+(-.006-.022*ring_)*k])+d*(.074+.029*ring_)*k; L=(.056+.010*ring_)*k*fr.uniform(.8,1.25); dd=un_(d*np.array([.9,.9,0])+np.array([fr.normal(0,.14),fr.normal(0,.14),-.55-.16*ring_])); on("spine_03",cone(q,q+dd*L,.016*k,paint(ramp,STEEL,int(fr.integers(2,5)) if step is None else step),4,(0,0,.010*k)))
    if shards:
        for sd,sg in SIDES: s=SH(sd); [crystal("upperarm_"+sd,s+np.array([sg*.050,.015,.065])*k+fr.normal(0,.012,3)*k,un_(np.array([sg*.6,.3,1])+fr.normal(0,.38,3)*(i>0)),(.24 if sg>0 else .17)*(1 if i==0 else fr.uniform(.4,.8)),.021*(1 if i==0 else fr.uniform(.6,.9))) for i in range(shards)]; s=JN("lowerarm_"+sd); [crystal("lowerarm_"+sd,s+(JN("hand_"+sd)-s)*u+np.array([sg*.038,.01,.02])*k,(sg,.2,.6),.10*fr.uniform(.6,1.1),.014) for u in(.2,.4,.6)]
def plumed(part):
    PART[0]=part; on("head",rope([out_at(a,E_+(.064-.018*step_(40,150,abs(a)))*SC,.022) for a in range(-180,180,12)],.0062*SC,paint("gold"),True,6)); crystal("head",out_at(0,E_+.064*SC,.022),(0,-.35,1),.075/BIG,.012); [crystal("head",out_at(s*a,E_+.066*SC,.018),(s*.35,-.15,1),h_,.0095) for s in(1,-1) for a,h_ in((22,.055),(44,.042))]
    for s in(1,-1): [scale_leaf("head",(out_at(s*(70+9*i),E_+.066*SC,.022),un_([s*1.0,.25*i,.0])),.15-.016*i,.030,"under" if i%2 else "cloth",None,-1.0) for i in range(5)]
for f_,a_ in((drowned,("of_drowned",)),(drowned,("of_wreck",True)),(weed_head,("of_weed",)),(bell_,("of_bell",)),(captain,("of_captain",)),(shell_,("of_shell",)),(shellcap,("of_shellcap",)),(warden,("of_warden",)),(horned,("of_horns",)),(lamplit,("of_lamphat",)),(furred,("of_fur",)),(furred,("of_rime","under",6)),(plumed,("of_plumes",))): f_(*a_)
pour(); on=_on
