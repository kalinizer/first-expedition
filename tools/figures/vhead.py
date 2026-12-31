"""The heads of men and women: the CC0 heads in heads/ made into grown people, with the shapes a face can take. Run by cast.py.
EXTRA[part] keeps what a plain piece does not have, one entry for each point: uv, normals, and shapes = {name: how far each point moves}."""
_h=np.load(H+f"/heads/{KIND}.npz"); AT=json.load(open(H+"/heads/atlas.json")); EXTRA={}
SKINTEX,DARK,BROWS,IRIS,WHITE,LOCK=9,10,11,12,13,14                     # how the shader reads a corner; see live_figure.gdshader
code=lambda how,ramp=1,step=0:(ramp/16,step/16,how/16)
_eyes=_h["white0_p"]; EY=_eyes[:,2].mean(); EX=np.abs(_eyes[:,0]).mean(); EF=_eyes[:,1].min(); BIG=(.900 if MAN else .915)
bump=lambda x,c,w:np.exp(-((x-c)/w)**2); step_=lambda a,b,x:(lambda t:t*t*(3-2*t))(np.clip((x-a)/(b-a),0,1))
# What kinds of faces there are. lid: how much of the open eye the lids take, small: how large the eyes are, tilt: outer corners up, long: more face under
# the eyes, slim: narrower, jaw: corners of the jaw, chin: how broad the chin, bridge and tip: of the nose, hollow: cheeks fall in, brow: how far the brow stands
# out, low: how near the brows are to the eyes, apart: distance of the eyes
FACES=dict(
 base=dict(lid=.36,small=.90,tilt=.13,long=.0200,slim=.060,jaw=.050,chin=.02,bridge=.0085,tip=.0060,hollow=.0040,brow=.0040,low=.0045,apart=-.0010),
 broad=dict(lid=.38,small=.88,tilt=.06,long=.0175,slim=.020,jaw=.120,chin=.16,bridge=.0095,tip=.0075,hollow=.0020,brow=.0060,low=.0060,apart=.0015),
 lean=dict(lid=.40,small=.90,tilt=.17,long=.0245,slim=.095,jaw=.030,chin=-.10,bridge=.0110,tip=.0070,hollow=.0075,brow=.0050,low=.0050,apart=-.0015),
 fine=dict(lid=.27,small=.96,tilt=.12,long=.0170,slim=.080,jaw=.000,chin=-.10,bridge=.0065,tip=.0045,hollow=.0025,brow=.0015,low=.0020,apart=.0),
 worn=dict(lid=.44,small=.86,tilt=.02,long=.0215,slim=.050,jaw=.085,chin=.08,bridge=.0100,tip=.0085,hollow=.0090,brow=.0070,low=.0060,apart=.0)) if MAN else dict(
 base=dict(lid=.31,small=.90,tilt=.16,long=.0150,slim=.050,jaw=-.010,chin=-.04,bridge=.0050,tip=.0030,hollow=.0020,brow=.0010,low=.0020,apart=.0),
 broad=dict(lid=.25,small=.90,tilt=.08,long=.0125,slim=.015,jaw=.045,chin=.06,bridge=.0045,tip=.0040,hollow=.0,brow=.0015,low=.0025,apart=.0015),
 lean=dict(lid=.31,small=.91,tilt=.19,long=.0190,slim=.085,jaw=.000,chin=-.08,bridge=.0070,tip=.0040,hollow=.0045,brow=.0020,low=.0030,apart=-.0010),
 fine=dict(lid=.17,small=.98,tilt=.10,long=.0120,slim=.060,jaw=-.030,chin=-.10,bridge=.0035,tip=.0022,hollow=.0010,brow=.0,low=.0005,apart=.0005),
 worn=dict(lid=.33,small=.88,tilt=.03,long=.0165,slim=.045,jaw=.030,chin=.02,bridge=.0065,tip=.0055,hollow=.0060,brow=.0025,low=.0030,apart=.0))
def grown(p,face="base",part=""):
    """From a schoolboy of a cartoon to somebody grown: lidded eyes, a longer face, a jaw, a nose with a bridge."""
    B=FACES["base"]; F=FACES[face]; x,y,z=p[:,0].copy(),p[:,1].copy(),p[:,2]-EY; s=np.sign(x); a=np.abs(x); front=1-step_(-.055,-.02,y); inner=1-step_(-.075,-.035,y)
    g=lambda n: B[n]+(F[n]-B[n])*inner                                             # the rim stays where it is: hair and ears are fitted to it
    w=np.exp(-(((a-EX)/.050)**2+((z-.002)/.036)**2)**2)*front
    lid=g("lid")*(.30 if part=="iris" else 1.0)
    z=z-(z*(1-g("small")*(1-lid))-.0008)*w+(a-EX)*g("tilt")*w*(.4 if part=="iris" else 1)
    a=a-(a-EX)*(1-g("small"))*w*(.55 if part!="iris" else 1)+g("apart")*w
    if part=="brow": z=z-g("low")*(1-.25*step_(EX-.02,EX+.03,a)); a=EX+(a-EX)*1.04
    else: z=z-g("low")*.6*bump(z,.030,.014)*bump(a,EX,.040)*front
    if part=="iris": y=y+.0016
    low=step_(-.016,-.088,z); z=z-g("long")*low
    zz=z+g("long")*low; a=a*(1-g("slim")*(1-.5*step_(.0,.09,z)))
    a=a*(1+g("jaw")*bump(zz,-.066,.020)+g("chin")*bump(zz,-.094,.016)*front)
    y=y-(.0045 if MAN else .0016)*bump(zz,-.100,.016)*bump(a,0,.020)*front                       # the chin comes forward
    y=y+g("hollow")*bump(zz,-.052,.020)*bump(a,.052,.016)*front-g("hollow")*.45*bump(zz,-.022,.012)*bump(a,.056,.018)*front   # and the cheek under its bone falls in
    y=y-g("brow")*bump(z,.022,.011)*step_(.006,.018,a)*bump(a,EX*.9,.036)*front+g("brow")*.5*bump(z,.006,.008)*bump(a,.016,.009)*front
    y=y-(g("tip")*bump(a,0,.0085)*bump(zz,-.029,.010)+g("tip")*.35*bump(a,.0085,.0050)*bump(zz,-.032,.006)+g("bridge")*bump(a,0,.0070)*bump(zz,-.004,.022))*front
    z=z-.0022*bump(a,0,.008)*bump(zz,-.030,.009)*front*(1 if MAN else .3)
    up_=step_(.045,.12,z); z=z-.018*up_; a=a*(1-.045*step_(.0,.09,z))                              # the crown is lower: grown heads are not balloons
    return np.stack([a*s,y,z],1)
SC=k*BIG; HX=np.array([0,ef+.0145*k,eye[2]-.004*k]); hx_=np.array([0,EF,0]); seat=lambda q:(q-hx_)*SC+HX    # where the eyes of the old head were
def wear(part,keys,how,ramp=1,step=0,shapes=True,flat=0.0):
    e=EXTRA.setdefault(part,dict(uv=[],nor=[],shapes={},n=0)); g=PARTS_.setdefault(part,[[],[],[],[]])
    for key_ in keys:
        k0=key_[:-1]; p=_h[key_+"_p"].astype(float); t=_h[key_+"_t"]; pt=key_[:-1]; q=seat(grown(p,part=pt)); r=AT[KIND+"_"+k0]; uv=_h[key_+"_uv"]; uv=np.stack([r[0]+(uv[:,0]-r[4])/r[6]*r[2],r[1]+(uv[:,1]-r[5])/r[7]*r[3]],1)
        n0=len(g[0]); g[0]+=[tuple(v) for v in q]; g[1]+=[[int(i)+n0 for i in f] for f in t]; g[2]+=[{"head":1.0}]*len(q); g[3]+=[code(how,ramp,step)]*len(t)
        nr=-base.normals(q,t); c=np.array([0,hc.y,q[:,2].mean()]); 
        if (nr*(q-c)).sum(1).mean()<0: nr=-nr
        else: g[1][-len(t):]=[f[::-1] for f in g[1][-len(t):]]
        e["uv"]+=uv.tolist(); e["nor"]+=nr.tolist()
        for nm in [z_[len(key_)+3:] for z_ in _h if z_.startswith(key_+"_m_")]:
            l=e["shapes"].setdefault(nm,[]); l+=[(0.,0.,0.)]*(n0-len(l)); l+=(seat(grown(p+_h[f"{key_}_m_{nm}"],part=pt))-q).tolist()
        for nm in FACES:
            if nm!="base": l=e["shapes"].setdefault("f_"+nm,[]); l+=[(0.,0.,0.)]*(n0-len(l)); l+=(seat(grown(p,nm,pt))-q).tolist()
PARTS_={}
wear("face",["skin0","skin1"],SKINTEX); wear("face",["line0"],DARK,0); wear("face",["lash0"],DARK,0); wear("eyes",["white0"],WHITE,0); wear("eyes",["iris0"],IRIS,0); _h=dict(_h); _h["mouth0_p"]=_h["mouth0_p"]+np.array([0,.0035,0]); wear("face",["mouth0"],WHITE,0); wear("brows",["brow0"],BROWS,2)
HEADP=np.array(PARTS_["face"][0][:len(_h["skin0_p"])]); HEADT=_h["skin0_t"]
# the back of the skull: from the rim of the face to a point behind it. Points that share a place count as one here
_q=np.round((HEADP-HX)/SC,5); _u,_i,_inv=np.unique(_q,axis=0,return_index=True,return_inverse=True); _inv=_inv.reshape(-1); _t=_inv[HEADT]; _e={(a,b) for f in _t for a,b in((f[0],f[1]),(f[1],f[2]),(f[2],f[0]))}; _nx={a:b for a,b in _e if (b,a) not in _e}
def loops():
    left=dict(_nx); out=[]
    while left:
        l=[next(iter(left))]
        while l[-1] in left:
            b=left.pop(l[-1])
            if b==l[0]: break
            l.append(b)
        out.append(l)
    return out
RIM=[_u[i]*SC+HX for i in max(loops(),key=len)]; zc_=eye[2]-.028*SC; top_=[i for i in range(len(RIM)) if RIM[i][2]>zc_]
while top_[0]==0 and top_[-1]==len(RIM)-1: RIM=RIM[1:]+RIM[:1]; top_=[i for i in range(len(RIM)) if RIM[i][2]>zc_]
RIM=[RIM[i] for i in top_]
if RIM[0][0]<RIM[-1][0]: RIM=RIM[::-1]                                             # from the left ear over the crown to the right one
RIM=np.array(RIM); CROWN=RIM[:,2].max()
# two more on each side, down behind the ear to the nape
for s_ in(0,-1):
    e_=RIM[s_]; sx_=np.sign(e_[0]); add_=[e_+np.array([-sx_*.004,.018,-.012])*SC,e_+np.array([-sx_*.016,.036,-.026])*SC]; RIM=np.vstack([RIM,add_]) if s_==-1 else np.vstack([add_[::-1],RIM])
MID=np.array([0,RIM[:,1].mean()+.004*SC,eye[2]+.030*SC]); DEEP=(.098 if MAN else .100)*SC; ROWS_=9; dome=[]
for j in range(ROWS_+1):
    f=j/ROWS_*math.pi/2
    for q_ in RIM: c_=np.array([0,q_[1],MID[2]]); r_=math.cos(f)**.86; dome.append([q_[0]*r_,q_[1]+(MID[1]-q_[1])*(1-math.cos(f))+DEEP*math.sin(f)**.95,MID[2]+(q_[2]-MID[2])*r_])
n_=len(RIM); DOME=np.array(dome); DOMEF=[(j*n_+i,j*n_+i+1,(j+1)*n_+i+1,(j+1)*n_+i) for j in range(ROWS_) for i in range(n_-1)]
o=mesh("skull",DOME,DOMEF,paint("skin")); 
from mathutils.bvhtree import BVHTree
if (np.array(o.data.polygons[len(DOMEF)//2].normal)*(np.array(o.data.polygons[len(DOMEF)//2].center)-MID)).sum()<0: DOMEF=[f[::-1] for f in DOMEF]; bpy.data.objects.remove(o); o=mesh("skull",DOME,DOMEF,paint("skin"))
on("head",o)
HEADV=np.vstack([HEADP,DOME]); HEADF=[tuple(map(int,f)) for f in HEADT]+[tuple(i+len(HEADP) for i in f) for f in DOMEF]
_bv=BVHTree.FromPolygons([tuple(v) for v in HEADV],HEADF)
_r={}; WELD=[_r.setdefault(tuple(np.round(q/SC,4)),i) for i,q in enumerate(HEADV)]
# a face is lit as one soft form: what the mesh says of small planes would break the shadow into patches
def soften():
    c=np.array([0,HX[1]+.085*SC,eye[2]-.022*SC])
    for part in PARTS_:
        e=EXTRA[part]
        for i,(q,n_) in enumerate(zip(PARTS_[part][0],e["nor"])):
            v=(np.array(q)-c)/SC; rnd=np.array([v[0]/.088**2,v[1]/.100**2,v[2]/.125**2]); rnd/=np.linalg.norm(rnd)+1e-9; nose=math.exp(-(v[0]/.016)**2-((v[2]+.004)/.026)**2); back=step_(-.02,.03,v[1]); w=min(1,(.40 if MAN else .26)+.60*nose+back); m_=np.array(n_)*w+rnd*(1-w); e["nor"][i]=(m_/np.linalg.norm(m_)).tolist()
soften()
# the head ended in a collar of its own. That goes: the neck of the body runs up inside
_edge=set(_nx); _low=[i for i,f in enumerate(HEADT) if any(int(_inv[q]) in _edge for q in f) and HEADP[f][:,2].max()<eye[2]-.060*SC and HEADP[f][:,1].min()>HX[1]+.028*SC]; _ring={int(_inv[q]) for i in _low for q in HEADT[i]}
_low=set(_low)|{i for i,f in enumerate(HEADT) if sum(int(_inv[q]) in _ring for q in f)>=2 and HEADP[f][:,2].max()<eye[2]-.060*SC and HEADP[f][:,1].min()>HX[1]+.03*SC}
g_=PARTS_["face"]; keep_=[i for i in range(len(g_[1])) if i not in _low]; print("COLLAR",len(_low),len(HEADT)); g_[1]=[g_[1][i] for i in keep_]; g_[3]=[g_[3][i] for i in keep_]
