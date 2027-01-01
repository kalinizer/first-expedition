"""Hair in long smooth locks. Each starts at a parting, at the crown or at the hairline, lies over the skull, and runs in one piece to where the cut ends.
The short hair at the sides and the nape of a two-block cut is painted on the scalp.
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

side=lambda x: np.where(x<0,-1.,1.); CROWN=np.array([.004,.050,.150]); FRONT=np.array([0,-.098,.1165])
def resample(p,n): s=np.concatenate([[0],np.cumsum(np.linalg.norm(np.diff(p,axis=0),axis=1))]); x=np.linspace(0,s[-1],n); return np.stack([np.interp(x,s,p[:,i]) for i in range(3)],1)
def run(S,R,d0,cut,low=.006,puff=.010,pull=None,seed=0,wave=.0,loose=.5,step=.006,most=.55,rise=.03,stop=None):
    """Lets locks fall. cut(p): the height at which each ends. low, puff: how far off the skin they lie, at least and over the top. pull(p,s): a way they are combed on top of falling, s: metres from the root."""
    n=len(R); g=np.random.default_rng(seed); R=S.tq[S.tr.query(R)[1]]; puff=np.broadcast_to(puff,n); low=np.broadcast_to(low,n); d0=unit(np.asarray(d0,float)); p=R-S.near(R)[1]*.001; d=d0.copy(); P=[p]; on=np.ones(n,bool); end=np.zeros(n,int); jit=g.normal(0,.008,n); ph=g.uniform(0,6.28,n); wv=unit(np.stack([-d0[:,1],d0[:,0],d0[:,0]*0],1))
    for k in range(int(most/step)):
        s=k*step; h,nn=S.near(p); down=np.array([0,0,-1.])-nn*(-nn[:,2:3]); q=np.linalg.norm(down,axis=1,keepdims=True); hang=np.clip((h-.035)/.02,0,1)[:,None]; free=(p[:,2]<-.02)[:,None]; w=np.clip(q*1.15,0,1)**1.5*np.clip(s/.05,0,1)
        f=unit(np.where(free,np.array([0,0,-1.]),down/np.maximum(q,1e-6)*(1-hang)+np.array([0,0,-1.])*hang))*w+d0*(1-w)
        if pull is not None: f=f+pull(p,s)
        f=f+wv*np.sin(ph+s*55)[:,None]*wave; d=unit(d*.72+unit(f)*.28); q_=p+d*step; h,nn=S.near(q_); t=low+puff*st(0,rise,np.full(n,s)); lo=low*min(1,s/.012); q_=q_+nn*np.maximum(lo-h,0)[:,None]; q_=q_-nn*(np.clip(h-t,0,.03)*.30*(1-loose*np.clip((.09-q_[:,2])/.08,0,1))*(~free[:,0]))[:,None]; q_=q_+nn*(np.clip(t-h,0,.02)*.22*(q_[:,2]>.05))[:,None]
        p=np.where(on[:,None],q_,p); P.append(p); gone=on&((p[:,2]<cut(p)+jit)|(stop(p,s) if stop else False)); end[gone]=k+2; on&=~gone
        if not on.any(): break
    end[on]=len(P); P=np.stack(P,1); return [P[i,:max(e,6)] for i,e in enumerate(end)]
def locks(P,wide,thick=.006,seed=0,n=20,m=7,taper=.60,tips=.20):
    g=np.random.default_rng(seed); wide=np.broadcast_to(wide,len(P)); out=[]
    for i,(x,w) in enumerate(zip(P,wide)):
        ln=np.linalg.norm(np.diff(x,axis=0),axis=1).sum(); k=int(np.clip(ln/.010,8,n)); v,t,u=strand(resample(x,10),w*g.uniform(.88,1.12),thick*g.uniform(.85,1.15),seed*1000+i,k,m,taper=taper); u=u.copy(); u[:,1]*=np.clip(ln/tips,.30,1); out.append((v,t,u))
    return out
def fine(P,seed,share=.6,wide=.0065,off=.009,more=.02):
    """Single strands that leave the edge of a lock."""
    g=np.random.default_rng(seed); out=[]
    for x in P:
        if g.random()>share: continue
        x=resample(x,16); t=np.linspace(0,1,16)[:,None]; d=unit(np.gradient(x,axis=0)); o=unit(x-[0,.015,.05]); s=np.cross(d,o)*g.choice([-1,1]); y=x+s*off*g.uniform(.6,1.4)*(.3+.9*t)+o*(.0015+.004*t*g.uniform(0,1)); out.append(np.concatenate([y,y[-1:]+d[-1]*more*g.uniform(.3,1)]))
    return locks(out,wide,.0028,seed+50,14,4,.35)
def styles(S,under=True):
    """{name: locks}. under: with the single strands, which only show from close by."""
    out={}; th=lambda p:np.abs(around(p)); F=(lambda P,seed,**k:fine(P,seed,**k)) if under else (lambda P,seed,**k:[])
    def crown(n,turn=0.,r=.006,a0=0,a1=360,rise=.55): a=np.radians(np.linspace(a0,a1,n,endpoint=a1-a0<360)+turn); d=np.stack([np.sin(a),-np.cos(a),0*a],1); return CROWN+d*r,d+[0,0,rise]
    def part(x0,n,y0=-.092,y1=.050,ahead=-.45,behind=.35,rise=.55):
        y=np.linspace(y0,y1,n); z=np.interp(y,[-.098,-.07,0,.05],[.118,.136,.155,.152]); R=[];D=[]
        for s in(-1,1): R.append(np.stack([x0+s*.0035+0*y,y,z],1)); D.append(np.stack([s+0*y,np.linspace(ahead,behind,n),rise+0*y],1))
        return np.concatenate(R),np.concatenate(D)
    by=lambda front,temple,side_,back: lambda p: np.interp(th(p),[0,35,62,95,130,180],[front,front,temple,side_,back,back])
    # 1 fringe: a two-block with a soft fringe, swept a little to one side
    sw=lambda p,s: np.stack([.55*st(-.045,-.085,p[:,1])*st(.15,.09,p[:,2]),0*s-.10*st(.10,.14,p[:,2]),0*p[:,0]],1)
    R,D=crown(26); A=run(S,R,D,by(.072,.044,.038,.020),.009,.011,sw,11,.03); R,D=crown(22,7); B=run(S,R,D,by(.078,.056,.046,.030),.005,.006,sw,12,.02); R=np.stack([np.linspace(-.05,.045,8),np.full(8,-.060),np.full(8,.140)],1); C=run(S,R,np.stack([.25+R[:,0]*3,np.full(8,-1.),np.full(8,.9)],1),by(.069,.05,.05,.05),.012,.011,sw,13,.03)
    out["fringe"]=locks(B,.036,.005,1)+locks(A,.036,.007,2)+locks(C,.024,.006,3)+F(A+C,4)
    # 2 swept: up off the forehead and back, short at the sides
    X=np.linspace(-1,1,15); R=np.stack([X*.058,-.097+.030*X**2,.1180-.024*X**2],1); back=lambda p,s: np.stack([p[:,0]*(2.0-3*st(.0,.08,p[:,1])),0*p[:,0]+1.5*st(.10,.0,p[:,1]),0*p[:,0]+.55*st(.05,.0,np.full(len(p),s))],1)
    D=np.stack([X*.35+.12,np.full(15,.25),np.full(15,1.)],1); A=run(S,R,D,lambda p:np.full(len(p),.030),.007,np.interp(np.abs(X),[0,1],[.026,.010]),back,21,.02,rise=.045); R2=R+[.003,.016,.012]; B=run(S,R2,D,lambda p:np.full(len(p),.044),.005,np.interp(np.abs(X),[0,1],[.016,.006]),back,22,.02,rise=.045)
    L_=run(S,np.array([[-.012,-.097,.1175],[.020,-.096,.117]]),np.array([[-.5,-.9,.8],[.9,-.8,.9]]),lambda p:np.array([.052,.040]),.006,.016,None,23,.03); out["swept"]=locks(B,.030,.005,21)+locks(A,.031,.007,22)+locks(L_,.011,.005,23)+F(A+L_,24)
    # 3 wolf: layers over the brow and ears, and a long thin nape
    sp=lambda p,s: np.stack([np.tanh((p[:,0]-.008)/.02)*.55*st(-.035,-.08,p[:,1])*st(.15,.09,p[:,2]),0*p[:,0],0*p[:,0]],1); flick=lambda p,s: np.stack([p[:,0]*6*st(-.02,-.07,p[:,2]),.65*st(-.03,-.085,p[:,2])*(p[:,1]>0),0*p[:,0]],1)
    R,D=crown(26,3); A=run(S,R,D,by(.060,.022,.006,-.005),.010,.016,sp,31,.05); R,D=crown(20,0,.03,70,290); B=run(S,R-[0,0,.012],D,by(.07,.0,-.025,-.055),.006,.008,flick,32,.05); a=np.radians(np.linspace(108,252,13)); R=np.stack([np.sin(a)*.07,.012-np.cos(a)*.078,np.full(13,.045)],1); C=run(S,R,np.stack([np.sin(a),-np.cos(a),0*a-.6],1),by(.0,.0,-.055,-.072),.011,.004,flick,33,.05)
    R,D=crown(24,9,a0=-110,a1=110); B2=run(S,R,D,by(.076,.045,.02,.0),.006,.008,sp,35,.03); out["wolf"]=locks(B2,.036,.005,36)+locks(C,.026,.006,31)+locks(B,.032,.006,32)+locks(A,.033,.007,33)+F(A+B+C,34,share=.5)
    # 4 tied: everything drawn to a knot high at the back, two long locks left in front
    KN=np.array([0,.112,.078]); a=np.linspace(-180,180,53)[:-1]; R=np.stack([np.sin(np.radians(a))*.074,.015-np.cos(np.radians(a))*np.where(np.abs(a)<90,.112,.072),np.interp(np.abs(a),TH,ZL)+.005],1); R=R[~((np.abs(a)>72)&(np.abs(a)<112))]; R=np.concatenate([R,[[s*.073,-.010+.018*k,.062+.004*(k==1)] for s in(-1,1) for k in(0,1,2)]]); to=lambda p,s: unit(KN-p)*3
    A=run(S,R,KN-R+[0,0,.05],lambda p:np.full(len(p),-9.),.005,np.interp(R[:,2],[.03,.11],[.002,.006]),to,41,0,stop=lambda p,s:np.linalg.norm(p-KN,axis=1)<.024,most=.30); A=[np.concatenate([x[x.shape[0]*0:],[x[-1]*.4+KN*.6,KN+[0,-.004,0]]]) for x in A]
    g=np.random.default_rng(43); tail=[np.array([KN+[u*.3,-.004,w*.3],KN+[u*.9,.026,w+.006],KN+[u*1.6,.040+v,-.05],KN+[u*1.8+v*.3,.030+v*1.2,-.13],KN+[u*1.3+v*.4,.022+v,-.22-l]]) for u,v,w,l in zip(g.uniform(-.018,.018,16),g.uniform(-.012,.012,16),g.uniform(-.012,.012,16),g.uniform(-.03,.06,16))]; tie=[strand([KN+[np.cos(x)*.013,.006,np.sin(x)*.013] for x in np.linspace(b,b+3.5,5)],.012,.005,460+i,8,5,taper=.9) for i,b in enumerate((0,3.14))]
    L_=run(S,np.array([[-.020,-.096,.1165],[.024,-.095,.116],[.030,-.094,.115],[-.034,-.092,.113]]),np.array([[-.9,-.7,.7],[.9,-.7,.7],[1,-.3,.7],[-1,-.3,.7]]),lambda p:np.array([.030,-.005,.045,-.02]),.007,.012,lambda p,s:np.stack([side(p[:,0])*.5*(s<.06),0*p[:,0],0*p[:,0]],1),45,.03); out["tied"]=locks(A,.032,.0055,41,16,6,taper=.9)+locks([resample(x,12) for x in tail],.026,.009,42)+tie+locks(L_,.013,.005,44)+F(L_+[x for x in tail],46)
    # 5 long: parted near the middle, over the shoulders
    out_=lambda p,s: np.stack([side(p[:,0])*1.1*st(.066,.045,np.abs(p[:,0]))*st(-.03,-.07,p[:,1])*st(.125,.10,p[:,2]),.35*st(-.02,-.07,p[:,1])*st(.05,.0,p[:,2]),0*p[:,0]],1)
    def falls(x0,n,nb,front,temple,sd,bk,puff,seed,wide,ahead=-.35,wave=.02): R,D=part(x0,n,ahead=ahead); A=run(S,R,D,by(front,temple,sd,bk),.007,np.where(R[:,1]<-.06,puff*1.35,puff),out_,seed,wave); R,D=crown(nb,0,.010,80,280); B=run(S,R,D,by(front,temple,sd,bk),.008,puff,None,seed+1,wave); return A+B
    def below(z0,n,a0,cut,seed,wide): a=np.radians(np.concatenate([np.linspace(a0,180,n),-np.linspace(a0,180,n)[:-1]])); R=np.stack([np.sin(a)*.072,.015-np.cos(a)*np.where(np.abs(np.degrees(a))<90,.10,.075),np.full(len(a),z0)],1); return locks(run(S,R,np.stack([np.sin(a),-np.cos(a),0*a-.5],1),cut,.004,.004,None,seed,.02),wide,.006,seed)
    A=falls(-.006,9,11,-.13,-.15,-.19,-.22,.008,51,.036); out["long"]=below(.070,9,62,by(-.10,-.13,-.17,-.20),53,.030)+locks(A,.037,.007,52,28)+F(A,54,share=.5,more=.03)
    # 6 bob: to the jaw, a light fringe
    A=falls(.010,7,11,-.030,-.036,-.040,-.045,.009,61,.036,ahead=-.1); R=np.stack([np.linspace(-.046,.046,10),np.full(10,-.066),np.full(10,.138)],1); C=run(S,R,np.stack([R[:,0]*6+.1,np.full(10,-1.),np.full(10,.8)],1),by(.076,.06,.05,.05),.010,.010,lambda p,s:np.stack([p[:,0]*3,0*p[:,0],0*p[:,0]],1),62,.02); out["bob"]=below(.065,8,66,by(-.02,-.03,-.035,-.04),63,.030)+locks(A,.036,.007,64)+locks(C,.021,.0055,65)+F(A+C,66,share=.4)
    # 7 parted: a curtain over a two-block, lifted at the parting
    A=falls(.014,8,11,.030,.032,.030,.012,.011,71,.036,ahead=-.55,wave=.03); A2=falls(.014,6,9,.05,.048,.044,.030,.008,73,.036,ahead=-.4); out["parted"]=locks(A2,.036,.005,74)+locks(A,.034,.007,72)+F(A,75)
    return out
def round_(v,n,S,much=.55):
    """Normals of locks, leaned towards the head under them, so that hair is lit as one mass with strands in it and not as so many sticks."""
    d,i=S.tr.query(v,k=6); far=np.clip(1-(v[:,2]<-.06)*(-.06-v[:,2])/.05,0,1)[:,None]; m=unit(S.tn[i].mean(1)*.6+unit(v-[0,.015,.045])*.4); return unit(n*(1-much*far)+m*much*far)
