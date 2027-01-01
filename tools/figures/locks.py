"""Hair as locks: each grows out of the scalp, runs along the skull, falls, and keeps off the head and off the locks below it. Run by cast.py after vhead.py."""
hr=np.random.default_rng(11); TOPP=np.array([0,MID[1]+.030*SC,CROWN]); C0=np.array([0,MID[1]+.012*SC,eye[2]+.035*SC])
def near(p):
    l,n_,i,d=_bv.find_nearest(V(p)); l=np.array(l); n_=np.array(n_)
    if (n_*(l-C0)).sum()<0: n_=-n_
    return l,n_,((p-l)*n_).sum()
un=lambda v:v/max(1e-9,np.linalg.norm(v))
def hairline(az):
    """How high hair starts, from between the eyes, for a direction: 0 is the front, pi the nape."""
    a=abs(az); return np.interp(a,[0,.45,.85,1.15,1.35,1.75,2.2,3.15],[.082,.078,.060,.020,-.012,-.030,-.055,-.062])*SC+eye[2]
def scalp(n):
    """Places on the head where hair grows, spread evenly: (point, normal, direction seen from above, height 0 to 1)."""
    out=[]
    for i in range(n):
        z=1-1.55*(i+.5)/n; r=math.sqrt(max(0,1-z*z)); t=i*2.399963; d=np.array([r*math.sin(t),-r*math.cos(t),z]); h,nn,_i,_d=_bv.ray_cast(V(C0+d*.5),V(-d),.6)
        if h is None: continue
        p=np.array(h); az=math.atan2(p[0]-C0[0],-(p[1]-C0[1])); 
        if p[2]<hairline(az): continue
        l,nn,_=near(p+d*.01); out.append((p,nn,az,(p[2]-hairline(az))/(CROWN-hairline(az))))
    for i in range(11):                                                                 # a full row along the forehead: the bare edge of a wig is the first thing one sees
        az=-1.05+2.1*i/10; z=hairline(az)+.005*SC; d=np.array([math.sin(az),-math.cos(az),0]); h,nn,_i,_d=_bv.ray_cast(V(np.array([C0[0],C0[1],z])+d*.5),V(-d),.6)
        if h is not None: p=np.array(h); l,nn,_=near(p+d*.01); out.append((p,nn,az,.03))
    return out
def lock(p,d,long,wide,lift=.006,fall=1.0,layer=.0,curl=0.0,turn=0.0,thick=.26,segs=7,tone=8,blunt=0.0,pull=None,stiff=0.0,flat=1.0,clip=True):
    """One lock from p towards d. All lengths in metres of a head of ordinary size. Returns points, faces, uv, tone, darkness."""
    given=(p,d,wide); wide=min(wide,max(.010,long*.62)); p=np.array(p,float); d=un(np.array(d,float)); ds=long*SC/segs; path=[]; side=[]; ph=hr.uniform(0,6.28)
    l,n0,_=near(p); p=l+n0*(.002+layer)*SC
    for j in range(segs+1):
        u=j/segs; l,nn,dist=near(p); need=(.0025+layer*(1-.55*u)+lift*u**1.6)*SC; held=flat*(1-step_(eye[2]-.040*SC,eye[2]-.085*SC,-(p[2]))) if False else flat*step_(eye[2]-.105*SC,eye[2]-.055*SC,p[2])
        if dist<need: p=p+nn*(need-dist)
        elif held>0: p=p-nn*min(dist-need,.8*ds)*.75*held
        path.append(p.copy()); out=un(p-C0); w_=max(0,1-dist/(.05*SC)); o_=un(nn*w_+out*(1-w_)); side.append(un(np.cross(d,o_)))
        d=d+np.array([0,0,-1.0])*fall*(5.5*ds/SC)*(1-stiff*(1-u))
        if pull is not None: d=d+np.array(pull)*ds/SC
        if curl: d=d+side[-1]*curl*math.cos(ph+u*9)*ds/SC*14+o_*curl*.7*math.sin(ph+u*9)*ds/SC*14
        if turn: d=d+side[-1]*turn*ds/SC*6
        if held>0: q_=(d*nn).sum(); d=d-nn*q_*held*(1 if q_<0 else .9-.6*u*min(1,lift*30))
        d=un(d); p=p+d*ds
    if clip:                                                                            # hair may fall over a brow, but not over an eye
        hit=next((j for j,q in enumerate(path) if .007*SC<abs(q[0])<.054*SC and eye[2]-.030*SC<q[2]<eye[2]+.0135*SC and q[1]<HX[1]+.032*SC),None)
        if hit is not None and hit>0: return lock(given[0],given[1],long*max(.18,(hit-.55)/segs),given[2],lift,fall,layer,curl,turn,thick,segs,tone,blunt,pull,stiff,flat,False)
    pts=[];uv=[];dark=[]; off=hr.uniform(0,1); v0=hr.uniform(0,1)
    for j,(q,s) in enumerate(zip(path,side)):
        u=j/segs; wd=wide*SC*(.72+.28*min(1,u*3.5))*(1-((u-.35)/.65)**(1.55+blunt*4) if u>.35 else 1); wd=max(wd,.0004*SC); t_=un(path[min(j+1,segs)]-path[max(j-1,0)]); o_=un(np.cross(s,t_)); 
        if (o_*(q-C0)).sum()<0: o_=-o_
        for a_,b_,uu in((-.5,-.12,0),(-.14,thick*.55,.38),(.5,-.12,1),(0,-thick*.55,.5)): pts.append(q+s*wd*a_+o_*wd*b_); uv.append((off+uu*wide*4.2,v0+u*long*1.6)); dark.append((.45+.55*min(1,u*2.6))*(.55 if uu==.5 else 1))
    f=[]
    for j in range(segs):
        for i in range(4): f.append((j*4+i,j*4+(i+1)%4,(j+1)*4+(i+1)%4,(j+1)*4+i))
    return np.array(pts),f,uv,tone,dark
def grown_hair(part,list_,weigh=None,cap=True,capline=0.0):
    g=PARTS_.setdefault(part,[[],[],[],[]]); e=EXTRA.setdefault(part,dict(uv=[],nor=[],shapes={},n=0,dark=[]))
    def put_(pts,f,uv,tone,dark):
        n0=len(g[0]); c=pts.mean(0); m=np.array(pts); fl=np.cross(m[f[0][1]]-m[f[0][0]],m[f[0][2]]-m[f[0][0]]); out=m[f[0][0]]+m[f[0][1]]-m[:4].mean(0)*2 if len(f[0])==4 and tone>=0 else m[f[0][0]]-C0
        ff=[q[::-1] for q in f] if (fl*out).sum()<0 else f
        g[0].extend(tuple(q) for q in m); g[1].extend([i+n0 for i in q] for q in ff); g[2].extend((weigh(V(q)) if weigh else {"head":1.0}) for q in m); g[3].extend([code(LOCK,2,max(0,tone))]*len(ff)); e["uv"]+=[tuple(map(float,q)) for q in uv]; e["dark"]+=dark; t3=base.triangles(ff); nl=base.normals(m,t3); ro=(m-C0)/np.maximum(np.linalg.norm(m-C0,axis=1,keepdims=True),1e-9); nl=nl*np.where((nl*ro).sum(1,keepdims=True)<-.6,1,1); mx=nl*.58+ro*.42; e["nor"]+=(mx/np.maximum(np.linalg.norm(mx,axis=1,keepdims=True),1e-9)).tolist()
    if cap:
        keep=[f for f in HEADF if all(HEADV[i][2]>hairline(math.atan2(HEADV[i][0]-C0[0],-(HEADV[i][1]-C0[1])))+capline*SC-.004*SC for i in f)]
        ids=sorted({WELD[i] for f in keep for i in f}); nw={a:i for i,a in enumerate(ids)}; nw={i:nw[WELD[i]] for f in keep for i in f}; pts=np.array([HEADV[i]+near(HEADV[i])[1]*.0030*SC for i in ids]); put_(pts,[f_ for f_ in (tuple(dict.fromkeys(nw[i] for i in f)) for f in keep) if len(f_)>2],[(q[0]*6,q[2]*2) for q in pts],-1,[.62]*len(pts))
    for l in list_: put_(*l)
def away(p,n,from_): d=p-from_; return un(d-n*(d*n).sum()+np.array([0,0,-.02]))
def style(count=80,front=.085,side_=.07,back=.09,top=.10,wide=.030,lift=.010,fall=.7,part=None,sweep=0.0,mess=.25,up=0.0,curl=0.0,layers=.010,blunt=0.0,stiff=0.0,bang=1.0,frontup=0.0,thick=.26,crown=None,turn=0.0,segs=7,skip=None,longer=None,pullback=0.0):
    """A whole cut. Lengths by where a lock starts; sweep: which way the front goes; up: stands off the head; part: x of a parting."""
    out=[]; cr=TOPP if crown is None else np.array(crown)
    for p,n,az,h in sorted(scalp(count),key=lambda q:q[3]):
        if skip and skip(p,az,h): continue
        a=abs(az); isf=1-step_(.75,1.25,a); isb=step_(1.7,2.3,a); iss=1-isf-isb; L=front*isf+side_*iss+back*isb+h*top
        if longer: L=longer(p,az,h,L)
        src=cr if part is None or a>1.7 else np.array([part*SC,p[1]+.006*SC*(1 if p[1]>cr[1] else 0),CROWN])
        d=away(p,n,src)
        if isf>0 and h>.05: d=un(d+np.array([sweep*isf,-.35*isf*bang,0])+np.array([0,.9*pullback,0]))
        elif pullback: d=un(d+np.array([0,.9*pullback,.1]))
        d=un(d+n*(up+frontup*isf)+hr.normal(0,mess*.35,3)); w=wide*hr.uniform(.75,1.2)
        out.append(lock(p,d,L*hr.uniform(.86,1.14),w,lift=lift*(.6+h),fall=fall*(1-.5*frontup*isf),layer=layers*(.35+h),curl=curl,turn=turn*hr.choice([-1,1]) if turn>0 else turn,thick=thick,segs=segs,tone=int(np.clip(hr.normal(7,2.2),3,12)),blunt=blunt,stiff=stiff))
    for i in range(6 if skip is None and pullback<.9 else 0):                                   # and over the whorl, where all the others start away from each other
        t=i*2.4+.5; d=un(np.array([math.sin(t),-math.cos(t),0])); at,n,_=near(cr+np.array([0,0,.02*SC])-d*.030*SC); out.append(lock(at,d,(min(top,.12)*.75+.02)*hr.uniform(.8,1.1),wide*1.1,lift=lift*.8,fall=fall*.6,layer=layers*1.35+.002,thick=thick,segs=segs,tone=int(hr.integers(6,11)),curl=curl))
    return out
