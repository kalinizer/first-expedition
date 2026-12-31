"""The haircuts, by the names the game knows. Run by cast.py after locks.py."""
hangs=lambda co:{f"hair_{j}":x for j,x in spread(max(0,min(1,(hz-.13*k-co.z)/(.44*k))),3)} if co.y>hc.y+.015 and co.z<eye[2]-.085*k else {"head":1.0}
def ponytail(at,long,n=16,wide=.034,fan=.35,back=.9):
    at=np.array(at); out=[]
    for i in range(n): t=i*2.4; r=.020*math.sqrt(i/n); d=un(np.array([math.cos(t)*fan,back,math.sin(t)*fan-.05])); out.append(lock(at+np.array([math.cos(t)*r,.004,math.sin(t)*r])*SC,d,long*hr.uniform(.75,1.08),wide,lift=.02,fall=1.0,segs=9,tone=int(hr.integers(5,10)),flat=.2))
    return out
def bunned(at,r=.040,n=14):
    at=np.array(at); out=[]                                                       # turns of hair wound round a knot
    for i in range(n):
        t0=i*2.4; tilt=un(hr.normal(0,1,3)*np.array([.5,.7,.5])+np.array([0,1,0])); a_=un(np.cross(tilt,[0,0,1.])); b_=np.cross(tilt,a_); pts=[];uv=[];dk=[]; rr_=r*SC*hr.uniform(.80,1.02); cnt=9; w=.017*SC
        for j in range(cnt): t=t0+j/(cnt-1)*3.6; o_=a_*math.cos(t)+b_*math.sin(t); q=at+o_*rr_+tilt*hr.uniform(-.2,.2)*0; tp=min(1,min(j,cnt-1-j)*.6+.15); [pts.append(q+tilt*w*x*tp+o_*w*y*tp) for x,y in((-.5,-.1),(-.1,.5),(.5,-.1),(0,-.4))]; uv+=[(i*.3+x,j*.12) for x in(0,.1,.25,.12)]; dk+=[.9,1,.9,.5]
        out.append((np.array(pts),[(j*4+q,j*4+(q+1)%4,(j+1)*4+(q+1)%4,(j+1)*4+q) for j in range(cnt-1) for q in range(4)],uv,int(hr.integers(5,10)),dk))
    return out
def plait(at,n=10,w=.030):
    out=[]; at=np.array(at)
    for j in range(n):
        for s in(1,-1):
            c=at+np.array([s*.010,.004*math.sin(j*.5),-.034*j-(.017 if s<0 else 0)])*SC; r=w*(1-.045*j)*SC; pts=[];uv=[];dk=[]
            for l in range(5): u=l/4; q=c+np.array([s*(.55-u*1.1)*r,-.0*r,(.62-1.24*u)*r]); th=math.sin(math.pi*(.12+.76*u))*r*.55; [pts.append(q+np.array(o_)*th) for o_ in((-.55*s,0,-.6),(0,1.0,0),(.55*s,0,.6),(0,-1.0,0))]; uv+=[(j*.31+x,u*.2) for x in(0,.1,.22,.12)]; dk+=[.7,1,.9,.6]
            out.append((np.array(pts),[(l*4+q,l*4+(q+1)%4,(l+1)*4+(q+1)%4,(l+1)*4+q) for l in range(4) for q in range(4)],uv,int(hr.integers(5,10)),dk))
    return out
BK=np.array([0,MID[1]+DEEP*.92,eye[2]+.045*SC]); front_only=lambda p,az,h:abs(az)>1.25; W_=not MAN
def tied(**k_): return style(**{**dict(count=78,front=.13,side_=.13,back=.10,top=.15,wide=.030,lift=.004,fall=.1,mess=.05,pullback=1.0,bang=0,layers=.006,crown=None),**k_})
def bangs(**k_): return style(**{**dict(count=80,skip=lambda p,az,h:abs(az)>1.2 or h>.75,front=.075,top=.08,side_=.12,wide=.024,lift=.012,fall=.9,mess=.15,layers=.012),**k_})
CUTS=dict(
 crop=lambda:style(count=88,front=.052,side_=.022,back=.026,top=.120,wide=.044,lift=.020,fall=.42,up=.06,frontup=.12,mess=.24,sweep=.85,part=-.022,layers=.014,thick=.32),
 shag=lambda:style(count=80,front=.058,side_=.056,back=.060,top=.150,wide=.046,lift=.014,fall=.55,mess=.22,sweep=.30,layers=.022),
 open=lambda:style(count=80,front=.062,side_=.040,back=.050,top=.150,wide=.046,lift=.018,fall=.35,frontup=.30,part=.022,sweep=.65,mess=.16,layers=.022),
 spiky=lambda:style(count=84,front=.036,side_=.030,back=.046,top=.125,wide=.046,lift=.052,fall=.10,up=.25,mess=.26,sweep=.35,layers=.018,thick=.36),
 undercut=lambda:style(count=88,front=.115,side_=.018,back=.022,top=.125,wide=.030,lift=.012,fall=.35,part=-.030,sweep=.75,frontup=.55,mess=.15,layers=.012,longer=lambda p,az,h,L:.016 if h<.42 and abs(az)>.75 else L),
 curly=lambda:style(count=112,front=.070,side_=.060,back=.070,top=.075,wide=.024,lift=.022,fall=.45,up=.8,mess=.7,curl=1.1,layers=.014,thick=.7,segs=6),
 topknot=lambda:tied(crown=[0,-.2,CROWN-.10])+bunned(np.array([0,MID[1]+.050*SC,CROWN+.012*SC]),.034,20),
 pony=lambda:tied()+bangs(sweep=.35)+ponytail(BK,.36),
 bun=lambda:tied()+bangs(count=60,sweep=-.4,front=.085)+bunned(BK+np.array([0,.022,.0])*SC,.040),
 bob=lambda:style(count=96,front=.080,side_=.150,back=.150,top=.190,wide=.032,lift=.013,fall=1.0,mess=.08,layers=.012,blunt=.5,longer=lambda p,az,h,L:max(.05,(p[2]-(eye[2]-.095*SC if abs(az)>.6 else eye[2]+.012*SC))/SC*1.13)),
 long=lambda:style(count=104,wide=.036,lift=.013,fall=1.0,mess=.10,part=.012,layers=.012,segs=9,longer=lambda p,az,h,L:max(.05,(p[2]-(eye[2]-(.34 if abs(az)>1.75 else .115)*SC if abs(az)>.55 else eye[2]-.012*SC))/SC*1.05)),
 half=lambda:tied(count=60,skip=lambda p,az,h:h<.35)+style(count=96,skip=lambda p,az,h:h>.45 or abs(az)<.7,wide=.034,lift=.010,fall=1.0,mess=.08,segs=9,layers=.004,longer=lambda p,az,h,L:.36 if abs(az)>1.4 else .16)+bangs(front=.09,sweep=.2)+ponytail(BK+np.array([0,0,.02])*SC,.24,9,.028),
 braid=lambda:tied()+bangs(sweep=.45,front=.10)+plait(BK+np.array([0,.020,-.03])*SC,10),
 curtains=lambda:style(count=92,front=.120,side_=.085,back=.080,top=.140,wide=.032,lift=.015,fall=.8,part=.0,mess=.15,frontup=.25,layers=.012,longer=lambda p,az,h,L:L*(1.0 if abs(az)<1.2 else .95)),
 wolf=lambda:style(count=112,front=.095,side_=.105,back=.150,top=.115,wide=.028,lift=.016,fall=.75,up=.30,mess=.38,sweep=.2,layers=.014,segs=8),
 swept=lambda:style(count=92,front=.125,side_=.070,back=.085,top=.125,wide=.032,lift=.013,fall=.25,pullback=.8,frontup=.55,bang=0,mess=.16,layers=.012),
 waves=lambda:style(count=100,wide=.038,lift=.018,fall=.9,mess=.18,part=-.015,curl=.42,layers=.014,segs=10,longer=lambda p,az,h,L:max(.06,(p[2]-(eye[2]-(.30 if abs(az)>1.5 else .19)*SC if abs(az)>.5 else eye[2]-.05*SC))/SC*1.15)),
 hime=lambda:style(count=112,wide=.034,lift=.010,fall=1.0,mess=.03,blunt=.8,layers=.010,segs=9,longer=lambda p,az,h,L:max(.04,(p[2]-(eye[2]+.016*SC if abs(az)<.62 else eye[2]-.10*SC if abs(az)<1.25 else eye[2]-.38*SC))/SC*1.06)),
 lob=lambda:style(count=100,wide=.034,lift=.014,fall=.95,mess=.12,part=.020,layers=.012,blunt=.35,segs=8,longer=lambda p,az,h,L:max(.05,(p[2]-(eye[2]-.155*SC if abs(az)>.55 else eye[2]-.01*SC))/SC*1.12)),
 receding=lambda:style(count=92,front=.050,side_=.035,back=.040,top=.060,wide=.024,lift=.006,fall=.3,pullback=.8,bang=0,mess=.18,layers=.006,skip=lambda p,az,h:abs(az)<.95 and h<.40),
 under=lambda:style(count=90,front=.070,side_=.060,back=.055,top=.05,wide=.024,lift=.003,fall=.9,mess=.18,layers=.0,skip=lambda p,az,h:h>.40))
ONLY=os.environ.get("CUTS","").split(",") if os.environ.get("CUTS") else ["long"] if LORD else list(CUTS)
for n in CUTS:
    hr=np.random.default_rng(sum(map(ord,n))); loose=n in("pony","long","half","braid","waves","hime")
    if n in ONLY: grown_hair("hair_"+n,CUTS[n](),hangs if loose else None,capline=.026 if n=="receding" else 0.0)
    elif not LORD: PARTS_["hair_"+n]=[list(q) for q in PARTS_["hair_"+ONLY[0]]] if "hair_"+ONLY[0] in PARTS_ else PARTS_.get("hair_"+n); EXTRA["hair_"+n]=EXTRA.get("hair_"+ONLY[0])
