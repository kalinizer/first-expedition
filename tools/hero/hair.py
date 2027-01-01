"""Hair: the strands of VRoid's CC0 samples, sorted, and strands of our own made the same way. All of it measured from the joint of the head."""
import numpy as np
from vrm import Vrm
def sample(name,lift=1.0):
    """Every strand by itself: [(v, tris, uv)], and the cap under them."""
    m=Vrm(name); H=m.at[m.human["head"]]; S=[]; cap=None
    for k,p in m.parts(["Hair"]).items():
        v=p["v"]-H
        if "HairBack" in k: cap=(v,p["tris"],p["uv"]); continue
        for s in np.unique(p["strand"]):
            ix=np.nonzero(p["strand"]==s)[0]; mp=np.full(len(v),-1); mp[ix]=np.arange(len(ix)); t=p["tris"][(mp[p["tris"]]>=0).all(1)]
            if len(t): S.append((v[ix],mp[t],p["uv"][ix]))
    return S,cap
def strand(path,wide,thick,seed=0,n=14,m=7,out=None,curl=0.0,taper=.55):
    """One lock along a few points: full in the middle, pointed at the end. out: which way its back faces."""
    p=np.array(path,float); t=np.linspace(0,1,n); k=t*(len(p)-1); i=np.clip(k.astype(int),0,len(p)-2); f=(k-i)[:,None]; g=np.gradient(p,axis=0) if len(p)>2 else np.repeat((p[1]-p[0])[None],2,0); a,b=p[i],p[i+1]; q=a*(1+2*f)*(1-f)**2+g[i]*f*(1-f)**2+b*f*f*(3-2*f)+g[i+1]*f*f*(f-1)
    d=np.gradient(q,axis=0); d/=np.linalg.norm(d,axis=1)[:,None]; c=np.zeros(3) if out is None else None; o=q-np.array([0,.01,.06]) if out is None else np.repeat(np.array(out,float)[None],n,0); o-=d*(o*d).sum(1)[:,None]; o/=np.linalg.norm(o,axis=1)[:,None]; s=np.cross(d,o); w=wide*np.minimum(1,(t+.04)/.16)**.5*np.clip((1-t)/(1-taper),0,1)**.75; h=thick*np.clip((1-t)/.5,0,1)**.5; an=np.linspace(0,2*np.pi,m+1); r=np.random.default_rng(seed); u0=r.uniform(0,.6)
    v=q[:,None]+s[:,None]*(np.cos(an)[None,:]*w[:,None]*.5)[...,None]+o[:,None]*((np.where(np.sin(an)>0,np.sin(an),np.sin(an)*.35)-.25*np.cos(an)**2)[None,:]*h[:,None])[...,None]; uv=np.stack([np.broadcast_to(u0+.38*np.abs(np.linspace(-1,1,m+1)),(n,m+1)),np.broadcast_to(t[:,None]*.96+.02,(n,m+1))],-1); i,j=np.meshgrid(np.arange(n-1),np.arange(m),indexing="ij"); i,j=i.ravel(),j.ravel(); a=i*(m+1)+j; T=np.concatenate([np.stack([a,a+1,a+m+1],1),np.stack([a+1,a+m+2,a+m+1],1)]); P=v.reshape(-1,3); e1=P[T[:,1]]-P[T[:,0]]; e2=P[T[:,2]]-P[T[:,0]]; ctr=q.mean(0)
    if ((np.cross(e1,e2)*(P[T].mean(1)-np.repeat(q[:-1],m,0)[np.r_[0:len(T)//2,0:len(T)//2]])).sum(1)).mean()<0: T=T[:,::-1]
    return P,T,uv.reshape(-1,2)
def join(S):
    v=[];t=[];u=[];n=0
    for a,b,c in S: v.append(a); t.append(b+n); u.append(c); n+=len(a)
    return np.concatenate(v),np.concatenate(t),np.concatenate(u)
tip=lambda s: s[0][np.argmin(s[0][:,2])]
mid=lambda s: s[0].mean(0)
def styles():
    M,_=sample("HairSample_Male"); K,cap=sample("Sakurada_Fumiriya"); capk=cap; L,_=sample("Sendagaya_Shino"); D,_=sample("Darkness_Shibu"); r=np.random.default_rng(4)
    flat=lambda S: [s for s in S if s[0][:,2].max()<.232]                       # without the one that stands up
    M=flat(M); K=[s for s in K if not(mid(s)[1]<-.02 and mid(s)[2]>.195 and np.ptp(s[0][:,0])>.10)]
    front=[s for s in M if mid(s)[1]<.0]; rear=[s for s in M if mid(s)[1]>=.0]; out={}
    def nape(n,long,spread,seed,wide=.030,flick=.02):
        g=np.random.default_rng(seed); S=[]
        for i in range(n):
            a=(i+.5)/n*2-1; x=a*.062; y0=.078-.040*a*a; ln=long*g.uniform(.72,1.1)*(1-.25*abs(a)); S.append(strand([(x*.7,y0-.012,.105+g.uniform(0,.02)),(x*1.05,y0+.020,.045),(x*(1.10+spread*.4),y0+.012,-.02-ln*.35),(x*(1.15+spread)+g.normal(0,.006),y0+.018+flick*g.uniform(.2,1.2),-.03-ln)],wide*g.uniform(.8,1.15),.011,seed*100+i,16)); S[-1][2][:,1]=.42+.56*S[-1][2][:,1]
        return S
    out["fringe"]=(M,cap); out["shag"]=(K,capk); out["wolf"]=(M+nape(13,.105,.35,1,.030,.030)+nape(9,.075,.55,2,.026,.045),cap)
    tail=[strand([(.0+g[0]*.3,.098,.040),(g[0]*.8,.128,.005),(g[0]*1.5,.120+g[1],-.12),(g[0]*1.2+g[2],.112+g[1]*1.4,-.30-g[3])],.034,.014,50+i,20,out=(g[0]*20,1,.15)) for i,g in enumerate(zip(r.uniform(-.026,.026,13),r.uniform(-.012,.030,13),r.normal(0,.010,13),r.uniform(-.04,.09,13)))]
    gather=[strand([(np.sin(a)*.098,.02+np.cos(a)*.072,.085+.02*np.cos(a)),(np.sin(a)*.085,.058+np.cos(a)*.040,.050),(np.sin(a)*.020,.100,.040)],.040,.010,80+i,10,taper=.75) for i,a in enumerate(np.linspace(-1.5,1.5,13))]
    out["tied"]=(front+[s for s in rear if tip(s)[2]>.035]+gather+tail,cap)
    bang=[s for s in M if mid(s)[1]<-.045]; fall=[s for s in L if np.ptp(s[0][:,0])<.16 and np.abs(s[0][:,0]).max()<.19 and not(mid(s)[1]<-.055 and tip(s)[2]>.03)]
    out["long"]=(bang+fall,cap); out["bob"]=([s for s in M if mid(s)[1]<-.06]+[s for s in D if mid(s)[1]>-.055 and len(s[0])>60],cap)
    # parted: the same fringe, swept to both sides off the forehead
    def part(s):
        v=s[0].copy(); t=s[0][np.argmin(s[0][:,2])]; side=1 if t[0]>.012 else -1; fr=np.clip((-v[:,1]-.02)/.05,0,1); d=np.clip((.185-v[:,2])/.11,0,1.3)*fr; a=np.arctan2(v[:,0]-.0,-v[:,1]); r0=np.hypot(v[:,0],v[:,1]); push=side*d**.8*(.62-.35*np.minimum(1,np.abs(a)*(np.sign(a)==side))); a2=a+push; r0=r0+.010*d*(1-np.clip(d-.8,0,1)); v[:,0]=np.sin(a2)*r0; v[:,1]=-np.cos(a2)*r0; return v,s[1],s[2]
    out["parted"]=([part(s) if mid(s)[1]<-.03 else s for s in M],cap); return out
