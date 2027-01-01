"""The clothes of the first finely made hero, piece by piece. An original design: a long ink-blue coat cut on the slant, one armoured shoulder,
half a cape, and a stone that glows when their engraving is awake."""
import numpy as np
from scipy import ndimage as nd
from cloth import *
from fit import J,unit,WHO
HER=WHO=="woman"          # her own cuts: a waist, slimmer shoulders, boots over the knee
D=np.radians
def torso_rings(b,zs,n=96):
    yc=np.interp(zs,[.90,1.05,1.20,1.36,1.47,1.56],[.005,.010,.008,.004,.004,-.012]); C=np.stack([np.zeros_like(zs),yc,zs],1); R=rings(b,C,np.tile([0,-1.,0],(len(zs),1)),np.tile([1.,0,0],(len(zs),1)),n,.34); return C,nd.gaussian_filter(R,(1.0,1.6),mode=("nearest","wrap"))
def at(C,R,i,th):
    """Points around ring i at angles th (radians, 0 in front, towards their left)."""
    n=R.shape[1]; r=np.interp(th%(2*np.pi),np.arange(n+1)/n*2*np.pi,np.append(R[i],R[i,0])); return r,np.stack([np.sin(th),-np.cos(th),np.zeros_like(th)],1)
def line(pts,n,soft=6):
    """An even line through joints, rounded at the bends: points, directions, and how far along each joint is (0..1)."""
    p=np.array(pts); L=np.r_[0,np.cumsum(np.linalg.norm(np.diff(p,axis=0),axis=1))]; t=np.linspace(0,L[-1],n); q=np.stack([np.interp(t,L,p[:,i]) for i in range(3)],1); q=np.stack([nd.gaussian_filter1d(q[:,i],soft,mode="nearest") for i in range(3)],1); q[0],q[-1]=p[0],p[-1]; d=np.gradient(q,axis=0); return q,d/np.linalg.norm(d,axis=1)[:,None],L/L[-1],L[-1]
def frames(d,front=(0,-1.,0)):
    U=[];u=np.array(front)
    for k in d: u=unit(u-k*(u@k)); U.append(u)
    U=np.array(U); return U,np.cross(U,d)
def folds(r,marks,seed,n=10,width=.012,amp=.006,long=(.10,.22),slant=.35):
    """Sets of folds around places that pull: marks are (u,v,strength,which way: 0 across, 1 down, 2 fanning out)."""
    g=np.random.default_rng(seed)
    for u,v,k,way in marks:
        for i in range(n):
            a=g.uniform(*long); w=width*g.uniform(.6,1.35); h=amp*k*g.uniform(.55,1.2); s=1 if g.random()<.5 else -1; t=(i+.5)/n-.5
            if way==0: u0=u+g.normal(0,.05); v0=v+t*.20*(1+g.normal(0,.2)); q=[(u0-a*.5,v0+s*slant*a*.45),(u0,v0+g.normal(0,.006)),(u0+a*.5,v0+s*slant*a*.35)]
            elif way==1: u0=u+t*.30; v0=v+g.normal(0,.03); q=[(u0,v0),(u0+g.normal(0,.012),v0+a*.5),(u0+g.normal(0,.03),v0+a)]
            else: an=t*2.6; u0,v0=u+np.sin(an)*.02,v+np.cos(an)*.01; q=[(u0,v0),(u0+np.sin(an)*a*.5,v0+np.cos(an)*a*.45+.01),(u0+np.sin(an)*a*1.0,v0+np.cos(an)*a+.03)]
            r.stroke(q,w,h*(1 if g.random()<.7 else -.7),sharp=.3)
def motif(r,f,t,period=.030,tall=.016):
    """The woven border: steps of a tower between two lines. f: metres in from the edge, t: metres along it."""
    q=np.abs(((t/period)%1)-.5)*2; y=f/tall; step=np.floor(q*4)/4; k=((y>.12)&(y<.22))|((y>.80)&(y<.90))|((y>.30)&(y<.30+.42*(1-step)))&(q<.86); k=nd.gaussian_filter(k.astype(np.float32),.7); r.m=np.maximum(r.m,k); r.z+=.00035*k
class Wear:
    def __init__(s,body,arms):
        s.b=body; s.arms=arms; s.A=Atlas(); s.out={}
        s.zs=np.r_[np.linspace(.90,1.40,34),np.linspace(1.412,1.56,16)]; s.C,s.R=torso_rings(body,s.zs)
        s.limb={}
        for l in "lr":
            q,d,k,L=line([J["upperarm_"+l]-np.array([(.045 if l=="l" else -.045),0,-.004]),J["lowerarm_"+l],J["hand_"+l]],44); U,V=frames(d); s.limb["arm_"+l]=(q,U,V,nd.gaussian_filter(rings(arms,q,U,V,48,.16),(1.2,1.0),mode=("nearest","wrap")),k,L,d)
            h=J["thigh_"+l]+np.array([0,0,.03]); q,d,k,L=line([h,J["calf_"+l]+np.array([0,.004,0]),J["foot_"+l]+np.array([0,.012,.0])],56); U,V=frames(d); s.limb["leg_"+l]=(q,U,V,nd.gaussian_filter(rings(body,q,U,V,48,.16),(1.2,1.0),mode=("nearest","wrap")),k,L,d)
    def mesh(s,name): return s.out.setdefault(name,Mesh(s.b))
    def ring(s,z): return np.interp(z,s.zs,np.arange(len(s.zs)))
    def round(s,zs,a,b,off,nu,ease=None):
        """Points around the trunk: at each height from angle a to b (degrees), off metres from the skin."""
        P=np.zeros((len(zs),nu,3)); n=s.R.shape[1]; i=s.ring(zs)
        for k,z in enumerate(zs):
            lo=int(min(np.floor(i[k]),len(s.zs)-2)); f=i[k]-lo; R=s.R[lo]*(1-f)+s.R[lo+1]*f; c=s.C[lo]*(1-f)+s.C[lo+1]*f; th=np.radians(np.linspace(a[k],b[k],nu)); r=np.interp(th%(2*np.pi),np.arange(n+1)/n*2*np.pi,np.append(R,R[0])); o=off[k] if np.ndim(off) else off; P[k]=c+(r+o)[:,None]*np.stack([np.sin(th),-np.cos(th),0*th],1); P[k,:,2]=z
        return P
    def tube(s,limb,v0,v1,nv,nu,off,a=0,b=360):
        q,U,V,R,k,L,d=s.limb[limb]; n=len(q); vs=np.linspace(v0,v1,nv)*(n-1); P=np.zeros((nv,nu,3)); m=R.shape[1]
        for i,x in enumerate(vs):
            lo=int(np.clip(np.floor(x),0,n-2)); f=x-lo; I=lambda A: A[lo]*(1-f)+A[lo+1]*f; th=np.radians(np.linspace(a,b,nu)); r=np.interp(th%(2*np.pi),np.arange(m+1)/m*2*np.pi,np.append(I(R),I(R)[0])); o=off[i] if np.ndim(off) else off; P[i]=I(q)+(r+o)[:,None]*(np.cos(th)[:,None]*unit(I(U))+np.sin(th)[:,None]*unit(I(V)))
        return P
    # ---- what they wear
    def under(s):
        zs=np.linspace(1.585,.955,46); C=s.C; P=s.round(np.minimum(zs,1.558),0*zs,0*zs+360,.0035+.0025*smooth(1.44,1.50,zs)+.006*smooth(1.55,1.585,zs),65); P[:,:,2]=zs[:,None]; an=np.linspace(0,360,65); sh=(np.exp(-((an-90)/45)**2)+np.exp(-((an-270)/45)**2))[None]*(smooth(1.34,1.42,zs)*(1-smooth(1.50,1.54,zs)))[:,None]; P[:,:,0]*=1-.20*sh; r=Relief(1024,760,.95,.66,True); r.z+=.0007*np.sin(r.U*2*np.pi*150)*smooth(.0,.05,r.V)
        top=r.V*r.tall; r.piping(top-.004,.004,.0015,False); r.groove(top-.055,.0015,.0010)
        for u,k in((.06,1),(.94,-1)): r.stroke([(u,.30),(u+.05*k,.37),(u+.14*k,.36)],.022,.0022,taper=(.2,.3))      # the chest
        r.stroke([(0,.32),(0,.5),(0,.8)],.012,-.003); folds(r,[(.25,.72,.8,0),(.75,.72,.8,0),(0,.86,.7,0)],3,7,.010,.0035,(.10,.25)); sheet(s.mesh("under"),s.A,P,r,UNDER,UNDER,True,keep=("spine","pelvis","neck","clavicle","upperarm"))
    def coat(s):
        zs=np.r_[np.linspace(1.542,1.44,16),np.linspace(1.42,.965,34)]; c=np.interp(zs,[.96,1.20,1.55],[14,4,0]); gap=np.interp(zs,[.96,1.20,1.27,1.40,1.48,1.55],[-15,-13,-4,17,30,62]); a=c+gap; b=360+c-gap; waist=np.exp(-((zs-1.06)/.07)**2)
        s.wide(); off=.013+.005*smooth(1.2,1.34,zs)*(1-smooth(1.42,1.5,zs))-.004*waist+.010*smooth(1.02,.96,zs)-(.0075*np.exp(-((zs-1.135)/.075)**2) if HER else 0); P=s.round(zs,a,b,off,92); u=np.linspace(0,1,92); N=grid_normals(P,False); P+=N*(.0105*smooth(.90,.94,u))[None,:,None]
        s.R=s.keep; r=Relief(1900,1060,1.10,.60); x=r.U*r.wide; y=r.V*r.tall; e=np.minimum(x,r.wide-x); z=np.interp(r.V,np.linspace(0,1,len(zs)),zs)
        folds(r,[(.27,.20,1.1,2),(.73,.20,1.1,2)],5,8,.013,.0065,(.10,.20)); folds(r,[(.25,.80,1.2,0),(.75,.80,1.2,0),(.5,.84,1.0,0),(.97,.74,.8,0),(.04,.74,.8,0)],6,9,.011,.0055,(.10,.22),.5); folds(r,[(.5,.20,.8,1)],7,6,.016,.005,(.15,.3))
        r.z+=.0005*r.noise(.03,1)
        for u0 in(.335,.665): w=.02*np.sin(r.V*5); r.groove((r.U-u0-w*(1 if u0<.5 else -1))*r.wide,.0014,.0016); r.stitch((r.U-u0-w*(1 if u0<.5 else -1))*r.wide)
        r.groove((r.U-.5)*r.wide,.0014,.0016)
        r.band(np.minimum(.040-e,1.0),.0016); r.m*=0; r.piping(e-.041,.0030,.0022); r.piping(e-.002,.0026,.0018); k=(e>.006)&(e<.038); r.m=np.where(k,0,r.m); motif(r,e-.010,y)
        # a yoke of the second colour over the shoulders, edged
        yk=(.150+.045*np.cos((r.U-.5)*2*np.pi*3)*np.exp(-((r.U-.5)/.25)**2)-y); r.piping(yk,.0028,.0020); r.stitch(yk,-.007,along=x)
        sheet(s.mesh("coat"),s.A,P,r,MAIN,METAL,lining=LINING,thick=.004,keep=("spine","pelvis","neck","clavicle","upperarm"))
    def vest(s):
        """Short, closed and quilted: boiled leather over the shirt, laced down the side of the chest, with a plate at the heart."""
        zs=np.r_[np.linspace(1.515,1.44,12),np.linspace(1.42,.955,32)]; s.wide(); off=.012+.004*smooth(1.2,1.34,zs)*(1-smooth(1.42,1.5,zs))-.005*np.exp(-((zs-(1.13 if HER else 1.06))/.07)**2)+.010*smooth(1.02,.955,zs); P=s.round(zs,0*zs+22,0*zs+382,off,92); s.R=s.keep; r=Relief(1250,700,1.10,.56,True); x=((r.U*r.wide+.067)%r.wide); y=r.V*r.tall
        q=.052; a=(x+y*1.0)/q; b=(x-y*1.0)/q; da=np.abs((a%1)-.5)*q; db=np.abs((b%1)-.5)*q; d=np.minimum(.5*q-da,.5*q-db); body=(y>.135); r.z+=np.where(body,.0026*(1-np.exp(-d/.008)),0); r.groove(np.where(body,d,1),.0012,.0010); stud=body&(np.hypot(.5*q-da,.5*q-db)<.0042); r.m=np.maximum(r.m,nd.gaussian_filter(stud.astype(np.float32),.7)); r.z+=.002*stud
        r.piping(y-.135,.0030,.0022); r.stitch(y-.135,-.007,along=x); r.piping(y-.003,.0030,.0022); e=r.tall-y; r.band(.030-e,.0014,mask=False); r.piping(e-.031,.0026,.0018); r.piping(e-.003,.0026,.0018); motif(r,np.where(e<.030,e-.008,-1),x,.0305,.020)
        side=(r.U-.5*0)*r.wide; lace=np.minimum(side,r.wide-side); r.groove(lace,.0030,.0030); zig=np.abs(((y/.040)%1)-.5)*2; sl=np.minimum(np.abs(np.where(r.U<.5,side,side-r.wide)-(.018*(zig*2-1))),9); cord=(sl<.0028)&body&(e>.035); r.z+=.0022*nd.gaussian_filter(cord.astype(np.float32),1.2); r.tone+=.14*cord; eye=(np.abs(lace-.020)<.0045)&(np.abs(((y/.040)%1)-.5)>.40)&body&(e>.035); r.m=np.maximum(r.m,eye.astype(np.float32))
        folds(r,[(.25,.10,.8,2),(.75,.10,.8,2)],41,6,.012,.004,(.08,.16)); sheet(s.mesh("vest"),s.A,P,r,LEATHER,METAL,True,lining=LINING,thick=.004,keep=("spine","pelvis","neck","clavicle","upperarm"))
        a=np.linspace(-1,1,15); t=np.linspace(0,1,12)[:,None]; w=1-.55*np.abs(t-.38)**1.2; zz=1.385-t*.135*(1-.0*a); P=s.surf(zz-.018*np.abs(a)*(1-t),26+a*17*w,.030+.012*np.exp(-(a/.16)**2)+.004*np.sin(np.pi*t)); s.plate("vest",P,STEEL,keep=("spine_03","spine_02"),mot=False,glow=(.18,.72))
    def wide(s):
        """The trunk reaching out over the top of the arms, for what sits over a sleeve. s.keep holds the trunk as it was."""
        s.keep=s.R.copy(); n=s.R.shape[1]; an=np.arange(n)/n*360; lim=np.interp(s.zs,[1.36,1.42,1.455,1.485,1.505,1.53],np.array([.150,.180,.200,.190,.155,.10])*(.92 if HER else 1))
        for c in(90,270): k=np.clip(np.cos(np.radians(an-c)),0,1)**.5; s.R=np.maximum(s.R,lim[:,None]*k**1.6*(k>.5)*(s.zs>1.36)[:,None])
        s.R=nd.gaussian_filter(s.R,(.8,1.5),mode=("nearest","wrap"))
    def collar(s):
        nv,nu=12,56; t=np.linspace(0,1,nv); th=np.radians(np.linspace(46,314,nu)); P=np.zeros((nv,nu,3)); c0=np.array([0,-.002,1.505]); c1=np.array([0,.004,1.602]); side=np.abs(np.cos(th/2))
        for i,k in enumerate(t[::-1]):
            rx=.082+.020*k+.010*np.sin(k*np.pi); ry=.080+.016*k; c=c0*(1-k)+c1*k; P[i]=c+np.stack([rx*np.sin(th),-ry*np.cos(th),0*th],1); P[i,:,2]-=.034*k*side**4*1.0+.012*(1-k)*np.cos(th)
        r=Relief(1200,280,.52,.10); y=r.V*r.tall; x=r.U*r.wide; e=np.minimum(np.minimum(x,r.wide-x),y); r.piping(e-.0035,.0032,.0024); r.groove(y-.080,.0014,.0012); k=(e>.008); motif(r,y-.012,x); r.m*=(y<.095); folds(r,[(.5,.5,.5,0)],9,5,.010,.002,(.1,.3)); sheet(s.mesh("collar"),s.A,P,r,MAIN,METAL,lining=LINING,thick=.0045,keep=("spine_03","neck"))
    def sleeve(s,l,end=.985):
        f=1 if l=="l" else -1; nv,nu=46,41; v=np.linspace(.0,end,nv); k=s.limb["arm_"+l][4][1]; off=.0075+.004*np.exp(-((v-k)/.06)**2)+.0025*smooth(.55,.75,v)+.003*smooth(.90,.985,v); P=s.tube("arm_"+l,0,end,nv,nu,off,0,360); cap=(.55+.45*np.sqrt(np.clip(1-(1-np.clip(v/.13,0,1))**2,0,1)))[:,None,None]; mid=P[:,:-1].mean(1,keepdims=True); P=mid+(P-mid)*cap
        r=Relief(900,1100,.40,.56,True); y=r.V*r.tall; kv=k/end
        folds(r,[(.0,kv+.02,1.0,0),(.5,kv-.05,.5,0),(.03,kv+.16,.8,0)],11,8,.012,.0055,(.22,.5),.45); folds(r,[(.75 if f>0 else .25,.03,1.0,2),(.25 if f>0 else .75,.05,1.0,2)],12,7,.012,.006,(.12,.3)); folds(r,[(.2,.86,.9,0),(.7,.84,.9,0)],13,6,.010,.005,(.2,.45))
        r.groove((r.U-.5)*r.wide,.0013,.0014); r.stitch((r.U-.5)*r.wide); e=r.tall-y; r.piping(e-.056,.003,.0022); r.piping(e-.003,.003,.0022); motif(r,e-.012,r.U*r.wide,.0333,.036)
        s.slv=sheet(s.mesh("sleeve_"+l),s.A,P,r,MAIN,METAL,True,rect=getattr(s,"slv",None),lining=LINING,thick=.003,keep=("spine","clavicle","upperarm","lowerarm","hand"))
        M=s.mesh("sleeve_"+l); M.t[1]=M.t[1][((M.t[1]-len(M.v[0]))//nu>nv-8).all(1)]          # its inside only at the cuff, where it can be seen
    def trousers(s):
        for l in "lr":
            v=np.linspace(0,.90,54); k=s.limb["leg_"+l][4][1]; off=(.009+.004*np.exp(-((v-k)/.07)**2))*(1-.85*smooth(k-.125,k-.07,v) if HER else 1-.85*smooth(k+.075,k+.13,v)); P=s.tube("leg_"+l,0,.90,54,41,off); P[0,:,2]=np.maximum(P[0,:,2],.985); r=Relief(900,1300,.50,.86,True); kv=k/.9
            folds(r,[(.0,.05,1.0,2),(.5,kv,1.5,0),(.5,kv+.07,1.0,0),(0,kv+.10,.8,0),(.1,.9,1.2,0),(.6,.9,1.2,0)],21 if l=="l" else 22,8,.013,.0065,(.2,.42),.4)
            out=.25 if l=="l" else .75; d=(r.U-out)*r.wide; r.groove(d-.016,.0014,.0014); r.groove(d+.016,.0014,.0014); r.stitch(d-.016); r.groove((r.U-(.75 if l=="l" else .25))*r.wide,.0013,.0012); ky=(r.V-kv)*r.tall; kx=np.minimum(r.U,1-r.U)*r.wide; q=.085-np.maximum(np.abs(ky),kx*1.15); r.band(q,.0012,mask=False); r.stitch(q,along=ky+kx)
            s.leg=sheet(s.mesh("trousers"),s.A,P,r,UNDER,SECOND,True,rect=getattr(s,"leg",None),keep=("thigh","calf","pelvis","foot"))
        zs=np.linspace(1.02,.90,14); P=s.round(zs,0*zs,0*zs+360,.011,65); r=Relief(700,160,1.0,.14,True); sheet(s.mesh("trousers"),s.A,P,r,UNDER,UNDER,True,keep=("pelvis","thigh","spine_01"))
    def boots(s):
        for l in "lr":
            f=1 if l=="l" else -1; k=s.limb["leg_"+l][4][1]; v0=k-.115 if HER else k+.085; v=np.linspace(v0,.985,46 if HER else 34); w=(v-v0)/(.985-v0); off=.0125+.009*(1-smooth(0,.10,w))-.003*np.exp(-((w-.85)/.15)**2); P=s.tube("leg_"+l,v0,.985,len(v),41,off); th=np.linspace(0,2*np.pi,41); P[:,:,2]+=(.030*np.cos(th))[None]*(1-smooth(0,.25,w))[:,None]
            # the foot: cuts that hinge on the instep, from level at the ankle, through the heel, to upright, and on to the toes. What is measured is the foot itself
            A=J["foot_"+l]; B=J["ball_"+l]; fw=unit(np.array([B[0]-A[0],B[1]-A[1],0])); zz=np.array([0,0,1.]); lat=np.cross(zz,fw); hinge=np.array([A[0],A[1],0])+fw*.052+zz*.112; C=[];E=[]; top=P[-1].mean(0)
            for an in np.radians(np.linspace(8,90,12)): e=-fw*np.cos(an)-zz*np.sin(an); C.append(hinge+e*np.interp(np.degrees(an),[0,35,60,90],[.050,.062,.060,.050])); E.append(-e)
            for d in np.linspace(.012,.150,13)[:]: C.append(hinge+fw*d-zz*np.interp(d,[0,.06,.15],[.052,.075,.088])); E.append(zz)
            C=np.array(C);E=np.array(E); R=np.array([[s.b.reach(c,u*np.cos(t)+lat*np.sin(t),.14) for t in th[:-1]] for c,u in zip(C,E)]); R=np.array([fill(x) if (~np.isnan(x)).sum()>8 else x*np.nan for x in R]); k_=int((~np.isnan(R[:,0])).sum()); C,E,R=C[:k_],E[:k_],R[:k_]; R=np.maximum(R,nd.maximum_filter(R,(3,3),mode=("nearest","wrap"))*.97); R=nd.gaussian_filter(R,(.8,1.3),mode=("nearest","wrap"))
            R=np.pad(R,((0,0),(0,1)),mode="wrap"); o=np.interp(np.arange(k_),[0,6,k_-1],[.0085,.0045,.0035] if HER else [.0105,.0075,.0075]); slim=np.interp(np.arange(k_),[0,11,16,k_-1],[.92,.86,.80,.70] if HER else [.97,.93,.88,.76])[:,None,None]; low=np.where(np.cos(th)>0,np.interp(np.arange(k_),[0,13,k_-1],[1,1,.80])[:,None],1)[...,None]          # leather on a last, not the shape of a bare foot: narrower towards the toes and lower over them. No foot is drawn inside, so nothing can poke through
            Q=C[:,None]+(R+o[:,None])[...,None]*(E[:,None]*np.cos(th)[None,:,None]*low+lat*np.sin(th)[None,:,None]*slim)
            tip=Q[-1].mean(0)-zz*.004; Q=np.concatenate([Q,[tip+(Q[-1]-tip)*x+fw*y for x,y in((.88,.010),(.71,.021),(.48,.031),(.24,.0375),(.02,.040))]]); Q[:,:,2]=np.maximum(Q[:,:,2],.014); cut=P[:,:,2].mean(1)>.155; P=P[cut]; P2=np.concatenate([P,Q]); P2=nd.gaussian_filter(P2,(.8,0,0),mode="nearest"); P2[-1]=Q[-1]
            r=Relief(760,1400,.46,.80,True) if HER else Relief(900,1300,.46,.62,True); y=r.V*r.tall; folds(r,[(0,.62,1.1,0),(0,.70,1.0,0),(.5,.66,1.0,0),(.5,.20,1.0,0),(.5,.26,.8,0)] if HER else [(0,.50,1.1,0),(0,.60,1.0,0),(.5,.55,1.0,0),(.25,.40,.7,0),(.75,.40,.7,0)],31,7,.010,.0045,(.2,.45),.3); r.piping(y-.004,.004,.003); r.piping(y-.040,.0028,.002); motif(r,y-.008,r.U*r.wide,.0328,.028); d=np.minimum(r.U,1-r.U)*r.wide; r.groove(np.where(r.V>.10,d-.055,1),.0014,.0014); r.stitch(np.where(r.V>.10,d-.055,1)); r.groove(np.where(r.V>.84,y-(.725 if HER else .545),1),.002,.0015)
            s.boot=sheet(s.mesh("boots"),s.A,P2,r,LEATHER,METAL,True,rect=getattr(s,"boot",None),keep=("thigh","calf","foot","ball"))
            # the sole: round what the boot stands on, with a low heel
            m=48; a=np.linspace(0,2*np.pi,m+1); cx=np.array([A[0],A[1],0])+fw*.060; q=Q.reshape(-1,3); q=q[q[:,2]<.040]-cx; qa=np.arctan2(q@lat,q@fw); out=[]
            for t in a[:-1]: u=fw*np.cos(t)+lat*np.sin(t); out.append((q@u).max())                          # the hull, as distances of its lines
            out=nd.gaussian_filter1d(np.array(out),1.0,mode="wrap"); g=(np.roll(out,-1)-np.roll(out,1))/(2*(a[1]-a[0])); ring=cx+np.outer(out*np.cos(a[:-1])-g*np.sin(a[:-1]),fw)+np.outer(out*np.sin(a[:-1])+g*np.cos(a[:-1]),lat); ring=np.concatenate([ring,ring[:1]]); c=ring.mean(0); gr=lambda k: c+(ring-c)*k
            S=np.stack([gr(.97)+zz*.027,gr(1.018)+zz*.024,gr(1.02)+zz*.005,gr(1.0),c+(ring-c)*.5,np.tile(c,(m+1,1))]); r=Relief(500,120,.5,.06,True); r.groove(r.V*r.tall-.02,.0015,.0015); sheet(s.mesh("boots"),s.A,S,r,LEATHER,LEATHER,True,keep=("foot","ball"),lift=False)

    # ---- what hangs and what is strapped on
    def surf(s,z,th,off):
        """Points on the trunk for arrays of heights and angles (degrees)."""
        z,th,off=np.broadcast_arrays(np.asarray(z,float),np.asarray(th,float),np.asarray(off,float)); i=s.ring(z); n=s.R.shape[1]; a=(th%360)/360*n; R=np.pad(s.R,((0,0),(0,1)),mode="wrap"); r=nd.map_coordinates(R,[i.ravel(),a.ravel()],order=1,mode="nearest").reshape(z.shape); yc=np.interp(z,s.zs,s.C[:,1]); t=np.radians(th); return np.stack([(r+off)*np.sin(t),yc-(r+off)*np.cos(t),z],-1)
    def on(s,limb,v,a,off):
        """Points on a limb for arrays of places along it and angles (degrees)."""
        q,U,V,R,k,L,d=s.limb[limb]; v,a,off=np.broadcast_arrays(np.asarray(v,float),np.asarray(a,float),np.asarray(off,float)); n=len(q); m=R.shape[1]; x=np.clip(v,0,1)*(n-1); P=np.pad(R,((0,0),(0,1)),mode="wrap"); r=nd.map_coordinates(P,[x.ravel(),((a%360)/360*m).ravel()],order=1,mode="nearest").reshape(v.shape); I=lambda A: np.stack([np.interp(x,np.arange(n),A[:,c]) for c in range(3)],-1); t=np.radians(a)[...,None]; return I(q)+(r+off)[...,None]*(np.cos(t)*I(U)+np.sin(t)*I(V))+I(d)*((v-np.clip(v,0,1))*L)[...,None]
    def skirt(s,P):
        """Held by the chains of bones that swing round the hips."""
        p=P.reshape(-1,3); th=np.degrees(np.arctan2(p[:,0],-p[:,1]))%360; c=((180-th)/45)%8; i=np.floor(c).astype(int); f=c-i; z=np.interp(p[:,2],[.595,.811,1.026],[2,1,0]); j=np.minimum(np.floor(z).astype(int),1); g=z-j; top=smooth(.96,1.02,p[:,2]); W=np.zeros((len(p),len(s.b.names))); ix={n:k for k,n in enumerate(s.b.names)}; r=np.arange(len(p))
        for a,wa in((i%8,1-f),((i+1)%8,f)):
            for b,wb in((j,1-g),(j+1,g)): np.add.at(W,(r,np.array([ix[f"skirt_{x}_{y}"] for x,y in zip(a,b)])),wa*wb*(1-top))
        W[:,ix["pelvis"]]+=top; return W
    def tail(s,name,t0,t1,hem0,hem1,point,flare,seed,off=.020,nv=30,nu=30,z0=1.005,waves=3.0):
        u=np.linspace(0,1,nu); v=np.linspace(0,1,nv); hem=hem0+(hem1-hem0)*u-point*np.sin(np.pi*np.clip(u,0,1))**1.5; Z=z0+(hem-z0)[None]*v[:,None]; T=np.broadcast_to(t0+(t1-t0)*u,Z.shape); d=z0-Z; T=T+(T-(t0+t1)/2)*d*.35; fold=np.sin((u*waves+.15*seed)*2*np.pi)[None]*.030*(d/.5)**1.1+np.sin((u*waves*2.3+.4*seed)*2*np.pi)[None]*.008*(d/.5)
        b=s.surf(np.maximum(Z,.94),T,off); k=np.radians(T); o=np.stack([np.sin(k),-np.cos(k),0*k],-1); P=b+o*(flare*d+.030*(1-np.exp(-d/.10))+fold)[...,None]; P[...,2]=Z; L=abs(z0-hem.mean()); wide=np.linalg.norm(np.diff(P[nv//2],axis=0),axis=1).sum(); r=Relief(int(1500*wide),int(1500*L),wide,L); x=r.U*wide; y=r.V*L; e=np.minimum(np.minimum(x,wide-x),L-y); g=np.random.default_rng(seed)
        for i in range(9): u0=g.uniform(.05,.95); r.stroke([(u0,g.uniform(0,.1)),(u0+g.normal(0,.03),.35),(u0+g.normal(0,.06),g.uniform(.6,1.0))],g.uniform(.012,.024),g.uniform(.004,.008),taper=(.1,.4))
        folds(r,[(.5,.04,.8,1)],seed,10,.010,.004,(.15,.35)); bw=.052; r.piping(e-bw,.0030,.0022); r.piping(e-.003,.0030,.0022); low=L-y; inl=e==low; motif(r,np.where((low<bw),low-.011,-1),x,.034,.030); rim=np.minimum(x,wide-x); r.m=np.maximum(r.m,((np.abs(rim-bw*.5)<.0022)&(low>bw)).astype(np.float32)*1.0)
        cu=(bw/wide,1-bw/wide); cv=(1-bw/L,); sheet(s.mesh(name),s.A,P,r,MAIN,METAL,lining=LINING,thick=.0035,w=s.skirt(P) if True else None,cutv=cv,cutu=cu,dye=lambda v,u: SECOND if v>cv[0] or u<cu[0] or u>cu[1] else MAIN) if False else s.hung(name,P,r,cv,cu,s.skirt)
    def hung(s,name,P,r,cv,cu,holds):
        M=s.mesh(name); dye=lambda v,u: SECOND if v>cv[0] or u<cu[0] or u>cu[1] else MAIN; old=s.b.hold; s.b.hold=lambda p,keep=None: holds(p)
        try: sheet(M,s.A,P,r,MAIN,METAL,lining=LINING,thick=.0035,cutv=cv,cutu=cu,dye=dye)
        finally: s.b.hold=old
    def tails(s):
        s.tail("tails",97,178,.52,.40,.02,.20,1); s.tail("tails",182,263,.40,.50,.02,.20,2); s.tail("tails",30,94,.74,.56,.04,.20,3,nu=24,waves=2.2); s.tail("tails",266,326,.66,.84,.02,.20,4,nu=24,waves=2.2)
    def capehold(s,P):
        p=P.reshape(-1,3); ix={n:k for k,n in enumerate(s.b.names)}; c=np.interp(p[:,0]/np.interp(p[:,2],[.736,1.5],[1.42,1]),[-.156,0,.156],[0,1,2]); i=np.minimum(np.floor(c).astype(int),1); f=c-i; z=np.interp(p[:,2],[.736,.991,1.246,1.501],[3,2,1,0]); j=np.minimum(np.floor(z).astype(int),2); g=z-j; top=smooth(1.38,1.47,p[:,2]); W=np.zeros((len(p),len(s.b.names))); r=np.arange(len(p))
        for a,wa in((i,1-f),(i+1,f)):
            for b,wb in((j,1-g),(j+1,g)): np.add.at(W,(r,np.array([ix[f"cape_{x}_{y}"] for x,y in zip(a,b)])),wa*wb*(1-top))
        W[:,ix["spine_03"]]+=top; return W
    def halfcape(s):
        nv,nu=40,40; u=np.linspace(0,1,nu); v=np.linspace(0,1,nv); th=86+(236-86)*u; top=1.495-.012*np.cos(np.radians(th))*-1-.055*smooth(.72,1,u)-.02*smooth(.18,0,u); hem=np.interp(u,[0,.22,.5,.8,1],[1.10,.87,.83,.87,.99]); Z=top+(hem-top)[None]*v[:,None]; d=top-Z; T=np.broadcast_to(th,Z.shape)+np.clip(d,0,.4)*(118-th)*.35; zz=np.minimum(np.maximum(Z,1.16),1.5); b=s.surf(zz,T,.030); k=np.radians(T); o=np.stack([np.sin(k),-np.cos(k),0*k],-1); sh=np.exp(-((th-90)/38)**2)
        flat=(1-.75*np.exp(-((u-.60)/.17)**2))[None]; fold=flat*np.sin(u*4.2*2*np.pi)[None]*.022*np.clip(d/.35,0,1.6)+np.sin(u*9.1*2*np.pi+1)[None]*.007*np.clip(d/.3,0,1.4); P=b+o*(.02+.10*np.clip(d,0,.3)+.05*d+.22*np.clip(d-.40,0,.5)+fold)[...,None]; P[...,2]=Z; x=P[...,0]; P[...,0]=np.sign(x)*np.minimum(np.abs(x),.21+.05*d)
        L=.60; wide=.80; r=Relief(1050,790,wide,L); xx=r.U*wide; y=r.V*L; e=np.minimum(np.minimum(xx,wide-xx),np.minimum(L-y,9)); g=np.random.default_rng(5)
        for i in range(12): u0=g.uniform(.05,.95); r.stroke([(u0*.8+.1,g.uniform(0,.05)),(u0+g.normal(0,.02),.35),(u0+g.normal(0,.04),g.uniform(.6,1.0))],g.uniform(.010,.020),g.uniform(.004,.009),taper=(.1,.4))
        folds(r,[(.25,.03,.6,2),(.6,.03,.5,2)],8,6,.013,.005,(.15,.4)); bw=.050; r.piping(e-bw,.0030,.0022); r.piping(e-.003,.0030,.0022); low=L-y; motif(r,np.where(low<bw,low-.011,-1),xx,.034,.029); q=np.linalg.norm(np.diff(P[nv//2],axis=0),axis=1); s.emblem(r,.575,.43,.100,np.interp(.575,u[1:],nd.gaussian_filter1d(q,3,mode='nearest'))*(nu-1)/wide*.55); s.hung("cape",P,r,(1-bw/L,),(bw/wide,1-bw/wide),s.capehold)
    def emblem(s,r,u,v,size,real=1.0):
        """A tower in a broken ring, the sign of the expedition."""
        x=(r.U-u)*r.wide*real/size; y=(r.V-v)*r.tall/size; q=np.hypot(x,y); a=np.degrees(np.arctan2(x,-y))%360; k=((np.abs(q-.92)<.045)&(np.abs((a%90)-45)<38))|((np.abs(q-.80)<.015)); w=.16+.16*np.clip(y+.5,0,1.2); t=(np.abs(x)<w)&(y>-.50)&(y<.62)&~((np.abs(x)<.055)&(y>.34))&~((np.abs((y*6)%1-.5)>.44)&(np.abs(x)<w*.8)); c=(np.abs(x)<.25)&(y>-.64)&(y<-.50)&((np.abs(x*9)%2)<1.1); star=(np.abs(x)+np.abs(y+.74)<.075); m=nd.gaussian_filter((k|t|c|star).astype(np.float32),.8); r.m=np.maximum(r.m,m); r.z+=.0006*m
    def plate(s,name,P,dyeA=STEEL,w=None,px=1750,edge=.005,mot=False,ridge=None,keep=None,glow=None,thick=.004):
        wide=max(np.linalg.norm(np.diff(P,axis=1),axis=2).sum(1).max(),.01); tall=max(np.linalg.norm(np.diff(P,axis=0),axis=2).sum(0).max(),.01); r=Relief(max(int(px*wide),40),max(int(px*tall),40),wide,tall); x=r.U*wide; y=r.V*tall; e=np.minimum(np.minimum(x,wide-x),np.minimum(y,tall-y)); r.piping(e-edge*.55,edge*.62,.0022); r.groove(e-edge*1.5,.0012,.0010); r.groove(e-edge*2.7,.0010,.0007)
        if mot: motif(r,np.where(np.abs(x-wide/2)<wide*.36,(y-tall*.5)+.5*min(tall*.34,.03),-1),x,.026,min(tall*.34,.03))
        if glow: k=np.exp(-((x-wide/2)/.0022)**2)*((y>tall*glow[0])&(y<tall*glow[1])); r.glow+=k.astype(np.float32); r.z-=.0012*k
        r.tone+=.05*np.tanh(r.noise(.004,int(wide*1e4)%97)*.5)*.5
        key=(name.rstrip('lr'),round(wide,2),round(tall,2)); s.same=getattr(s,'same',{}); s.same[key]=sheet(s.mesh(name),s.A,P,r,dyeA,METAL,rect=s.same.get(key),lining=STEEL if dyeA==STEEL else LEATHER,thick=thick,w=w,keep=keep,lift=False)
    def pauldron(s,l="l"):
        f=1 if l=="l" else -1; mid=90 if l=="l" else 270; a=np.linspace(-1,1,29); n="shoulder_"+l
        for i,(v0,v1,tip,sp,off,fl) in enumerate([(.235,.345,.045,62,.019,.016),(.155,.275,.045,70,.026,.016),(.045,.200,.055,80,.034,.017)]):
            t=np.linspace(0,1,9)[:,None]; e=1-np.abs(a); lo=v1+tip*e**.8-.05*(1-e)**2; V=v0+(lo-v0)*t; O=off+fl*t**1.6+.012*np.exp(-(a/.10)**2)*(t*.8+.2)+(-.006*(1-t)**2)-(.019*(1-t)**2.2 if i==2 else 0); P=s.on("arm_"+l,V,mid+f*a*sp,O); P=P if f>0 else P[:,::1]
            s.plate(n,P if True else P[:,::-1],SECOND if False else STEEL,keep=("upperarm",) if i<2 else ("clavicle","upperarm"),mot=i==2,glow=(.30,.75) if i==2 else None)
    def bracer(s,l="r"):
        f=1 if l=="l" else -1; mid=90 if l=="l" else 270; a=np.linspace(-1,1,25); n="bracer_"+l
        for v0,v1,tip,sp,off in((.60,.80,-.07,66,.0165),(.73,.945,.0,62,.0205)):
            t=np.linspace(0,1,10)[:,None]; e=1-np.abs(a); V=v0+tip*e*(1-t)+(v1-v0)*t; O=off+.007*np.exp(-(a/.12)**2)+.003*np.abs(t-.5)*2; s.plate(n,s.on("arm_"+l,V,mid+f*a*sp,O),STEEL,keep=("lowerarm",),mot=v0>.7,glow=(.2,.8) if v0<.7 else None)
        for v0 in(.66,.84): s.strap(n,"arm_"+l,v0,.016,.0155)
    def strap(s,name,limb,v,w,off,keep=None,slant=0):
        L=s.limb[limb][5]; a=np.linspace(0,360,41); t=np.linspace(-.5,.5,4)[:,None]; P=s.on(limb,v+t*w/L+slant*np.sin(np.radians(a)),a,off+.0015); r=Relief(900,60,.36,w,True); y=r.V*w; r.stitch(y,.0022,along=r.U*.36); r.stitch(w-y,.0022,along=r.U*.36); s.st=sheet(s.mesh(name),s.A,P,r,LEATHER,LEATHER,True,rect=getattr(s,'st',None),lining=LEATHER,thick=.002,keep=keep or ("lowerarm","upperarm","thigh","calf"),lift=False)
        b=90 if limb.endswith("l") else 270; b=b-60 if limb.endswith("l") else b+60; s.buckle(name,lambda x,y: s.on(limb,v+y/L+slant*np.sin(np.radians(b)),b+np.degrees(x/.05),off+.006),w*1.25,keep or ("lowerarm","upperarm","thigh","calf"))
    def buckle(s,name,f,h,keep):
        a=np.linspace(0,2*np.pi,25); sq=lambda t,p: np.sign(t)*np.abs(t)**p; O=[]
        for k,z in((1.0,-.002),(1.0,.003),(.72,.003),(.72,-.002)): x=sq(np.cos(a),.35)*h*.62*k; y=sq(np.sin(a),.35)*h*.72*k; p=f(x,y); O.append((p,z))
        n=unit(np.cross(O[0][0][6]-O[0][0][0],O[0][0][12]-O[0][0][0])+1e-9); c=O[0][0].mean(0); n=n if n@(c-np.array([0,0,c[2]]))>0 or name!="belt" else -n; P=np.array([p+n*z for p,z in O])[::-1]; r=Relief(120,40,.1,.03,True); sheet(s.mesh(name),s.A,P,r,METAL,METAL,True,keep=keep,lift=False)
    def belt(s):
        th=np.linspace(0,360,73); t=np.linspace(-.5,.5,5)[:,None]
        for w,slant,ph,off,z0 in((.046,.0,0,.027,1.008),(.032,.030,-60,.034,.985)):
            P=s.surf(z0-t*w+slant*np.sin(np.radians(th+ph)),th,off); P[...,2]=(z0-t*w+slant*np.sin(np.radians(th+ph))); r=Relief(1500,80 if w<.04 else 100,1.05,w,True); y=r.V*w; x=r.U*1.05; r.stitch(y,.004,along=x); r.stitch(w-y,.004,along=x); r.piping(y-.0015,.0016,.001,False); r.piping(w-y-.0015,.0016,.001,False)
            if w>.04: hole=(((x+.01)%.032-.016)**2+(y-w/2)**2)**.5; r.z-=.002*(hole<.0022); r.m=np.maximum(r.m,((hole>.0022)&(hole<.0038)).astype(np.float32))
            sheet(s.mesh("belt"),s.A,P,r,LEATHER,METAL,True,lining=LEATHER,thick=.003,keep=("pelvis",),lift=False)
        for th0,z0,h,off in((-4,1.008,.054,.034),(38,1.000,.038,.041)): s.buckle("belt",lambda x,y: s.surf(z0-y,th0+np.degrees(x/.15),off),h,("pelvis",))
        if HER:          # a broad girdle of leather at the waist, laced in front: armour that leaves the back free to turn
            th=np.linspace(0,360,91); t=np.linspace(0,1,11)[:,None]; c=np.cos(np.radians(th)); hi=1.180+.014*c**2*np.sign(c); lo=1.072-.022*np.clip(c,0,1)**3; z=hi+(lo-hi)*t; P=s.surf(z,th,.0125+.0015*np.sin(np.pi*t)+.006*(1-t)**3+.004*t**3+.0115*np.exp(-(((th+180)%360-180-4)/24)**4)); r=Relief(1500,190,.86,.105,True); y=r.V*r.tall; x=r.U*r.wide; e=np.minimum(y,r.tall-y); r.piping(e-.003,.0030,.0022); r.stitch(e-.010,along=x)
            fr=np.minimum(x,r.wide-x); r.groove(fr,.0024,.0022); q=(y/.0235)%1; lace=np.abs(np.abs(q-.5)*2*.017-fr); on=(y>.014)&(y<.092); cord=(lace<.0019)&on&(fr<.018); r.z+=.0022*nd.gaussian_filter(cord.astype(np.float32),1.0); r.tone+=.20*cord; hole=(np.hypot(fr-.018,(np.abs(q-.5)-.5)*.0235)<.0036)&on; r.m=np.maximum(r.m,hole.astype(np.float32)); r.groove(np.where(fr<.06,fr-.030,1),.0014,.0014)
            for u in(.14,.27,.38,.5,.62,.73,.86): r.groove((r.U-u-.03*(y/.1-.5)*np.sign(.5-u))*r.wide,.0014,.0014); r.stitch((r.U-u-.03*(y/.1-.5)*np.sign(.5-u))*r.wide-.004)
            sheet(s.mesh("belt"),s.A,P,r,LEATHER,METAL,True,lining=LEATHER,thick=.004,keep=("spine","pelvis"),lift=False)
        # pouches
        for th0,z0,sw,sh in((-58,.945,.040,.060),(-88,.952,.034,.050)):
            n1,n2=10,13; uu=np.linspace(-1,1,n2); vv=np.linspace(-1,1,n1)[:,None]; bulge=(np.clip(1-np.abs(uu)**4,0,1)*np.clip(1-np.abs(vv)**5,0,1))**.4; P=s.surf(np.maximum(z0-vv*sh,.92),th0+np.degrees(uu*sw/.17),.030+.034*bulge); P[...,2]=z0-vv*sh; r=Relief(260,360,sw*2.6,sh*2.3); y=r.V*r.tall; fl=.052-.012*np.abs(r.U-.5)*2-y; r.band(fl,.0025,mask=False); r.stitch(fl); hh=((r.U-.5)**2*r.wide**2+(y-.044)**2)**.5; r.m=np.maximum(r.m,(hh<.0055).astype(np.float32)); r.z+=.003*(hh<.0055); sheet(s.mesh("belt"),s.A,P,r,LEATHER,METAL,keep=("pelvis",),lift=False)
    def harness(s):
        m=78; t=np.linspace(0,1,m); w=np.linspace(-.5,.5,4); s.wide()
        for pts in([(-62,1.06),(-20,1.20),(22,1.36),(40,1.445),(57,1.498),(74,1.522),(90,1.528),(106,1.522),(122,1.498),(136,1.445),(152,1.36),(205,1.20),(262,1.06)],):
            p=np.array(pts,float); k=np.linspace(0,1,len(p)); c=np.stack([np.interp(t,k,p[:,i]) for i in(0,1)],1); c=nd.gaussian_filter1d(c,3,axis=0,mode="nearest"); d=np.gradient(c,axis=0)*[.0026,1]; d/=np.linalg.norm(d,axis=1)[:,None]; o=np.stack([d[:,1]/.0026*-1,d[:,0]],1)*.030; q=c[:,None]+o[:,None]*w[None,:,None]; P=s.surf(q[...,1],q[...,0],(.008+.0205*smooth(1.125,1.19,q[...,1])-.007*smooth(1.37,1.43,q[...,1]) if HER else .0215)+(0 if HER else .010)*np.clip(np.abs(t-.5)*4-.5,0,1)[:,None]); L=1.15; r=Relief(2400,80,L,.030); x=r.V*.03; r.stitch(x,.003,along=r.U*L); r.stitch(.03-x,.003,along=r.U*L); r.piping(x-.001,.0013,.001,False); r.piping(.029-x,.0013,.001,False); P=P.transpose(1,0,2); N=grid_normals(P,False); P=P if (N*P*[1,1,0]).sum()>0 else P[::-1]; s.hr=sheet(s.mesh("harness"),s.A,P,r,LEATHER,METAL,lining=LEATHER,thick=.0025,rect=getattr(s,"hr",None),keep=("spine","pelvis","clavicle","upperarm"),lift=False)
        s.R=s.keep; s.stone(s.surf(1.305,4,.045),.019)
    def stone(s,at_,rad):
        n=unit(np.array([at_[0],at_[1]-.0,0.])); n=unit(n+[0,0,.10]); x=unit(np.cross([0,0,1.],n)); y=np.cross(n,x); a=np.linspace(0,2*np.pi,29); ring=lambda r,z: at_+np.outer(np.cos(a)*r,x)+np.outer(np.sin(a)*r,y)+n*z; P=np.array([ring(rad*k,z*rad) for k,z in((1.55,-.25),(1.50,.10),(1.25,.30),(1.02,.18))])[:, ::1]; r=Relief(300,60,.12,.02,True); k=np.abs(((r.U*12)%1)-.5); r.z+=.0012*(k<.3); M=s.mesh("harness"); keep=("spine_03","spine_02")
        for Q,c,g in((P,METAL,0),(np.array([ring(rad*np.cos(t),.15*rad+rad*.55*np.sin(t)) for t in np.linspace(0,np.pi/2*.98,8)]),GLOW,1)): q=Relief(200,80,.1,.04,True) if g else r; q.glow+=g*.55; q.tone+=g*(.18*(np.sin(q.U*2*np.pi*3+q.V*5)>.2)); N=grid_normals(Q,True); Q=Q if (N@n).mean()>-.0 and (N[len(N)//2]@n).mean()>=0 else Q[:,::-1]; sheet(M,s.A,Q,q,c,c,True,keep=keep,lift=False)
    def knees(s):
        for l in "lr":
            f=1 if l=="l" else -1; k=s.limb["leg_"+l][4][1]; a=np.linspace(-1,1,19); t=np.linspace(0,1,12)[:,None]; e=1-np.abs(a)
            V=k-.060-.035*e+(.115+.075*e)*t; O=.024+.020*np.exp(-(a/.35)**2)*np.sin(np.pi*np.clip(t*1.05,0,1))+.008*np.exp(-(a/.08)**2); s.plate("knees",s.on("leg_"+l,V,a*58,O-.007),STEEL,keep=("calf","thigh"))
            V=k+.135+.030*(1-e)+(.27-.05*(1-e))*t; O=.030+.012*np.exp(-(a/.12)**2)+.004*np.sin(np.pi*t); s.plate("knees",s.on("leg_"+l,V,a*50,O-.008),STEEL,keep=("calf",),mot=False,glow=(.12,.55))
            s.strap("knees","leg_"+l,k+.20,.018,.0235,("calf",)); s.strap("knees","leg_"+l,k+.33,.018,.0215,("calf",))
        s.strap("knees","leg_r",.24,.026,.016,("thigh",),.006)
    def gloves(s,v,tris,W,names):
        """A second skin over the hands."""
        ix=[i for i,n in enumerate(names) if n.startswith(("hand","index","middle","ring","pinky","thumb"))]; k=W[:,ix].sum(1); near=np.minimum(*[np.linalg.norm(v-J["hand_"+l]-(J["lowerarm_"+l]-J["hand_"+l])*.12,axis=1) for l in "lr"]); k=np.maximum(k,near<.062); t=tris[(k[tris]>.35).all(1)]; u=np.unique(t); m=np.full(len(v),-1); m[u]=np.arange(len(u)); from fit import normals
        n=normals(v,tris)[u]; p=v[u]+n*.0016; r=Relief(500,300,.3,.18); r.tone+=.06*np.tanh(r.noise(.006,3)); r.z+=.0003*r.noise(.002,4); rect=s.A.put(r); side=(p[:,0]>0); uv=np.stack([rect[0]+rect[2]*(.1+.8*((np.abs(p[:,0])-.50)/.14)%1),rect[1]+rect[3]*np.clip((p[:,2]-.95)/.2,0.02,.98)],1); s.mesh("gloves").add(p,m[t],uv,LEATHER,LEATHER,W[u]/W[u].sum(1)[:,None],n)

    def sword(s,name,L,outline,seed,curve=0.0,wide=1.0):
        """outline: (along, half width) from the guard to the point. Steel with a groove that glows."""
        X=np.array([.389,-.809,.44]); W=np.array([.529,.587,.613]); N=np.cross(X,W); O=np.array([-.53,-.326,1.1])-.029*X; M=s.mesh(name); hand=np.zeros((1,len(s.b.names))); hand[0,s.b.names.index("hand_r")]=1; hold=lambda p: np.repeat(hand,len(p),0)
        x,h=np.array(outline,float).T; n=40; xs=np.r_[np.linspace(x[0],x[-2],n-8),np.linspace(x[-2],x[-1],9)[1:]]; hs=np.interp(xs,x,h); u=np.linspace(0,1,17); a=u*2*np.pi; prof=np.sign(np.cos(a))*np.abs(np.cos(a))**1.0; th=np.sign(np.sin(a))*np.minimum(np.abs(np.sin(a))*1.25,1)*.0055; P=O+xs[:,None,None]*X+((prof[None]*hs[:,None]+curve*((xs-x[0])/(x[-1]-x[0]))[:,None]**2)[...,None])*W+(th[None]*np.minimum(1,hs/h[0]*1.3)[:,None])[...,None]*N
        r=Relief(220,1500,.13,x[-1]-x[0],True); q=np.abs(((r.U*2)%1)-.5)*2; y=r.V*r.tall; g=(q<.16)&(r.V>.02)&(r.V<.62); r.z-=.0016*nd.gaussian_filter((q<.2).astype(np.float32)*(r.V<.66),1.5); rune=((np.abs(((y/.034)%1)-.5)<.34)&(np.abs(q-.0)<.11)&((np.floor(y/.034).astype(int)*7+seed)%5!=0))|((np.abs(q-.10)<.03)&g); r.glow+=nd.gaussian_filter((rune&g).astype(np.float32),.8)*.9; r.tone+=.16*(q>.80)+.05*np.sin(y*260+r.noise(.006,seed)*2)*(q>.25)*(q<.8); sheet(M,s.A,P,r,STEEL,GLOW,True,w=hold(P.reshape(-1,3)),lift=False)
        def rod(a0,a1,rad,dye,k=14,px=80):
            a=np.linspace(0,2*np.pi,k+1); t=np.linspace(0,1,len(rad)); P=np.array([O+X*(a0+(a1-a0)*q)+np.outer(np.cos(a)*z*1.15,W)+np.outer(np.sin(a)*z*.9,N) for q,z in zip(t,rad)]); r=Relief(200,int(900*abs(a1-a0))+20,.09,abs(a1-a0),True); 
            if dye==LEATHER: d=(r.V*r.tall+r.U*.018)%.018-.009; r.groove(d,.0014,.0016)
            sheet(M,s.A,P,r,dye,dye,True,w=hold(P.reshape(-1,3)),lift=False)
        rod(.07,-.135,[.0135,.0145,.0155,.0145,.0135,.015],LEATHER); rod(-.13,-.185,[.016,.021,.024,.020,.010,.001],METAL); rod(.062,.108,[.012,.021,.021,.014],METAL)
        # the guard: two wings
        for f in(1,-1):
            t=np.linspace(0,1,14); a=np.linspace(0,2*np.pi,11); c=O+np.outer(.088+.050*t**2*wide,X)+np.outer(f*(.012+.105*wide*t),W); hh=np.interp(t,[0,.3,.8,1],[.017,.012,.013,.001]); P=c[:,None]+np.cos(a)[None,:,None]*hh[:,None,None]*X+np.sin(a)[None,:,None]*hh[:,None,None]*.55*N; P=P if f<0 else P[:,::-1]; r=Relief(120,240,.06,.13,True); r.piping(np.abs(((r.U*2)%1)-.5)*.03-.0015,.0016,.001,False); sheet(M,s.A,P,r,METAL,METAL,True,w=hold(P.reshape(-1,3)),lift=False)
    def swords(s):
        s.sword("sword_vigil",1.0,[(.10,.027),(.20,.0225),(.60,.0225),(.86,.021),(1.02,.001)],1); s.sword("sword_ember",1.3,[(.10,.050),(.16,.050),(.17,.036),(.60,.046),(.92,.050),(.98,.044),(1.22,.001)],2,wide=1.25); s.sword("sword_reed",1.0,[(.10,.018),(.55,.0165),(.90,.014),(1.06,.001)],3,curve=.085,wide=.55)
    def extras(s,head):
        """Small things for the head. head(p): from places measured from the joint of the head to where they are worn."""
        ix=s.b.names.index("head"); H=lambda P: np.eye(len(s.b.names))[[ix]*P.reshape(-1,3).shape[0]]
        def rod(name,path,rad,dye,k=10,glow=0):
            p=np.array(path,float); d=np.gradient(p,axis=0); d/=np.linalg.norm(d,axis=1)[:,None]; U,V=frames(d,(0.1,-1,.2)); a=np.linspace(0,2*np.pi,k+1); rr=np.broadcast_to(rad,len(p)); P=head((p[:,None]+(np.cos(a)[None,:,None]*U[:,None]+np.sin(a)[None,:,None]*V[:,None])*rr[:,None,None]).reshape(-1,3)).reshape(len(p),k+1,3); r=Relief(60,60,.02,.05,True); r.glow+=glow; N=grid_normals(P,True); P=P if (N*(P-P[:,:-1].mean(1,keepdims=True))).sum()>0 else P[:,::-1]; sheet(s.mesh(name),s.A,P,r,dye,dye,True,w=H(P),lift=False)
        q=s.headpts-s.J0; q=q[(q[:,0]>.066)&(np.abs(q[:,1]-.005)<.03)&(q[:,2]>-.02)&(q[:,2]<.05)]; lobe=q[q[:,2]<q[:,2].min()+.004].mean(0)+[.0012,0,.0015]
        for x in(-1,1):
            c=lobe*[x,1,1]; a=np.linspace(0,2*np.pi,15); rod("earrings",[c+[0,np.cos(t)*.0042,np.sin(t)*.0042-.001] for t in a],.0009,METAL,8); rod("earrings",[c+[0,0,-.005],c+[0,0,-.014]],.0007,METAL,6); rod("earrings",[c+[0,0,-.014],c+[0,0,-.018],c+[0,0,-.026],c+[0,0,-.036]],np.array([.0005,.0030,.0023,.0003]),GLOW,6,.5)
        a=np.linspace(-2.5,2.5,49); at=lambda t,z,o: s.on_head(t,z,o)-s.J0; rod("circlet",[at(t,.098-.012*(1-np.cos(t))*.5,.0032+.005*min(1,abs(t))) for t in a],.0017,METAL,8); rod("circlet",[at(0,z,o) for z,o in((.100,.003),(.094,.0058),(.084,.0052),(.076,.0030))],np.array([.001,.0042,.0034,.0004]),GLOW,6,.6)
        for x in(-1,1): rod("circlet",[at(x*u,z,.004) for u,z in((.05,.092),(.16,.104),(.30,.100))],np.array([.0018,.0014,.0005]),METAL,6)
    def on_head(s,th,z,off):
        """A place on the head: th round from the front (radians), z above its joint, off from the skin."""
        d=Vector((np.sin(th),-np.cos(th),0)); c=Vector((0,s.J0[1]+.015,s.J0[2]+z)); h=s.skull.ray_cast(c+d*.3,-d,.3); return np.array(h[0] if h[0] is not None else c+d*.09)+np.array(d)*off
    def patch(s,v,tris,normal,W):
        """A patch over their left eye, cut out of the shape of the face itself."""
        C=s.eye-s.J0; J0=s.J0; x0,z0=C[0]+.0015,C[2]+.0015; nv,nu=10,33; a=np.linspace(0,2*np.pi,nu); co,si=np.cos(a),np.sin(a); rx=.0255*(1+.10*co); rz=np.where(si>0,.0175,.0275)*(1-.10*np.where(si<0,np.abs(co)*.6,0)); sq=np.where(si>0,.72,.92)
        X=x0+np.sign(co)*np.abs(co)**.9*rx; Z=z0+.004+np.sign(si)*np.abs(si)**sq*rz-.10*(X-x0)*0; P=np.zeros((nv,nu,3)); K=np.linspace(0,1,nv)[::-1][:,None]; P[...,0]=x0+(X-x0)*K; P[...,2]=z0+(Z-z0)*K
        for i in range(nv):
            for j in range(nu): h=s.face.ray_cast(Vector(J0+[P[i,j,0],-.3,P[i,j,2]]),Vector((0,1,0)),.5); P[i,j,1]=h[0].y-J0[1] if h[0] is not None else np.nan
        P[...,1]=np.where(np.isnan(P[...,1]),np.nanmean(P[...,1]),P[...,1]); u,w_=(P[...,0]-x0).ravel()*40,(P[...,2]-z0).ravel()*40; M=np.stack([u*0+1,u,w_,u*u,u*w_,w_*w_],1); q=np.linalg.lstsq(M,P[...,1].ravel(),rcond=None)[0]; f=(M@q).reshape(nv,nu); f+=min(0,(P[...,1]-f)[2:].min())*.9; edge=K**4; P[...,1]=f*(1-edge)+np.minimum(f+.004,P[...,1])*edge-.0012          # one taut piece of leather, lying on brow, nose and cheek
        P=P+J0; N=grid_normals(P,True); P=P if (N[:,:,1]).mean()<0 else P[:,::-1]; r=Relief(300,90,.19,.03,True); r.stitch(r.V*r.tall-.004,0,along=r.U*.19); w=np.eye(len(s.b.names))[[s.b.names.index("head")]*(nv*nu)]; sheet(s.mesh("eyepatch"),s.A,P,r,LEATHER,LEATHER,True,w=w,lift=False)
        for th in(np.linspace(.42,3.14,32),np.linspace(.13,-3.14,36)):
            line_=[]
            for i,t in enumerate(th): z=np.interp(abs(t),[.42,1.1,3.14],[.050,.066,.062]) if th[0]>.3 else np.interp(-t,[-.13,.45,1.2,3.14],[.056,.079,.078,.062]); line_.append(s.on_head(t,z,np.interp(abs(t),[.5,.8,1.35,1.7],[.0018,.003,.003,-.006])))
            p=np.array(line_); d=np.gradient(p,axis=0); d/=np.linalg.norm(d,axis=1)[:,None]; o=p-J0-[0,.015,.06]; o[:,2]=0; o/=np.linalg.norm(o,axis=1)[:,None]; side=np.cross(d,o); P=np.stack([p+side*.0035*k for k in(-1,0,1)]); N=grid_normals(P,False); P=P if (N*o[None]).sum()>0 else P[::-1]; r=Relief(400,30,.2,.007); w=np.eye(len(s.b.names))[[s.b.names.index("head")]*(P.shape[0]*P.shape[1])]; sheet(s.mesh("eyepatch"),s.A,P,r,LEATHER,LEATHER,w=w,lining=LEATHER,thick=.0012,lift=False)
