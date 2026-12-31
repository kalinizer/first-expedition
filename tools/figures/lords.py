"""The statues of the frozen keep and its castellan: people of our own size in one fixed dress, with what they hold grown into the hand. Run by cast.py after
wardrobe.py. Parts called own_* are worn always (see LiveFigures.pieces_of)."""
ICE_=lambda step=None:_paint("hair",LINED,step) if step is not None else _paint("hair",LINED)     # hair ramp + LINED is how the shader knows ice
_paint=paint
STATUE=KIND=="statue"
if STATUE:
    def paint(r,how=None,step=None,*a):                                                          # carved from one block, but for the cloth it was dressed in
        if r in("steel","lea"): return ICE_(step)
        if r=="gold": return _paint("under",PLAIN,step) if step is not None else _paint("under",PLAIN)
        return _paint(r,how,step,*a) if step is not None else _paint(r,how)
ir=np.random.default_rng(3)
def shard(bone,at,d,long,r,m=None):
    """A crystal: six sides and a point off its middle."""
    at=np.array(at,float); d=un_(d); u_=un_(np.cross(d,[.3,.2,1.0] if abs(d[2])<.9 else [1.0,.2,0])); w_=np.cross(d,u_); v=[]; n=6
    for t,s in((-.12,.80),(.62,1.0),(.80,.72)): v+=[at+d*long*t+(u_*math.cos(2*math.pi*i/n)+w_*math.sin(2*math.pi*i/n))*r*s*(1+.18*math.sin(i*2.7)) for i in range(n)]
    v.append(at+d*long+u_*r*.25); f=[(j*n+i,j*n+(i+1)%n,(j+1)*n+(i+1)%n,(j+1)*n+i) for j in range(2) for i in range(n)]+[(2*n+i,2*n+(i+1)%n,3*n) for i in range(n)]
    o=mesh("shard",v,f,m or ICE_(),False); fix(o); return on(bone,o)
un_=lambda v:np.array(v,float)/max(1e-9,np.linalg.norm(v))
def cluster(bone,at,d,n,long,r,spread=.55):
    for i in range(n): q=ir.normal(0,1,3); dd=un_(un_(d)+q*spread*(i>0)); shard(bone,np.array(at)+ir.normal(0,.5,3)*r*(i>0),dd,long*(1 if i==0 else ir.uniform(.35,.8)),r*(1 if i==0 else ir.uniform(.5,.85)))
def icicles(bone,a,b,n,long,r=.009):
    a,b=np.array(a,float),np.array(b,float)
    for i in range(n): q=a+(b-a)*((i+.5)/n)+ir.normal(0,.004,3)*k; L=long*ir.uniform(.4,1.1)*k; on(bone,cone(q+np.array([0,0,.006*k]),q+np.array([0,0,-L]),r*k*ir.uniform(.7,1.2),ICE_(),6))
def drift(bone,at,r,sq=(1,1,.45)): on(bone,ball(tuple(at),r*k,_paint("under",PLAIN),12,sq))          # snow that has lain down on somebody
def statue():
    body("statue"); PART[0]="body_statue"; bare_neck(); u=suit(TORSO+ARMS,.009*k,"cloth",fold=.003,fine_=.35); base_legs("steel",.003); boot("steel",.30,0,straps=0,how=None); palms("steel"); a,b=harness_chest("steel","gold",.030); T=layer(u,a,*b)
    for sd,_ in SIDES: s,e=JN("upperarm_"+sd),JN("lowerarm_"+sd); tube_(s,e,[.34,.40,.60,.80,.86],[.018,.014,.014,.015,.019],"steel","upperarm_"+sd,16,"steel")
    [lames(s,"steel",4,.096,"gold") for s in "rl"]; elbow("steel","gold",.048); vambrace("steel",.12,.92,"gold",.022); cuisse("steel","steel"); knee("steel","gold",.064); greave("steel","gold")
    for t in(-40,40,-105,105): tasset("body_statue",180+t if False else t+180,.46 if abs(t)<60 else .38,"steel",46,trim="gold")
    drape("body_statue",.80,"cloth",(146,214),hem="gold",out=.006,pleat=.8,torn=.06); mantle("body_statue",.92,"cloth",1.0,"gold",torn=.10); PART[0]="body_statue"; girdle(T,pz+.012*k,.054,"steel","gold",out=.008,tail=False); collar("steel",.075,.018,.018,"gold",0,"neck_01"); collar("steel",.04,.030,.030,"gold",0,"both",-.042)
    for sd,sg in SIDES:
        s=JN("upperarm_"+sd); cluster("upperarm_"+sd,s+np.array([sg*.045,.02,.055])*k,(sg*.55,.35,1),5 if sg>0 else 3,(.24 if sg>0 else .15)*k,.024*k); drift("upperarm_"+sd,s+np.array([sg*.020,-.012,.066])*k,.058,(1.25,1.2,.34)); e,h=JN("lowerarm_"+sd),JN("hand_"+sd); icicles("lowerarm_"+sd,e+np.array([0,0,-.045])*k,h+np.array([0,0,-.040])*k,6,.075); f=JN("foot_"+sd); cluster("foot_"+sd,f+np.array([sg*.035,.03,-.02])*k,(sg*.7,.4,.8),4,.13*k,.020*k)
    cluster("spine_03",(-.02*k,BACK+.05*k,nk.z-.06*k),(-.15,.75,1),7,.24*k,.027*k,.6); [icicles("pelvis",(x0*k,c0[1]-BR[1]*.9,pz-.03*k),(x1*k,c0[1]-BR[1]*.9,pz-.03*k),4,.10) for x0,x1 in((-.12,-.04),(.04,.12))]
    # a crack that never closed runs down from the shoulder
    q=[surf(T,a_,nk.z-z_*k,.0035*k) for a_,z_ in((40,.10),(26,.145),(31,.18),(12,.22),(18,.265),(4,.30))]; [on("spine_03",along(q[i][0],q[i+1][0],((0,.0042*k*(1-.12*i)),(1,.0036*k*(1-.12*i))),_paint("glow",PLAIN,3),5)) for i in range(5)]
def castellan():
    body("castellan"); PART[0]="body_castellan"; bare_neck(); t=body_top("cloth",.017,.0060); base_legs("cloth"); boot("steel",.40,0,straps=0,how=None); palms("steel"); a,b=harness_chest("steel","gold",.030); T=layer(t,a,*b)
    [lames(s,"steel",4,.098,"gold") for s in "rl"]; vambrace("steel",.12,.92,"gold",.022); knee("steel","gold",.062); greave("steel","gold")
    drape("body_castellan",1.18,"cloth",(-152,152),hem="gold",flare=1.25,pleat=1.1,out=.010,hemw=.06); drape("body_castellan",.86,"accent",(152,208),hem="gold",out=.010,pleat=.6,hemw=.05); mantle("body_castellan",1.04,"cloth",1.45,"gold",collar=None); PART[0]="body_castellan"; girdle(T,pz+.018*k,.070,"lea","gold",out=.012); pouch(T,72,pz-.05*k,.9)
    # a wide collar of white fur, laid over the shoulders
    for ring_ in range(5):
        n=34+ring_*7
        for i in range(n):
            a_=2*math.pi*(i+.5*(ring_%2))/n; d=np.array([math.sin(a_)*1.25,-math.cos(a_)*.92,0]); f_=max(0,-(-math.cos(a_)))
            q=np.array([nk.x,nk.y+.014*k,nk.z+(-.004-.022*ring_)*k])+d*(.072+.030*ring_)*k; L=(.060+.012*ring_)*k*ir.uniform(.8,1.25); dd=un_(d*np.array([.9,.9,0])+np.array([ir.normal(0,.14),ir.normal(0,.14),-.55-.16*ring_])); on("spine_03",cone(q,q+dd*L,.017*k,_paint("under",STEEL,int(ir.integers(2,5))),5,(0,0,.010*k)))
    # the keys of a house nobody leaves: a ring of them at the belt
    c,n_=surf(T,-52,pz-.02*k,.030*k); PART[0]="body_castellan"; ring_=[c+np.array([math.cos(t)*.045,.0,-.045+math.sin(t)*.045])*k for t in[2*math.pi*i/14 for i in range(14)]]; on("pelvis",rope(ring_,.0050*k,_paint("gold"),True,6))
    for i in range(5):
        x=(-.034+.017*i)*k; top=c+np.array([x,-.004*(i%2)*k,(-.082-.006*(2-abs(i-2)))*k]); L=(.085+.014*(i%3))*k; on("pelvis",along(top,top+np.array([x*.4,0,-L]),((0,.0045*k),(1,.0045*k)),_paint("gold"),6)); on("pelvis",box((.018*k,.005*k,.012*k),_paint("gold"),tuple(top+np.array([x*.4+.008*k,0,-L+.008*k])))); on("pelvis",ball(tuple(top),.010*k,_paint("gold"),8,(1,.4,1)))
    # the ice has him by the left side: shoulder, arm and half the back
    s=JN("upperarm_l"); cluster("upperarm_l",s+np.array([.050,.02,.060])*k,(.60,.25,1),8,.34*k,.034*k,.5); cluster("upperarm_l",s+np.array([.075,-.02,.0])*k,(1,-.1,.35),5,.20*k,.027*k,.5); e,h=JN("lowerarm_l"),JN("hand_l"); [cluster("lowerarm_l",e+(h-e)*u+np.array([.040,.01,.015])*k,(.8,.1,.6),3,.13*k,.020*k,.6) for u in(.15,.45,.72)]; icicles("lowerarm_l",e+np.array([.01,0,-.05])*k,h+np.array([0,0,-.045])*k,9,.12)
    cluster("spine_03",(.07*k,BACK+.06*k,nk.z-.08*k),(.35,.7,1),7,.30*k,.032*k,.55); s=JN("upperarm_r"); cluster("upperarm_r",s+np.array([-.050,.02,.060])*k,(-.6,.3,1),4,.17*k,.024*k,.5)
def frozen_crown():
    PART[0]="own_crown"; low=lambda a:E_+(.066-.020*step_(30,150,abs(a)))*SC; g_=_paint("gold"); fitted(g_,.026,lambda a:low(a),top=lambda a:low(a)+.036*SC,rows=2,n=32); [on("head",rope([out_at(a,low(a)+z*SC,.029) for a in range(-180,180,12)],.0056*SC,g_,True,6)) for z in(.0,.036)]
    for i in range(10): a=-180+36*i; q=out_at(a,low(a)+.036*SC,.027); d=un(np.array([math.sin(R(a))*.16,-math.cos(R(a))*.16,1])); on("head",cone(q,q+d*(.060 if i%2 else .036)*SC,.013*SC,g_,4)); on("head",ball(tuple(out_at(a+18,low(a)+.018*SC,.029)),.0078*SC,_paint("glow",PLAIN,3) if i%2 else _paint("accent",PLAIN,2),8))
    for i in range(13): a=-180+360*i/13+ir.uniform(-9,9); q=out_at(a,low(a)+.026*SC,.020); d=un(np.array([math.sin(R(a))*.30,-math.cos(R(a))*.22+.10,1])); shard("head",q,d,(.20 if abs(a)>40 else .12)*SC*ir.uniform(.45,1.0),.0135*SC*ir.uniform(.8,1.3))
