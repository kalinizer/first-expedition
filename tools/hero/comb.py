"""Hair that grows: every lock has a root on the scalp behind a hairline, follows the skull, lifts, and falls. Seven ways to wear it.
Places are measured from the joint of the head (x to their left, y behind, z up)."""
import numpy as np
from scipy.spatial import cKDTree
from hair import strand
unit=lambda a: a/np.maximum(np.linalg.norm(a,axis=-1,keepdims=True),1e-9)
st=lambda a,b,x: np.clip((x-a)/(b-a),0,1)**2*(3-2*np.clip((x-a)/(b-a),0,1))
TH=[0,14,28,40,50,58,66,76,92,106,120,140,180]; ZL=[.1130,.1150,.1130,.1020,.0830,.0560,.0230,.0200,.0560,.0440,.0020,-.0330,-.0440]
def around(q): return np.degrees(np.arctan2(q[...,0],-(q[...,1]-.015)))
def line(q): return np.interp(np.abs(around(q)),TH,ZL)
def scalp(x,y,z):
    """For the picture of the skin: how much hair grows here, 0..1, with an edge of single hairs."""
    import scipy.ndimage as nd
    q=np.stack([x,y,z],-1); r=np.random.default_rng(4).standard_normal(x.shape); r=nd.gaussian_filter(r,(1.2,5)); r/=r.std(); return st(-.0025,.0045,z-line(q)+r*.0016)
class Scalp:
    def __init__(s,q,n,t):
        """q, n, t: the head, its normals and triangles."""
        s.q,s.n=q,n; c=q[t].mean(1); ear=(np.abs(c[:,0])>.062)&(c[:,1]>-.018)&(c[:,1]<.026)&(c[:,2]<.052); k=(c[:,2]>line(c)+.002)&~ear&(c[:,2]>-.05); s.t=t[k]; u=np.unique(t[~ear & (c[:,2]>-.07)]); s.tr=cKDTree(q[u]); s.tq,s.tn=q[u],n[u]
    def near(s,p):
        d,i=s.tr.query(p,k=4); w=1/(d+1e-4); w/=w.sum(1,keepdims=True); n=unit((s.tn[i]*w[...,None]).sum(1)); h=(((p[:,None]-s.tq[i])*s.tn[i]).sum(2)*w).sum(1); return h,n
    def roots(s,gap,seed,ok=None):
        g=np.random.default_rng(seed); a=s.q[s.t]; A=np.linalg.norm(np.cross(a[:,1]-a[:,0],a[:,2]-a[:,0]),axis=1); i=g.choice(len(A),9000,p=A/A.sum()); u=g.random((9000,2)); u=np.where(u.sum(1,keepdims=True)>1,1-u,u); p=a[i,0]+(a[i,1]-a[i,0])*u[:,:1]+(a[i,2]-a[i,0])*u[:,1:]
        if ok is not None: p=p[ok(p)]
        out=[]; 
        for x in p:
            if all(((x-y)**2).sum()>gap**2 for y in out): out.append(x)
        return np.array(out)
def side(x): return np.where(x<0,-1.,1.)
def grow(S,R,flow,L,low,lift,fall,steps=15,bounce=.0,seed=0,stiff=.55,clump=.5,gap=.030,keep=.004,start=None):
    """Paths of locks. flow(p,R,t): which way they are combed. low: how far off the skin the layer lies. lift: how far they rise in their middle. fall: how soon weight wins."""
    n=len(R); g=np.random.default_rng(seed); L=np.broadcast_to(L,n).astype(float); low=np.broadcast_to(low,n).astype(float); lift=np.broadcast_to(lift,n).astype(float); fall=np.broadcast_to(fall,n).astype(float); _,nr=S.near(R); p=R-nr*.002; f=flow(R,R,0.); f=f-nr*(f*nr).sum(1,keepdims=True); d=unit(unit(f)+nr*(.35+lift[:,None]*22)); P=[p]; wob=g.normal(0,1,(n,3)); ph=g.uniform(0,6.3,n)
    for k in range(steps):
        t=(k+1)/steps; h,nn=S.near(p); f=unit(flow(p,R,t)); w=(fall*t**1.3)[:,None]; want=unit(f*(1-w)+np.array([0,0,-1.])*w+wob*.10+np.sin(ph+t*5)[:,None]*wob[:,::-1]*bounce); d=unit(d*stiff+want*(1-stiff)); q=p+d*(L/steps)[:,None]; h,nn=S.near(q); tgt=low+lift*np.sin(np.pi*min(1,t*.9+.05))**.8; q=q+nn*(np.maximum(low*min(1,t*4)+.002-h,0))[:,None]; over=np.clip(h-tgt-.004,0,None)*(1-np.clip(fall*t*1.3,0,1))*.35; q=q-nn*over[:,None]; p=q; P.append(p)
    P=np.stack(P,1); t=np.linspace(0,1,steps+1)[None,:,None]
    if clump>0:
        lead=[]; 
        for i in range(n):
            if all(((R[i]-R[j])**2).sum()>gap**2 for j in lead): lead.append(i)
        j=np.array(lead)[cKDTree(R[lead]).query(R)[1]]; off=(P-P[j]); P=P-off*t**1.5*clump*np.clip(1.6-np.linalg.norm(R-R[j],axis=1)/gap,0,1)[:,None,None]
    for k in range(1,P.shape[1]):          # gathering them may have drawn some through the skin
        for _ in range(3): h,nn=S.near(P[:,k]); P[:,k]+=nn*np.where((h<.005)&(h>-.05),.006-h,0)[:,None]*min(1,k/3)
    return P
def locks(P,wide,thick=.008,seed=0,n=11,m=6,taper=.5):
    g=np.random.default_rng(seed); wide=np.broadcast_to(wide,len(P)); out=[]
    for i,(x,w) in enumerate(zip(P,wide)):
        v,t,u=strand(x[np.linspace(0,len(x)-1,7).astype(int)],w*g.uniform(.8,1.2),thick*g.uniform(.8,1.2),seed*1000+i,n,m,taper=taper); u=u.copy(); u[:,1]*=np.clip(np.linalg.norm(np.diff(x,axis=0),axis=1).sum()/.20,.30,1); out.append((v,t,u))          # the second colour belongs to long ends, not to every lock
    return out
W0=np.array([.004,.070,.150])          # where the hair turns, at the back of the top
def away(p): return unit(p-W0)
def styles(S,under=True):
    """{name: locks}. under: with the short layer next to the skin, which only shows from close by."""
    out={}; a_=lambda p:np.abs(around(p)); front=lambda p:(a_(p)<56)&(p[:,1]<-.045)&(p[:,2]>.085); top=lambda p:p[:,2]>.100
    def base(gap=.0165,low=.0035,seed=1,ok=None,long=.050,flow=lambda p,R,t:away(p),fall=.5,wide=.024):
        R=S.roots(gap,seed,ok); C=np.array([W0+[np.cos(a)*r,np.sin(a)*r*.8,0] for r,n in((.004,3),(.012,6)) for a in np.linspace(0,6.28,n,endpoint=False)]); C=S.tq[S.tr.query(C)[1]]; lid=locks(grow(S,C,flow,.040,low+.004,.001,.2,seed=seed,clump=0),.024,.005,seed+900,8,5)          # lid: closes the spot where the hair turns
        return lid+[] if not under else lid+locks(grow(S,R,flow,long,low,.002,fall,seed=seed,clump=.35),wide,.006,seed,8,5)
    def crop(seed=3,long=.040,low=.0045,fall=.35,gap=.0135,lift=.002):
        """Short sides and back, lying close."""
        R=S.roots(gap,seed,lambda p:(p[:,2]<.108)&~((a_(p)<50)&(p[:,2]>.06))); return locks(grow(S,R,lambda p,R,t:unit(np.stack([p[:,0]*0,np.full(len(p),.45),np.full(len(p),-1.)],1)),long,low,lift,fall,seed=seed,clump=.4,gap=.022),.017,.005,seed,8,5)
    def edge(flow,long,seed):
        """A close row along the hairline over the forehead, so that no skin shows between the locks behind it."""
        X=np.linspace(-.045,.045,13); R=np.stack([X,np.full(13,-.098)+np.abs(X)**2*9,np.full(13,.1185)-np.abs(X)**2*5],1); R=S.tq[S.tr.query(R)[1]]; return locks(grow(S,R,flow,long,.006,.006,.5,seed=seed,clump=.3),.020,.0055,seed,10,5)
    # 1 fringe: short at the sides, the top brought forward and swept to one side over the brow
    def f1(p,R,t): s=.55+1.0*t; fr=st(.02,-.06,p[:,1]); return away(p)+np.stack([s*fr,-.5*(1-fr)*st(.09,.12,p[:,2]),-.25*fr],1)
    R=S.roots(.0165,11,lambda p:(p[:,2]>.098)); L=np.where(R[:,1]<-.03,.100,.090)-.014*st(.03,.06,np.abs(R[:,0])); out["fringe"]=base(seed=2)+crop(5,.040)+locks(grow(S,R,f1,L,.010,.017,.50,seed=12,clump=.70,gap=.036,bounce=.08),.026,.006,13,12)
    # 2 shag: longer all round, tips that stand away
    def f2(p,R,t): fr=st(.0,-.06,p[:,1]); return away(p)+np.stack([np.tanh((R[:,0]-.014)/.014)*(.35+.75*t)*(.45+.55*fr),-.25*fr*(1-.8*t)+.1*(1-fr),.15*np.sin(t*6+R[:,0]*90)],1)
    R=S.roots(.0172,21); z=R[:,2]; L=np.interp(z,[-.04,.04,.10,.15],[.060,.092,.118,.130]); out["shag"]=base(seed=3)+edge(f2,.060,24)+locks(grow(S,R,f2,L,np.interp(z,[0,.14],[.006,.011]),np.interp(z,[-.03,.05,.14],[.004,.010,.016]),.45,seed=22,clump=.70,gap=.036,bounce=.12),.027,.0062,23,13)
    # 3 wolf: the same top, and a long thin back
    N_=S.roots(.0140,31,lambda p:(p[:,2]<.055)&(a_(p)>112)); nape=locks(grow(S,N_,lambda p,R,t:np.stack([R[:,0]*(4+9*t),np.full(len(p),.42+.35*st(.5,1,t)),np.full(len(p),-1.)],1),np.interp(N_[:,2],[-.04,.05],[.080,.125]),.005,.006,.15,seed=32,clump=.6,bounce=.14),.022,.006,33,13)
    R=S.roots(.0172,34,lambda p:p[:,2]>.040); z=R[:,2]; out["wolf"]=base(seed=4)+edge(f2,.060,37)+nape+locks(grow(S,R,f2,np.interp(z,[.04,.10,.15],[.085,.112,.125]),.009,np.interp(z,[.04,.14],[.007,.015]),.5,seed=35,clump=.70,gap=.036,bounce=.10),.027,.0062,36,13)
    # 4 tied: combed back off the forehead to a knot, a few locks left loose in front
    KN=np.array([0,.108,.062]); ears=lambda p:~((a_(p)>50)&(a_(p)<114)&(p[:,2]<.062)); R=S.roots(.0140,41,ears); D=np.linalg.norm(R-KN,axis=1); P=grow(S,R,lambda p,R,t:KN-p,D*1.12,.005,np.interp(R[:,2],[0,.13],[.003,.014]),.0,seed=42,clump=.25,stiff=.45); tt=np.linspace(0,1,P.shape[1])[None,:,None]; P=P+(KN+unit(R-KN)*.010-P[:,-1:][:,0])[:,None]*tt**2.2; g=np.random.default_rng(43)
    tail=[strand([KN+[u*.3,-.004,w*.3],KN+[u,.026,w+.004],KN+[u*1.9,.030+v,-.07],KN+[u*1.7+v*.4,.018+v*1.2,-.17-l]],.026,.011,430+i,14,6,out=(u*18,1,.2)) for i,(u,v,w,l) in enumerate(zip(g.uniform(-.020,.020,20),g.uniform(-.014,.016,20),g.uniform(-.014,.014,20),g.uniform(-.05,.07,20)))]
    a=np.linspace(0,2*np.pi,9); tie=[strand([KN+[np.cos(x)*.013,.006,np.sin(x)*.013] for x in np.linspace(b,b+3.5,5)],.012,.005,460+i,8,5,taper=.9) for i,b in enumerate((0,3.14))]
    def loose(x0,dx,ln,seed): R=np.array([[x0,-.098+abs(x0)*.30,.1165-abs(x0)*.16]]); R=S.q[cKDTree(S.q).query(R)[1]]+[[0,0,.002]]; return locks(grow(S,R,lambda p,R,t:np.array([[dx*(1-t*.5),-.8+1.3*t,.25-2.0*t]]),ln,.005,.006,.95,seed=seed,clump=0,stiff=.5),.014,.005,seed,13)
    out["tied"]=base(seed=5,ok=ears,flow=lambda p,R,t:KN-p,fall=0)+locks(P,.021,.008,44,12)+tail+tie+loose(.020,.75,.105,45)+loose(.030,1.0,.125,46)+loose(-.014,-.7,.095,47)+loose(-.028,-1.0,.115,48)+loose(.012,.25,.075,49)
    # 5 long: parted near the middle, over the ears to the shoulders
    def fp(x0,back): 
        def f(p,R,t): s=side(R[:,0]-x0); tp=st(.085,.13,p[:,2]); in_=st(.066,.045,np.abs(p[:,0]))*st(-.03,-.07,p[:,1])*st(.125,.10,p[:,2]); return np.stack([s*(.20+.70*tp+1.2*in_),np.full(len(p),back)+.15*(1-t),-.95+.55*tp+0*t],1)
        return f
    R=S.roots(.0150,51); L=np.interp(R[:,2],[-.04,.05,.15],[.19,.25,.33])*np.random.default_rng(5).uniform(.82,1.08,len(R)); out["long"]=base(seed=6,flow=fp(-.008,.35))+locks(grow(S,R,fp(-.008,.28),L,np.interp(R[:,2],[0,.14],[.004,.011])+.004*st(.05,.0,np.abs(R[:,0]+.008)),np.interp(R[:,2],[0,.14],[.003,.006]),.95,steps=24,seed=52,clump=.60,bounce=.05,gap=.034),.025,.0062,53,15)
    # 6 bob: to the jaw, with a full fringe
    def f6(p,R,t): return away(p)+np.stack([0*t*p[:,0],0*p[:,0],-.3+0*p[:,0]],1)
    R=S.roots(.0145,61); fr=front(R)|((a_(R)<48)&(R[:,1]<.0)&top(R)); tip_z=np.where(fr,.068,-.040+.012*np.abs(R[:,0])/.07); L=np.where(fr,.050+np.linalg.norm(R[:,:2]-[0,-.098],axis=1)*.95,np.linalg.norm(R-np.stack([R[:,0]*0+.085*side(R[:,0]),R[:,1],tip_z],1),axis=1)*1.02+.015); out["bob"]=base(seed=7)+locks(grow(S,R,f6,L,np.interp(R[:,2],[0,.14],[.005,.011]),np.interp(R[:,2],[-.03,.14],[.004,.010]),.72,steps=18,seed=62,clump=.45,bounce=.06),.026,.0062,63,13,taper=.72)
    # 7 parted: lifted off a side parting and falling to both temples, close at the sides
    def f7(p,R,t): s=side(R[:,0]-.020); tp=st(.075,.125,p[:,2]); fr=st(-.01,-.07,R[:,1]); return np.stack([s*(.35+.85*tp)*(1-.35*t*fr),.30-fr*(.75-1.1*t),.35*tp*(1-t)-1.1*t*1.0-.15],1)
    R=S.roots(.0145,71,lambda p:(p[:,2]>.096)&~((np.abs(p[:,0]-.016)<.022)&(p[:,2]<line(p)+.013)&(p[:,1]<-.04))); far=np.abs(R[:,0]-.020); L=np.interp(R[:,1],[-.09,-.03,.07],[.104,.100,.084])*np.interp(far,[0,.06],[1.14,.80]); out["parted"]=base(seed=8,ok=lambda p:p[:,2]<.10,flow=f7,long=.045)+crop(75,.042)+locks(grow(S,R,f7,L,np.interp(far,[0,.05],[.0135,.006]),np.interp(R[:,1],[-.09,0],[.019,.010]),.60,seed=72,clump=.55,bounce=.08),.026,.0062,73,12)
    return out

def round_(v,n,S,much=.55):
    """Normals of locks, leaned towards the head under them, so that hair is lit as one mass with strands in it and not as so many sticks."""
    d,i=S.tr.query(v,k=6); far=np.clip(1-(v[:,2]<-.06)*(-.06-v[:,2])/.05,0,1)[:,None]; m=unit(S.tn[i].mean(1)*.6+unit(v-[0,.015,.045])*.4); return unit(n*(1-much*far)+m*much*far)
