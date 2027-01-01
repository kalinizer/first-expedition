"""What goes on the heads of goblins and hobgoblins: eyes that glow in their sockets, teeth in the open mouth. Run by cast.py."""
PART[0]="face"
for s,sg in(("l",1),("r",-1)):
    e_=W[14598:14670] if s=="l" else W[14670:14742]; c=(e_.max(0)+e_.min(0))/2; r=(e_[:,2].max()-e_[:,2].min())/2; PART[0]="eyes"
    on("head",ball(tuple(c),r*.99,paint("glow",PLAIN,3),14)); look_=unit(np.array([-sg*.10,-1,-.05])); 
    o=lathe([(.0002,.10*r),(r*.52,-.02*r),(r*.56,-.12*r)],paint("glow",PLAIN,1),12); o.matrix_world=V(look_).to_track_quat("Z","Y").to_matrix().to_4x4(); o.location=V(c+look_*r*.90); on("head",o)
    o=lathe([(.0002,.13*r),(r*.20,.06*r),(r*.22,-.05*r)],INK(),10); o.scale=(.55,1,1); o.matrix_world=V(look_).to_track_quat("Z","Y").to_matrix().to_4x4()@o.matrix_basis; o.location=V(c+look_*r*.96); on("head",o)
PART[0]="face"
# the lips say where the teeth go
mz_=eye[2]-.075*k; UT=np.array(sorted({i for f in quads["helper-upper-teeth"] for i in f})); LT=np.array(sorted({i for f in quads["helper-lower-teeth"] for i in f})); 
for grp in("helper-upper-teeth","helper-lower-teeth","helper-tongue"):
    ids=sorted({i for f in quads[grp] for i in f}); nw={a:i for i,a in enumerate(ids)}; o=mesh("teeth",W[ids]*np.array([.86,1,1])+np.array([0,.004*k,0]),[[nw[i] for i in f] for f in quads[grp]],BONE(2) if "teeth" in grp else paint("accent",DIM,1)); on("head",o); o["fine"]=.35
SPAN=44
def fangs(ids,up_,n,tall,r,big_=()):
    q=W[ids]; c=np.array([0,q[:,1].max(),q[:,2].mean()]); 
    for i in range(n):
        a=lerp(-SPAN,SPAN,i/(n-1)); d=np.array([math.sin(R(a)),-math.cos(R(a)),0]); al=(q-c)@d; w_=np.abs((q-c)@np.array([math.cos(R(a)),math.sin(R(a)),0]))<.007*k; 
        if not w_.any(): continue
        j=np.where(w_)[0][al[w_].argmax()]; b_=q[j].copy(); z_=(q[w_][:,2].min() if up_<0 else q[w_][:,2].max()); b_[2]=z_-up_*.006*k; t_=tall*(1.75 if i in big_ else .8+.4*((i*7)%3)/2); on("head",cone(b_,b_+(d*.10+np.array([0,0,up_]))*t_*k,r*(1.35 if i in big_ else 1)*k,BONE(3),7,tuple(d*.004*k)))
if GOB: fangs(UT,-1,9,.020,.0062,(2,6)); fangs(LT,1,8,.017,.0060,(1,6))
else: fangs(UT,-1,8,.012,.0066); fangs(LT,1,8,.014,.0068,(1,6)); [on("head",o_) for sg in(1,-1) for o_ in(cone(np.array([sg*.027*k,W[LT][:,1].min()-.004*k,W[LT][:,2].max()-.008*k]),np.array([sg*.036*k,W[LT][:,1].min()-.018*k,W[LT][:,2].max()+(.044 if HOB else .058)*k]),.0095*k,BONE(3),9,(sg*.006*k,-.008*k,0)),)]

def ear(sg,long,wide,back,up_,droop,cup=.35,nick=0):
    """A long ear: a leaf that is hollow in front, thick at its root, and bends under its own weight."""
    q=_bv.ray_cast(V((sg*.5*k,_ey+.088*k,eye[2]-.012*k)),V((-sg,0,0))); c=np.array(q[0])-np.array([sg*.012*k,0,0]); d=unit([sg,back,up_]); w_=unit(np.cross([0,-1,0],d)); w_=w_ if w_[2]>0 else -w_; f_=unit(np.cross(d,w_)); f_=f_ if f_[1]<0 else -f_; NU,NV=11,8; v=[];col=[]
    for side in(0,1):
        for i in range(NU+1):
            u=i/NU; wd=wide*k*(.42+1.05*math.sin(math.pi*min(1,u*.92+.10))**.9)*(1-u**2.6)+.0006; ax_=c+d*long*k*u+np.array([0,0,-droop*k*u*u])+np.array([0,.5*back*long*k*.25*u*u,0])
            for j in range(NV+1): s=2*j/NV-1; n_=nick*k*math.exp(-((u-.62)/.05)**2)*(s<-.6); v.append(ax_+w_*(s*wd*(.62 if s<0 else 1.0)+n_)+f_*((abs(s)**1.7-.35)*cup*wd)*(1 if not side else 1)+(-f_*(.010*(1-u)+.0022)*k*(1-abs(s)**4) if side else 0))
    M_=NV+1; A=(NU+1)*M_; fs=[(i*M_+j,i*M_+j+1,(i+1)*M_+j+1,(i+1)*M_+j) for i in range(NU) for j in range(NV)]; fb=[tuple(A+x for x in q_[::-1]) for q_ in fs]; ed=[(i*M_,(i+1)*M_,A+(i+1)*M_,A+i*M_) for i in range(NU)]+[(i*M_+NV,A+i*M_+NV,A+(i+1)*M_+NV,(i+1)*M_+NV) for i in range(NU)]
    o=mesh("ear",v,fs+fb+ed,HIDE()); o.data.materials.append(paint("accent",DIM)); o.data.polygons.foreach_set("material_index",[int(0<i<NU-2 and 1<j<NV-1) for i in range(NU) for j in range(NV)]+[0]*(len(fb)+len(ed))); fix(o); on("head",o)
if GOB: [ear(sg,.205,.036,.42,.26,.050,nick=.014 if sg>0 else 0) for sg in(1,-1)]
else: [ear(sg,.105,.026,.75,.45,.004,.30) for sg in(1,-1)]
