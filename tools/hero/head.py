"""The head: MakeHuman's (CC0) with real bone under it, shaped after the grown men of Korean comics, on the same mesh as the body, so there is no
seam at the neck. Sliders and expressions are made of MakeHuman's own shape files and move lids, lashes, lips and skin together. Eyes, lashes,
brows and every picture on it are our own, drawn here."""
import os
import numpy as np
import flesh
from flesh import full,PTS,QUADS,N,base,WHO
from PIL import Image
from scipy.spatial import cKDTree
from scipy import ndimage as nd
U="expression/units/caucasian/"
st=lambda a,b,x: np.clip((x-a)/(b-a),0,1)**2*(3-2*np.clip((x-a)/(b-a),0,1))
EAST={"macrodetails/asian-male-young":.40,"macrodetails/caucasian-male-young":-.40}          # on top of the body's own half and half, for the head alone
MAN={"head/head-fat-decr":.35,"head/head-oval":.35,"head/head-age-decr":.20,"head/head-back-scale-depth-decr":.30,"head/head-scale-horiz-decr":.20,"head/head-scale-vert-decr":.15,"forehead/forehead-trans-backward":.10,
 "chin/chin-width-decr":.15,"chin/chin-height-incr":.05,"head/head-rectangular":.15,"chin/chin-prominent-incr":.55,"chin/chin-bones-incr":.55,"chin/chin-jaw-drop-decr":.25,"cheek/{lr}-cheek-bones-incr":.20,"cheek/{lr}-cheek-volume-decr":.30,"cheek/{lr}-cheek-inner-decr":.15,
 "neck/neck-double-decr":1.6,"neck/neck-scale-horiz-decr":.20,"neck/neck-scale-depth-decr":.30,
 "eyes/{lr}-eye-scale-incr":1.9,"eyes/{lr}-eye-height3-incr":.30,"eyes/{lr}-eye-bag-decr":1.0,"eyes/{lr}-eye-corner2-down":.25,"eyes/{lr}-eye-corner1-up":.55,"eyes/{lr}-eye-epicanthus-in":.25,
 "nose/nose-scale-horiz-decr":.55,"nose/nose-volume-decr":.60,"nose/nose-point-width-decr":.70,"nose/nose-nostrils-width-decr":.70,"nose/nose-flaring-decr":.65,"nose/nose-greek-incr":.45,"nose/nose-scale-vert-decr":.20,"nose/nose-point-up":.05,"nose/nose-scale-depth-incr":.10,
 "eyebrows/eyebrows-trans-down":.60,"eyebrows/eyebrows-trans-backward":.02,"eyebrows/eyebrows-angle-up":.10,
 "mouth/mouth-scale-horiz-decr":.15,"mouth/mouth-cupidsbow-incr":.45,"mouth/mouth-lowerlip-volume-incr":.45,"mouth/mouth-upperlip-volume-incr":.25,"mouth/mouth-trans-backward":.25,"mouth/mouth-angles-down":.05,U+"mouth-compression":.05}
STYLE=dict(eye=1.27,eye_out=.022,eye_down=.012,eye_back=.016,jaw=.97,short=.97,nose=.95,nose_deep=1.0)
if WHO=="woman":
    EAST={"macrodetails/asian-female-young":.30,"macrodetails/caucasian-female-young":-.30}
    MAN={"head/head-fat-decr":.30,"head/head-oval":.40,"head/head-back-scale-depth-decr":.30,"head/head-scale-horiz-decr":.15,"head/head-scale-vert-decr":.10,
     "chin/chin-width-decr":.30,"chin/chin-prominent-incr":.20,"chin/chin-bones-decr":.10,"chin/chin-jaw-drop-decr":.25,"cheek/{lr}-cheek-bones-incr":.15,"cheek/{lr}-cheek-volume-decr":.10,
     "neck/neck-double-decr":1.4,"neck/neck-scale-horiz-decr":.20,"neck/neck-scale-depth-decr":.20,
     "eyes/{lr}-eye-scale-incr":1.7,"eyes/{lr}-eye-height3-incr":.40,"eyes/{lr}-eye-height2-incr":.15,"eyes/{lr}-eye-bag-decr":1.0,"eyes/{lr}-eye-corner2-down":.20,"eyes/{lr}-eye-corner1-up":.40,"eyes/{lr}-eye-epicanthus-in":.20,
     "nose/nose-scale-horiz-decr":.55,"nose/nose-volume-decr":.60,"nose/nose-point-width-decr":.75,"nose/nose-nostrils-width-decr":.75,"nose/nose-flaring-decr":.70,"nose/nose-greek-incr":.25,"nose/nose-scale-vert-decr":.25,"nose/nose-point-up":.25,
     "eyebrows/eyebrows-trans-up":.10,"mouth/mouth-scale-horiz-decr":.25,"mouth/mouth-cupidsbow-incr":.50,"mouth/mouth-lowerlip-volume-incr":.50,"mouth/mouth-upperlip-volume-incr":.35,"mouth/mouth-trans-backward":.15,"mouth/mouth-angles-up":.10}
    STYLE=dict(eye=1.34,eye_out=.020,eye_down=.02,eye_back=.020,jaw=.95,short=.96,nose=.92,nose_deep=.95)
def east():
    """That difference as a change of features alone: without being shorter or smaller."""
    P=flesh.shape({}); Q=P+moved(EAST); k=np.zeros(N,bool); k[np.unique(np.concatenate([np.array(q) for q in QUADS["body"]]))]=1; k&=PTS[:,1]>6.3; a,b=P[k].mean(0),Q[k].mean(0); s=((P[k]-a)*(Q[k]-b)).sum()/((Q[k]-b)**2).sum(); return ((Q-b)*s+a-P)*st(5.9,6.5,PTS[:,1])[:,None]
def stylise(P,**k):
    """What a painter does to a true face: larger eyes, lids, ball and lashes alike, a shorter and slimmer lower half, a smaller nose. In MakeHuman's space: x to their left, y up, z out of the face, in decimetres."""
    k={**STYLE,**k}; P=P.copy(); C={}
    for l in "lr": u=np.unique(np.array(QUADS[f"helper-{l}-eye"])); C[l]=(P[u].max(0)+P[u].min(0))/2
    ey=C["l"][1]; head=st(ey-1.45,ey-1.05,P[:,1]); fr=st(.45,.95,P[:,2])
    low=st(ey-.35,ey-1.05,P[:,1]); P[:,0]*=1-(1-k["jaw"])*low*head*st(.1,.7,P[:,2]); d=np.clip(ey-.12-P[:,1],0,None); P[:,1]+=np.minimum(d,1.05)*(1-k["short"])*head
    n=np.exp(-(np.abs(P[:,0])/.17)**4)*st(ey-.60,ey-.45,P[:,1])*st(ey+.05,ey-.15,P[:,1])*fr; z0=1.50; P[:,0]*=1-(1-k["nose"])*n; P[:,2]-=np.clip(P[:,2]-z0,0,None)*(1-k["nose_deep"])*n
    for l in "lr":
        c=C[l]+[0,0,.0]; d=P-c; r=np.linalg.norm(d*[1,1,.8],axis=1); w=1-st(.17,.56,r); w=w*st(.03,.15,P[:,0]*(1 if l=="l" else -1)); P=P+w[:,None]*(d*(k["eye"]-1)+np.array([k["eye_out"]*(1 if l=="l" else -1),-k["eye_down"],-k["eye_back"]]))
    return P
def eyes(n,v): return {U+f"eye-left-{n}":v,U+f"eye-right-{n}":v}
def brows(n,v): return {U+f"eyebrows-left-{n}":v,U+f"eyebrows-right-{n}":v}
CHOICES=dict(
 jaw_wide={"chin/chin-bones-incr":.7,"head/head-square":.45},jaw_long={"chin/chin-height-incr":.55,"head/head-scale-vert-incr":.15},chin_sharp={"chin/chin-width-decr":.8,"chin/chin-triangle":.35},
 cheek_lean={"cheek/{lr}-cheek-volume-decr":.9,"cheek/{lr}-cheek-inner-decr":.6,"cheek/{lr}-cheek-bones-incr":.4},eye_big={"eyes/{lr}-eye-scale-incr":.75,"eyes/{lr}-eye-height2-incr":.25},
 eye_narrow={"eyes/{lr}-eye-height1-decr":.45,"eyes/{lr}-eye-height2-decr":.55,"eyes/{lr}-eye-height3-decr":.45},eye_tilt={"eyes/{lr}-eye-corner1-up":.7,"eyes/{lr}-eye-corner2-down":.35},
 eye_apart={"eyes/{lr}-eye-trans-out":.55},eye_high={"eyes/{lr}-eye-trans-up":.40},nose_long={"nose/nose-scale-vert-incr":.6,"nose/nose-point-down":.35},nose_high={"nose/nose-greek-incr":.45,"nose/nose-hump-incr":.35,"nose/nose-scale-depth-incr":.3},
 mouth_wide={"mouth/mouth-scale-horiz-incr":.55},mouth_high={"mouth/mouth-trans-up":.45},brow_high={"eyebrows/eyebrows-trans-up":.55,"eyebrows/eyebrows-trans-backward":.15},brow_tilt={"eyebrows/eyebrows-angle-up":.9},
 face_slim={"head/head-scale-horiz-decr":.55,"chin/chin-width-decr":.2})
EASY=dict(blink=eyes("closure",1.15),angry={**brows("down",.75),**eyes("slit",.30),U+"nose-compression":.5,U+"mouth-compression":.35,U+"mouth-depression":.25},sad={**brows("inner-up",1.0),**eyes("closure",.18),U+"mouth-depression":.7},
 wide={**brows("up",.9),**eyes("opened-up",.9),U+"mouth-open":.20},joy={U+"mouth-corner-puller":.9,U+"mouth-parling":.45,**eyes("slit",.75),**brows("up",.2)},smile={U+"mouth-corner-puller":.60,U+"mouth-elevation":.10,**eyes("slit",.25)},
 brow_down=brows("down",1.0),brow_sad=brows("inner-up",1.0),brow_up=brows("up",1.0),open={U+"mouth-open":.55},grim={U+"mouth-compression":.6,U+"mouth-depression":.45,**brows("down",.45)})
LIGHT=("blink","angry","sad","wide","smile","grim")
_mi=cKDTree(PTS).query(PTS*[-1,1,1])[1]
def moved(how):
    """What these shape files do together, the same on both sides, in MakeHuman's space."""
    d=sum((w*full(n) for n,w in how.items()),np.zeros_like(PTS)); return (d+d[_mi]*[-1,1,1])/2
turn=lambda d: np.stack([d[:,0],-d[:,2],d[:,1]],1)*.1
tris=lambda k: base.triangles(QUADS[k])
unit=lambda a: a/np.maximum(np.linalg.norm(a,axis=-1,keepdims=True),1e-9)
def raster(uv,t,val,w,h):
    """Spreads what each point knows over the picture, and a few pixels past its borders."""
    im=np.zeros((h,w,val.shape[1])); got=np.zeros((h,w),bool); q=uv*[w,h]-.5
    for f in t:
        p=q[f]; x0,y0=np.maximum(np.floor(p.min(0)).astype(int),0); x1,y1=np.ceil(p.max(0)).astype(int)+1; X,Y=np.meshgrid(np.arange(x0,min(x1,w)),np.arange(y0,min(y1,h))); d=(p[1,0]-p[0,0])*(p[2,1]-p[0,1])-(p[2,0]-p[0,0])*(p[1,1]-p[0,1])
        if X.size==0 or abs(d)<1e-9: continue
        b=((X-p[0,0])*(p[2,1]-p[0,1])-(p[2,0]-p[0,0])*(Y-p[0,1]))/d; g=((p[1,0]-p[0,0])*(Y-p[0,1])-(X-p[0,0])*(p[1,1]-p[0,1]))/d; ok=(b>=-.02)&(g>=-.02)&(b+g<=1.02); im[Y[ok],X[ok]]=(1-b-g)[ok][:,None]*val[f[0]]+b[ok][:,None]*val[f[1]]+g[ok][:,None]*val[f[2]]; got[Y[ok],X[ok]]=True
    i=nd.distance_transform_edt(~got,return_distances=False,return_indices=True); return im[i[0],i[1]]
def spread(x,at,wide,much):
    """Gives the middle of a picture more room: a map from 0..1 to 0..1 that never folds."""
    s=np.linspace(0,1,2001); d=1+much*np.exp(-((s-at)/wide)**4); c=np.concatenate([[0],np.cumsum((d[1:]+d[:-1])/2)]); return np.interp(x,s,c/c[-1])
class Head:
    def __init__(s,J,more={},girth=1.03,**style):
        s.J,s.girth,s.more=J,girth,more; ea=east(); s.raw=lambda P,h={}: P+ea+moved(MAN)+moved(h); s.style=style; s.B=flesh.shape({}); s.P,s.A,s.W,s.T=flesh.make({},lambda P:stylise(s.raw(P,more),**style)); s.P0=stylise(s.raw(s.B,more),**style)
        s.v=flesh.settle(s.P,s.A,s.W,J,girth); s.H=J["head"]
        s.eyes={l:tris(f"helper-{l}-eye") for l in "lr"}; s.C={}; s.tree=None
        for l,t in s.eyes.items(): u=np.unique(t); lo,hi=s.v[u].min(0),s.v[u].max(0); s.C[l]=(lo+hi)/2; s.R=(hi[0]-lo[0])/2
        o=s.v-s.C["l"]; L=tris("helper-l-eyelashes-2"),tris("helper-l-eyelashes-1"); R_=[]
        for g in("helper-l-eyelashes-2","helper-l-eyelashes-1"): u=np.unique(tris(g)); k=s.grid(g,1); r=k[:,1]<.02; o=np.argsort(k[r,0]); q=s.v[u[r]][o]; R_.append(np.stack([np.interp(np.linspace(0,1,160),np.linspace(0,1,len(q)),q[:,i]) for i in range(3)],1))
        s.rim=np.concatenate(R_)-s.H; s.rims=[x-s.H for x in R_]
    def delta(s,how):
        d=stylise(s.raw(s.B,{**s.more,**{k:w+s.more.get(k,0) for k,w in how.items()}}),**s.style)-s.P0; return flesh.settle(s.P+turn(d),s.A,s.W,s.J,s.girth)-s.v
    def shapes(s,which=None):
        z,y=s.v[:,2]-s.H[2],s.v[:,1]-s.H[1]; low=((1-st(.078,.108,z))*(1-st(.030,.075,y)))[:,None]          # the skull under the hair is the same for all of them
        out={n:s.delta(h)*(low if n in("jaw_wide","jaw_long","face_slim","cheek_lean") else 1) for n,h in {**CHOICES,**EASY}.items() if which is None or n in which}
        return {**out,**{"man_"+n:s.delta(h)*low for n,h in MEN.items() if h and (which is None or "man_"+n in which)}}
    # ---- the eyes
    def parts(s,D):
        """{name: (v, tris, uv, {shape: how it moves}, normals)} of what lies on the face. D: shapes() of everything."""
        from mathutils.bvhtree import BVHTree; from mathutils import Vector
        out={}; acc={}
        def put(name,v,t,uv,mo,n=None):
            a=acc.setdefault(name,[[],[],[],{k:[] for k in D},[],0]); a[0].append(v); a[1].append(np.asarray(t)+a[5]); a[2].append(uv); a[4].append(n if n is not None else np.tile([0,-1.,0],(len(v),1))); a[5]+=len(v)
            for k in D: a[3][k].append(mo[k])
        for l,sg in(("l",1),("r",-1)):
            c,R,e=s.C[l],s.R,s.eyes[l]; u=np.unique(e); ball=BVHTree.FromPolygons(s.v.tolist(),e.tolist()); em={k:d[u].mean(0) for k,d in D.items()}
            fr=e[(s.v[e].mean(1)[:,1]<c[1]+.002)]; fu=np.unique(fr); mp=np.full(N,-1); mp[fu]=np.arange(len(fu)); q=s.v[fu]; put("white",q,mp[fr],np.stack([.5+sg*(q[:,0]-c[0])/R*.48,.5-(q[:,2]-c[2])/R*.48],1),{k:d[fu] for k,d in D.items()},unit(q-c))
            def disc(name,at,r,lift,big=0,n=20,m=5):
                V=[np.zeros(2)]+[r*i/m*np.array([np.cos(a),np.sin(a)]) for i in range(1,m+1) for a in np.linspace(0,2*np.pi,n,endpoint=False)]; V=np.array(V); t=[(0,1+j,1+(j+1)%n) for j in range(n)]+[q for i in range(m-1) for j in range(n) for a,b in [(1+i*n+j,1+i*n+(j+1)%n)] for q in((a,a+n,b),(b,a+n,b+n))]; P=[]
                for x,z in V: h=ball.ray_cast(Vector((c[0]+at[0]+x,-.6,c[2]+at[1]+z)),Vector((0,1,0))); P.append([c[0]+at[0]+x,h[0].y-lift,c[2]+at[1]+z])
                P=np.array(P); mo={k:np.tile(em[k],(len(P),1)) for k in D}
                for k,w in(("eye_big",.10),("wide",-.10)):
                    if k in mo: mo[k]=mo[k]+(P-c)*[w,0,w]
                put(name,P,t,np.stack([.5+V[:,0]/r*.49,.5-V[:,1]/r*.49],1),mo)
            f=np.array([-sg*.0007,-.0001]); z=R/.01452; disc("iris",f*z,.0084*z,.0005); disc("shine",(f+[-.0026,.0031])*z,.0024*z,.0011,n=12,m=2); disc("shine",(f+[.0030,-.0030])*z,.0012*z,.0011,n=10,m=1)
        s.brow_(put,D)
        al=BVHTree.FromPolygons(s.v.tolist(),np.concatenate([s.T,s.eyes["l"],s.eyes["r"]]).tolist()); K=30
        for l,sg in(("l",1),("r",-1)):
            for nm,g,up,rows in(("lash",f"helper-{l}-eyelashes-2",1,(-.0013,.0003,.0017,.0032,.0050)),("line",f"helper-{l}-eyelashes-1",-1,(-.0004,.0008,.0020))):
                u=np.unique(tris(g)); k=s.grid(g,sg); r=k[:,1]<.02; u=u[r][np.argsort(k[r,0])]; q=s.v[u]; L=np.concatenate([[0],np.cumsum(np.linalg.norm(np.diff(q,axis=0),axis=1))]); x=np.linspace(0,1,K); at=lambda a: np.stack([nd.gaussian_filter1d(np.interp(x*L[-1],L,a[:,i]),1.5,mode="nearest") for i in range(3)],1); e=at(q); d={m:at(z[u]) for m,z in D.items()}; gr=np.interp(x,[0,.10,.5,.85,1],[.30,.55,.85,1.1,1.2]); V=[];uv=[]
                for j,o in enumerate(rows):
                    for i in range(K):
                        out=max(o,0)*gr[i]; p=e[i]+[sg*out*(.10+.9*st(.72,1.0,x[i])),0,up*(min(o,0)+out*(1-.45*st(.8,1.0,x[i])))]; h=al.ray_cast(Vector((p[0],-.6,p[2])),Vector((0,1,0)))[0]; p[1]=min(h.y if h else 9,e[i][1]+.002)-(.0009+.25*out if up>0 else .0004); V.append(p); uv.append((x[i]*.98+.01,j/(len(rows)-1)*.98+.01))
                t=[w for j in range(len(rows)-1) for i in range(K-1) for a in[j*K+i] for w in((a,a+1,a+K),(a+1,a+K+1,a+K))]; put(nm,np.array(V),t,np.array(uv),{m:np.tile(z,(len(rows),1))+([0,-.0016,-.0004] if m=="blink" else 0) for m,z in d.items()})
        # the mouth: teeth and tongue, and the hollow behind them comes with the skin
        u=np.unique(tris("helper-upper-teeth")); X=np.linspace(-1,1,17); gap=(s.v[(s.ring<.5)&(np.abs(s.v[:,0])<.004)].mean(0)-s.H) if hasattr(s,"ring") else np.array([0,-.1023,-.0317]); V=np.array([[x*.0155,gap[1]+.0038+(x*.0165)**2*36+.0006*j,gap[2]-.0008+.0022*j+.0008*abs(x)] for j in range(4) for x in X])+s.H          # the upper row sits in the skull: a mouth that opens does not move it
        put("mouth",V,[q for j in range(3) for i in range(16) for a in[j*17+i] for q in((a,a+1,a+17),(a+1,a+18,a+17))],np.array([[.03+.44*i/16,.47-.44*j/3] for j in range(4) for i in range(17)]),{k:np.tile(d[u].mean(0)*(k not in EASY),(len(V),1)) for k,d in D.items()})
        for g,at in(("helper-tongue",(.5,0)),):
            t=tris(g); u=np.unique(t); mp=np.full(N,-1); mp[u]=np.arange(len(u)); v=s.v[u].copy(); v[:,0]*=.66; v[:,1]+=.0045; lo,hi=v.min(0),v.max(0); w=(v-lo)/(hi-lo); put("mouth",v,mp[t],np.stack([at[0]+.03+.44*w[:,0],.03+.44*w[:,1]],1),{k:d[u] for k,d in D.items()})
        return {k:(np.concatenate(a[0]),np.concatenate(a[1]),np.concatenate(a[2]),{m:np.concatenate(x) for m,x in a[3].items()},np.concatenate(a[4])) for k,a in acc.items()}
    def grid(s,g,sg):
        """Where each point of a row of lashes lies: along the lid from the nose outward, and from root to tip."""
        q=np.array(QUADS[g]); u=np.unique(q); nb={i:set() for i in u}; cnt={i:0 for i in u}
        for f in q:
            for a,b in zip(f,np.roll(f,-1)): nb[a].add(b); nb[b].add(a)
            for a in f: cnt[a]+=1
        co=[i for i in u if cnt[i]==1]; d=cKDTree(s.v[np.unique(s.T)]).query(s.v[u])[0]; d=dict(zip(u,d)); start=min(co,key=lambda i:d[i]+1e3*0); walk={}
        import collections
        def bfs(a):
            D={a:0}; Q=collections.deque([a])
            while Q:
                x=Q.popleft()
                for y in nb[x]:
                    if y not in D: D[y]=D[x]+1; Q.append(y)
            return D
        B={c:bfs(c) for c in co}; near=min((c for c in co if c!=start),key=lambda c:B[start][c]); n=B[start][near]; m=max(B[start].values())-n
        r=np.array([(B[start][i]+B[near][i]-n)/2 for i in u]); k=np.array([(B[start][i]-B[near][i]+n)/2 for i in u])          # r: steps along, k: steps across (0 at start's side)
        across=k/n; along=r/m; a0=np.mean([d[i] for i,x in zip(u,across) if x<.01]); a1=np.mean([d[i] for i,x in zip(u,across) if x>.99]); across=across if a0<a1 else 1-across
        X=np.abs(s.v[u][:,0]); along=along if np.polyfit(along,X,1)[0]>0 else 1-along; return np.stack([along*.98+.01,across*.98+.01],1)
    def brow_(s,put,D):
        from mathutils.bvhtree import BVHTree; from mathutils import Vector
        k=(s.v[s.T][:,:,2]>s.H[2]-.02).all(1); T=s.T[k]; tree=BVHTree.FromPolygons(s.v.tolist(),T.tolist()); n=28; m=4
        C=np.array([(-.0195,.0150),(-.005,.0172),(.009,.0190),(.022,.0184),(.0345,.0135)]); t=np.linspace(0,1,n); X,Z=(nd.gaussian_filter1d(np.interp(t,np.linspace(0,1,5),C[:,i]),2.5,mode="nearest") for i in(0,1)); wide=.0100*np.interp(t,[0,.15,.5,1],[.95,1.0,.9,.5])
        for l,sg in(("l",1),("r",-1)):
            c=s.C[l]; V=[];uv=[];M={q:[] for q in D}
            for i in range(n):
                for j in range(m+1):
                    b=j/m-.5; o=Vector((c[0]+sg*X[i],-.6,c[2]+Z[i]-b*wide[i])); h=tree.ray_cast(o,Vector((0,1,0))); p=np.array(h[0]); f=T[h[2]]; A=s.v[f]; w=np.linalg.lstsq(np.vstack([A.T,np.ones(3)]),np.append(p,1),rcond=None)[0]; V.append(p+np.array(h[1])*(.0011 if h[1].y<0 else -.0011)); uv.append((t[i]*.98+.01,j/m*.98+.01))
                    for q in D: M[q].append(w@D[q][f])
            T_=[q for i in range(n-1) for j in range(m) for a in[i*(m+1)+j] for q in((a,a+1,a+m+1),(a+1,a+m+2,a+m+1))]; T_=np.array(T_)
            if np.cross(V[1]-V[0],V[m+1]-V[0])[1]>0: T_=T_[:,::-1]
            put("brow",np.array(V),T_,np.array(uv),{q:np.array(x) for q,x in M.items()})
# ---- pictures
def noise(w,h,sx,sy,seed): r=np.random.default_rng(seed).standard_normal((h,w)); r=nd.gaussian_filter(r,(sy,sx)); return r/r.std()
def rgba(c,a): return Image.fromarray((np.clip(np.dstack([c,a[...,None] if a.ndim==2 else a]),0,1)*255).astype(np.uint8))
def pictures():
    """iris, white, shine, lash, line, brow and mouth, all drawn."""
    o={}; n=256; Y,X=(np.mgrid[0:n,0:n]+.5)/n*2-1; r=np.hypot(X,Y)/.98; a=np.arctan2(Y,X)
    fib=nd.gaussian_filter1d(np.random.default_rng(3).standard_normal(720),2.2,mode="wrap"); fib=fib/fib.std(); F=np.interp(a%(2*np.pi),np.linspace(0,2*np.pi,720,endpoint=False),fib); v=.50+.10*F*st(.35,.6,r)*(1-st(.8,.95,r)); v=v+.34*st(-.25,.85,Y)*(1-st(.75,.95,r)) ; v=v*(1-.62*st(.35,-.75,Y)); v=v*(1-.80*st(.80,.97,r)); v=v+.16*np.exp(-((r-.50)/.09)**2); v=v*st(.34,.42,r)+.03; o["iris"]=rgba(np.dstack([v]*3),1-st(.95,1.0,r))
    k=1-.42*st(.10,-.55,Y); c=np.dstack([k*.965,k*.955,k*.97]); edge=st(.45,.85,np.abs(X)); c=c*(1-edge[...,None]*[.10,.17,.17]); o["white"]=rgba(c,np.ones((n,n)))
    o["shine"]=rgba(np.ones((n,n,3)),1-st(.72,.95,r))
    # lashes: one dark edge, thicker outward, that breaks into points
    w,h=512,128; y,x=np.mgrid[0:h,0:w]+.5; x=x/w; y=y/h; tooth=np.zeros(w); g=np.random.default_rng(5)
    for q in np.linspace(.06,.99,19): q=q+g.normal(0,.008); tooth=np.maximum(tooth,(.30+.55*q)*g.uniform(.7,1.05)*np.clip(1-np.abs(x[0]-q)/.030,0,1)**1.4)
    edge=np.maximum(.40+.18*x[0],.34+tooth*.72)*np.interp(x[0],[0,.06,1],[.5,1,1]); al=1-st(edge[None]-.05,edge[None]+.03,y); o["lash"]=rgba(np.dstack([np.full((h,w),.35)]*3),al)
    edge=.42+.20*np.exp(-((x[0]-.72)/.25)**2); o["line"]=rgba(np.dstack([np.full((h,w),.6)]*3),(1-st(edge[None]-.08,edge[None]+.10,y))*.50*np.interp(x,[0,.25,.7,1],[0,.35,1,.8]))
    # brows: hairs that rise near the nose and lie down outward
    w,h=512,160; im=np.zeros((h,w)); y,x=np.mgrid[0:h,0:w]+.5; up=np.interp(x/w,[0,.10,.55,1],[.26,.14,.14,.40]); dn=np.interp(x/w,[0,.10,.55,1],[.80,.86,.78,.60]); body=st(-.02,.10,y/h-up)*st(-.02,.10,dn-y/h)*st(0,.07,x/w)*st(1.0,.93,x/w); g=np.random.default_rng(8); ht=np.zeros((h,w))
    from PIL import ImageDraw
    L=Image.new("L",(w*2,h*2)); d=ImageDraw.Draw(L)
    for i in range(520):
        q=g.uniform(0,.97); a_=np.interp(q,[0,.15,.5,1],[78,50,22,-14])+g.normal(0,7); t0=np.interp(q,[0,.10,.55,1],[.26,.14,.14,.40]); t1=np.interp(q,[0,.10,.55,1],[.80,.86,.78,.60]); z=t0+(t1-t0)*g.uniform(.25,1.02); ln=np.interp(q,[0,.5,1],[46,56,40])*g.uniform(.6,1.1); p0=(q*w*2,z*h*2); p1=(p0[0]+2*ln*np.cos(np.radians(a_)),p0[1]-2*ln*np.sin(np.radians(a_))*.8); d.line([p0,p1],fill=int(g.uniform(150,255)),width=int(g.choice([3,4,5])))
    hairs=np.asarray(L.resize((w,h),Image.LANCZOS))/255; al=np.clip(body*.72+hairs*.75*st(-.10,.04,y/h-up+.06)*st(-.10,.02,dn-y/h+.04)*st(1.0,.96,x/w),0,1); o["brow"]=rgba(np.dstack([.38+.16*hairs]*3),al)
    m=np.zeros((128,128,3)); m[:]=(.17,.05,.06); yy,xx=np.mgrid[0:128,0:128]/128; m[:64,:64]=(.90,.88,.86); m[:64,:64]*=(1-.45*st(.30,.06,yy[:64,:64]))[...,None]; m[:64,:64]=m[:64,:64]*(1-.85*st(.13,.21,np.abs(xx[:64,:64]-.25)))[...,None]+np.array([.17,.05,.06])*(.85*st(.13,.21,np.abs(xx[:64,:64]-.25)))[...,None]; m[:64,64:]=(.58,.27,.28); o["mouth"]=Image.fromarray((m*255).astype(np.uint8)).convert("RGBA"); return o
def face(h,v,t,uv,n,tone,size=1024):
    """The skin of the head. h: Head; v..n: of the unwrapped mesh, with .ix which point each was."""
    from mathutils.bvhtree import BVHTree; from mathutils import Vector
    ix=h.ix; B=BVHTree.FromPolygons(h.v.tolist(),h.T.tolist()); g=np.random.default_rng(2); rays=unit(g.standard_normal((48,3))); ao_=ao=np.array([np.mean([B.ray_cast(Vector(p+q*.0008+d*.0004),Vector(d),.045)[0] is None for r in rays for d in[r if r@q>0 else -r]]) for p,q in zip(v,n)])
    lips=h.lips
    val=np.concatenate([v-h.H,n,ao[:,None],lips[ix][:,None]],1); m=raster(uv,t,val,size,size); x,y,z=m[...,0],m[...,1],m[...,2]; a=np.abs(x); ao=m[...,6]; lp=m[...,7]; nz=m[...,5]; fr=st(.02,-.03,y); ex,_,ez=h.C["l"]-h.H; E=lambda cx,cz,sx,sz:np.exp(-((a-cx)/sx)**2-((z-cz)/sz)**2)
    tone=np.array(tone)/255; c=np.ones(x.shape+(3,))*tone; mul=lambda k,col: c*(1-np.clip(k,0,1)[...,None]*np.array(col))
    k=np.clip((1-ao),0,1)*st(-.074,-.052,z); c=mul(st(.05,.75,k)*.75,(.16,.40,.42))                                   # hollows go warm, not grey
    c=mul(E(.050,-.004,.022,.018)*fr*.55,(.0,.10,.10)); c=mul(E(0,.006,.014,.012)*fr*.5,(.0,.12,.11)); c=mul(st(.066,.084,a)*.5,(.0,.16,.15))          # blood in cheeks, nose and ears
    c=mul(E(ex-.006,ez-.012,.016,.006)*fr*.45,(.07,.17,.12)); c=mul(E(ex,ez+.010,.022,.006)*fr*.5,(.08,.20,.20))       # under the eye, and its lid
    h.ao=ao_; jaw=st(-.012,-.030,z)*st(-.074,-.056,z)*fr*(1-st(.35,.7,lp)); c=mul(jaw*.5,(.075,.055,.03))                         # where a beard would be
    q=st(.15,.95,lp)*st(.035,.024,a); c=mul(q*.62,(.10,.36,.32)); c=mul(E(0,-.0445,.014,.0035)*fr*.55,(.14,.26,.26)); c=mul(E(.0200,-.0315,.0030,.003)*fr*.25,(.18,.30,.30)); up=st(.02,-.02,nz)*q; c=mul(up*.30,(.20,.30,.28))                                       # lips, the upper one in its own shade
    c=c+(st(.25,.8,nz)*np.exp(-(x/.010)**2)*q*.05)[...,None]; c=mul(st(.066,.108,z)*fr*.42,(.14,.26,.24))          # the shade that hair leaves on a brow, soft and always there
    d=cKDTree(h.rim).query(np.stack([a,y,z],-1).reshape(-1,3))[0].reshape(a.shape); c=mul(st(.0022,.0005,d)*.55,(.60,.72,.70))
    R0=h.rims[0]; zu=np.interp(a,R0[:,0],R0[:,2]); w=st(R0[0,0]-.001,R0[0,0]+.006,a)*(1-st(R0[-1,0]-.001,R0[-1,0]+.005,a)); cr=z-zu-.0040-.0012*w; c=mul(np.exp(-(cr/.00055)**2)*w*fr*.62,(.34,.50,.48))          # the fold of the lid
    c=mul(E(.0125,.018,.0055,.017)*fr*st(.25,.8,np.abs(m[...,3]))*.55,(.10,.24,.24)); c=mul(E(.050,-.022,.016,.020)*fr*.30,(.10,.20,.20))          # the side of the nose, and under the cheekbone
    return Image.fromarray((np.clip(c,0,1)*255).astype(np.uint8)),m

def skin(h,tone,low=1.545):
    """The head's own skin, cut from the body it grew on: (v, tris, uv, which point each was), what is left of the body the same way, and the picture."""
    from scipy.sparse import coo_matrix; from scipy.sparse.csgraph import connected_components
    v,t,uv,ix=flesh.unwrap(h.v,h.T); e=np.concatenate([t[:,[0,1]],t[:,[1,2]]]); _,c=connected_components(coo_matrix((np.ones(len(e)),e.T),shape=(len(v),)*2)); n=np.zeros_like(h.v); q=h.v[h.T]; f=np.cross(q[:,1]-q[:,0],q[:,2]-q[:,0])
    for i in range(3): np.add.at(n,h.T[:,i],f)
    n=unit(n)[ix]; zs=np.array([v[c==k][:,2].min() for k in range(c.max()+1)]); main=c[np.argmin(np.where(np.abs(v[:,2]-h.H[2]-.02)<.03,v[:,1],9))]; rest=[k for k in range(c.max()+1) if k!=main and zs[k]>h.H[2]-.10 and np.abs(v[c==k][:,0]).max()<.12]; print("head: parts",[(int((c==k).sum()),round(float(zs[k]),3)) for k in [main]+rest])
    import collections
    hole=rest[int(np.argmin([abs(v[c==k][:,0].mean())+10*(v[c==k][:,2].mean()>h.H[2]) for k in rest]))]; near={i:0 for i in set(ix[c==hole])&set(ix[c==main])}; on=set(ix[c==main]); nb=collections.defaultdict(set); Q=collections.deque(near)
    for f in QUADS["body"]:
        for a,b in zip(f,np.roll(f,-1)): nb[a].add(b); nb[b].add(a)
    while Q:
        x=Q.popleft()
        for y in nb[x]:
            if y in on and y not in near and near[x]<12: near[y]=near[x]+1; Q.append(y)
    h.ring=np.full(N,20.); h.ring[list(near)]=list(near.values()); h.lips=1-st(5.0,7.6,h.ring)          # steps from the gap between the lips
    U_=np.zeros_like(uv); m=c==main; lo,hi=uv[m].min(0),uv[m].max(0); a=(uv[m]-lo)/(hi-lo); mid=(np.array([.862,.517])-lo)/(hi-lo); U_[m]=np.stack([.05+.945*spread(a[:,0],(.885-lo[0])/(hi-lo)[0],.20,5.0),.005+.99*spread(a[:,1],mid[1],.15,4.0)],1); dark=np.zeros(len(v))
    for i,k in enumerate(rest):
        j=c==k; l_,h_=uv[j].min(0),uv[j].max(0); U_[j]=np.array([.004,.01+.06*i])+(uv[j]-l_)/(h_-l_)*[.035,.05]; cen=v[j].mean(0)-h.H; dark[j]=1 if abs(cen[0])<.01 and cen[2]<.01 else .45
    mine=np.isin(c,[main]+rest); ft=t[mine[t].all(1)]; ft=ft[(v[ft][:,:,2]>low).any(1)]; u=np.unique(ft); mp=np.full(len(v),-1); mp[u]=np.arange(len(u)); h.ix=ix[u]; body=~mine[t].all(1)|~(v[t][:,:,2]>low).any(1)
    pic,m=face(h,v[u],mp[ft],U_[u],n[u],tone); im=np.asarray(pic).astype(float); 
    import comb; grown=comb.scalp(m[...,0],m[...,1],m[...,2])
    for i,k in enumerate(rest): y0=int((.005+.06*i)*1024); d=dark[c==k][0]; im[y0:y0+60,:46]=np.array([44,13,15]) if d==1 else np.array(tone)*[.62,.42,.40]
    return dict(v=v[u],t=mp[ft],uv=U_[u],ix=ix[u],n=n[u]),dict(v=v,t=t[body],uv=uv,ix=ix,n=n),Image.fromarray(np.dstack([im,255*(1-.9*grown*(np.mgrid[0:1024,0:1024][1]>47))]).astype(np.uint8))          # see-through where hair grows: the game puts its colour there
def soft(h,F,egg=.55,rounds=16):
    """Which way the light takes the face to lean: its own shape smoothed, and a little of an egg, so that no shadow breaks up on it. Real at the neck and the ears."""
    _,a=np.unique(np.round(F["v"],6),axis=0,return_inverse=True); a=a.ravel(); m=a.max()+1; n=np.zeros((m,3)); n[a]=F["n"]; e=np.concatenate([F["t"][:,[0,1]],F["t"][:,[1,2]],F["t"][:,[2,0]]]); e=a[np.concatenate([e,e[:,::-1]])]; c=np.maximum(np.bincount(e[:,0],minlength=m),1)[:,None]; q=n.copy()
    for _ in range(rounds): x=np.zeros((m,3)); np.add.at(x,e[:,0],q[e[:,1]]); q=unit(.4*q+.6*x/c)
    p=F["v"]-h.H; E=unit((p-[0,.005,.045])/[.078,.105,.125]); fr=np.clip((-p[:,1]-.0)/.04,0,1)*np.clip((p[:,2]+.075)/.03,0,1)*np.clip((.082-np.abs(p[:,0]))/.01,0,1); fr=fr[:,None]; return unit(F["n"]*(1-fr)+fr*(q[a]*(1-egg)+E*egg))
def lighter(v,t,uv,n,mo,keep,hold=None):
    """Fewer triangles, with every shape and normal carried over."""
    import bpy; from mathutils.bvhtree import BVHTree; from mathutils import Vector
    _,f,a=np.unique(np.round(v,6),axis=0,return_index=True,return_inverse=True); a=a.ravel(); T=a[t]; ok=(T[:,0]!=T[:,1])&(T[:,1]!=T[:,2])&(T[:,0]!=T[:,2]); T=T[ok]; d=bpy.data.meshes.new("x"); d.from_pydata(v[f].tolist(),[],T.tolist()); l=d.uv_layers.new(name="UVMap"); l.data.foreach_set("uv",uv[t[ok]].ravel()); o=bpy.data.objects.new("x",d); bpy.context.scene.collection.objects.link(o)
    g=o.vertex_groups.new(name="g"); w=np.ones(len(f)) if hold is None else 1-hold[f]
    for i,x in enumerate(w): g.add([i],float(x),"REPLACE")
    m=o.modifiers.new("d","DECIMATE"); m.ratio=keep; m.vertex_group="g"; m.vertex_group_factor=1.0; m.use_collapse_triangulate=True; bpy.context.view_layer.objects.active=o; bpy.ops.object.select_all(action="DESELECT"); o.select_set(True); bpy.ops.object.modifier_apply(modifier="d"); d=o.data
    P=np.zeros(len(d.vertices)*3); d.vertices.foreach_get("co",P); P=P.reshape(-1,3); L=np.zeros(len(d.loops),int); d.loops.foreach_get("vertex_index",L); q=np.zeros(len(L)*2); d.uv_layers[0].data.foreach_get("uv",q); q=q.reshape(-1,2); ky=np.concatenate([L[:,None],np.round(q*1e5)],1); _,i,b=np.unique(ky,axis=0,return_index=True,return_inverse=True); nv=P[L[i]]; nu=q[i]; nt=b.ravel().reshape(-1,3); bpy.data.objects.remove(o)
    tree=BVHTree.FromPolygons(v.tolist(),t.tolist()); B=[tree.find_nearest(Vector(p)) for p in nv]; fi=np.array([x[2] for x in B]); tri=v[t[fi]]; e1,e2,e0=tri[:,1]-tri[:,0],tri[:,2]-tri[:,0],nv-tri[:,0]; d11,d12,d22,a1,a2=(e1*e1).sum(1),(e1*e2).sum(1),(e2*e2).sum(1),(e0*e1).sum(1),(e0*e2).sum(1); dn=np.maximum(d11*d22-d12**2,1e-18); y=np.clip((d22*a1-d12*a2)/dn,0,1); z=np.clip((d11*a2-d12*a1)/dn,0,1-y); ww=np.stack([1-y-z,y,z],1)
    get=lambda x:(x[t[fi]]*ww[...,None]).sum(1); return nv,nt,nu,unit(get(n)),{k:get(x) for k,x in mo.items()},get
# Other men on the same bones. The first is the one everything above is made for.
MEN=dict(steady={},
 keen={"head/head-scale-horiz-decr":.35,"chin/chin-triangle":.25,"chin/chin-width-decr":.35,"chin/chin-height-incr":.10,"nose/nose-hump-incr":.12,"nose/nose-scale-vert-incr":.20,"nose/nose-scale-depth-incr":.12,"eyes/{lr}-eye-corner1-up":.45,"eyes/{lr}-eye-height2-decr":.55,"eyes/{lr}-eye-height1-decr":.45,"eyes/{lr}-eye-height3-decr":.30,"eyes/{lr}-eye-epicanthus-in":.45,"cheek/{lr}-cheek-bones-incr":.45,"cheek/{lr}-cheek-volume-decr":.40,"eyebrows/eyebrows-angle-up":.55,"eyebrows/eyebrows-trans-down":.15,"mouth/mouth-scale-horiz-decr":.10,"mouth/mouth-upperlip-volume-decr":.25},
 broad={"head/head-square":.40,"head/head-scale-horiz-incr":.22,"chin/chin-width-incr":.28,"chin/chin-bones-incr":.50,"chin/chin-prominent-incr":.20,"nose/nose-scale-horiz-incr":.45,"nose/nose-volume-incr":.20,"nose/nose-nostrils-width-incr":.30,"nose/nose-scale-depth-incr":.15,"mouth/mouth-scale-horiz-incr":.35,"eyes/{lr}-eye-scale-decr":.70,"eyes/{lr}-eye-height2-decr":.20,"eyebrows/eyebrows-trans-forward":.30,"eyebrows/eyebrows-trans-down":.25,"head/head-fat-incr":.05,"cheek/{lr}-cheek-bones-incr":.25},
 fine={"head/head-oval":.30,"head/head-age-decr":.10,"chin/chin-bones-decr":.35,"chin/chin-width-decr":.30,"eyes/{lr}-eye-scale-incr":.45,"eyes/{lr}-eye-corner1-down":.45,"eyes/{lr}-eye-height2-incr":.30,"nose/nose-scale-vert-decr":.25,"nose/nose-scale-depth-decr":.15,"eyebrows/eyebrows-trans-up":.35,"eyebrows/eyebrows-angle-down":.45,"mouth/mouth-lowerlip-volume-incr":.25,"mouth/mouth-angles-up":.35},
 worn={"head/head-rectangular":.45,"head/head-age-incr":.25,"cheek/{lr}-cheek-volume-decr":.60,"cheek/{lr}-cheek-inner-decr":.30,"cheek/{lr}-cheek-bones-incr":.40,"nose/nose-hump-incr":.25,"nose/nose-scale-vert-incr":.20,"nose/nose-width2-incr":.25,"eyes/{lr}-eye-bag-incr":.35,"eyes/{lr}-eye-corner1-down":.45,"eyes/{lr}-eye-height2-decr":.35,"mouth/mouth-trans-down":.12,"chin/chin-height-incr":.30,"chin/chin-bones-incr":.25,"chin/chin-cleft-incr":.2,"eyebrows/eyebrows-trans-down":.20,"eyebrows/eyebrows-trans-forward":.15})
