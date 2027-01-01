"""What people wear on their heads, and beards. All of it is fitted to the head it sits on. Run by cast.py after cuts.py."""
def out_at(az,z,grow):
    """The head seen from outside, az in degrees from the front toward the left, at this height."""
    d=np.array([math.sin(R(az)),-math.cos(R(az)),0]); o=np.array([C0[0],C0[1],z]); h=_bv.ray_cast(V(o+d*.6),V(-d),.7); r=np.linalg.norm(np.array(h[0])-o) if h[0] is not None else 0; return o+d*(r+grow*SC)
def fitted(m,grow,low,az=(-180,180),n=28,rows=8,wrinkle=0.0,top=None,name="cap",tall=1.0):
    """A shell round the skull from a lower edge low(az) up to the crown."""
    v=[]; ring_=az[1]-az[0]>=359; N=n if ring_ else n+1; T=CROWN+grow*SC*.9; ph=hr.uniform(0,6)
    for j in range(rows+1):
        f=j/rows
        for i in range(N):
            a=az[0]+(az[1]-az[0])*i/n; z0=low(a); 
            if top is None:
                e=f*math.pi/2; p0=out_at(a,z0,grow); zt=z0+(T-z0)*math.sin(e)*tall; q=out_at(a,min(zt,CROWN-.030*SC),grow); s=1.0 if zt<CROWN-.030*SC else math.sqrt(max(0,1-((zt-(CROWN-.030*SC))/(T-(CROWN-.030*SC)+1e-6))**2)); c=np.array([C0[0],C0[1]]); xy=c+(q[:2]-c)*s; v.append(np.array([xy[0],xy[1],zt]))
            else: q=out_at(a,lerp(z0,top(a),f),grow); v.append(q)
            if wrinkle: v[-1]=v[-1]+un(v[-1]-C0)*wrinkle*SC*(math.sin(a*.09+f*5+ph)*.6+math.sin(a*.21-f*9)*.4)*(1-f*.5)
    fs=[(j*N+i,j*N+(i+1)%N,(j+1)*N+(i+1)%N,(j+1)*N+i) for j in range(rows) for i in range(n)]; o=mesh(name,v,fs,m); fix(o)
    q0=o.data.polygons[len(fs)//3]
    if (np.array(q0.normal)*(np.array(q0.center)-C0)).sum()<0: o.data.flip_normals()
    on("head",o); return o,[v[i] for i in range(N)],[v[rows*N+i] for i in range(N)]
E_=eye[2]
def bandana():
    PART[0]="hat_bandana"; low=lambda a:E_+(.052-.055*(1-math.cos(R(a)))/2-.020*bump(abs(a),180,40))*SC; o,e,_=fitted(paint("accent"),.016,low,wrinkle=.0035,rows=9); on("head",rope([q+un(q-C0)*.002 for q in e],.0060*SC,paint("accent"),True,6)); kn=out_at(180,low(180)+.012*SC,.026); on("head",ball(tuple(kn),.016*SC,paint("accent"),8,(1.2,.8,.9)))
    for s in(1,-1): P_=np.array([kn+np.array([s*(.006+.010*j),.010+.008*math.sin(j*.8),-.020*j])*SC for j in range(7)]); band(P_,np.array([un(np.array([s*.5,1,.2])) for _ in range(7)]),.030*SC,.003,"accent",bone="head")
def helm():
    PART[0]="hat_helm"; low=lambda a:E_+(.046-.075*step_(35,150,abs(a)))*SC; o,e,_=fitted(paint("steel"),.030,low,rows=9,n=32,tall=1.03); on("head",rope(e,.0068*SC,paint("gold"),True,6))
    comb=[]; 
    for j in range(15): a=math.pi*(-.40+1.02*j/14); d=np.array([0,math.sin(a),math.cos(a)]); h=_bv.ray_cast(V(C0+d*.6),V(-d),.7); r=np.linalg.norm(np.array(h[0])-C0) if h[0] is not None else .1; comb.append((C0+d*(r+.028*SC),d))
    on("head",rope([q for q,_ in comb],.0075*SC,paint("gold"),False,6)); H_=[.004+.052*math.sin(math.pi*min(1,.12+j/14*.95))**.7 for j in range(15)]; v=[q+d*h*SC*f+np.array([s*w,0,0])*SC for (q,d),h in zip(comb,H_) for f,s,w in((0,-1,.006),(1,-.6,.004),(1,.6,.004),(0,1,.006))]; f=[(j*4+i,j*4+i+1,(j+1)*4+i+1,(j+1)*4+i) for j in range(14) for i in range(3)]; o=mesh("plume",v,f,paint("accent")); fix(o); on("head",o)
    zs=[low(0)+.004*SC,E_+.020*SC,E_-.004*SC,E_-.022*SC]; P_=np.array([np.array([0,min(q[1] for q in HEADP if abs(q[2]-z)<.012*SC and abs(q[0])<.012*SC)-.010*SC,z]) for z in zs]); band(P_,np.array([[0,-1,.0]]*4),.020*SC,.006,"steel",bone="head",edge=None)
    for s in(1,-1):
        o,a,b=fitted(paint("steel"),.012,lambda q:low(q)+.004*SC,(52,104) if s>0 else (-104,-52),6,5,top=lambda q:E_-(.086-.030*step_(80,104,abs(q)))*SC,name="cheek"); l=b if s>0 else b; on("head",rope(l,.0040*SC,paint("gold"),False,5)); on("head",ball(tuple(out_at(s*78,low(78)-.006*SC,.018)),.007*SC,paint("gold"),7))
    [on("head",ball(tuple(out_at(a,low(a)+.016*SC,.031)),.0055*SC,paint("gold"),6)) for a in range(-160,180,40)]
def hood():
    PART[0]="hat_hood"; w=max(abs(HEADV[:,0]))+.016*SC; yf=C0[1]-.074*SC; yb=HEADV[:,1].max()+.040*SC; zt=CROWN+.028*SC; zc=E_+.010*SC; lo=nk.z+.004*k; v=[];wt=[];n=26;rows=11
    for j in range(rows+1):
        u=j/rows; f=math.sqrt(max(0,1-max(0,(u-.42)/.58)**2.2)); lean=.012*math.sin(u*math.pi)
        for i in range(n+1):
            t=2*i/n-1; a=t*R(118); s=1 if a>=0 else -1; fold=.0045*math.sin(i*1.1+j*.6)*(.3+abs(t))*SC
            if abs(a)<R(90): x=math.sin(a)*w*(f*.96+.04); z=zc+math.cos(a)*(zt-zc+lean*SC)*(.30+.70*f)
            else: g=(abs(a)-R(90))/R(28); x=s*lerp(w*(f*.96+.04),(w*1.12)*(f*.9+.10),g**.8); z=lerp(zc,lo-.012*k*math.sin(u*3),g)
            y=lerp(yf,yb,u)+(.020*SC*(1-u)*abs(t)**2); v.append((x+fold*s,y+(-.010*SC*(1-abs(t)) if j==0 else 0),z)); wt.append({"head":1.0} if z>CHIN else (lambda q:{"head":1-q,"spine_03":q})(min(1,(CHIN-z)/(CHIN-lo+1e-6))*.8))
    N=n+1; o=mesh("hood",v,[(j*N+i,j*N+i+1,(j+1)*N+i+1,(j+1)*N+i) for j in range(rows) for i in range(n)],paint("cloth",LINED)); fix(o); q0=o.data.polygons[n//2+n]
    if q0.normal[2]<0: o.data.flip_normals()
    for i,g in enumerate(wt):
        for b,x in g.items():
            if x>.004: (o.vertex_groups.get(b) or o.vertex_groups.new(name=b)).add([i],x,"REPLACE")
    m=o.modifiers.new("arm","ARMATURE"); m.object=p.rig; o.parent=p.rig; rope([np.array(v[i]) for i in range(N)],.0065*SC,paint("trim" if "trim" in SLOTS else "accent") if False else sew("cloth"),False,6,like=(o,list(range(N))))
bandana(); helm(); hood()
def on_jaw(az,z):
    d=np.array([math.sin(az),-math.cos(az),0]); o=np.array([0,HX[1]+.075*SC,z]); h,nn,_i,_d=_bv.ray_cast(V(o+d*.5),V(-d),.6); 
    if h is None: return None
    l,n_,_=near(np.array(h)); return np.array(h),n_
MOUTH=E_-.0700*SC if MAN else E_-.062*SC; jaw_=CHIN+.004*SC
def beard(part,wide,long,rows,step,tache=True,fan=.35):
    out=[]
    for r_ in range(rows):
        f=r_/max(1,rows-1)
        for i in range(int(2*wide/step)+1):
            az=-wide+step*i+hr.uniform(-.3,.3)*step; a=abs(az); z=lerp(jaw_,MOUTH-.014*SC+(.050*SC*step_(.55,1.15,a)),f)+(.030*SC*step_(.4,1.2,a)); q=on_jaw(az,z)
            if q is None: continue
            p_,n_=q; d=un(np.array([math.sin(az)*fan,-.25*math.cos(az),-1.0])+hr.normal(0,.10,3)); L=long*(1-.55*step_(.35,1.1,a))*hr.uniform(.8,1.15)*(1-.35*f); out.append(lock(p_,d,L,min(.020,.30*L+.004),lift=.004,fall=.4,layer=.0015+.004*(1-f),segs=4,flat=.4,tone=int(hr.integers(5,9))))
    if tache:
        for s in(1,-1):
            for i in range(4): q=on_jaw(s*(.05+.10*i),MOUTH+.012*SC); 
            for i in range(5):
                q=on_jaw(s*(.03+.055*i),MOUTH+(.0115-.001*i)*SC)
                if q: out.append(lock(q[0],np.array([s*1.0,-.1,-.30-.10*i]),.026,.010,lift=.001,fall=.35,layer=.0015,segs=4,flat=1,tone=6))
    grown_hair(part,out,None,cap=False)
hr=np.random.default_rng(21); beard("beard_goatee",.30,.034,3,.085,True,.1); beard("beard_short",1.20,.022,6,.085); beard("beard_full",1.22,.072,6,.095)
