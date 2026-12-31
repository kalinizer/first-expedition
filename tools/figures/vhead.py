"""The heads of men and women: the CC0 heads in heads/ made into grown people, with the shapes a face can take. Run by cast.py.
EXTRA[part] keeps what a plain piece does not have, one entry for each point: uv, normals, and shapes = {name: how far each point moves}."""
_h=np.load(H+f"/heads/{KIND}.npz"); AT=json.load(open(H+"/heads/atlas.json")); EXTRA={}
SKINTEX,DARK,BROWS,IRIS,WHITE,LOCK=9,10,11,12,13,14                     # how the shader reads a corner; see live_figure.gdshader
code=lambda how,ramp=1,step=0:(ramp/16,step/16,how/16)
_eyes=_h["white0_p"]; EY=_eyes[:,2].mean(); EX=np.abs(_eyes[:,0]).mean(); EF=_eyes[:,1].min(); BIG=(.905 if MAN else .925)
bump=lambda x,c,w:np.exp(-((x-c)/w)**2); step_=lambda a,b,x:(lambda t:t*t*(3-2*t))(np.clip((x-a)/(b-a),0,1))
def grown(p):
    """From a schoolboy of a cartoon to a grown one: calmer eyes, a longer face, a jaw, a nose with a bridge."""
    x,y,z=p[:,0].copy(),p[:,1].copy(),p[:,2]-EY; s=np.sign(x); a=np.abs(x); front=1-step_(-.055,-.02,y)
    w=np.exp(-(((a-EX)/.046)**2+(z/.034)**2)**2)*front
    z=z*(1-(.17 if MAN else .10)*w)+(a-EX)*(.09 if MAN else .10)*w                # lower lids nearer, outer corners up
    a=a-(a-EX)*.05*w
    low=step_(-.018,-.088,z); z=z-(.0125 if MAN else .0085)*low                      # more face under the eyes
    if MAN:
        a=a*(1+.17*bump(z,-.088,.022)*front+.05*bump(z,-.055,.025)*front)            # a chin and a jaw
        y=y-.0035*bump(z,-.098,.016)*bump(a,0,.022)*front
        y=y-.0022*bump(z,.026,.013)*bump(a,EX,.030)*front                             # brows stand out a little
    else: a=a*(1-.03*bump(z,-.040,.030)*front)
    n=bump(a,0,.0085); y=y-(.0045 if MAN else .0022)*n*bump(z,-.026,.013)*front-(.0040 if MAN else .0018)*bump(a,0,.0075)*bump(z,-.002,.020)*front
    up_=step_(.045,.12,z); z=z-.012*up_                                              # the crown is lower: grown heads are not balloons
    a=a*(1-.035*step_(.0,.09,z))
    return np.stack([a*s,y,z],1)
SC=k*BIG; HX=np.array([0,ef+.0145*k,eye[2]-.004*k]); hx_=np.array([0,EF,0]); seat=lambda q:(q-hx_)*SC+HX    # where the eyes of the old head were
def wear(part,keys,how,ramp=1,step=0,shapes=True,flat=0.0):
    e=EXTRA.setdefault(part,dict(uv=[],nor=[],shapes={},n=0)); g=PARTS_.setdefault(part,[[],[],[],[]])
    for key_ in keys:
        k0=key_[:-1]; p=_h[key_+"_p"].astype(float); t=_h[key_+"_t"]; q=seat(grown(p)); r=AT[KIND+"_"+k0]; uv=_h[key_+"_uv"]; uv=np.stack([r[0]+(uv[:,0]-r[4])/r[6]*r[2],r[1]+(uv[:,1]-r[5])/r[7]*r[3]],1)
        n0=len(g[0]); g[0]+=[tuple(v) for v in q]; g[1]+=[[int(i)+n0 for i in f] for f in t]; g[2]+=[{"head":1.0}]*len(q); g[3]+=[code(how,ramp,step)]*len(t)
        nr=-base.normals(q,t); c=np.array([0,hc.y,q[:,2].mean()]); 
        if (nr*(q-c)).sum(1).mean()<0: nr=-nr; g[1][-len(t):]=[f[::-1] for f in g[1][-len(t):]]
        e["uv"]+=uv.tolist(); e["nor"]+=nr.tolist()
        for nm in [z_[len(key_)+3:] for z_ in _h if z_.startswith(key_+"_m_")]:
            l=e["shapes"].setdefault(nm,[]); l+=[(0.,0.,0.)]*(n0-len(l)); l+=(seat(grown(p+_h[f"{key_}_m_{nm}"]))-q).tolist()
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
            v=(np.array(q)-c)/SC; rnd=np.array([v[0]/.088**2,v[1]/.100**2,v[2]/.125**2]); rnd/=np.linalg.norm(rnd)+1e-9; nose=math.exp(-(v[0]/.016)**2-((v[2]+.004)/.026)**2); back=step_(-.02,.03,v[1]); w=min(1,.22+.55*nose+back); m_=np.array(n_)*w+rnd*(1-w); e["nor"][i]=(m_/np.linalg.norm(m_)).tolist()
soften()
