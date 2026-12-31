"""What goblins, hobgoblins and their chief wear on their heads: hair in locks, iron caps, horns with rings, skulls. Run by cast.py after mhead.py."""
SC=k; C0=np.array([0,float(hc.y),eye[2]+.030*k]); CROWN=float(hc.z+TOP); MID=C0; HX=np.array([0,ef,eye[2]]); HEADV=np.array([tuple(v) for v in W[:13380] if v[2]>eye[2]-.12*k and abs(v[0])<.13*k]); HEADP=HEADV; PARTS_={}; EXTRA={}; LOCK=14
code=lambda how,ramp=1,step=0:(ramp/16,step/16,how/16); bump=lambda x,c,w:np.exp(-((x-c)/w)**2); step_=lambda a,b,x:(lambda t:t*t*(3-2*t))(np.clip((x-a)/(b-a),0,1))
exec(open(H+"/locks.py").read()); exec(open(H+"/hats.py").read().split("E_=eye[2]")[0]); E_=eye[2]; hr=np.random.default_rng(31)
def horn_(sg,m,out=.12,high=.20,r=.030,z=.045,az=78,fwd=.05,n=15,twist=0.0):
    """A horn that grows out sideways and turns up, with the rings of its years."""
    a=out_at(sg*az,E_+z*k,-.010); d0=un(np.array([sg*1.0,-.05,.10])); d1=un(np.array([sg*-.10,-fwd*4,1.0])); q=a.copy(); L=(out+high)*k; pts=[];rs=[]
    for j in range(n+1): u=j/n; pts.append(q.copy()); rs.append(r*k*(1-u**1.35*.94)*(1+.10*(j%2)*(u<.72))); d=un(lerp(d0,d1,step_(.12,.85,u))); q=q+d*L/n
    s_=10; v=[]; 
    for j,(q,r_) in enumerate(zip(pts,rs)): t=un(pts[min(j+1,n)]-pts[max(j-1,0)]); u_=un(np.cross(t,[0,1,.1])); w_=np.cross(t,u_); v+=[q+(u_*math.cos(2*math.pi*i/s_)+w_*math.sin(2*math.pi*i/s_))*r_ for i in range(s_)]
    o=mesh("horn",v,[(j*s_+i,j*s_+(i+1)%s_,(j+1)*s_+(i+1)%s_,(j+1)*s_+i) for j in range(n) for i in range(s_)],m); fix(o); on("head",o)
    on("head",rope([a+un(np.cross(d0,[0,0,1.]))*math.cos(t)*r*1.12*k+np.cross(d0,un(np.cross(d0,[0,0,1.])))*math.sin(t)*r*1.12*k+d0*.016*k for t in[2*math.pi*i/12 for i in range(12)]],.006*k,paint("gold") if not GOB else paint("lea"),True,5))
def iron(m="steel",grow=.016,front=.040,side=-.012,back=-.050,rimr="lea",spikes=0,nasal=True):
    low=lambda a:E_+(front+(side-front)*step_(20,85,abs(a))+(back-side)*step_(95,165,abs(a)))*k; o,e,_=fitted(paint(m),grow,low,rows=8,n=28); on("head",rope(e,.0085*k,paint(rimr),True,6))
    for a in(0,180): P_=[]; 
    pl=[C0+np.array([0,math.sin(t),math.cos(t)])*1 for t in[0]]; arc=[]
    for j in range(13): t=math.pi*(-.46+.98*j/12); d=np.array([0,math.sin(t),math.cos(t)]); h=_bv.ray_cast(V(C0+d*.6),V(-d),.7); r_=np.linalg.norm(np.array(h[0])-C0) if h[0] is not None else .1; q=C0+d*(r_+(grow+.004)*k); arc.append(q) if q[2]>low(0 if d[1]<0 else 180) else None
    on("head",rope(arc,.0085*k,paint(rimr),False,5)); [on("head",ball(tuple(out_at(a,low(a)+.020*k,grow+.002)),.0085*k,paint(m,PLAIN),7)) for a in range(-150,181,30)]
    if nasal: zs=[low(0)+.006*k,E_+.018*k,E_-.008*k,E_-.034*k]; P_=np.array([out_at(0,z,.014) for z in zs]); band(P_,np.array([[0,-1,.0]]*4),.026*k,.009,m,bone="head")
    for i in range(spikes): a=C0+un(np.array([0,-.75+1.5*i/max(1,spikes-1),1.0]))*.0; d=un(np.array([0,-.75+1.5*i/max(1,spikes-1),1.0])); h=_bv.ray_cast(V(C0+d*.6),V(-d),.7); q=np.array(h[0])+d*grow*k*.8; on("head",cone(q,q+d*.062*k,.017*k,paint(m,PLAIN),8))
    return low
def mane(part,n,long,wide,half=.030,up=.9,back=.7,fall=.35,cap=None):
    """Hair in a crest from the forehead to the nape."""
    out=[]
    for i in range(n):
        u=(i+.5)/n; t=math.pi*(-.30+.92*u); d=np.array([hr.uniform(-1,1)*half/.10,math.sin(t),math.cos(t)]); d/=np.linalg.norm(d); h=_bv.ray_cast(V(C0+d*.6),V(-d),.7)
        if h[0] is None: continue
        q=np.array(h[0]); nn=np.array(h[1]); nn=nn if nn@d>0 else -nn; out.append(lock(q,un(nn*up+np.array([hr.normal(0,.22),back,.05])),long*hr.uniform(.75,1.2)*(.7+.5*math.sin(math.pi*min(1,u+.15))),wide,lift=.05,fall=fall,flat=0,segs=5,tone=int(hr.integers(4,10)),thick=.42,clip=False))
    grown_hair(part,out,None,cap=False)
def knot_tail(part,sides=True):
    top_=np.array([0,C0[1]+.045*k,CROWN+.010*k]); out=[]
    for i in range(44):
        t=i*2.4; r=math.sqrt((i+.5)/44); d=un(np.array([math.sin(t)*r*.98,-math.cos(t)*r*.80+.15,1.05-r*.75])); h=_bv.ray_cast(V(C0+d*.6),V(-d),.7); 
        if h[0] is None or h[0][2]<E_+.052*k: continue
        q=np.array(h[0]); nn=np.array(h[1]); nn=nn if nn@d>0 else -nn; e=top_-q; out.append(lock(q,un(e-nn*(e@nn)+nn*.1),np.linalg.norm(e)/k*1.05,.032,lift=.004,fall=0,flat=.8,segs=5,layer=.003,tone=int(hr.integers(4,10)),clip=False))
    for i in range(16): t=i*2.4; r=.016*math.sqrt(i/16); out.append(lock(top_+np.array([math.cos(t)*r,math.sin(t)*r,.018])*k,un(np.array([math.cos(t)*.35,.55+math.sin(t)*.2,.75])),.24*hr.uniform(.7,1.1),.026,lift=.02,fall=1.0,flat=0,segs=7,tone=int(hr.integers(4,10)),clip=False))
    grown_hair(part,out,None,cap=False); PART[0]=part; on("head",lathe([(.012*k,-.014*k),(.026*k,-.012*k),(.028*k,.0),(.026*k,.012*k),(.012*k,.014*k)],paint("gold" if not GOB else "under"),12,tuple(top_+np.array([0,0,.012])*k)))
if GOB:
    mane("head_goblin",40,.085,.026)
    PART[0]="head_goblin_cap"; low=lambda a:E_+(.036-.050*step_(40,150,abs(a)))*k; o,e,_=fitted(paint("cloth"),.012,low,wrinkle=.006,rows=9); on("head",rope(e,.0095*k,paint("lea"),True,6)); tp=np.array([0,C0[1]+.06*k,CROWN-.010*k])
    v=[];n=12; 
    for j in range(9): u=j/8; c=tp+np.array([.020*math.sin(u*3),.16*u,.030*math.sin(u*math.pi)-.075*u*u])*k; r_=.052*k*(1-u*.93)*(1+.10*math.sin(j*2.2)); v+=[c+np.array([math.cos(R(360*i/n))*r_,-math.sin(R(360*i/n))*r_*.35,math.sin(R(360*i/n))*r_]) for i in range(n)]
    o=mesh("tip",v,[(j*n+i,j*n+(i+1)%n,(j+1)*n+(i+1)%n,(j+1)*n+i) for j in range(8) for i in range(n)],paint("cloth",SOFT)); fix(o); on("head",o); q=out_at(-50,low(-50)+.006*k,.018); on("head",cone(q,q+np.array([-.030,.015,.090])*k,.010*k,paint("accent"),4,(0,.02*k,0)))
    PART[0]="head_goblin_raider"; iron(front=.034,side=-.004,back=-.040,spikes=3,nasal=True); [strip((s*.026,-.014),(s*.060,-.050),.012,paint("accent",PLAIN,3)) for s in(1,-1)]
    # the skull of a beast, worn down to the brow, with its antlers
    PART[0]="head_goblin_skull"; bone=lambda st=3:paint("under",SOFT); low=lambda a:E_+(.030-.020*step_(50,150,abs(a)))*k; o,e,_=fitted(bone(),.018,low,rows=8); on("head",rope(e,.006*k,bone(),True,5)); v=[];n=14; bz=E_+.050*k; by=out_at(0,bz,.012)[1]
    for j in range(8):
        u=j/7; w=(.056-.030*u+.010*math.sin(u*math.pi*2)*(u>.5))*k; h_=(.036-.018*u)*k; c=np.array([0,by+(.030-.150*u)*k,bz+(.010-.062*u-.020*u*u)*k]); v+=[c+np.array([math.cos(R(360*i/n))*w,0,math.sin(R(360*i/n))*h_*(1 if math.sin(R(360*i/n))>0 else .5)]) for i in range(n)]
    o=mesh("muzzle",v,[(j*n+i,j*n+(i+1)%n,(j+1)*n+(i+1)%n,(j+1)*n+i) for j in range(7) for i in range(n)]+[tuple(7*n+i for i in range(n))],bone()); fix(o); on("head",o)
    for s in(1,-1):
        on("head",ball((s*.046*k,by-.004*k,bz+.006*k),.0170*k,INK(),10,(.75,1,1.05))); on("head",rope([np.array([s*.046*k+math.cos(t)*.019*k*.8,by-.012*k,bz+.006*k+math.sin(t)*.020*k]) for t in[2*math.pi*i/12 for i in range(12)]],.0050*k,bone(),True,5)); on("head",ball((s*.012*k,by-.118*k,bz-.058*k),.0065*k,INK(),6,(.7,1,1.4)))
        [on("head",cone(np.array([s*(.030-.0045*i)*k,by-(.040+.022*i)*k,bz-(.050+.010*i)*k]),np.array([s*(.031-.0045*i)*k,by-(.044+.022*i)*k,bz-(.072+.012*i)*k]),.0048*k,bone(),5)) for i in range(4)]
        a=np.array([s*.040*k,C0[1]-.010*k,CROWN-.004*k]); P_=[a]; d=un(np.array([s*.75,.15,.8]))
        for j in range(9): d=un(d+np.array([s*(.10 if j<4 else -.22),-.03,.10])); P_.append(P_[-1]+d*.030*k)
        for j in range(9): on("head",cone(P_[j],P_[j]+(P_[j+1]-P_[j])*1.9 if j<8 else P_[j+1],(.0135-.0011*j)*k,paint("lea",SOFT),7))
        for j,(l_,o_) in((2,(.06,(s*.9,-.6,.35))),(4,(.075,(s*.95,-.2,.5))),(6,(.055,(-s*.4,-.4,.9)))): on("head",cone(P_[j],P_[j]+un(np.array(o_))*l_*k,.0095*k,paint("lea",SOFT),6,(0,0,.010*k)))
elif HOB:
    knot_tail("head_hob"); PART[0]="head_hob_helm"; iron(front=.040,rimr="gold"); [horn_(s,BONE(3) if False else paint("under",SOFT)) for s in(1,-1)]
    PART[0]="head_hob_crown"; low=lambda a:E_+(.052-.030*step_(30,150,abs(a)))*k; o,e,_=fitted(paint("lea"),.012,low,rows=8); [on("head",rope([out_at(a,low(a)+z*k,.020) for a in range(-180,180,15)],.0070*k,paint("gold"),True,6)) for z in(.0,.030)]; o,_a,_b=fitted(paint("gold"),.017,lambda a:low(a)+.002*k,top=lambda a:low(a)+.030*k,rows=2,n=28)
    for i in range(12): a=-180+30*i; q=out_at(a,low(a)+.028*k,.018); d=un(np.array([math.sin(R(a))*.22,-math.cos(R(a))*.22,1])); on("head",cone(q,q+d*(.078 if i%2==0 else .048)*k,.0135*k,paint("gold"),4)); on("head",ball(tuple(out_at(a+15,low(a)+.015*k,.020)),.0085*k,paint("glow" if i%2 else "accent",PLAIN,3),8))
    [horn_(s,paint("under",SOFT),.13,.26,.034) for s in(1,-1)]
else:
    knot_tail("head_chief_bare"); PART[0]="head_chief"; iron(front=.040,rimr="gold",spikes=0); [horn_(s,paint("under",SOFT),.14,.25,.036) for s in(1,-1)]
