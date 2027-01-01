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
    # the next ones only make the grown face, nobody slides them
    elif name=="ridge": k=g(z-.078,.013)*np.clip((.062-a)/.02,0,1)*front(p); d[:,1]=-.0042*k                                  # the bone under the brows, so that the eyes lie deep
    elif name=="bridge": k=g(x,.0075)*g(z-.060,.020)*front(p); d[:,1]=-.0050*k                                                   # the nose starts between the eyes
    elif name=="tip_soft": k=g(x,.010)*g(z-.021,.009)*(y<-.10); d[:,1]=.0032*k; d[:,0]=x*.35*k
    elif name=="muzzle": k=g(x,.030)*g(z+.006,.016)*front(p); d[:,1]=-.0022*k
    elif name=="brow_thick": k=g(a-.036,.040)*g(z-.084,.022)*front(p); d[:,2]=(z-.084)*.55*k
    elif name=="chin_out": k=g(x,.024)*g(z+.042,.018)*front(p); d[:,1]=-.0045*k
    elif name=="midface": d[:,2]=-.0055*np.clip((.046-z)/.03,0,1)*np.clip((z+.09)/.05,0,1)                                      # further from the eyes to the mouth
    else: raise KeyError(name)
    return d
CHOICES=["jaw_wide","jaw_long","chin_sharp","cheek_lean","eye_big","eye_narrow","eye_tilt","eye_apart","eye_high","nose_long","nose_high","mouth_wide","mouth_high","brow_high","brow_tilt","face_slim"]
GROWN=dict(midface=.55,brow_thick=1.0,ridge=1.0,bridge=1.0,tip_soft=.9,muzzle=.8,chin_out=.9,jaw_long=.75,face_slim=.55,cheek_lean=1.35,jaw_wide=.40,chin_sharp=-.25,eye_narrow=.95,eye_tilt=.35,nose_long=.60,nose_high=.55,mouth_wide=.30,ear_small=1.0,brow_high=-.55,brow_tilt=.25,eye_big=-.55)
def grow(p,how=GROWN):
    for k,w in how.items(): p=p+w*warp(k,p)
    return p
EASY=dict(blink="EYE_Close",angry="ALL_Angry",sad="ALL_Sorrow",wide="ALL_Surprised",joy="ALL_Joy",smile="ALL_Fun",brow_down="BRW_Angry",brow_sad="BRW_Sorrow",brow_up="BRW_Surprised",open="MTH_A",grim="MTH_Angry")
def paint(im):
    """What a painter adds to the plain face, in the places of its picture (1024 across): a nose with sides, lids with a fold, lips, and hollows under the cheekbones."""
    from PIL import Image
    a=np.asarray(im.convert("RGB")).astype(float)/255; k_=a.shape[0]/1024; Y,X=np.mgrid[0:a.shape[0],0:a.shape[1]]/k_; WARM=np.array([.10,.34,.38]); calm=np.array([.967,.895,.820])
    def dist(p):
        """To a curve through these points, and how far along it."""
        p=np.array(p,float); t=np.linspace(0,len(p)-1,24); i=np.clip(t.astype(int),0,len(p)-2); f=(t-i)[:,None]; G=np.gradient(p,axis=0); u,v=p[i],p[i+1]; q=u*(1+2*f)*(1-f)**2+G[i]*f*(1-f)**2+v*f*f*(3-2*f)+G[i+1]*f*f*(f-1); best=np.full(X.shape,1e9); al=np.zeros(X.shape)
        for n in range(len(q)-1):
            e=q[n+1]-q[n]; s=np.clip(((X-q[n,0])*e[0]+(Y-q[n,1])*e[1])/max(e@e,1e-9),0,1); d=np.hypot(X-q[n,0]-s*e[0],Y-q[n,1]-s*e[1]); c=d<best; best=np.where(c,d,best); al=np.where(c,(n+s)/(len(q)-1),al)
        return best,al
    def dark(p,width,much,col=WARM,taper=.35,both=True):
        nonlocal a
        for m in((1,-1) if both else(1,)): d,t=dist([(512+m*(x-512),y) for x,y in p]); w=width*(.35+.65*np.clip(np.minimum(t,1-t)/taper,0,1)); a=a*(1-(much*np.exp(-(d/w)**2))[...,None]*col)
    def spot(x,y,sx,sy,much,col=WARM,both=True):
        nonlocal a
        for m in((1,-1) if both and x!=512 else(1,)): a=a*(1-(much*np.exp(-((X-512-m*(x-512))/sx)**2-((Y-y)/sy)**2))[...,None]*col)
    def clear(x,y,sx,sy,much=1.0):
        nonlocal a
        k=np.clip(1.6*np.exp(-((X-x)/sx)**2-((Y-y)/sy)**2),0,1)[...,None]*much; a=a*(1-k)+calm*k
    for x in(268,756): clear(x,545,46,52,.45)                                     # less red round the eyes
    clear(512,660,30,48); clear(512,794,40,16); clear(512,484,160,14,.55)
    dark([(398,500),(350,486),(296,494),(262,520)],3.2,.85,np.array([.22,.45,.48]))      # the fold of the lid
    dark([(408,606),(352,620),(300,604)],4,.07); spot(430,520,26,34,.55); spot(440,470,34,26,.30)       # the eye lies deep beside the nose
    dark([(452,500),(474,560),(482,620),(476,664)],12,.30); dark([(466,668),(478,684),(494,682)],4.0,.75); spot(494,687,9,3.6,1.5,np.array([.35,.60,.62])); spot(512,692,34,9,.55)     # its sides, wings and underside
    spot(512,728,9,20,.18); spot(512,764,62,8,.35,np.array([.02,.30,.28])); spot(512,788,52,10,.55,np.array([.02,.30,.28])); spot(512,812,46,9,.75); dark([(424,776),(416,784)],6,.18)           # lips and what is under them
    dark([(110,640),(210,700),(300,770),(340,830)],62,.26); spot(512,900,90,26,.20)               # hollow cheeks, chin
    a=a+(np.exp(-((X-512)/7)**2-((Y-610)/44)**2)*.05)[...,None]                         # light on the bridge
    return Image.fromarray((np.clip(a,0,1)*255).astype(np.uint8)).convert("RGBA")
