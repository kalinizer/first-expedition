"""The face: VRoid's CC0 one, grown up, and the ways it can be changed. Everything moves by where it is, so skin, lashes and eyes stay together.
Places are measured from the joint of the head: x to their left, y behind, z up, in metres."""
import numpy as np
g=lambda d,s: np.exp(-(d/s)**2)
def side(p): return np.where(p[:,0]<0,-1.,1.)
EX,EZ=.0335,.0555            # the middle of an eye
def eye(p,sx=.026,sz=.020): return g(np.abs(p[:,0])-EX,sx)*g(p[:,2]-EZ,sz)*(p[:,1]<-.02)
def front(p): return 1/(1+np.exp((p[:,1]+.030)/.012))
def W(**k): return k
def jaw(p): return 1/(1+np.exp((p[:,2]-.008)/.011))
def warp(name,p):
    x,y,z=p.T; s=side(p); a=np.abs(x); d=np.zeros_like(p)
    if name=="jaw_wide": d[:,0]=x*.16*jaw(p)*g(z+.018,.030)
    elif name=="jaw_long": d[:,2]=-.010*np.clip((.012-z)/.055,0,1)**1.3
    elif name=="chin_sharp": k=g(z+.045,.022)*front(p); d[:,0]=-x*.42*k; d[:,2]=-.002*k; d[:,1]=-.002*k
    elif name=="cheek_lean": k=g(a-.060,.022)*g(z-.006,.026)*front(p); d[:,0]=-s*.0055*k; d[:,1]=.0022*k
    elif name=="eye_big": k=eye(p); d[:,0]=(x-s*EX)*.16*k; d[:,2]=(z-EZ)*.22*k
    elif name=="eye_narrow": k=eye(p,.032,.016); d[:,2]=-(z-EZ+.002)*.34*k
    elif name=="eye_tilt": k=eye(p,.030,.024); d[:,2]=(a-EX)*.22*k
    elif name=="eye_apart": k=eye(p,.030,.030); d[:,0]=s*.0035*k
    elif name=="eye_high": k=eye(p,.034,.030); d[:,2]=.004*k
    elif name=="nose_long": k=g(x,.016)*g(z-.022,.018)*front(p); d[:,2]=-.005*k
    elif name=="nose_high": k=g(x,.0085)*np.clip((.075-z)/.03,0,1)*np.clip((z-.008)/.016,0,1)*front(p); d[:,1]=-.0050*k
    elif name=="mouth_wide": k=g(x,.034)*g(z+.004,.011)*front(p); d[:,0]=x*.24*k
    elif name=="mouth_high": k=g(x,.036)*g(z+.004,.012)*front(p); d[:,2]=.004*k
    elif name=="lips_full": k=g(x,.020)*front(p); d[:,1]=-.0016*k*g(z+.0045,.006)
    elif name=="brow_high": k=g(a-.036,.040)*g(z-.084,.016)*front(p); d[:,2]=.005*k
    elif name=="brow_tilt": k=g(a-.036,.040)*g(z-.084,.017)*front(p); d[:,2]=(a-.034)*.22*k
    elif name=="ear_small": k=np.clip((a-.078)/.010,0,1)*(y>-.045)*g(z-.035,.055); d[:,0]=-s*(a-.080)*.62*k
    elif name=="face_slim": d[:,0]=-x*.070*front(p)*np.clip((.10-z)/.10,0,1)
    else: raise KeyError(name)
    return d
CHOICES=["jaw_wide","jaw_long","chin_sharp","cheek_lean","eye_big","eye_narrow","eye_tilt","eye_apart","eye_high","nose_long","nose_high","mouth_wide","mouth_high","brow_high","brow_tilt","face_slim"]
GROWN=dict(jaw_long=.75,face_slim=.50,cheek_lean=.8,jaw_wide=.65,chin_sharp=-.35,eye_narrow=.80,eye_tilt=.25,nose_long=.55,nose_high=.9,mouth_wide=.25,ear_small=1.0,brow_high=-.35,eye_big=-.10)
def grow(p,how=GROWN):
    for k,w in how.items(): p=p+w*warp(k,p)
    return p
EASY=dict(blink="EYE_Close",angry="ALL_Angry",sad="ALL_Sorrow",wide="ALL_Surprised",joy="ALL_Joy",smile="ALL_Fun",brow_down="BRW_Angry",brow_sad="BRW_Sorrow",brow_up="BRW_Surprised",open="MTH_A",grim="MTH_Angry")
