"""The face: VRoid's CC0 one, grown up, and the ways it can be changed. Everything moves by where it is, so skin, lashes and eyes stay together.
Places are measured from the joint of the head: x to their left, y behind, z up, in metres."""
import json,os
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
    # the next ones only make the grown face, nobody slides them
    elif name=="ridge": k=g(z-.078,.013)*np.clip((.062-a)/.02,0,1)*front(p); d[:,1]=-.0042*k                                  # the bone under the brows, so that the eyes lie deep
    elif name=="bridge": k=g(x,.0075)*g(z-.060,.020)*front(p); d[:,1]=-.0050*k                                                   # the nose starts between the eyes
    elif name=="tip_soft": k=g(x,.010)*g(z-.021,.009)*(y<-.10); d[:,1]=.0032*k; d[:,0]=x*.35*k
    elif name=="muzzle": k=g(x,.030)*g(z+.006,.016)*front(p); d[:,1]=-.0022*k
    elif name=="brow_thick": k=g(a-.036,.040)*g(z-.084,.022)*front(p); d[:,2]=(z-.084)*.55*k
    elif name=="chin_out": k=g(x,.024)*g(z+.042,.018)*front(p); d[:,1]=-.0045*k
    elif name=="midface": d[:,2]=-.0055*np.clip((.046-z)/.03,0,1)*np.clip((z+.09)/.05,0,1)                                      # further from the eyes to the mouth
    # and these make the kinds of face, see KINDS
    elif name=="cheek_wide": k=g(z-.018,.022)*g(a-.066,.030)*front(p); d[:,0]=s*.0052*k; d[:,1]=-.0012*k                           # cheekbones that show
    elif name=="nose_wide": k=g(x,.016)*g(z-.021,.013)*front(p); d[:,0]=x*.75*k
    elif name=="nose_bump": k=g(x,.0075)*g(z-.043,.011)*front(p); d[:,1]=-.0042*k
    elif name=="mouth_up": k=g(a-.020,.011)*g(z+.004,.011)*front(p); d[:,2]=.0026*k                                                # corners up, or down below nought
    elif name=="lid_heavy": k=eye(p,.034,.016)*np.clip((z-EZ+.002)/.008,0,1); d[:,2]=-.0042*k                                      # only the upper lid, and the lower one stays
    elif name=="eye_round": k=eye(p,.022,.020); d[:,2]=(z-EZ)*.26*k; d[:,0]=-(x-s*EX)*.10*k
    elif name=="brow_arch": k=g(a-.036,.040)*g(z-.084,.017)*front(p); d[:,2]=(.0045*g(a-.044,.012)-.0012)*k
    elif name=="brow_near": k=g(a-.036,.040)*g(z-.084,.017)*front(p); d[:,0]=-s*.0050*k
    elif name=="chin_wide": k=g(z+.044,.017)*front(p); d[:,0]=x*.55*k; d[:,2]=.0012*k*g(x,.02)
    else: raise KeyError(name)
    return d
CHOICES=["jaw_wide","jaw_long","chin_sharp","cheek_lean","eye_big","eye_narrow","eye_tilt","eye_apart","eye_high","nose_long","nose_high","mouth_wide","mouth_high","brow_high","brow_tilt","face_slim"]
FIRST=dict(jaw_long=.75,face_slim=.50,cheek_lean=.8,jaw_wide=.65,chin_sharp=-.35,eye_narrow=.80,eye_tilt=.25,nose_long=.55,nose_high=.9,mouth_wide=.25,ear_small=1.0,brow_high=-.35,eye_big=-.10)          # the face people liked; what follows makes him a few years older, and stops where charm would go
HERS=dict(jaw_long=1.2,face_slim=.6,cheek_lean=.8,jaw_wide=.25,chin_sharp=-.45,eye_narrow=1.2,eye_tilt=.7,nose_long=.45,nose_high=.7,mouth_wide=.0,ear_small=.8,brow_high=.10,eye_big=-1.0,midface=.8,brow_thick=.5,ridge=.4)          # a grown woman: what ages her is the way from the eyes to the mouth and lids that do not stand wide open
GROWN={**(HERS if os.environ.get("HERO")=="woman" else {**FIRST,**dict(jaw_long=1.0,chin_out=.35,brow_thick=.6,eye_big=-.28,midface=.25)}),**json.loads(os.environ.get("FACE","{}"))}
# Kinds of face, so that people are told apart by more than their hair: what differs from the grown face, and for women also whose sample it starts from
# (the same points, so that it can be a shape of the same mesh). Vivi and Victoria_Rubin are left out: they look too young however they are grown.
KINDS=dict(
    cool=dict(base="Darkness_Shibu",lid_heavy=.6,eye_tilt=.8,face_slim=1.1,chin_sharp=.0,nose_high=1.1,brow_tilt=.3,brow_thick=.0,brow_arch=-.5,mouth_wide=-.2,lips_full=.8,eye_narrow=1.0),
    fierce=dict(base="Sendagaya_Shibu",brow_tilt=.8,brow_thick=.7,brow_high=-.9,brow_arch=-1.1,eye_tilt=.9,eye_narrow=1.1,jaw_wide=.9,chin_wide=.4,cheek_wide=.8,mouth_wide=.8,mouth_up=-.3,nose_bump=.4),
    gentle=dict(base="Sendagaya_Shibu",eye_tilt=-.25,eye_narrow=.9,brow_tilt=-.5,brow_high=.1,brow_thick=.6,brow_arch=-.8,jaw_wide=.7,cheek_lean=.2,mouth_up=1.0,mouth_wide=.3,nose_wide=.6,nose_long=.2,chin_sharp=-.9,lips_full=1.2,face_slim=.3),
    mature=dict(base="Vita",jaw_long=1.5,midface=1.2,cheek_lean=1.5,cheek_wide=.9,lid_heavy=.4,nose_long=1.1,nose_high=1.1,nose_bump=.8,brow_tilt=.2,brow_thick=.5,brow_high=-.3,brow_arch=-.7,eye_narrow=1.3,eye_tilt=.4,eye_apart=-.6,mouth_wide=-.3),
) if os.environ.get("HERO")=="woman" else dict(
    cool=dict(face_slim=.9,jaw_wide=.1,chin_sharp=.15,lid_heavy=.9,eye_tilt=.6,nose_high=1.3,nose_long=.8,brow_thick=.0,brow_high=.2,mouth_wide=-.3,jaw_long=1.1),
    fierce=dict(jaw_wide=1.15,chin_wide=.6,chin_out=1.0,brow_thick=1.9,brow_tilt=.6,brow_high=-.9,brow_near=.4,ridge=.8,nose_wide=.9,nose_bump=.8,mouth_wide=.6,mouth_up=-.7,eye_big=-.6,cheek_wide=.6,face_slim=.1,jaw_long=.8),
    gentle=dict(eye_tilt=-.45,eye_round=.5,eye_narrow=.5,brow_tilt=-.55,brow_high=.3,jaw_wide=.35,jaw_long=.6,cheek_lean=.1,mouth_up=1.0,nose_long=.2,nose_wide=.4,chin_sharp=-.6,midface=.1,brow_thick=.9),
    mature=dict(jaw_long=1.5,midface=1.0,cheek_lean=1.5,cheek_wide=1.0,jaw_wide=.75,lid_heavy=.5,nose_long=1.3,nose_bump=1.2,brow_thick=1.5,brow_tilt=-.2,mouth_wide=.5,mouth_up=-.4,chin_wide=.3,eye_apart=-.6,eye_big=-.45))
def grow(p,how=GROWN):
    for k,w in how.items(): p=p+w*warp(k,p)
    return p
EASY=dict(blink="EYE_Close",angry="ALL_Angry",sad="ALL_Sorrow",wide="ALL_Surprised",joy="ALL_Joy",smile="ALL_Fun",brow_down="BRW_Angry",brow_sad="BRW_Sorrow",brow_up="BRW_Surprised",open="MTH_A",grim="MTH_Angry")
st=lambda a,b,x: np.clip((x-a)/(b-a),0,1)**2*(3-2*np.clip((x-a)/(b-a),0,1))
def paint(im):
    """A little more of what the plain face has already: calmer lids, a shade under the nose and the lower lip, a breath of colour on the mouth."""
    from PIL import Image
    a=np.asarray(im.convert("RGB")).astype(float)/255; k=a.shape[0]/1024; Y,X=np.mgrid[0:a.shape[0],0:a.shape[1]]/k; calm=np.array([.975,.905,.840]); WARM=np.array([.06,.26,.27])
    def spot(x,y,sx,sy,much,col=WARM):
        nonlocal a
        for m in((1,-1) if x!=512 else(1,)): a=a*(1-(much*np.exp(-((X-512-m*(x-512))/sx)**2-((Y-y)/sy)**2))[...,None]*col)
    for x in(262,762): q=np.exp(-((X-x)/60)**2-((Y-545)/60)**2)[...,None]*.38; a=a*(1-q)+calm*q
    spot(512,702,17,5.5,.9); spot(512,690,26,12,.25); spot(512,766,58,7,.45,np.array([.04,.30,.26])); spot(512,786,46,9,.50,np.array([.03,.26,.23])); spot(512,812,40,8,.55)
    spot(470,560,16,46,.22); spot(512,905,120,30,.15); return Image.fromarray((np.clip(a,0,1)*255).astype(np.uint8)).convert("RGBA")
def iris(im):
    """Drawn anew in the places of the sample's own: dark above, where the lid shades it, a pupil, and light gathered below. Red: how light the colour is. Green: what is plain white."""
    from PIL import Image
    n=1024; al=np.asarray(im.convert("RGBA").resize((n,n),Image.LANCZOS))[...,3].astype(float)/255; Y,X=(np.mgrid[0:n,0:n]+.5)/n; out=np.zeros((n,n,4)); g=np.random.default_rng(3)
    for side in(0,1):
        k=(X>=.5)==bool(side); q=(al>.6)&k; x0,x1=X[q].min(),X[q].max(); y0,y1=Y[q].min(),Y[q].max(); x=(X-(x0+x1)/2)/((x1-x0)/2); y=(Y-(y0+y1)/2)/((y1-y0)/2); r=np.hypot(x,y); an=np.arctan2(y,x); f=sum(np.sin(an*w+p)*.5 for w,p in zip((17,29,41),g.uniform(0,6.28,3)))
        v=.30+.62*st(-.35,.85,y)+.05*f*st(.3,.5,r)*(1-st(.75,.9,r))*st(-.3,.4,y); v=v+.22*np.exp(-((r-.68)/.12)**2)*st(.1,.8,y); v=v*(1-.80*(1-st(.30,.38,np.hypot(x,(y+.02)*.86)))); v=v*(1-.72*st(.80,.95,r)); v=v*(1-.55*(1-st(-.95,-.15,y)))
        w=1-st(.85,1.1,np.hypot((x+.34)/.27,(y+.38)/.25)); w=np.maximum(w,.85*(1-st(.8,1.1,np.hypot((x-.36)/.13,(y-.44)/.12)))); out[k]=np.stack([v,w,v,al],-1)[k]
    return Image.fromarray((np.clip(out,0,1)*255).astype(np.uint8))
