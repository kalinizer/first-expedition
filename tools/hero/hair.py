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
def longer(s,k,z0=.06,flick=0.0,out=0.0):
    """The same lock grown: below z0 it is k times as long, and leaves the neck a little."""
    v=s[0].copy(); d=np.clip(z0-v[:,2],0,None); v[:,2]-=d*(k-1); r=np.hypot(v[:,0],v[:,1])+1e-9; g=(out*d+flick*(d/max(d.max(),1e-6))**3)/r; v[:,0]*=(1+g)*(1-.60*np.clip((.06-v[:,2])/.10,0,1)); v[:,1]*=1+g; return v,s[1],s[2]
def low(s,top=.42):
    """A lock that comes out from under others: its colour goes on from theirs."""
    c=s[2].copy(); c[:,1]=top+(1-top)*c[:,1]; return s[0],s[1],c
# parted: the same fringe, swept to both sides off the forehead
def part(s):
    v=s[0].copy(); t=s[0][np.argmin(s[0][:,2])]; side=1 if v[:,0].mean()>.006 else -1; fr=np.clip((-v[:,1]-.02)/.05,0,1); d=np.clip((.185-v[:,2])/.11,0,1.3)*fr; a=np.arctan2(v[:,0]-.0,-v[:,1]); r0=np.hypot(v[:,0],v[:,1]); push=side*d**.8*(.62-.35*np.minimum(1,np.abs(a)*(np.sign(a)==side))); a2=a+push; r0=r0+.010*d*(1-np.clip(d-.8,0,1)); v[:,0]=np.sin(a2)*r0; v[:,1]=-np.cos(a2)*r0; return v,s[1],s[2]
# ------- five more cuts, made the same way: drawn locks that are cut shorter, turned back or moved. Nothing is grown
C=np.array([0,.004,.085])                                                       # the middle of a head, from its joint
root=lambda v: v[v[:,2]>v[:,2].max()-.012].mean(0)
def trim(s,k):
    """The same lock cut shorter: every point comes nearer to where it grows, and stays as far from the skull as it was."""
    v=s[0].copy(); a=root(v)-C; a/=np.linalg.norm(a); d=v-C; r=np.linalg.norm(d,axis=1)[:,None]; u=d/r; u=a+(u-a)*k; u/=np.linalg.norm(u,axis=1)[:,None]; return C+u*r,s[1],s[2]
def aside(s,much=1.0):
    """A lock of the front combed to one side: it goes round the head and comes no farther from it, so the forehead stays covered at the top."""
    v=s[0].copy(); d=v-C; t=np.clip(np.linalg.norm(v-root(v),axis=1)/.12,0,1); a=np.arctan2(d[:,0],-d[:,1])+much*t; r=np.hypot(d[:,0],d[:,1])+.007*t; v[:,0]=np.sin(a)*r; v[:,1]=C[1]-np.cos(a)*r; v[:,2]+=.012*t*(d[:,1]<0); return v,s[1],s[2]
def wider(s,k):
    """Farther from the skull all over: a lock that lay too close let the skin show through."""
    return C+(s[0]-C)*k,s[1],s[2]
def flick(S,k):
    """Victoria Rubin's long locks behind the ears, shortened to k of what they were below the chin: the ends turn out."""
    V,_=sample("Victoria_Rubin"); out=[]
    for a,b,c in V:
        s=(a,b,c)
        if len(a)<=40 or np.abs(a[:,0]).max()>.125 and abs(mid(s)[0])>.10 or mid(s)[1]<=-.02: continue
        v=a.copy(); v[:,2]=np.where(v[:,2]<.06,.06-(.06-v[:,2])*k,v[:,2]); out.append((v,b,c))
    return S+out
def queue(in_=0.0):
    """Tied low at the neck: the long side locks of Victoria Rubin, gathered behind. It begins inside the nape and lies over the collar and down the
    back of the coat, whose surface was measured on the models. in_: how much nearer her clothes are than his."""
    V,_=sample("Victoria_Rubin"); tail=[s for s in V if np.abs(s[0][:,0]).max()>.125 and abs(mid(s)[0])>.10 and mid(s)[0]>0]; q=np.concatenate([x[0] for x in tail]); hi=q[q[:,2]>q[:,2].max()-.03].mean(0); out=[]
    lies=lambda z: np.interp(z,[-.34,-.20,-.12,-.05,.02,.05],[.140-in_,.138-in_,.128-in_,.132-in_,.098,.080])          # as they stand idle, the head a little forward
    for a,b,c in tail:
        d=a-hi; z=.045+d[:,2]*.92; wide=np.clip(.55-d[:,2]/.09,.55,1); p=np.stack([d[:,1]*.55*wide,lies(z)+d[:,0]*.30*wide,z],1); out.append(low((p,b,c),.30))
    an=np.linspace(0,2*np.pi,13); z=.014; P,T,U=strand(np.stack([np.cos(an)*.019,lies(z)+np.sin(an)*.016,np.repeat(z,13)],1),.018,.007,n=26,taper=.97,out=(0,0,1)); U=U.copy(); U[:,1]=.02          # the tie, in the colour of the roots
    return out+[(P,T,U)]
def round_locks():
    """Vivi's: a round head of hair that turns in at the ends, without the little knots at the sides or the stray lock on top."""
    W,_=sample("Vivi"); return [s for s in W if 70<len(s[0])<300 and s[0][:,2].max()>.182]
def styles():
    """Every lock is one that somebody drew in VRoid; here they are only chosen, moved and grown."""
    M,_=sample("HairSample_Male"); K,cap=sample("Sakurada_Fumiriya"); L,_=sample("Sendagaya_Shino"); D,_=sample("Darkness_Shibu"); V,_=sample("Victoria_Rubin"); out={}
    M=[s for s in M if s[0][:,2].max()<.232]                                       # without the one that stands up
    ahead=[s for s in M if mid(s)[1]<.030]; nape=[s for s in M if mid(s)[1]>=.030 and tip(s)[2]<.045]; crown=[s for s in M if mid(s)[1]>=.030 and tip(s)[2]>=.045]
    out["fringe"]=(M,cap)
    K=[s for s in K if not(np.ptp(s[0][:,0])>.10 and s[0][:,2].max()>.215)]; out["shag"]=([s for s in K if mid(s)[1]<.050]+[s for s in M if mid(s)[1]>-.015],cap)
    out["wolf"]=(ahead+crown+[low(longer(s,2.0 if abs(mid(s)[0])<.042 else 1.0,.07,.010)) for s in nape]+[low(longer((s[0]*[1.06,1.06,1]+[0,.004,.012],s[1],s[2]),1.6,.07,.018)) for s in nape[::2] if abs(mid(s)[0])<.045],cap)
    tail=[]
    for s in V:
        v=s[0]; t=v[np.argmax(v[:,2])]
        if np.abs(v[:,0]).max()>.125 and abs(mid(s)[0])>.10: tail.append(s)
    print("tail",len(tail),np.concatenate([x[0] for x in tail]).min(0).round(3),np.concatenate([x[0] for x in tail]).max(0).round(3))
    q=np.concatenate([x[0] for x in tail]); hi=q[q[:,2]>q[:,2].max()-.03].mean(0); sg=np.sign(hi[0]); moved=[]
    for a,b,c in tail:
        d=a-hi; p=np.stack([-sg*d[:,1]*.62,sg*d[:,0]*.80,d[:,2]*.92],1); moved.append(low((p+[0,.098,.080],b,c),.30))
    out["tied"]=(M+moved,cap)
    bang=[s for s in M if mid(s)[1]<.015]; fall=[s for s in L if np.ptp(s[0][:,0])<.16 and np.abs(s[0][:,0]).max()<.19 and not(mid(s)[1]<-.055 and tip(s)[2]>.03)]
    out["long"]=(bang+fall,cap); out["bob"]=([s for s in M if mid(s)[1]<.015]+[s for s in D if mid(s)[1]>-.055 and len(s[0])>60],cap)
    out["parted"]=([part(s) if mid(s)[1]<-.03 else s for s in M],cap)
    out["cropped"]=([trim(s,.62) for s in M],cap)
    out["swept"]=([aside(s) if mid(s)[1]<.030 else trim(s,.80) for s in M]+[wider(aside(s,-.75),1.012) for s in M if mid(s)[1]<.0 and mid(s)[0]<.012],cap)
    out["rounded"]=([wider(trim(s,.88),1.02) for s in round_locks()],cap)
    out["queue"]=([aside(s,-.55) if mid(s)[1]<.0 else trim(s,.72) for s in M]+queue(),cap)
    out["flicked"]=(flick(ahead,.50),cap)
    return {n:([slim(s) for s in S],c) for n,(S,c) in out.items()}
def styles_her():
    """Hers, chosen from the women and girls among the same samples and cut like a grown woman's."""
    L,cap=sample("Sendagaya_Shino"); D,_=sample("Darkness_Shibu"); V,_=sample("Victoria_Rubin"); T,_=sample("Vita"); M,_=sample("HairSample_Male"); out={}; reach=lambda s: np.abs(s[0][:,0]).max(); M=[s for s in M if s[0][:,2].max()<.232]
    T=[s for s in T if not(s[0][:,2].min()>.07 and (len(s[0])>250 or s[0][:,2].max()>.245))]; V=[s for s in V if len(s[0])>40]          # without the little buns, the two loose hairs on top and the clips
    T=[(s[0],s[1],s[2]*[1,.45]) if len(s[0]) in(98,104) and mid(s)[2]>.18 else s for s in T]          # the two short curls that lie across the fringe keep the colour of the roots
    front=[s for s in T if mid(s)[1]<.0]; back=[s for s in T if mid(s)[1]>=.0]; fall=[s for s in L if tip(s)[2]<.05]
    out["long"]=(front+[slim((a-[0,.006,0],b[(a[b][:,:,2]>.140).all(1)],c),.93) for a,b,c in back]+[s for s in fall if mid(s)[1]>.0]+[s for s in L if mid(s)[1]<=.0 and tip(s)[2]<-.05],cap); out["bob"]=(front+[slim((a-[0,.004,0],b,c),.93) for a,b,c in back]+[s for s in D if len(s[0])>60 and mid(s)[1]>.0],cap); out["fringe"]=(M,cap); out["shag"]=(T,cap)
    def short(s,k=.42,z0=.02):
        v=s[0].copy(); d=np.clip(z0-v[:,2],0,None); v[:,2]+=d*(1-k); v[:,0]*=1-.45*np.clip(d/.25,0,1); v[:,1]-=.35*np.clip(v[:,1]-.10,0,None)*np.clip(d/.1,0,1); return v,s[1],s[2]
    out["wolf"]=(T+[short(slim(s,.93)) for s in fall if mid(s)[1]>.02],cap)
    tail,rest=[],[]
    for s in V: (tail if reach(s)>.125 and abs(mid(s)[0])>.10 else rest).append(s)
    q=np.concatenate([x[0] for x in tail]); hi=q[q[:,2]>q[:,2].max()-.03].mean(0); sg=np.sign(hi[0]); moved=[]
    for a,b,c in tail: d=a-hi; p=np.stack([-sg*d[:,1]*.72,sg*d[:,0]*.90,d[:,2]*1.25],1); moved.append(low((p+[0,.098,.160],b,c),.25))
    out["tied"]=([s for s in T if mid(s)[1]<-.02]+[s for s in M if mid(s)[1]>-.02]+moved,cap)
    out["parted"]=([part(s) if mid(s)[1]<-.03 and tip(s)[2]>-.02 else s for s in M if mid(s)[1]<.0]+[s for s in rest if mid(s)[1]>-.01],cap)
    whole=[s for s in T if np.ptp(s[0],axis=0).max()>.045]                                                      # without the crumbs at the temples
    out["cropped"]=([wider(trim(s,.94 if abs(mid(s)[0])<.068 else .80),1.02) for s in whole if mid(s)[1]<.0]+[trim(s,.55) for s in whole if mid(s)[1]>=.0],cap)
    out["swept"]=([wider(aside(s,.80) if mid(s)[1]<.0 and abs(mid(s)[0])<.068 else s,1.035) for s in T]+[wider(aside(s,-.75),1.045) for s in T if mid(s)[1]<.0 and -.068<mid(s)[0]<.012],cap)
    out["rounded"]=([wider(s,1.075) for s in round_locks()],cap)
    out["queue"]=([wider(s,1.015) for s in M if mid(s)[1]<.015]+[wider(trim(s,.70),1.015) for s in M if mid(s)[1]>=.015]+queue(.012),cap)
    V2=[s for s in rest if not(mid(s)[1]<-.03 and tip(s)[2]>.05)]; out["flicked"]=(front+[(np.stack([s[0][:,0],s[0][:,1],np.where(s[0][:,2]<.06,.06-(.06-s[0][:,2])*.72,s[0][:,2])],1),s[1],s[2]) for s in V2 if mid(s)[1]>-.02],cap)
    return {n:([slim(s) for s in S],c) for n,(S,c) in out.items()}
def slim(s,k=.965):
    """Closer to the skull, so that nobody looks as if they wore a helmet."""
    v=s[0].copy(); g=np.clip((v[:,2]-.02)/.06,0,1)*(1-k); c=np.array([0,.004,.085]); return v+(c-v)*g[:,None],s[1],s[2]
