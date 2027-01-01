"""Clothes as sheets with two directions, u around and v down. A sheet has a place for each of its points, a relief (folds, seams, piping) in
metres, and a mask that says where its second colour goes. From these come the mesh, the normal map and the painted light and shade.
Nothing here is scanned or taken from anywhere: every fold is a stroke that is set down below or in wear.py."""
import numpy as np
from scipy import ndimage as nd
from mathutils.bvhtree import BVHTree
from mathutils import Vector
MAIN,SECOND,LINING,LEATHER,METAL,UNDER,GLOW,STEEL=range(8)
SIZE=4096
def smooth(a,b,x): t=np.clip((x-a)/(b-a),0,1); return t*t*(3-2*t)
class Body:
    def __init__(s,v,tris,weights,without=()):
        s.v=v; s.w=weights; s.names=list(weights); s.W=np.stack([weights[n] for n in s.names],1); s.W/=s.W.sum(1)[:,None]
        bad=sum((weights[n] for n in without if n in weights),np.zeros(len(v))) if without else np.zeros(len(v)); t=tris[(bad[tris]<.5).all(1)]; s.t=t; s.tree=BVHTree.FromPolygons([Vector(p) for p in v],t.tolist())
    def reach(s,o,d,far=.5):
        """How far it is from o outwards to the last of the body."""
        h=s.tree.ray_cast(Vector(o+d*far),Vector(-d),far); return far-h[3] if h[0] is not None else np.nan
    def hold(s,p,keep=None,blur=None):
        """Which bones hold these points: those of the nearest skin."""
        out=np.zeros((len(p),len(s.names)))
        for i,q in enumerate(p):
            c,_,f,_=s.tree.find_nearest(Vector(q)); t=s.t[f]; a,b,d=s.v[t]; c=np.array(c); m=np.stack([a-d,b-d],1); k=np.linalg.lstsq(m,c-d,rcond=None)[0]; k=np.clip([k[0],k[1],1-k[0]-k[1]],0,1); out[i]=k@s.W[t]/max(k.sum(),1e-6)
        if keep: m=np.array([any(n.startswith(k) for k in keep) for n in s.names]); q=out*m; ok=q.sum(1)>.05; out[ok]=q[ok]; out/=out.sum(1)[:,None]
        return out
def fill(a,wrap=True):
    """Holes in a row of distances, filled from both sides."""
    bad=np.isnan(a)
    if bad.all(): return np.full_like(a,.1)
    x=np.arange(len(a)); ok=~bad
    return np.interp(x,x[ok],a[ok],period=len(a) if wrap else None)
def rings(body,centre,axis_u,axis_v,n=72,far=.5,wrap=True):
    """Distances around a line of centres. axis_u, axis_v: the two directions of each ring, a=0 along axis_u."""
    a=np.arange(n)/n*2*np.pi; R=np.zeros((len(centre),n))
    for i,c in enumerate(centre):
        for j,t in enumerate(a): R[i,j]=body.reach(c,axis_u[i]*np.cos(t)+axis_v[i]*np.sin(t),far)
        R[i]=fill(R[i],wrap)
    return R
class Relief:
    """A picture of heights in metres, w pixels for wide metres across, h for tall metres down."""
    def __init__(s,w,h,wide,tall,wrap=False):
        s.w,s.h,s.wide,s.tall,s.wrap=w,h,wide,tall,wrap; s.z=np.zeros((h,w),np.float32); s.m=np.zeros((h,w),np.float32); s.glow=np.zeros((h,w),np.float32); s.tone=np.zeros((h,w),np.float32); s.U,s.V=np.meshgrid((np.arange(w)+.5)/w,(np.arange(h)+.5)/h)
    def stroke(s,pts,width,amp,sharp=.35,taper=(.25,.5)):
        """A fold: a ridge with a deep valley on one side. pts in (u,v), width and amp in metres."""
        p=np.array(pts,float)*[s.wide,s.tall]
        if len(p)>2:                                   # a soft curve through the points
            t=np.linspace(0,len(p)-1,14); i=np.clip(t.astype(int),0,len(p)-2); f=(t-i)[:,None]; g=np.gradient(p,axis=0); a,b=p[i],p[i+1]; p=a*(1+2*f)*(1-f)**2+g[i]*f*(1-f)**2+b*f*f*(3-2*f)+g[i+1]*f*f*(f-1)
        px=s.w/s.wide; r=3.2*width; lo=((p.min(0)-r)*px).astype(int); hi=((p.max(0)+r)*px).astype(int)+1; x0,x1=lo[0],hi[0]
        if not s.wrap: x0,x1=max(x0,0),min(x1,s.w)
        y0,y1=max(lo[1],0),min(hi[1],s.h)
        if x1<=x0 or y1<=y0: return
        X,Y=np.meshgrid((np.arange(x0,x1)+.5)/px,(np.arange(y0,y1)+.5)*s.tall/s.h); best=np.full(X.shape,9.); sd=np.zeros(X.shape); al=np.zeros(X.shape); n=len(p)-1
        for k in range(n):
            a,b=p[k],p[k+1]; e=b-a; L=max((e@e),1e-12); t=np.clip(((X-a[0])*e[0]+(Y-a[1])*e[1])/L,0,1); dx,dy=X-a[0]-t*e[0],Y-a[1]-t*e[1]; d=np.hypot(dx,dy); c=d<best; best=np.where(c,d,best); sd=np.where(c,np.sign(e[0]*dy-e[1]*dx)*d,sd); al=np.where(c,(k+t)/n,al)
        f=smooth(0,taper[0],al)*(1-smooth(1-taper[1],1,al)); wd=width*(.45+.55*f); q=sd/wd; ridge=np.exp(-(q/np.where(q>0,1.25,sharp+.35))**2); valley=np.exp(-((q+1.05)/.55)**2); o=(ridge-.62*valley)*amp*f
        ix=np.arange(x0,x1)%s.w; s.z[y0:y1,ix]+=o.astype(np.float32)
    def groove(s,f,width=.0016,deep=.0012):
        """A seam where f (a field in metres) is nought."""
        s.z-=deep*np.exp(-(f/width)**2); return s
    def piping(s,f,width=.0035,high=.0022,mask=True):
        k=np.clip(1-(f/width)**2,0,1)**.5; s.z+=high*k
        if mask: s.m=np.maximum(s.m,smooth(0,.25,k))
        return s
    def band(s,inside,high=.0010,edge=.0012,mask=True):
        """A strip sewn on where inside (metres from its edge, positive within) is above nought."""
        k=smooth(-edge,edge,inside); s.z+=high*k
        if mask: s.m=np.maximum(s.m,k)
        return s
    def stitch(s,f,at=.005,step=.0055,deep=.0005,along=None):
        t=along if along is not None else s.V*s.tall; k=np.exp(-((f-at)/.0006)**2)*(np.sin(t/step*2*np.pi)>-.25); s.z+=deep*k; s.tone+=.10*k; return s
    def noise(s,scale,seed,stretch=(1,1)):
        r=np.random.default_rng(seed); sg=(scale*s.h/s.tall*stretch[1],scale*s.w/s.wide*stretch[0]); a=nd.gaussian_filter(r.standard_normal((s.h,s.w)).astype(np.float32),sg,mode="wrap" if s.wrap else "reflect"); return a/a.std()
    def painted(s,top=.55,cavity=1.0,soft=.5):
        """Light and shade as a painter sets them down: folds lit from above, dark in the valleys, a light line on every edge. Half is neither."""
        mo="wrap" if s.wrap else "nearest"; px=s.w/s.wide; G=lambda a,m: nd.gaussian_filter(a,m*px,mode=mo)
        big=G(s.z,.004); gy=np.gradient(big,axis=0)*px; gx=np.gradient(big,axis=1)*px; lit=np.tanh((gy*.9-gx*.30)*1.6)*top
        cav=np.tanh((s.z-G(s.z,.010))/.0016)*.22+np.tanh((s.z-G(s.z,.0024))/.00045)*.16
        return np.clip(.5+lit*.30+cav*cavity+s.tone,0,1)
    def normal(s):
        px=s.w/s.wide; py=s.h/s.tall; mo="wrap" if s.wrap else "edge"; z=np.pad(s.z,1,mode="edge")
        if s.wrap: z[1:-1,0]=s.z[:,-1]; z[1:-1,-1]=s.z[:,0]
        gx=(z[1:-1,2:]-z[1:-1,:-2])*.5*px; gy=(z[2:,1:-1]-z[:-2,1:-1])*.5*py; n=np.stack([-gx,gy,np.ones_like(gx)],-1); return n/np.linalg.norm(n,axis=-1,keepdims=True)
class Atlas:
    def __init__(s,size=SIZE): s.size=size; s.p=np.zeros((size,size,4),np.float32); s.p[...,0]=.5; s.n=np.zeros((size,size,3),np.float32); s.n[...,2]=1; s.x=s.y=s.row=0
    def put(s,r):
        """A place in the picture, as a number for now: U + 4 times the number. lay() finds where everything goes, the tallest first."""
        s.all=getattr(s,"all",[]); s.all.append(r); return np.array([(len(s.all)-1)*4.,0,1,1])
    def lay(s):
        g=6; sky=np.zeros(s.size,int); s.rects=[None]*len(s.all); pad=lambda a: np.pad(a,((g,g),(g,g))+((0,0),)*(a.ndim-2),mode="edge")
        for i in sorted(range(len(s.all)),key=lambda i:(-s.all[i].h,-s.all[i].w)):
            r=s.all[i]; w,h=r.w,r.h; W,H=w+2*g,h+2*g; y0,x0=min((int(sky[x:x+W].max()),x) for x in range(0,s.size-W+1,8)); assert y0+H<=s.size,f"the picture is full at {i}, {sum(q.w*q.h for q in s.all)/s.size**2:.2f} of it asked for"; sky[x0:x0+W]=y0+H; x,y=x0+g,y0+g
            q=np.stack([r.painted(),np.clip(r.m,0,1),np.full_like(r.m,.5),np.clip(r.glow,0,1)],-1); s.p[y0:y0+H,x0:x0+W]=pad(q); s.n[y0:y0+H,x0:x0+W]=pad(r.normal()); s.rects[i]=(x/s.size,y/s.size,w/s.size,h/s.size)
        s.y=int(sky.max())
    def find(s,uv):
        i=np.floor(uv[:,0]/4+1e-6).astype(int); R=np.array(s.rects)[i]; return np.stack([R[:,0]+np.clip(uv[:,0]-4*i,0,1)*R[:,2],R[:,1]+np.clip(uv[:,1],0,1)*R[:,3]],1)
class Mesh:
    """What several sheets add up to."""
    def __init__(s,body): s.b=body; s.v=[];s.t=[];s.uv=[];s.c=[];s.w=[];s.n=[];s.count=0
    def add(s,v,t,uv,a,b,w,nor,ao=None):
        """a, b: the colours for where the mask is off and on."""
        k=len(v); s.v.append(v); s.t.append(np.asarray(t)+s.count); s.uv.append(uv); c=np.zeros((k,4)); c[:,0]=(a+.5)/16; c[:,1]=(b+.5)/16; c[:,2]=0; c[:,3]=1 if ao is None else ao; s.c.append(c); s.w.append(w); s.n.append(nor); s.count+=k
    def done(s): return [np.concatenate(x) for x in(s.v,s.t,s.uv,s.c,s.w,s.n)]
def grid_tris(nv,nu,wrap,flip=False):
    i,j=np.meshgrid(np.arange(nv-1),np.arange(nu if wrap else nu-1),indexing="ij"); i,j=i.ravel(),j.ravel(); W=nu+1 if wrap else nu; a=i*W+j; b=a+1; c=a+W; d=c+1
    t=np.concatenate([np.stack([a,c,b],1),np.stack([b,c,d],1)]); return t[:,::-1] if flip else t
def grid_normals(P,wrap):
    du=np.gradient(P,axis=1); dv=np.gradient(P,axis=0)
    if wrap: du[:,0]=du[:,-1]=(P[:,1]-P[:,-2])/2
    n=np.cross(dv,du); n/=np.maximum(np.linalg.norm(n,axis=-1,keepdims=True),1e-9); return n
def sheet(M,A,P,r,a,b,wrap=False,lining=None,thick=0.0,w=None,keep=None,raise_=1.0,rect=None,turn=False,lift=True,cutv=(),cutu=(),dye=None):
    """P: points [down, around], the last column repeats the first when wrap. lining: colour of the inside, for what can be seen from behind."""
    nv,nu=P.shape[:2]; rect=A.put(r) if rect is None else rect; N=grid_normals(P,wrap)*(-1 if turn else 1)
    if lift:                                                   # the large folds are really there
        z=nd.gaussian_filter(r.z,(.005*r.h/r.tall,.005*r.w/r.wide),mode="wrap" if r.wrap else "nearest"); iy=np.clip((np.arange(nv)/(nv-1)*(r.h-1)).astype(int),0,r.h-1); ix=(np.arange(nu)/(nu-1)*(r.w-1)).astype(int); P=P+N*(z[np.ix_(iy,ix)]*raise_)[...,None]; N=grid_normals(P,wrap)*(-1 if turn else 1)
    vs,us=np.arange(nv)/(nv-1),np.arange(nu)/(nu-1); A_=np.full((nv,nu),a)
    if dye:                                                    # bands of other colours: a row or column twice at each border
        for ax,cut in((0,cutv),(1,cutu)):
            x=vs if ax==0 else us; y=np.sort(np.r_[x[np.min(np.abs(x[:,None]-np.array(cut)[None]),1)>.004] if len(cut) else x,np.repeat(cut,2)]); i=np.clip(np.searchsorted(x,y,"right")-1,0,len(x)-2); f=(y-x[i])/(x[i+1]-x[i]); mix=lambda Q: np.take(Q,i,ax)*(1-f).reshape((-1,1,1) if ax==0 else (1,-1,1))+np.take(Q,i+1,ax)*f.reshape((-1,1,1) if ax==0 else (1,-1,1)); P,N=mix(P),mix(N)
            if ax==0: vs=y
            else: us=y
        side=lambda y: np.array([y[k]+(1e-4 if k and y[k]==y[k-1] else -1e-4 if k+1<len(y) and y[k]==y[k+1] else 0) for k in range(len(y))]); nv,nu=len(vs),len(us); A_=np.vectorize(dye)(*np.meshgrid(side(vs),side(us),indexing="ij"))
    a=A_.reshape(-1)
    V,U=np.meshgrid(vs,us,indexing="ij"); uv=np.stack([rect[0]+U*rect[2],rect[1]+V*rect[3]],-1).reshape(-1,2); p=P.reshape(-1,3); n=N.reshape(-1,3)
    if w is None: w=M.b.hold(p,keep)
    t=grid_tris(nv,nu,False,turn); M.add(p,t,uv,a,b,w,n)
    if lining is not None:
        q=p-n*max(thick,.0012); M.add(q,t[:,::-1],uv,lining,b if thick<0 else lining,w,-n)
        if thick>0:                                            # the edge all round
            i=np.arange(nv*nu).reshape(nv,nu); loop=np.concatenate([i[0,:-1],i[:-1,-1],i[-1,:0:-1],i[:0:-1,0]]) if not wrap else None
            for L in([loop] if loop is not None else [i[0],i[-1][::-1]]):
                k=len(L); closed=loop is not None; e=np.concatenate([p[L],q[L]]); en=np.concatenate([n[L]*.4,-n[L]*.4]); ring=np.roll(p[L],-1,0)-np.roll(p[L],1,0); o=np.cross(ring,n[L]); o/=np.maximum(np.linalg.norm(o,axis=1,keepdims=True),1e-9); en=np.concatenate([o,o]); j=np.arange(k if closed else k-1); j2=(j+1)%k
                tt=np.concatenate([np.stack([j,j2,j+k],1),np.stack([j2,j2+k,j+k],1)]); tt=tt if turn else tt[:,::-1]; M.add(e,tt,np.concatenate([uv[L],uv[L]]),b,b,np.concatenate([w[L],w[L]]),en)
    return rect
