"""One lock of hair, and how locks become one mesh. Where they grow and how they fall: comb.py."""
import numpy as np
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
