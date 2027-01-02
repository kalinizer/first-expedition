"""What people wear where they come from, see data/peoples.json: cloth cut and wrapped our own way, on the same bodies and with the same brush as wear.py.
Every one fills the body from the neck down to the boots. Each of these is a piece of its own, so nothing that was there before is touched."""
from wear import *
import wear
from scipy.spatial import cKDTree
LEFT=[(.96,-38),(1.10,-27),(1.20,-13),(1.30,3),(1.40,20),(1.48,36),(1.545,56)]          # where the edge of the left side runs: at which height, how far round from the middle
def curve(tab,z): a=np.array(tab,float); return np.interp(z,a[:,0],a[:,1])
def steps(x,n): return np.floor(x*n)/n
def diamonds(x,y,w,h): return np.abs(((x/w)%1)-.5)*2+np.abs(((y/h)%1)-.5)*2
class Mesh(Mesh):
    """Remembers of every point what it is: 1 a good side, 2 a good side lined with LINING, 0 an inside or a hem. The lighter copy has only the good sides, and the shader paints their backs."""
    def add(s,v,*a,**k): s.role=getattr(s,"role",[]); s.role.append(np.full(len(v),next(getattr(s,"plan",iter(())),1))); super().add(v,*a,**k)
_sheet=sheet
def sheet(M,*a,lining=None,**k): M.plan=iter([2 if lining==LINING else 1,0,0,0]); r=_sheet(M,*a,lining=lining,**k); M.plan=iter(()); return r
class Relief(Relief):
    """Coarser than those of wear.py: ten whole sets of clothes share one picture."""
    def __init__(s,w,h,wide,tall,wrap=False): super().__init__(max(int(w*FINE),16),max(int(h*FINE),16),wide,tall,wrap)
FINE=.66
class Atlas:
    """One picture for all of them, twice as tall as wide, written at once in the size it is saved in. Keeps nothing but small numbers, so that it fits into 8 GB."""
    W,H=4096,8192
    def __init__(s): s.all=[]; s.y=0
    def put(s,r):
        q=np.stack([r.painted(),np.clip(r.m,0,1),np.full_like(r.m,.5),1-np.clip(r.glow,0,1)],-1); by=lambda a: (np.clip(a,0,1)*255).astype(np.uint8); s.all.append((r.w,r.h,by(q),by(r.normal()*.5+.5))); r.U=r.V=r.m=r.glow=r.tone=None; return np.array([(len(s.all)-1)*4.,0,1,1])
    def lay(s):
        g=6; sky=np.zeros(s.W,int); s.rects=[None]*len(s.all); s.p=np.zeros((s.H//2,s.W//2,4),np.uint8); s.p[...,0]=127; s.p[...,3]=255; s.n=np.zeros((s.H//2,s.W//2,3),np.uint8); s.n[...]=(127,127,255); even=lambda n: n+n%2; asked=sum((w+2*g)*(h+2*g) for w,h,_,_ in s.all)/s.W/s.H
        for i in sorted(range(len(s.all)),key=lambda i:(-s.all[i][1],-s.all[i][0])):
            w,h,p,n=s.all[i]; W,H=even(w+2*g),even(h+2*g); y0,x0=min((int(sky[x:x+W].max()),x) for x in range(0,s.W-W+1,8)); assert y0+H<=s.H,f"the picture is full at {i}, {asked:.2f} of it asked for"; sky[x0:x0+W]=y0+H
            for to,a in((s.p,p),(s.n,n)): a=np.pad(a,((g,H-h-g),(g,W-w-g),(0,0)),mode="edge").astype(np.uint16); to[y0//2:(y0+H)//2,x0//2:(x0+W)//2]=(a[::2,::2]+a[1::2,::2]+a[::2,1::2]+a[1::2,1::2])//4
            s.rects[i]=((x0+g)/s.W,(y0+g)/s.H,w/s.W,h/s.H); s.all[i]=(w,h,None,None)
        s.y=f"{sky.max()/s.H:.2f}, {asked:.2f} asked for"
    find=wear.Atlas.find
wear.Atlas=Atlas
class Folk(Wear):
    follow=.78          # how much of a skirt goes with the leg under it
    def mesh(s,name): return s.out.setdefault(name,Mesh(s.b))
    def skirt(s,P):
        """The swinging bones, and in front partly the leg that is under it: a knee lifts cloth."""
        w=super().skirt(P); p=P.reshape(-1,3); ix={n:i for i,n in enumerate(s.b.names)}; z=p[:,2]; r=np.hypot(p[:,0],p[:,1]); fr=smooth(-.55,.35,-p[:,1]/np.maximum(r,1e-6)); m=s.follow*smooth(.98,.80,z)*(.25+.75*fr); left=smooth(-.05,.05,p[:,0]); mid=J["calf_l"][2]+.04-.11*fr; knee=smooth(mid+.13,mid-.13,z)*(.75-.25*fr); w=w*(1-m)[:,None]
        for l,f in(("l",left),("r",1-left)): w[:,ix["thigh_"+l]]+=m*f*(1-knee); w[:,ix["calf_"+l]]+=m*f*knee
        return w
    def put(s,name,P,r,a,b,wrap=False,**k):
        """A sheet with its good side out, whichever way round it was laid."""
        N=grid_normals(P,wrap); c=P.mean((0,1)) if k.pop("solid",False) else np.array([0,0,0]); o=P-c; o=o*[1,1,0] if not c.any() else o; flip=(N*o).sum()<0
        if k.pop("turned",False): flip=not flip
        return sheet(s.mesh(name),s.A,P,r,a,b,wrap,turn=flip,**k)
    def skirted(s,name,P,r,a,b,wrap=False,hold=None,**k): return s.put(name,P,r,a,b,wrap,w=(hold or s.skirt)(P) if not k.get("dye") else None,**k)
    def hanging(s,holds,f):
        """Runs f with everything that is sewn in it held by these bones."""
        old=s.b.hold; s.b.hold=lambda p,keep=None: holds(p)
        try: f()
        finally: s.b.hold=old
    def wrapped(s,name,low,left=LEFT,off=.0125,seed=51,trim=None):
        """A top that closes left over right, from the neck to below the belt."""
        zs=np.r_[np.linspace(1.545,1.44,16),np.linspace(1.42,low,30)]; a=curve(left,zs); b=360-a; s.wide(); nu=100; u=np.linspace(0,1,nu); th=a[:,None]+(b-a)[:,None]*u; o=off+.005*smooth(1.2,1.34,zs)*(1-smooth(1.42,1.5,zs))-.003*np.exp(-((zs-1.06)/.07)**2)-(.006*np.exp(-((zs-1.135)/.075)**2) if HER else 0)
        P=s.surf(np.repeat(zs[:,None],nu,1),th,o[:,None]+.007*(1-smooth(40,80,th))); r=Relief(1700,900,1.10,.58); z=np.interp(r.V,np.linspace(0,1,len(zs)),zs)
        folds(r,[(.25,.18,1.0,2),(.75,.18,1.0,2)],seed,8,.014,.0065,(.10,.22)); folds(r,[(.22,.84,1.2,1),(.5,.84,1.2,1),(.78,.84,1.2,1),(.25,.72,1.0,0),(.75,.72,1.0,0)],seed+1,9,.011,.0055,(.10,.22),.5); folds(r,[(.5,.22,.8,1)],seed+2,6,.017,.005,(.15,.3)); folds(r,[(.06,.35,.9,0),(.94,.35,.7,0)],seed+3,7,.012,.005,(.10,.25),.9)
        r.z+=.0005*r.noise(.03,seed); r.groove((r.U-.5)*r.wide,.0014,.0016)
        if trim: trim(r,z)
        s.put(name,P,r,MAIN,METAL,lining=LINING,thick=.004,keep=("spine","pelvis","neck","clavicle","upperarm")); s.R=s.keep
    def crossing(s,name,w,left=LEFT,low=1.00,off=.019,a=SECOND,b=METAL,woven=True,inner=0.0,right=1.06):
        """The band of a crossed collar: up the right side, round the back of the neck, and down over it on the left."""
        q=[(z,t) for z,t in left if z>low]; q=[(low,curve(left,low))]+q; p=[(t,z) for z,t in q]+[(95,1.558),(140,1.566),(180,1.568),(220,1.566),(265,1.558)]+[(360-t,z) for z,t in q[::-1] if z>right]
        k=np.array(p,float); d=np.diff(k,axis=0)*[.0026,1]; L=np.r_[0,np.cumsum(np.hypot(d[:,0],d[:,1]))]; n=130; t=np.linspace(0,L[-1],n); th,z=[nd.gaussian_filter1d(np.interp(t,L,k[:,i]),2.2,mode="nearest") for i in(0,1)]
        s.wide(); c=s.surf(np.minimum(z,1.55),th,off-inner+.0075*(1-smooth(40,80,th))+.004*smooth(1.50,1.55,z)); c[:,2]=z; s.R=s.keep; c=nd.gaussian_filter1d(c,1.4,axis=0,mode="nearest"); T=np.gradient(c,axis=0); T/=np.linalg.norm(T,axis=1)[:,None]; a_=np.radians(th); O=np.stack([np.sin(a_),-np.cos(a_),0*a_],1); O[:,2]=.35*smooth(1.44,1.53,z)*(1-smooth(60,110,np.minimum(th,360-th))); O-=T*(O*T).sum(1)[:,None]; O/=np.linalg.norm(O,axis=1)[:,None]; S_=np.cross(O,T)
        v=np.linspace(-.5,.5,7)[:,None,None]; P=c[None]+S_[None]*w*v+O[None]*(.0035*(1-(2*v)**4)); P[...,1]+=.010*smooth(1.53,1.58,P[...,2])*(P[...,1]<0); wide=float(np.linalg.norm(np.diff(c,axis=0),axis=1).sum()); r=Relief(int(1500*wide),int(1500*w),wide,w); x=r.U*wide; y=r.V*w; e=np.minimum(y,w-y); r.piping(e-.0025,.0026,.0018,mask=woven); r.groove(y-w*.5,.0012,.0008) if not woven else motif(r,y-w*.16,x,.034,w*.68); folds(r,[(.5,.5,.35,0),(.2,.5,.3,0),(.8,.5,.3,0)],61,5,.010,.002,(.04,.1))
        s.put(name,P,r,a,b,lining=a,thick=.0035,keep=("spine","neck","clavicle","pelvis"),lift=False)
    def sleeved(s,name,l,end=1.0,wide=.040,fall=.15,box=.8,seed=71,hem=.030,woven=True):
        """A wide sleeve. Its mouth hangs under the arm, on strings of its own (sleeve_l_0 and _1)."""
        f=1 if l=="l" else -1; lim="arm_"+l; q,U,V,R_,k_,L,d=s.limb[lim]; nv,nu=44,49; v=np.linspace(0,end,nv); k=k_[1]; op=smooth(k-.10,end,v); off=.0095+.004*np.exp(-((v-k)/.07)**2)+wide*op; P=s.tube(lim,0,end,nv,nu,off); mid=P[:,:-1].mean(1,keepdims=True); cap=(.55+.45*np.sqrt(np.clip(1-(1-np.clip(v/.13,0,1))**2,0,1)))[:,None,None]; P=mid+(P-mid)*cap; P0=P
        D=np.stack([np.interp(v*(len(q)-1),np.arange(len(q)),d[:,i]) for i in range(3)],1); dn=-D*(D@np.array([0,0,-1.]))[:,None]+[0,0,-1.]; dn/=np.linalg.norm(dn,axis=1)[:,None]; o=P-mid; o/=np.maximum(np.linalg.norm(o,axis=2,keepdims=True),1e-9); below=np.clip((o*dn[:,None]).sum(2),0,1)**box; drop=(fall*op[:,None]**1.25)*below; P=P+dn[:,None]*drop[...,None]; flat=np.cross(D,dn); side=((P-mid)*flat[:,None]).sum(2); P-=flat[:,None]*(side*(.20 if HER else .30)*np.clip(drop/max(fall,1e-6),0,1))[...,None]
        def holds(p):
            d_,i_=near.query(p,4); d_=1/(d_+1e-4); w=(at_arm[i_]*d_[...,None]).sum(1)/d_.sum(1)[:,None]; ix={n:i for i,n in enumerate(s.b.names)}; e,h=J["lowerarm_"+l],J["hand_"+l]; ax=unit(h-e); g=np.array([0,0,-1.]); g=unit(g-ax*(g@ax)); u=((p-e)@g-.040)/.27; al=np.clip(((p-e)@ax)/np.linalg.norm(h-e),0,2); m=np.clip(u*3.2,0,1)*smooth(.05,.45,al); z=np.clip(u*2-.5,0,1); w=w*(1-m)[:,None]; w[:,ix[f"sleeve_{l}_0"]]+=m*(1-z); w[:,ix[f"sleeve_{l}_1"]]+=m*z; return w
        # what hangs is held where it hangs from: the nearest skin would be the chest for one wall and the arm for the other
        at_arm=s.b.hold(P0.reshape(-1,3),("spine","clavicle","upperarm","lowerarm","hand")); near=cKDTree(P.reshape(-1,3)); r=Relief(900,1000,.46,.58,True); y=r.V*r.tall; kv=k/end; folds(r,[(.0,kv+.02,1.0,0),(.5,kv-.05,.6,0),(.03,kv+.16,.8,0)],seed,8,.013,.0055,(.22,.5),.45); folds(r,[(.75 if f>0 else .25,.03,1.0,2),(.25 if f>0 else .75,.05,1.0,2)],seed+1,7,.013,.006,(.12,.3)); folds(r,[(.2,.62,.9,1),(.7,.60,.9,1),(.95,.6,.8,1)],seed+2,6,.016,.006,(.2,.35))
        r.groove((r.U-.5)*r.wide,.0013,.0014); e=r.tall-y; r.piping(e-hem,.003,.0022,mask=woven); r.piping(e-.003,.003,.0022,mask=woven); motif(r,e-.008,r.U*r.wide,.0328,hem-.012) if woven else None; cv=(1-hem/r.tall,)
        s.hanging(holds,lambda: setattr(s,"slv_"+name[:9],s.put(name,P,r,MAIN,METAL,True,rect=getattr(s,"slv_"+name[:9],None),lining=LINING,thick=.003,cutv=cv,dye=lambda v_,u_: SECOND if v_>cv[0] else MAIN)))
    def tight(s,name,l,dye=UNDER,v0=.60,end=.985):
        """The sleeve of what is worn beneath, to be seen in the mouth of a wide one."""
        v=np.linspace(v0,end,20); P=s.tube("arm_"+l,v0,end,20,33,.0045); r=Relief(420,420,.30,.36,True); folds(r,[(.3,.5,.8,0),(.8,.7,.8,0),(.5,.9,.8,0)],77,7,.010,.004,(.2,.5)); r.piping(r.tall-r.V*r.tall-.004,.0035,.002,False); s.tgt=s.put(name,P,r,dye,dye,True,rect=getattr(s,"tgt",None),keep=("lowerarm","upperarm","hand"))
    def round_skirt(s,name,hem,a=-38,b=398,z0=1.045,flare=.19,waves=9,deep=.030,hemw=.050,seed=81,out=.016,nu=120,nv=34,dyes=(MAIN,SECOND),pattern=None,woven=True,strokes=12,thick=.0075,inside=LINING):
        """Cloth from the belt down, in folds that open towards the hem; where it meets itself in front the left side lies on top."""
        u=np.linspace(0,1,nu); v=np.linspace(0,1,nv); Z=z0+(hem-z0)*np.repeat(v[:,None],nu,1); d=z0-Z; T=np.repeat((a+(b-a)*u)[None],nv,0); fold=np.sin(np.radians(T)*waves+.15*seed)*deep*(d/.5)**1.05+np.sin(np.radians(T)*waves*2+.4*seed)*deep*.28*(d/.5); base=s.surf(np.maximum(Z,.94),T,out); k=np.radians(T); o=np.stack([np.sin(k),-np.cos(k),0*k],-1); P=base+o*(flare*d+.026*(1-np.exp(-d/.10))+fold+((.010+.020*smooth(0,.3,d))*(1-smooth(a+66,a+120,T)) if b-a>361 else 0))[...,None]; P[...,2]=Z
        L=z0-hem; wide=float(np.linalg.norm(np.diff(P[nv//2],axis=0),axis=1).sum()); r=Relief(int(1150*wide),int(1150*L),wide,L,b-a==360); x=r.U*wide; y=r.V*L; g=np.random.default_rng(seed); e=(np.minimum(np.minimum(x,wide-x),L-y) if b-a!=360 else L-y)
        for i in range(strokes): u0=g.uniform(.03,.97); r.stroke([(u0,g.uniform(0,.08)),(u0+g.normal(0,.012),.4),(u0+g.normal(0,.02),g.uniform(.65,1.0))],g.uniform(.012,.024),g.uniform(.004,.008),taper=(.1,.4))
        folds(r,[(.15,.02,.8,1),(.4,.02,.8,1),(.65,.02,.8,1),(.9,.02,.8,1)],seed,9,.010,.0045,(.12,.3))
        if pattern: pattern(r,x,y,L)
        if hemw: r.piping(e-hemw,.0030,.0022,mask=woven); r.piping(e-.003,.0030,.0022,mask=woven); low=L-y; motif(r,np.where(low<hemw,low-.010,-1),x,wide/round(wide/.034),hemw*.60) if woven else None
        cu=(hemw/wide,1-hemw/wide) if b-a!=360 and hemw else (); cv=(1-hemw/L,) if hemw else (); dye=(lambda v_,u_: dyes[1] if v_>cv[0] or cu and (u_<cu[0] or u_>cu[1]) else dyes[0]) if hemw else None
        s.hanging(lambda p: s.skirt(p),lambda: s.put(name,P,r,dyes[0],METAL if not pattern else dyes[2],b-a==360,lining=inside,thick=thick,cutv=cv,cutu=cu,dye=dye))
    def sash(s,name,z,h,off=.030,dye=SECOND,edge=METAL,seed=91,turns=3):
        """Cloth wound round the waist, one turn over the other."""
        nu=97; th=np.linspace(0,360,nu); t=np.linspace(0,1,13)[:,None]; zz=z+h*(.5-t)+.006*np.sin(np.radians(th*1+40)); P=s.surf(zz,th,off+.004*np.sin(np.pi*t)**.5-.004*(HER)+.0025*((t*turns)%1)); P[...,2]=zz; r=Relief(1500,int(1600*h),1.0,h,True); y=r.V*h; x=r.U
        for i in range(1,turns): r.groove(y-h*i/turns-.004*np.sin(x*2*np.pi+i*2.0),.0022,.0026)
        folds(r,[(.1,.3,.8,0),(.35,.6,.8,0),(.62,.35,.8,0),(.85,.7,.8,0)],seed,8,.009,.0032,(.15,.4),.18); e=np.minimum(y,h-y); r.piping(e-.0035,.0026,.0018,mask=edge is not None); s.put(name,P,r,dye,edge if edge is not None else dye,True,lining=dye,thick=.004,keep=("pelvis","spine_01"),lift=False)
    def ends(s,name,t0,z0,long,w=.052,off=.050,dye=SECOND,edge=METAL,lean=6,seed=95,out=.21,nu=7):
        """What hangs down from a knot."""
        nv=22; v=np.linspace(0,1,nv)[:,None]; u=np.linspace(-.5,.5,nu); z=z0-long*v; c=s.surf(np.maximum(z,.94),t0+lean*v,off)[:,0]; c=c if c.ndim==2 else c; a_=np.radians(t0+lean*v[:,0]); o=np.stack([np.sin(a_),-np.cos(a_),0*a_],1); x_=np.stack([np.cos(a_),np.sin(a_),0*a_],1); d=long*v; P=c[:,None]+x_[:,None]*(u[None]*w*(.55+.45*np.minimum(v*4,1)))[...,None]+o[:,None]*(out*d+.012*np.sin(v*9+seed)+.007*np.cos(u*9)[None]*v)[...,None]; P[...,2]=z
        r=Relief(int(1500*w),int(1100*long),w,long); x=r.U*w; y=r.V*long; e=np.minimum(np.minimum(x,w-x),9); r.stroke([(.3,0),(.4,.4),(.35,1)],.010,.004); r.stroke([(.7,0),(.62,.5),(.7,1)],.010,.003); r.piping(e-.003,.0022,.0016,mask=edge is not None); low=long-y; 
        if edge is not None: motif(r,np.where(low<.06,low-.014,-1),x,w/2,.032); r.piping(low-.010,.002,.001); r.piping(low-.052,.002,.001)
        s.skirted(name,P,r,dye,edge if edge is not None else dye,lining=dye,thick=.003)
    def knot(s,name,t0,z,size=.030,off=.040,dye=SECOND):
        n=17; a=np.linspace(0,2*np.pi,n); c=s.surf(z,t0,off); k=np.radians(t0); o=np.array([np.sin(k),-np.cos(k),0]); x=np.array([np.cos(k),np.sin(k),0]); up=np.array([.25*x[0],.25*x[1],1]); up/=np.linalg.norm(up); P=np.array([c+np.outer(np.cos(a)*size*q,x)+np.outer(np.sin(a)*size*.80*q,up)+o*h*size for q,h in((.9,-.35),(1.06,.1),(.92,.50),(.55,.72),(.02,.78))]); r=Relief(240,120,.18,.06,True); folds(r,[(.2,.5,.8,1),(.7,.5,.8,1)],5,6,.008,.003,(.3,.6)); s.put(name,P,r,dye,dye,True,keep=("pelvis","spine_01"),lift=False,solid=True)
    def disc(s,name,p,o,size,dye=METAL,keep=("pelvis",),w=None,hole=.35,thick=.006):
        """A flat ring with a hole, of stone or metal."""
        o=unit(np.asarray(o,float)); x=unit(np.cross([0,0,1.],o)); up=np.cross(o,x); a=np.linspace(0,2*np.pi,25); P=np.array([p+np.outer(np.cos(a)*size*q,x)+np.outer(np.sin(a)*size*q,up)+o*h for q,h in((hole,0),(hole+.06,thick),(.94,thick),(1,thick*.5),(.98,0))]); r=Relief(300,90,.15,.04,True); r.groove((r.V-.45)*r.tall,.002,.0012); k=np.abs(((r.U*8)%1)-.5); r.z+=.0008*(k<.2)*(r.V>.25)*(r.V<.7); N=grid_normals(P,True); P=P if (N@o).mean()>0 else P[:,::-1]; sheet(s.mesh(name),s.A,P,r,dye,dye,True,keep=keep,w=w(P) if w else None,lift=False)
    # ---- the murim robe: long, with wide sleeves, a broad woven collar and a sash that is wound three times
    def robe(s):
        n="robe"; s.wrapped(n,1.018,off=.0125,seed=51); s.crossing(n,.030,low=1.31,off=.0150,a=UNDER,b=UNDER,woven=False,left=[(z,t-9*(z<1.5)) for z,t in LEFT],right=1.33); s.crossing(n,.056,low=1.02,off=.0200)
        for l in "lr": s.sleeved(n+"_sleeve_"+l,l,end=1.0,wide=.038,fall=.155); s.tight(n+"_sleeve_"+l,l)
        s.round_skirt(n,.135,flare=.175,deep=.030); s.sash(n,1.050,.098); s.knot(n,-34,1.045); s.ends(n,-38,1.035,.50,seed=95); s.ends(n,-29,1.035,.38,seed=97,lean=3)
        p=s.surf(.94,58,.052); k=np.radians(58); o=np.array([np.sin(k),-np.cos(k),0]); s.disc(n,p+[0,0,-.03],o,.026,METAL,w=lambda P: s.skirt(P)); s.ends(n,58,1.02,.055,w=.008,off=.040,dye=METAL,edge=None,lean=0); s.ends(n,58,.885,.13,w=.020,off=.058,dye=SECOND,edge=None,lean=0)
    # ---- the wrapped jacket with square sleeves, tucked into trousers as wide as a skirt, pleated, with a stiff board at the back
    def wide_leg(s,name,l,hem=.168,z0=1.085,flare=.165,seed=101):
        """One leg of the trousers: the outside is half a skirt, the inside a wall of cloth that the other leg has as well, so the two part only when the legs do."""
        f=1 if l=="l" else -1; nv,na,ni=40,57,13; v=np.linspace(0,1,nv); z=z0+(hem-z0)*v; d=z0-z; th=np.linspace(-4,184,na); Z=np.repeat(z[:,None],na,1); T=np.repeat(th[None],nv,0); base=s.surf(np.maximum(Z,.93),f*T,.021); k=np.radians(f*T); o=np.stack([np.sin(k),-np.cos(k),0*k],-1)
        q=np.interp(th,[-4,0,14,28,42,56,120,150,184],[0,0,1,2,3,4,4.6,6,7]); saw=(q%1); pleat=(.5-saw)*.017*smooth(0,.25,d)[:,None]*(1-.55*smooth(56,75,T)*(1-smooth(118,130,T)))
        P=base+o*(flare*d+.022*(1-np.exp(-d/.10)))[:,None,None]+o*(pleat+.010*np.sin(np.radians(T)*7+seed)*smooth(.3,.9,d)[:,None])[...,None]; P[...,2]=Z; side=np.abs(P[...,0]); P[...,0]=f*np.maximum(side,.003+.012*smooth(.1,.5,d)[:,None]); a,b=P[:,-1],P[:,0]; t=np.linspace(0,1,ni+2)[1:-1]; wall=a[:,None]*(1-t)[None,:,None]+b[:,None]*t[None,:,None]; wall[...,0]=f*(.004+.020*np.sin(np.pi*t)[None]*-.15); P=np.concatenate([P,wall,P[:,:1]],1); P=P if f>0 else P[:,::-1]
        L=z0-hem; wide=float(np.linalg.norm(np.diff(P[nv*2//3],axis=0),axis=1).sum()); r=Relief(int(1000*wide),int(1000*L),wide,L,True); x=r.U if f>0 else 1-r.U; y=r.V*L; seg=np.linalg.norm(np.diff(P[nv*2//3] if f>0 else P[nv*2//3][::-1],axis=0),axis=1); at=np.r_[0,np.cumsum(seg)]; at/=at[-1]; g=np.arange(P.shape[1])/(P.shape[1]-1)
        for edge in(14,28,42,56,135,150,167): u0=float(np.interp(edge,th,g[:na])); r.groove((x-u0)*wide,.0035,.0042); r.z+=.0022*np.exp(-(((x-u0)*wide-.010)/.006)**2); r.tone-=.05*np.exp(-(((x-u0)*wide+.006)/.006)**2)
        folds(r,[(.45,.05,.7,1),(.55,.45,.8,0)],seed,7,.014,.005,(.15,.35)); r.z+=.0004*r.noise(.03,seed); e=L-y; r.groove(e-.030,.0016,.0012); r.stitch(e-.030,along=x*wide)
        def holds(p):
            ix={n:i for i,n in enumerate(s.b.names)}; w=np.zeros((len(p),len(s.b.names))); z=p[:,2]; hip=smooth(.99,.84,z); fr=smooth(-.05,.07,J["calf_"+l][1]-p[:,1]); mid=J["calf_"+l][2]+.05-.13*fr; kn=smooth(mid+.11,mid-.11,z)*(.9-.15*fr); sk=Wear.skirt(s,p); loose=hip*(.30-.18*fr); w[:,ix["pelvis"]]=1-hip; w[:,ix["thigh_"+l]]=hip*(1-kn); w[:,ix["calf_"+l]]=hip*kn; return w*(1-loose)[:,None]+sk*loose[:,None]
        s.hanging(holds,lambda: s.put(name,P,r,UNDER,UNDER,True,lining=UNDER,thick=.006))
    def kimono(s):
        n="kimono"; left=[(.96,-26),(1.10,-15),(1.20,-4),(1.30,10),(1.40,24),(1.48,38),(1.545,58)]; s.wrapped(n,1.03,left=left,off=.0115,seed=151); s.crossing(n,.030,left=[(z,t-8*(z<1.5)) for z,t in left],low=1.31,off=.0140,a=LINING,b=LINING,woven=False,right=1.33); s.crossing(n,.042,left=left,low=1.06,off=.0185,a=SECOND,b=SECOND,woven=False,right=1.12)
        for l in "lr": s.sleeved(n+"_sleeve_"+l,l,end=.84,wide=.046,fall=.225,box=.60 if HER else .48,seed=171,hem=.016,woven=False); s.tight(n+"_sleeve_"+l,l,dye=LINING,v0=.60,end=.90)
        for l in "lr": s.wide_leg(n+"_legs",l)
        m=n+"_legs"; s.sash(m,1.075,.040,off=.027,dye=UNDER,edge=None,turns=2,seed=191)
        t=np.linspace(0,1,10)[:,None]; a=np.linspace(-1,1,21); z=1.150-.085*t-.010*np.abs(a)**3*(1-t); th=180+a*(25+13*t); P=s.surf(z,th,.026+.003*t); P[...,2]=z; r=Relief(420,170,.25,.09); e=np.minimum(np.minimum(r.U*.25,(1-r.U)*.25),np.minimum(r.V*.09,(1-r.V)*.09)); r.piping(e-.0035,.003,.002,False); r.stitch(e-.009,along=r.U*.25+r.V*.09); s.put(m,P,r,UNDER,UNDER,lining=UNDER,thick=.005,keep=("spine_01","pelvis"),lift=False)
        for dz,sl in((.004,.012),(-.016,-.006)): w=.018; th=np.linspace(-75,75,41); t=np.linspace(-.5,.5,5)[:,None]; z=1.072+dz+sl*np.abs(np.sin(np.radians(th)))-t*w; P=s.surf(z,th,.034); P[...,2]=z; r=Relief(700,60,.5,w); y=r.V*w; r.piping(np.minimum(y,w-y)-.002,.002,.0012,False); s.put(m,P,r,UNDER,UNDER,lining=UNDER,thick=.003,keep=("pelvis","spine_01"),lift=False)
        s.knot(m,0,1.066,size=.019,off=.040,dye=UNDER); s.ends(m,-7,1.060,.30,w=.024,off=.046,dye=UNDER,edge=None,lean=-5,seed=111); s.ends(m,7,1.060,.26,w=.024,off=.046,dye=UNDER,edge=None,lean=5,seed=112)
    # ---- the thin shirt, open at the neck, sewn with leaves and suns down the front, and a woven cloth tied round the hips
    def leaves(s,r,x,y,w,top,low):
        """Two rows of leaves on a stem, a sun between every four, inside a strip w wide. x from its middle."""
        on=(y>top)&(y<low)&(np.abs(x)<w*.5); p=.046; q=((y-top)/p)%1; i=np.floor((y-top)/p).astype(int); m=np.zeros_like(r.z); m=np.maximum(m,np.exp(-((x-.0025*np.sin(y*68))/.0011)**2))
        for sd in(1,-1):
            for o in(.25,.75): X=(x*sd-.0125)/.0118; Y=(q-o)*p/.0068-X*.9; m=np.maximum(m,smooth(1.12,.80,X**2+Y**2)*(1-.8*np.exp(-(Y/.16)**2)))
        sun=(i%4==3); R_=np.hypot(x,(q-.5)*p); a=np.arctan2(x,(q-.5)*p); star=smooth(1.1,.85,R_/(.0125+.0035*np.cos(a*8)))*(1-smooth(.95,.7,np.abs(R_-.0055)/.0012)); m=np.where(sun,star,m); e=np.minimum(np.abs(np.abs(x)-w*.43),9); m=np.maximum(m,np.exp(-(e/.0011)**2)); dots=(np.hypot(np.abs(x)-w*.49,((y/.009)%1-.5)*.009)<.0021); m=np.maximum(m,dots); k=nd.gaussian_filter((m*on).astype(np.float32),.6); r.m=np.maximum(r.m,k); r.z+=.0009*k
    def weave(s,r,x,y,L):
        """Bands of stepped diamonds between lines, the way a narrow loom makes them."""
        for c,h in((.055,.070),(.165,.070),(.275,.070),(.385,.070)):
            if c+h/2>L: continue
            t=(y-c)/h; on=np.abs(t)<.5; X=np.abs(((x/(r.wide/round(r.wide/.062)))%1)-.5)*2; Y=np.floor(np.abs(t)*2*7)/7; d=np.floor(X*7)/7+Y; k=(((d>.38)&(d<.62))|(d<.16)|((d>.92)&(d<1.12)))&on; l=(np.abs(np.abs(t)-.56)<.030)|(np.abs(np.abs(t)-.66)<.016); r.m=np.maximum(r.m,nd.gaussian_filter((k|l).astype(np.float32),.7))
    def barong(s):
        n="barong"; zs=np.r_[np.linspace(1.535,1.40,18),np.linspace(1.385,1.022,28)]; a=curve([(.90,1.2),(1.40,1.4),(1.43,7),(1.47,17),(1.505,29),(1.535,50)],zs-(.012 if HER else 0)); nu=100; u=np.linspace(0,1,nu); th=a[:,None]+(360-2*a)[:,None]*u; s.wide(); o=.013+.007*smooth(1.25,1.36,zs)*(1-smooth(1.42,1.5,zs))+.004*np.exp(-((zs-1.15)/.08)**2)-(.004*np.exp(-((zs-1.135)/.075)**2) if HER else 0); P=s.surf(np.repeat(zs[:,None],nu,1),th,o[:,None]); s.R=s.keep; r=Relief(2000,1000,1.12,.57); y=r.V*r.tall; x=np.minimum(r.U,1-r.U)*r.wide
        folds(r,[(.25,.16,1.0,2),(.75,.16,1.0,2)],201,8,.016,.006,(.12,.25)); folds(r,[(.25,.80,1.2,1),(.5,.80,1.2,1),(.75,.80,1.2,1),(.2,.55,.7,0),(.8,.55,.7,0)],202,8,.013,.0055,(.12,.25),.5); s.leaves(r,x-.046,y,.062,.050,.47); s.leaves(r,np.abs(r.U-.5)*r.wide-.0,y,.054,.060,.20); r.piping(x-.0035,.0032,.0018); r.groove(x-.0095,.0012,.0012); but=np.hypot(x-.0005,((y-.19)%.062)-.031)<.0052; r.m=np.maximum(r.m,(but&(y>.16)).astype(np.float32)); r.z+=.002*(but&(y>.16))
        s.put(n,P,r,MAIN,SECOND,lining=MAIN,thick=.003,keep=("spine","pelvis","neck","clavicle","upperarm"))
        # the collar: turned down, two points
        m=61; th=np.linspace(26,334,m); q=np.abs(th-180)/154; t=np.linspace(0,1,9)[:,None]; s.wide(); zt=1.562-.052*q**3; foot=zt-.008; pt=.030+.034*smooth(.72,1.0,q); z=zt-t*pt; P=s.surf(np.minimum(z,1.552),th,.014+.011*np.sin(np.pi*np.minimum(t*.9+.12,1))+.006*t+.004*q); P[...,2]=z; s.R=s.keep; r=Relief(900,130,.46,.06); e=np.minimum(np.minimum(r.U,1-r.U)*.46,(1-r.V)*.06); r.piping(e-.0025,.0022,.0014); k=np.hypot(np.minimum(r.U,1-r.U)*.46-.026,(1-r.V)*.06-.022); r.m=np.maximum(r.m,((np.abs(k-.010)<.0013)|(k<.0035)).astype(np.float32)); s.put(n,P,r,MAIN,SECOND,lining=MAIN,thick=.003,keep=("spine_03","neck","clavicle"),lift=False)
        for l in "lr":
            f=1 if l=="l" else -1; end=.965; nv=44; v=np.linspace(0,end,nv); k=s.limb["arm_"+l][4][1]; off=.0095+.006*np.exp(-((v-k)/.09)**2)+.009*np.exp(-((v-.86)/.06)**2)-.004*smooth(.90,.94,v); P=s.tube("arm_"+l,0,end,nv,41,off); cap=(.55+.45*np.sqrt(np.clip(1-(1-np.clip(v/.13,0,1))**2,0,1)))[:,None,None]; mid=P[:,:-1].mean(1,keepdims=True); P=mid+(P-mid)*cap; r=Relief(800,950,.42,.56,True); y=r.V*r.tall; kv=k/end
            folds(r,[(.0,kv+.02,1.0,0),(.5,kv-.05,.6,0),(.03,kv+.16,.8,0),(.2,.86,1.2,1),(.7,.86,1.2,1)],211,8,.013,.0055,(.14,.4),.45); folds(r,[(.75 if f>0 else .25,.03,1.0,2),(.25 if f>0 else .75,.05,1.0,2)],212,7,.013,.006,(.12,.3)); e=r.tall-y; r.piping(e-.046,.003,.0022); r.piping(e-.003,.003,.0018); X=((r.U*12)%1-.5)*.035; R_=np.hypot(X,e-.025); k_=nd.gaussian_filter((((np.abs(R_-.0105)<.0014)|(R_<.0042)|(np.abs(np.abs(X)-.0168)<.0009))&(e<.043)&(e>.006)).astype(np.float32),.6); r.m=np.maximum(r.m,k_); s.brg=s.put(n,P,r,MAIN,SECOND,True,rect=getattr(s,"brg",None),lining=MAIN,thick=.003,keep=("spine","clavicle","upperarm","lowerarm","hand"))
        w=n+"_wrap"; s.round_skirt(w,.600,a=-50,b=372,z0=1.045,flare=.16,waves=7,deep=.022,hemw=.020,seed=221,out=.023,dyes=(SECOND,LINING,UNDER),pattern=s.weave,woven=False,strokes=9); s.sash(w,1.045,.060,off=.033,dye=SECOND,edge=UNDER,turns=2,seed=231); s.knot(w,-48,1.040,size=.026,off=.044); s.ends(w,-55,1.030,.24,w=.060,off=.050,edge=UNDER,lean=-8,seed=233); s.ends(w,-43,1.030,.19,w=.050,off=.054,edge=UNDER,lean=4,seed=234)
        s.bare["chest"]=s.neck_
    # ---- the wool tunic to the knee, with woven borders, and a pelt over the shoulders
    def norse(s):
        n="norse"; zs=np.r_[np.linspace(1.542,1.44,14),np.linspace(1.42,.985,28)]; s.wide(); o=.0125+.005*smooth(1.2,1.34,zs)*(1-smooth(1.42,1.5,zs))-(.006*np.exp(-((zs-1.135)/.075)**2) if HER else 0); P=s.round(zs,0*zs+180,0*zs+540,o,93); s.R=s.keep; r=Relief(1700,900,1.10,.57,True); y=r.V*r.tall; x=(r.U-.5)*r.wide
        folds(r,[(.25,.18,1.0,2),(.75,.18,1.0,2),(.0,.2,.8,1)],241,8,.016,.006,(.10,.22)); folds(r,[(.1,.84,1.2,1),(.35,.84,1.2,1),(.6,.84,1.2,1),(.85,.84,1.2,1),(.25,.72,1.0,0),(.75,.72,1.0,0)],242,8,.013,.0055,(.10,.22),.5); tw=np.sin((r.U*r.wide+y)*2*np.pi/.0045); r.tone+=.022*tw; r.z+=.0006*r.noise(.02,7)+.0004*r.noise(.004,8)
        slit=np.maximum(np.abs(x)-.0,0); k=np.where(y<.20,np.abs(x),np.hypot(x,y-.20)); band_=(k<.034)&(k>.004); r.piping(k-.034,.003,.0022); r.groove(np.where(y<.19,x,1),.003,.003); motif(r,np.where(band_&(y<.205),k-.007,-1),y,.030,.024); r.m=np.where(y<.02,0,r.m); s.put(n,P,r,MAIN,SECOND,True,lining=LINING,thick=.004,keep=("spine","pelvis","neck","clavicle","upperarm"))
        s.round_skirt(n,.560,a=0,b=360,z0=1.020,flare=.24,waves=8,deep=.026,hemw=.056,seed=251,out=.0145,nu=121,nv=26,strokes=12)
        s.pelt(n+"_fur")
    def pelt(s,n):
        g=np.random.default_rng(7); s.wide(); s.R[s.zs>1.40]*=1.02; low=lambda th: 1.345+.030*np.cos(np.radians(th))-.055*np.exp(-(((th-180+180)%360-180)/48)**2)-.018*np.exp(-((((th-90)+180)%360-180)/40)**2)-.018*np.exp(-((((th-270)+180)%360-180)/40)**2); top=lambda th: 1.552+.010*np.cos(np.radians(th+180))
        def at_(t,th,o): z=top(th)+(low(th)-top(th))*t; p=s.surf(np.minimum(z,1.55),th,o+.022*np.sin(np.pi*np.clip(t*.75+.18,0,1))); p[...,2]=z+.006; return p
        keep=("spine_03","clavicle","upperarm","neck"); nu=73; th=np.linspace(0,360,nu); t=np.linspace(0,1,14)[:,None]; P=at_(np.repeat(t,nu,1),np.repeat(th[None],14,0),.020); r=Relief(1000,300,1.0,.24,True); hair=r.noise(.0022,11,(.5,5)); r.z+=.0011*hair; r.tone+=.07*np.tanh(hair*.8)+.06*r.noise(.03,12)*.5; s.put(n,P,r,LEATHER,LEATHER,True,lining=LEATHER,thick=.006,keep=keep,lift=False)
        q=Relief(160,160,.05,.06); q.tone+=.16*np.cos((q.U-.5)*2*np.pi)*.5-.16+.34*q.V; q.tone-=.10*(np.abs(((q.U*5+.4*q.V)%1)-.5)<.12); rect=s.A.put(q); M=s.mesh(n); V_=[];T_=[];U_=[];N_=[]; rows=[(.02,40,.046),(.20,44,.052),(.40,48,.056),(.60,50,.060),(.80,52,.066),(.97,56,.074)]
        for i,(t0,k,long) in enumerate(rows):
            for j in range(k):
                a=360*(j+.5*(i%2)+g.uniform(-.25,.25))/k; L=long*g.uniform(.75,1.25); w=long*g.uniform(.24,.36); p=at_(np.array([t0]),np.array([a]),.020)[0]; p2=at_(np.array([min(t0+.10,1.2)]),np.array([a]),.020)[0]; d=unit(p2-p); th_=np.radians(a); o=np.array([np.sin(th_),-np.cos(th_),.25]); o=unit(o-d*(o@d)); d=unit(d+o*g.uniform(.10,.34)+np.cross(d,o)*g.uniform(-.34,.34)); x=unit(np.cross(d,o)); c=len(V_); mid=p+d*L*.45+o*.012
                V_+=[p-x*w*.7,p+o*.009,p+x*w*.7,mid-x*w,mid+o*.006,mid+x*w,p+d*L+x*g.uniform(-.3,.3)*w]; U_+=[(0,0),(.5,0),(1,0),(0,.5),(.5,.5),(1,.5),(.5,1)]; T_+=[(c,c+3,c+1),(c+1,c+3,c+4),(c+1,c+4,c+2),(c+2,c+4,c+5),(c+3,c+6,c+4),(c+4,c+6,c+5)]; N_+=[unit(o-x*.7),o,unit(o+x*.7),unit(o-x*.7),o,unit(o+x*.7),unit(o+d*.3)]
        V_,T_,U_,N_=map(np.array,(V_,T_,U_,N_)); f=np.cross(V_[T_[:,1]]-V_[T_[:,0]],V_[T_[:,2]]-V_[T_[:,0]]); T_=np.where(((f*N_[T_[:,0]]).sum(1)<0)[:,None],T_[:,::-1],T_); root=np.repeat(V_[1::7],7,0); M.add(V_,T_,np.stack([rect[0]+U_[:,0]*rect[2]*.999,rect[1]+U_[:,1]*rect[3]],1),LEATHER,LEATHER,s.b.hold(root,keep),N_); s.R=s.keep
        # one large round brooch, off the middle
        p=s.surf(1.425,17,.064); k=np.radians(17); o=np.array([np.sin(k),-np.cos(k),.15]); s.disc(n,p,o,.034,METAL,keep=("spine_03",),hole=.42,thick=.010); s.disc(n,p+o*.003,o,.013,SECOND,keep=("spine_03",),hole=.02,thick=.007)
    # ---- what several of the other six have
    bare={}
    def body(s,name,zs,off,seed,trim=None,dye=MAIN,edge=SECOND,a=None,nu=93,px=1500,lining=LINING):
        """A top that closes behind or nowhere (a None), or from angle a on the left round to the same on the right."""
        s.wide(); P=s.round(zs,0*zs+(180 if a is None else a),0*zs+(540 if a is None else 360-a),off+.005*smooth(1.2,1.34,zs)*(1-smooth(1.42,1.5,zs))-(.003*np.exp(-((zs-1.135)/.075)**2) if HER else 0),nu); s.R=s.keep; r=Relief(px,int(px*.53),1.10,abs(zs[0]-zs[-1]),a is None)
        folds(r,[(.25,.18,1.0,2),(.75,.18,1.0,2)],seed,8,.015,.006,(.10,.22)); folds(r,[(.1,.84,1.2,1),(.35,.84,1.2,1),(.6,.84,1.2,1),(.85,.84,1.2,1),(.25,.72,1.0,0),(.75,.72,1.0,0)],seed+1,8,.013,.0055,(.10,.22),.5); r.z+=.0005*r.noise(.03,seed)
        if trim: trim(r,(r.U-.5)*r.wide if a is None else np.minimum(r.U,1-r.U)*r.wide,r.V*r.tall)
        s.put(name,P,r,dye,edge,a is None,lining=lining,thick=.004,keep=("spine","pelvis","neck","clavicle","upperarm"))
    def arm(s,name,l,end,off=.0095,flare=0.0,at=.8,cuff=.05,seed=301,dye=MAIN,band=SECOND,edge=METAL,woven=False,pleats=0,wide=.42,cap0=.55):
        """A sleeve of any length, opening from "at" on."""
        f=1 if l=="l" else -1; nv=int(20+26*end); v=np.linspace(0,end,nv); k=s.limb["arm_"+l][4][1]; L=s.limb["arm_"+l][5]*end; o=off+.005*np.exp(-((v-k)/.08)**2)+flare*smooth(at*end,end,v)**1.3; P=s.tube("arm_"+l,0,end,nv,41,o); cap=(.55+.45*np.sqrt(np.clip(1-(1-np.clip(v/.13,0,1))**2,0,1)))[:,None,None]; mid=P[:,:-1].mean(1,keepdims=True); cap=cap0+(1-cap0)*(cap-.55)/.45; P=mid+(P-mid)*cap
        r=Relief(760,int(1500*L),wide,L,True); y=r.V*L; e=L-y; kv=k/end; folds(r,[(.75 if f>0 else .25,.05,1.0,2),(.25 if f>0 else .75,.06,1.0,2)]+([(.0,kv+.02,1.0,0),(.5,kv-.05,.6,0),(.03,kv+.16,.8,0)] if kv<.9 else []),seed,8,.013,.0055,(.14,.4),.45)
        if pleats: r.z+=.0016*np.sin(r.U*2*np.pi*pleats)*smooth(.06,.16,y); r.tone+=.05*np.sin(r.U*2*np.pi*pleats+.8)*smooth(.06,.16,y)
        if cuff: r.piping(e-cuff,.003,.0022,mask=edge is not None); r.piping(e-.003,.003,.0022,mask=edge is not None)
        if woven: motif(r,e-.009,r.U*wide,wide/13,cuff-.016)
        cv=(1-cuff/L,) if cuff else (); key="arm_"+name.split("_")[0]; setattr(s,key,s.put(name,P,r,dye,edge if edge is not None else dye,True,rect=getattr(s,key,None),lining=LINING,thick=.003,keep=("spine","clavicle","upperarm","lowerarm","hand"),cutv=cv,dye=(lambda v_,u_: band if v_>cv[0] else dye) if cuff else None))
    def stand(s,name,z0=1.535,z1=1.596,a=16,dye=SECOND,edge=METAL,r0=.078):
        """A collar that stands."""
        t=np.linspace(0,1,8)[:,None]; th=np.radians(np.linspace(a,360-a,57)); k=1-t; z=z0+(z1-z0)*k; rx=r0+.004+.012*k; c=np.array([0,-.004,0]); P=np.stack([rx*np.sin(th),-(rx*.97)*np.cos(th)+c[1]+0*k,z-.020*np.cos(th)*k+.012*np.cos(th/2)**2*0],-1); r=Relief(900,130,.50,z1-z0); y=r.V*r.tall; x=r.U*r.wide; e=np.minimum(np.minimum(x,r.wide-x),np.minimum(y,r.tall-y)); r.piping(e-.003,.0026,.002,mask=edge is not None); s.put(name,P,r,dye,edge if edge is not None else dye,lining=dye,thick=.004,keep=("spine_03","neck"),lift=False)
    def yoke(s,name,top,low,off,draw,a=MAIN,b=METAL,cuts=(),dyes=None,nu=73,nv=14,puff=.012,px=1100,lining=LINING):
        """What lies round the neck on the shoulders. top, low: heights for an angle."""
        s.wide(); s.R[s.zs>1.40]*=1.02; th=np.linspace(0,360,nu); t=np.linspace(0,1,nv)[:,None]; z=top(th)+(low(th)-top(th))*t; P=s.surf(np.minimum(z,1.55),th,off+puff*np.sin(np.pi*np.clip(t*.75+.18,0,1))); P[...,2]=z+.004; s.R=s.keep; L=float(np.linalg.norm(np.diff(P[:,0],axis=0),axis=1).sum()); r=Relief(px,int(px*L),1.0,L,True); draw(r,r.U,r.V*L,L); s.put(name,P,r,a,b,True,lining=lining,thick=.005,keep=("spine_03","clavicle","upperarm","neck"),lift=False,cutv=tuple(cuts),dye=(lambda v_,u_: dyes[int(np.searchsorted(cuts,v_))]) if dyes else None)
    def mantle(s,name,t0,t1,top,hem,draw,off=.034,a=SECOND,b=METAL,seed=5,nv=40,nu=44,out=.16,px=1000,lining=LINING,folds_=4.2):
        """Cloth that falls down the back from the shoulders, on the bones of the cape. top, hem: heights for 0..1 from the left round to the right."""
        u=np.linspace(0,1,nu); v=np.linspace(0,1,nv)[:,None]; th=t0+(t1-t0)*u; Z=top(u)+(hem(u)-top(u))*v; d=np.maximum(top(u)-Z,0); T=np.broadcast_to(th,Z.shape); P=s.surf(np.clip(Z,1.16,1.5),T,off); k=np.radians(T); o=np.stack([np.sin(k),-np.cos(k),0*k],-1); fold=np.sin(u*folds_*2*np.pi+seed)[None]*.022*np.clip(d/.35,0,1.8)+np.sin(u*folds_*2.2*2*np.pi+1)[None]*.007*np.clip(d/.3,0,1.4); P=P+o*(.02+.24*np.clip(d,0,.35)+out*np.clip(d-.35,0,.9)+fold*.8)[...,None]; P[...,2]=Z; x=P[...,0]; P[...,0]=np.sign(x)*np.minimum(np.abs(x),.225+.07*d)
        L=float((top(u)-hem(u)).max()); wide=float(np.linalg.norm(np.diff(P[nv//2],axis=0),axis=1).sum()); r=Relief(int(px*wide),int(px*L),wide,L); g=np.random.default_rng(seed)
        for i in range(10): u0=g.uniform(.05,.95); r.stroke([(u0*.8+.1,g.uniform(0,.05)),(u0+g.normal(0,.02),.35),(u0+g.normal(0,.04),g.uniform(.6,1.0))],g.uniform(.010,.020),g.uniform(.004,.009),taper=(.1,.4))
        draw(r,r.U*wide,r.V*L,L); s.hanging(s.capehold,lambda: s.put(name,P,r,a,b,lining=lining,thick=.0035))
    def swag(s,name,path,w,off,a,b,draw,n=110,nw=11,rolls=3,keep=("spine","clavicle","upperarm","pelvis"),px=1100):
        """A length of cloth laid over the body: path of (angle, height, width)."""
        p=np.array(path,float); q=np.diff(p[:,:2],axis=0)*[.0026,1]; L=np.r_[0,np.cumsum(np.hypot(q[:,0],q[:,1]))]; t=np.linspace(0,L[-1],n); th,z,ww=[nd.gaussian_filter1d(np.interp(t,L,p[:,i]),3,mode="nearest") for i in range(3)]; s.wide(); c=s.surf(np.minimum(z,1.55),th,off); c[:,2]=z; s.R=s.keep; c=nd.gaussian_filter1d(c,1.6,axis=0,mode="nearest"); T=np.gradient(c,axis=0); T/=np.linalg.norm(T,axis=1)[:,None]; k=np.radians(th); O=np.stack([np.sin(k),-np.cos(k),1.3*smooth(1.42,1.52,z)],1); O-=T*(O*T).sum(1)[:,None]; O/=np.linalg.norm(O,axis=1)[:,None]; S_=np.cross(O,T); v=np.linspace(-.5,.5,nw)[:,None]
        mid=c[None]+S_[None]*(w*ww[None]*v)[...,None]; s.wide(); th2=np.degrees(np.arctan2(mid[...,0],-(mid[...,1]-np.interp(mid[...,2],s.zs,s.C[:,1])))); on=s.surf(np.clip(mid[...,2],.92,1.55),th2,off); s.R=s.keep; on[...,2]=mid[...,2]; f=smooth(1.50,1.42,mid[...,2])[...,None]; P=mid*(1-f)+on*f; P=P+O[None]*(.006+.008*np.cos(v*np.pi*2*rolls)*(1-np.abs(v)))[...,None]
        wide=float(np.linalg.norm(np.diff(c,axis=0),axis=1).sum()); r=Relief(int(px*wide),int(px*w),wide,w); draw(r,r.U*wide,r.V*w,w); s.put(name,P,r,a,b,lining=a,thick=.004,keep=keep,lift=False)
    def legging(s,name,l,v0,v1,off,dye=UNDER,band=None,cuff=.03,seed=311,edge=None,wraps=0):
        """A trouser leg, or a cloth wound round the calf. off: for 0..1 down the leg."""
        nv=int(16+40*(v1-v0)); v=np.linspace(v0,v1,nv); P=s.tube("leg_"+l,v0,v1,nv,41,off(v)); 
        if v0==0: P[0,:,2]=np.maximum(P[0,:,2],.985)
        L=s.limb["leg_"+l][5]*(v1-v0); r=Relief(700,int(1150*L),.50,L,True); y=r.V*L; e=L-y
        if wraps: q=((y+r.U*L/wraps)*wraps/L)%1; d=np.minimum(q,1-q)*L/wraps; r.groove(d,.0024,.0026); r.z+=.0022*q; r.tone+=.10*(q-.5)
        else: folds(r,[(.0,.06,1.0,2),(.5,.55,1.3,0),(.1,.8,1.1,0),(.6,.85,1.1,0),(.3,.35,.7,1),(.8,.35,.7,1)],seed,8,.014,.0065,(.18,.4),.4)
        if band is not None: r.piping(e-cuff,.0028,.002,mask=edge is not None); r.piping(e-.003,.0028,.002,mask=edge is not None); cv=(1-cuff/L,)
        else: cv=()
        key="leg_"+name; setattr(s,key,s.put(name,P,r,dye,edge if edge is not None else dye,True,rect=getattr(s,key,None),lining=dye,thick=.003,keep=("thigh","calf","pelvis","foot"),cutv=cv,dye=(lambda v_,u_: band if v_>cv[0] else dye) if cv else None))
    def seat(s,name,dye=UNDER,off=.013):
        zs=np.linspace(1.03,.89,14); P=s.round(zs,0*zs,0*zs+360,off,65); r=Relief(700,160,1.0,.14,True); s.put(name,P,r,dye,dye,True,keep=("pelvis","thigh","spine_01"))
    def sandals(s,name,shin=0):
        """A sole and straps of leather on a foot that shows. shin: how many times the straps cross above the ankle."""
        zz=np.array([0,0,1.])
        for l in "lr":
            A=J["foot_"+l]; B=J["ball_"+l]; fw=unit(np.array([B[0]-A[0],B[1]-A[1],0])); lat=np.cross(zz,fw); c=np.array([A[0],A[1],0])+fw*.055; q=s.b.v; q=q[(q[:,2]<.035)&(q[:,0]*A[0]>0)]-c; a=np.linspace(0,2*np.pi,49); out=nd.gaussian_filter1d(np.array([(q@(fw*np.cos(t)+lat*np.sin(t))).max() for t in a[:-1]]),1.2,mode="wrap"); g=(np.roll(out,-1)-np.roll(out,1))/(2*(a[1]-a[0])); ring=c+np.outer(out*np.cos(a[:-1])-g*np.sin(a[:-1]),fw)+np.outer(out*np.sin(a[:-1])+g*np.cos(a[:-1]),lat); ring=np.concatenate([ring,ring[:1]]); m=ring.mean(0); gr=lambda k: m+(ring-m)*k
            S=np.stack([gr(.90)+zz*.016,gr(1.03)+zz*.016,gr(1.05)+zz*.012,gr(1.05)+zz*.001,gr(1.0)-zz*.002,np.tile(m,(49,1))]); r=Relief(400,90,.5,.05,True); r.groove(r.V*r.tall-.018,.0015,.0015); s.sole=s.put(name,S,r,LEATHER,LEATHER,True,rect=getattr(s,"sole",None),keep=("foot","ball"),lift=False,solid=True)
            for d,w,hi in((.070,.030,.045),(.118,.024,.020)):          # over the instep and over the toes
                o=np.array([A[0],A[1],0])+fw*d+zz*hi*.5; t=np.radians(np.linspace(-112,112,23)); P=[]
                for e in np.linspace(-.5,.5,4): R=np.array([s.b.reach(o+fw*w*e,zz*np.cos(x)+lat*np.sin(x),.12) for x in t]); R=nd.gaussian_filter1d(fill(R,False),1.2); P.append(o+fw*w*e+(R+.0045)[:,None]*(np.cos(t)[:,None]*zz+np.sin(t)[:,None]*lat))
                P=np.array(P); P[...,2]=np.maximum(P[...,2],.006); r=Relief(300,60,.16,w); r.stitch(r.V*w,.003,along=r.U*.16); r.stitch(w-r.V*w,.003,along=r.U*.16); s.put(name,P,r,LEATHER,LEATHER,lining=LEATHER,thick=.002,keep=("foot","ball","calf"),lift=False,solid=True)
            L=s.limb["leg_"+l][5]; a=np.linspace(0,360,33); t=np.linspace(-.5,.5,4)[:,None]
            for v,sl,w in [(.945,0,.020)]+[(.90-.085*i,f*.034,.013) for i in range(shin) for f in(1,-1)]+([(.90-.085*shin+.02,0,.016)] if shin else []):
                P=s.on("leg_"+l,v+t*w/L+sl*np.cos(np.radians(a)),a,.0065); r=Relief(420,40,.30,w,True); r.stitch(r.V*w,.003,along=r.U*.3); s.put(name,P,r,LEATHER,LEATHER,True,lining=LEATHER,thick=.002,keep=("calf","foot"),lift=False)
        s.bare["legs"]=lambda p: (p[:,2]<.60)&(np.abs(p[:,0])<.34)
    # ---- the long riding coat: closed across to the right shoulder, straight and stiff, with a broad edge and a belt with plates on it
    def deel(s):
        n="deel"; left=[(.96,-66),(1.20,-66),(1.34,-64),(1.41,-54),(1.455,-34),(1.485,-12),(1.515,6),(1.545,16)]; s.wrapped(n,1.03,left=left,off=.0135,seed=321); s.crossing(n,.046,left=left,low=1.06,off=.0215,a=SECOND,b=METAL,woven=True,right=1.53); s.stand(n)
        for l in "lr": s.arm(n,l,.965,off=.0115,flare=.020,at=.80,cuff=.085,woven=True)
        s.round_skirt(n,.400,a=-62,b=372,z0=1.05,flare=.145,waves=5,deep=.016,hemw=.070,seed=331,out=.0165,strokes=7)
        s.sash(n,1.060,.100,off=.030,dye=LEATHER,edge=METAL,turns=1,seed=335)
        for th in(-48,-24,0,24,48): k=np.radians(th); s.disc(n,s.surf(1.060,th,.037),np.array([np.sin(k),-np.cos(k),0]),.029,METAL,keep=("pelvis","spine_01"),hole=.30,thick=.007)
        for th,L in((66,.25),(76,.19),(-70,.22)): s.ends(n,th,1.02,L,w=.022,off=.046,dye=LEATHER,edge=None,lean=1,seed=int(th)+340)
        for z,th in((1.435,-44),(1.36,-62),(1.25,-64)): s.knot(n,th,z,size=.011,off=.030,dye=METAL)
    # ---- fine linen: a long narrow dress in pleats, a shorter cloth wrapped over it, a panel in front and a collar of beads as broad as the shoulders
    def linen(s):
        n="linen"; fine=lambda r,x,y,L: (r.z.__iadd__(.0016*np.sin(x*2*np.pi/.016)*smooth(0,.03,y)),r.tone.__iadd__(.07*np.sin(x*2*np.pi/.016+.8)*smooth(0,.03,y)))
        s.body(n,np.r_[np.linspace(1.515,1.42,12),np.linspace(1.40,1.0,26)],.0100,401,trim=lambda r,x,y: fine(r,r.U*r.wide,y,0))
        for l in "lr": s.arm(n,l,.50,off=.012,flare=.060,at=.25,cuff=.016,pleats=26,band=SECOND,edge=None,wide=.46,cap0=.88)
        s.round_skirt(n,.175,a=-10,b=372,z0=1.05,flare=.085,waves=11,deep=.010,hemw=.022,seed=411,out=.0125,dyes=(MAIN,SECOND,MAIN),pattern=fine,woven=False,strokes=3)
        s.round_skirt(n,.560,a=5,b=355,thick=.005,inside=MAIN,z0=1.055,flare=.135,waves=9,deep=.016,hemw=.030,seed=421,out=.0205,dyes=(MAIN,SECOND,MAIN),pattern=fine,woven=False,strokes=4)
        s.sash(n,1.050,.056,off=.032,dye=SECOND,edge=METAL,turns=1,seed=425); s.ends(n,0,1.03,.56,w=.120,off=.058,dye=SECOND,edge=METAL,lean=0,seed=427,out=.27,nu=15); s.knot(n,0,1.046,size=.024,off=.040,dye=METAL)
        def beads(r,u,y,L):
            c=[0,.16,.34,.52,.70,.88,1]; 
            for i in range(6):
                a,b=c[i]*L,c[i+1]*L; r.groove(y-b,.0016,.0018); k=(y>a)&(y<b); m=90+18*i; q=np.abs(((u*m)%1)-.5)*2; h=np.clip(1-q**2,0,1)*np.clip(1-((y-(a+b)/2)/((b-a)*.5))**2,0,1); r.z+=.0026*np.sqrt(h)*k; r.tone+=.10*(h-.4)*k
        s.yoke(n,lambda t: 1.552+.008*np.cos(np.radians(t+180)),lambda t: 1.370+.020*np.cos(np.radians(t)+np.pi)+.010*np.sin(np.radians(t))**2,.0195,beads,a=METAL,b=METAL,cuts=(.16,.34,.52,.70,.88),dyes=(METAL,SECOND,LINING,METAL,SECOND,METAL),puff=.006,lining=METAL)
        for l in "lr": v=np.linspace(.84,.945,8); P=s.tube("arm_"+l,.84,.945,8,33,.0055+.0015*np.sin((v-.84)/.105*np.pi)); r=Relief(300,90,.22,.05,True); e=np.minimum(r.V*.05,.05-r.V*.05); r.piping(e-.003,.0026,.002,False); r.piping(r.V*.05-.025,.0026,.002,False); s.cuf=s.put(n,P,r,METAL,METAL,True,rect=getattr(s,"cuf",None),lining=METAL,thick=.003,keep=("lowerarm","hand"),lift=False)
        for l in "lr": s.legging(n,l,0,.52,lambda v: .0085+.006*v,dye=MAIN,seed=431)
        s.seat(n,MAIN,.0085); s.sandals(n+"_feet"); s.bare["chest"]=s.neck_
    neck_=staticmethod(lambda p: (p[:,2]>1.36)&(p[:,2]<1.585)&(np.abs(p[:,0])<.115)&(p[:,1]<.03))
    # ---- a short belted tunic under a big checked cloak, pinned at the right shoulder, low over the left arm and long behind
    def plaid(s):
        n="plaid"; c=n+"_cloak"
        def hem(r,x,y): k=r.V*r.tall; r.piping(k-.030,.003,.0022); motif(r,np.where(k<.030,k-.004,-1),r.U*r.wide,.030,.022); r.m[:3]=0
        s.body(n,np.r_[np.linspace(1.535,1.44,12),np.linspace(1.42,.985,28)],.0120,501,trim=hem)
        for l in "lr": s.arm(n,l,.965,off=.0095,flare=.004,at=.9,cuff=.040,woven=True,seed=511)
        s.round_skirt(n,.690,a=0,b=360,z0=1.020,flare=.20,waves=9,deep=.020,hemw=.034,seed=521,out=.0140,nu=121,nv=18,strokes=10)
        def check(r,x,y,L):
            p=.130; q=(x/p)%1; w=(y/p)%1; a=(np.abs(q-.5)<.20); b=(np.abs(w-.5)<.20); r.tone-=.20*a+.20*b; tw=((x+y)*260%1<.5)
            line=(np.abs(q-.06)<.045)|(np.abs(w-.06)<.045)|((np.abs(q-.5)<.022)|(np.abs(w-.5)<.022)); r.m=np.maximum(r.m,nd.gaussian_filter((line&(tw|((q<.1)&(w<.1)))).astype(np.float32),.6)); r.z+=.0004*r.noise(.006,3)
        low=lambda t: 1.395-.120*np.exp(-(((t-62+180)%360-180)/52)**2)+.040*np.exp(-(((t+55+180)%360-180)/40)**2)-.02*np.exp(-(((t-180+180)%360-180)/60)**2)
        s.yoke(c,lambda t: 1.553+.008*np.cos(np.radians(t+180)),low,.021,lambda r,u,y,L: (folds(r,[(.17,.5,1.2,0),(.10,.6,1.0,0),(.9,.4,1.0,2)],541,7,.016,.0065,(.14,.3)),check(r,u*1.15,y,L),r.piping(L-y-.003,.003,.002,False)),a=SECOND,b=LINING,puff=.020,lining=SECOND)
        s.mantle(c,66,268,lambda u: 1.470-.055*smooth(.25,0,u)-.02*smooth(.8,1,u),lambda u: .46+.20*(1-np.sin(np.pi*np.clip(u,0,1)))**1.5,lambda r,x,y,L: (check(r,x,y,L),r.piping(np.minimum(np.minimum(x,r.wide-x),L-y)-.003,.003,.002,False)),off=.040,a=SECOND,b=LINING,seed=7,out=.17,lining=SECOND)
        p=s.surf(1.452,-42,.060); k=np.radians(-42); o=np.array([np.sin(k),-np.cos(k),.35]); s.disc(c,p,o,.040,METAL,keep=("spine_03","clavicle"),hole=.62,thick=.010); o=unit(o); a=np.linspace(0,1,9); ax=unit(np.cross(o,[.45,0,1.])); ay=np.cross(o,ax); t=np.linspace(0,2*np.pi,7); q=p+o*.008+ax*((a-.45)*.135)[:,None]; P=q[:,None]+(.0042*(1-.8*a**3))[:,None,None]*(np.cos(t)[None,:,None]*ay+np.sin(t)[None,:,None]*o); r=Relief(60,60,.03,.13,True); s.put(c,P,r,METAL,METAL,True,keep=("spine_03","clavicle"),lift=False,solid=True)
    # ---- a tunic to the knee with short sleeves, strips of leather below the belt, and a length of cloth over the left shoulder
    def toga(s):
        n="toga"; s.body(n,np.r_[np.linspace(1.512,1.42,11),np.linspace(1.40,.99,27)],.0110,601,trim=lambda r,x,y: [r.piping(r.V*r.tall-.004,.004,.002),[r.m.__iadd__((np.abs(np.abs(x)-.075)<.011).astype(np.float32)*.999) ]])
        for l in "lr": s.arm(n,l,.40,off=.0115,flare=.022,at=.3,cuff=.018,seed=611,edge=None,cap0=.88)
        s.round_skirt(n,.545,a=0,b=360,z0=1.03,flare=.15,waves=12,deep=.020,hemw=.026,seed=621,out=.0140,nu=121,nv=24,woven=False,strokes=12)
        s.sash(n,1.045,.058,off=.030,dye=LEATHER,edge=METAL,turns=1,seed=625); o=np.array([0,-1.,0]); s.disc(n,s.surf(1.045,0,.037),o,.034,METAL,keep=("pelvis","spine_01"),hole=.03,thick=.010)
        for i in range(15):          # the strips
            th=12+24*i; w=.050; long=.235; nv=9; v=np.linspace(0,1,nv)[:,None]; u=np.linspace(-.5,.5,5); z=1.020-long*v; c=s.surf(np.maximum(z,.94),th,.030+.004*(i%2))[:,0]; k=np.radians(th); o=np.array([np.sin(k),-np.cos(k),0]); x_=np.array([np.cos(k),np.sin(k),0]); P=c[:,None]+x_[None,None]*(u[None]*w*(1+.25*v))[...,None]+o[None,None]*(.255*long*v+.014*(1-np.exp(-v*3)))[...,None]; P[...,2]=z-.014*(v**6)*(1-(2*u)**2)[None]
            r=Relief(130,500,w*1.2,long); x=r.U*r.wide; y=r.V*long; e=np.minimum(np.minimum(x,r.wide-x),long-y); r.stitch(e,.004,along=x+y); r.piping(e-.0015,.0016,.001,False); r.band(y-long*.80,.0014); h=np.hypot(x-r.wide/2,((y+.02)%.055)-.0275); r.m=np.maximum(r.m,(h<.006).astype(np.float32)); r.z+=.003*(h<.006); s.hanging(lambda p: s.skirt(p),lambda: setattr(s,"strip",s.put(n,P,r,LEATHER,METAL,rect=getattr(s,"strip",None),lining=LEATHER,thick=.003)))
        d=n+"_drape"
        def soft(r,x,y,w):
            g=np.random.default_rng(631)
            for i in range(16): v0=g.uniform(.08,.92); u0=g.uniform(0,.75); r.stroke([(u0,v0),(u0+.12,v0+g.normal(0,.05)),(u0+.25,v0+g.normal(0,.08))],g.uniform(.008,.016),g.uniform(.004,.007),taper=(.2,.4))
            e=np.minimum(y,w-y); r.piping(e-.012,.0024,.0018); r.piping(e-.003,.0026,.002)
        s.swag(d,[(-112,1.03,.7),(-80,1.05,.8),(-45,1.12,.95),(-10,1.24,1),(22,1.37,1),(48,1.47,.95),(75,1.525,.85),(105,1.525,.85),(135,1.47,.95),(165,1.34,1),(195,1.20,1),(222,1.09,.85),(246,1.03,.7)],.135,.030,SECOND,METAL,soft)
        s.mantle(d,74,168,lambda u: 1.500-.02*u,lambda u: .74+.16*u,lambda r,x,y,L: (r.piping(np.minimum(np.minimum(x,r.wide-x),L-y)-.014,.0024,.0018),r.piping(np.minimum(np.minimum(x,r.wide-x),L-y)-.003,.0026,.002)),off=.044,a=SECOND,b=METAL,seed=9,nu=26,out=.12,folds_=2.6,lining=SECOND)
        for l in "lr": s.legging(n,l,0,.50,lambda v: .008+.006*v,dye=MAIN,seed=641)
        s.seat(n,MAIN,.0085); s.sandals(n+"_feet",shin=3); s.bare["chest"]=s.neck_
    # ---- a square of heavy cloth with a slit for the head, in stepped bands; short trousers, and the calves wound in cloth
    def poncho(s):
        n="poncho"; X=.325; x=np.linspace(-X,X,57); zz=np.linspace(1.60,.72,64); yc=np.interp(np.abs(x),[0,.16,.25,.387,.45],[.002,-.004,-.010,-.022,-.085]); full=s.b; up=np.array([0,0,1.]); D={}
        zt=np.array([.85+np.nan_to_num(full.reach(np.array([a,c,.85]),up,.9),nan=.3) for a,c in zip(x,yc)]); zt[np.abs(x)<.065]=1.53; zt=np.minimum(zt,1.53)          # in the middle is the neck, which is open; zt=nd.gaussian_filter1d(zt,1.5)
        for f in(-1,1):
            d=np.array([[full.reach(np.array([a,c,z]),np.array([0,f*1.,0]),.35) if z<t+.004 else np.nan for z in zz] for a,c,t in zip(x,yc,zt)]); d=np.nan_to_num(d,nan=0.); d=np.maximum.accumulate(d,1); d=np.maximum(d,.050); D[f]=nd.gaussian_filter(nd.maximum_filter1d(d,13,axis=0,mode="nearest"),(2.2,1.2),mode="nearest")
        def draw(r,f):
            w,L=r.wide,r.tall; a=r.U*w; y=r.V*L; e=L-y; 
            def steps_(c,h,p): t=(e-c)/h; q=np.abs(((a/p)%1)-.5)*2; on=np.abs(t)<.5; k=(np.floor(np.abs(t)*2*5)/5+np.floor(q*5)/5); return (((k>.55)&(k<.95))|(k<.22))&on
            m=steps_(.125,.115,w/10)|steps_(.345,.085,w/14); ln=np.zeros_like(r.z,bool)
            for c in(.022,.052,.062,.190,.200,.292,.398): ln|=np.abs(e-c)<.0026
            r.m=np.maximum(r.m,nd.gaussian_filter((m|ln).astype(np.float32),.7)); r.z+=.0006*np.sin(y*2*np.pi/.0042)+.0005*r.noise(.01,5); side=np.minimum(a,w-a); r.piping(side-.006,.003,.002,False); r.piping(y-.006,.004,.003,False)
            g=np.random.default_rng(651+f)
            for i in range(9): u0=g.uniform(.1,.9); r.stroke([(u0,g.uniform(.05,.2)),(u0+g.normal(0,.03),.5),(u0+g.normal(0,.05),g.uniform(.7,1))],g.uniform(.014,.024),g.uniform(.004,.008),taper=(.15,.4))
        def holds(p):
            ix={k:i for i,k in enumerate(s.b.names)}; w=old(p,("spine","clavicle")); q=np.stack([p[:,0],np.interp(p[:,0],x,yc),np.interp(p[:,0],x,zt)-.03],1); top=old(q,("spine","clavicle","upperarm"))
            for l in "lr":
                for k in("lowerarm_","hand_"): top[:,ix["upperarm_"+l]]+=top[:,ix[k+l]]; top[:,ix[k+l]]=0          # as the arm moves where it lies on it, less and less the further it hangs
            m=1-.85*smooth(.04,.36,q[:,2]+.03-p[:,2]); w=w*(1-m)[:,None]+top*m[:,None]
            return w
        old=s.b.hold
        for f in(-1,1):
            nv=30; t=np.linspace(0,1,nv)[:,None]; near=1-smooth(.070,.115,np.abs(x)); top=zt+.030-near*(.045 if f<0 else .012); hem=(.985 if f<0 else .965)*(1-.30*smooth(.10,X,np.abs(x)))+(zt-.50)*.30*smooth(.10,X,np.abs(x)); Z=top+(hem-top)*t; dep=np.array([np.interp(-Z[:,i],-zz,D[f][i]) for i in range(len(x))]).T+.030+.020*smooth(1.28,1.40,Z); rise=np.sqrt(np.clip(1-(1-np.clip(t/.07,0,1))**2,0,1)); rise=rise+(1-rise)*near*.92; fold=(.012*np.sin(x*26+f)+.003*np.sin(x*50))*smooth(.15,1,t); dep=dep*rise+fold+.030*t; P=np.stack([np.broadcast_to(x*(1+.03*t),Z.shape),yc+f*dep,Z],-1)
            r=Relief(1300,820,2*X,.56); draw(r,f); cv=(.28,.345,.655,.79); dy=(MAIN,SECOND,MAIN,LINING,MAIN); s.hanging(holds,lambda: s.put(n,P,r,MAIN,METAL,lining=SECOND,thick=.005,cutv=cv,dye=lambda v_,u_: dy[int(np.searchsorted(cv,v_))],lift=False))
        s.body(n,np.r_[np.linspace(1.525,1.42,10),np.linspace(1.40,.93,22)],.0085,661,dye=LINING,edge=LINING,px=700)
        for l in "lr": s.arm(n,l,.66,off=.0085,flare=.016,at=.7,cuff=.022,seed=671,dye=LINING,band=SECOND,edge=None,cap0=.85); s.legging(n+"_legs",l,0,.585,lambda v: .014+.040*(v/.585)**1.6,dye=UNDER,band=SECOND,cuff=.040,seed=681,edge=METAL); s.legging(n+"_feet",l,.60,.90,lambda v: .0085+.003*np.sin((v-.6)/.3*np.pi),dye=SECOND,wraps=6,seed=683)
        s.seat(n+"_legs",UNDER,.014); s.sandals(n+"_feet"); s.bare["chest"]=s.neck_
    # ---- the long coat: close at the waist and wide below it, open in front over full trousers, with bars across the chest
    def kaftan(s):
        n="kaftan"
        def bars(r,x,y):
            for i in range(7): c=.085+.052*i; w=.070-.005*i; k=np.minimum(.0060-np.abs(y-c),w-x); r.band(k,.0020); h=np.hypot(x-w,y-c); r.m=np.maximum(r.m,(h<.0095).astype(np.float32)); r.z+=.002*(h<.0095)
            r.piping(x-.003,.003,.002)
        s.body(n,np.r_[np.linspace(1.535,1.44,12),np.linspace(1.42,1.02,28)],.0130,701,trim=bars,a=1.2,edge=METAL); s.stand(n,1.532,1.585,a=14,dye=SECOND)
        for l in "lr":
            s.arm(n,l,.965,off=.0090,flare=.010,at=.88,cuff=.075,woven=True,seed=711)
            v=np.linspace(.27,.36,7); P=s.tube("arm_"+l,.27,.36,7,41,.0150); r=Relief(500,110,.40,.045,True); y=r.V*.045; e=np.minimum(y,.045-y); r.piping(e-.003,.0026,.002); motif(r,y-.006,r.U*.40,.0308,.032); s.band_=s.put(n,P,r,SECOND,METAL,True,rect=getattr(s,"band_",None),lining=SECOND,thick=.003,keep=("upperarm",),lift=False)
        s.round_skirt(n,.395,a=5,b=355,z0=1.055,flare=.40,waves=8,deep=.046,hemw=.050,seed=721,out=.0135,nu=130,strokes=14)
        s.sash(n,1.060,.105,off=.027,dye=SECOND,edge=METAL,turns=3,seed=725); s.knot(n,24,1.055,size=.030,off=.040); s.ends(n,20,1.035,.34,w=.060,off=.050,seed=727,lean=2); s.ends(n,30,1.035,.27,w=.056,off=.052,seed=729,lean=4)
        for l in "lr": s.legging(n+"_legs",l,0,.90,lambda v: .012+.050*np.sin(np.pi*np.clip(v/.90,0,1))**.8*smooth(0,.45,v)+.010*smooth(.3,.7,v)-.010*smooth(.84,.90,v),dye=UNDER,band=SECOND,cuff=.034,seed=731,edge=METAL)
        s.seat(n+"_legs",UNDER,.013)
PIECES={k:(k,) for k in("robe","kimono","barong","norse","deel","linen","plaid","toga","poncho","kaftan")}
KEEPS={"robe_sleeve_l":.3,"robe_sleeve_r":.3,"kimono_sleeve_l":.3,"kimono_sleeve_r":.3,"poncho":.30,"poncho_legs":.17,"poncho_feet":.17,"robe":.17,"kimono":.17,"barong":.16,"norse":.20,"norse_fur":.55}          # the share of the triangles that the lighter copy keeps
FINE_KEEPS={"robe":.36,"kimono_legs":.36,"linen":.32}          # and the detailed one, where it is not .27: long cloth in folds, whose lining would show through
