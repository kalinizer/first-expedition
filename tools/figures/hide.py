"""Makes one living body out of the pieces a beast is built from: the flesh is joined and smoothed as if modelled in clay, then fur is laid on it lock
by lock, and everything is shaded by how much of the sky it sees. Run by beasts.py between the pieces and the movements."""
import numpy as np
from mathutils import noise
from mathutils.bvhtree import BVHTree as BT
ROOT=[]; hr=np.random.default_rng(17); un=lambda v:np.asarray(v,float)/max(1e-9,float(np.linalg.norm(v))); step_=lambda a,b,x:(lambda t:t*t*(3-2*t))(min(1,max(0,(x-a)/(b-a))))
ALLP=[V(q) for q in P[0]]; fl=[i for i in range(len(P[1])) if FLESH[i]]; rest_=[i for i in range(len(P[1])) if not FLESH[i]]; NOR=None; OPEN=None
SIZE=dict(warg=.0165,wolf=.0165,stag=.0175,hart=.0185,tusker=.021,toad=.0115,drake=.0150,dragon=.0215,worm=.021,moth=.012).get(KIND,0); KEEP=dict(warg=3600,wolf=3600,stag=3600,hart=3800,tusker=3800,toad=2600,drake=4200,dragon=6500,worm=3200,moth=1500).get(KIND,0)
if fl and SIZE:
    used=sorted({q for i in fl for q in P[1][i]}); nw={a:i for i,a in enumerate(used)}; fv=[ALLP[a] for a in used]; ff=[[nw[q] for q in P[1][i]] for i in fl]; src=BT.FromPolygons(fv,ff)
    me=bpy.data.meshes.new("clay"); me.from_pydata(fv,[],ff); ob=bpy.data.objects.new("clay",me); C.objects.link(ob); import bmesh; bm=bmesh.new(); bm.from_mesh(me); bmesh.ops.recalc_face_normals(bm,faces=bm.faces); bm.to_mesh(me); bm.free()
    m=ob.modifiers.new("v","REMESH"); m.mode="VOXEL"; m.voxel_size=SIZE; m.use_smooth_shade=True; m=ob.modifiers.new("s","SMOOTH"); m.factor=.5; m.iterations=dict(worm=4,toad=8,moth=4).get(KIND,7); up()
    me2=bpy.data.meshes.new_from_object(ob.evaluated_get(bpy.context.evaluated_depsgraph_get())); 
    # muscle and lie of the coat: long soft ridges that run with the body
    furry=KIND in("warg","wolf","stag","hart","tusker"); amp=(.0075 if furry else .0050)*(1.4 if KIND in("tusker","dragon") else 1)
    for v in me2.vertices: q=v.co; fr=V((q.x*13,q.y*4.2,q.z*9)) if furry else V((q.x*9,q.y*9,q.z*9)); v.co=q+v.normal*(noise.noise(fr)*amp+noise.noise(fr*2.3)*amp*.45)
    if KIND=="worm":                                                          # rings
        for v in me2.vertices: t=min((((V(J['p%d'%i]).lerp(V(J['p%d'%(i+1)]),u/8)-v.co).length,i+u/8) for i in range(5) for u in range(9)))[1]; v.co=v.co+v.normal*(.013*abs(math.sin(t*math.pi*3.2))-.008)
    ob2=bpy.data.objects.new("body2",me2); C.objects.link(ob2); d_=ob2.modifiers.new("d","DECIMATE"); d_.ratio=min(1,KEEP*2/max(1,sum(len(p.vertices)-2 for p in me2.polygons))); up(); me3=bpy.data.meshes.new_from_object(ob2.evaluated_get(bpy.context.evaluated_depsgraph_get()))
    vs=[tuple(v.co) for v in me3.vertices]; nr=[tuple(v.normal) for v in me3.vertices]; fs=[tuple(p.vertices) for p in me3.polygons]; W2=[]
    from mathutils.kdtree import KDTree
    dense=[];dw=[]                                                              # the pieces again, with points as dense as the new skin has them
    for i in fl:
        f=P[1][i]; c=[ALLP[q] for q in f]
        if len(f)>8: continue
        for a in range(len(f)):
            for t in(0,.33,.66): b=(a+1)%len(f); dense.append(c[a].lerp(c[b],t)); w={}; [w.__setitem__(n_,w.get(n_,0)+x*(1-t)) for n_,x in P[2][f[a]].items()]; [w.__setitem__(n_,w.get(n_,0)+x*t) for n_,x in P[2][f[b]].items()]; dw.append(w)
    kd=KDTree(len(dense)); [kd.insert(q,i) for i,q in enumerate(dense)]; kd.balance()
    for v in vs:
        w={}; 
        for c,i,dd in kd.find_n(V(v),10): x=1/(dd+.012)**2; [w.__setitem__(n_,w.get(n_,0)+q*x) for n_,q in dw[i].items()]
        s_=sum(w.values()); W2.append({n_:q/s_ for n_,q in w.items()})
    nb=[set() for _ in vs]; [nb[f[a]].add(f[a-1]) or nb[f[a-1]].add(f[a]) for f in fs for a in range(len(f))]
    for _ in range(3):
        W3=[]
        for i,w in enumerate(W2):
            o={n_:x*.5 for n_,x in w.items()}
            for j in nb[i]: [o.__setitem__(n_,o.get(n_,0)+x*.5/len(nb[i])) for n_,x in W2[j].items()]
            W3.append(o)
        W2=W3
    W2=[{n_:x for n_,x in w.items() if x>.02} for w in W2]; col=[P[3][fl[src.find_nearest(sum((V(vs[q]) for q in f),V())/len(f))[2]]] for f in fs]
    [bpy.data.objects.remove(q) for q in(ob,ob2)]
    # the rest of the pieces come after the skin
    used=sorted({q for i in rest_ for q in P[1][i]}); n0=len(vs); nw={a:n0+i for i,a in enumerate(used)}
    N_=[None]*n0+[None]*len(used); P=(vs+[tuple(ALLP[a]) for a in used],[list(f) for f in fs]+[[nw[q] for q in P[1][i]] for i in rest_],W2+[P[2][a] for a in used],col+[P[3][i] for i in rest_]); NOR=[tuple(q) for q in nr]+[None]*len(used)
    SKIN=BT.FromPolygons(vs,fs)
    # ---------- fur
    if furry:
        area=[]; tri=[(f[0],f[j],f[j+1]) for f in fs for j in range(1,len(f)-1)]; A_=np.array([(V(vs[b])-V(vs[a])).cross(V(vs[c])-V(vs[a])).length/2 for a,b,c in tri]); cum=np.cumsum(A_)/A_.sum()
        LEN_=dict(warg=.115,wolf=.135,stag=.070,hart=.095,tusker=.200)[KIND]; COUNT=dict(warg=620,wolf=720,stag=420,hart=520,tusker=640)[KIND]; got=[]
        kd2=[]; 
        for _ in range(COUNT*3):
            if len(got)>=COUNT: break
            t=tri[int(np.searchsorted(cum,hr.uniform()))]; u,v_=hr.uniform(0,1,2); u,v_=(1-u,1-v_) if u+v_>1 else(u,v_); q=np.array(V(vs[t[0]])*(1-u-v_)+V(vs[t[1]])*u+V(vs[t[2]])*v_); n_=un(sum((np.array(nr[a]) for a in t),np.zeros(3))); w=W2[t[0]]; b=max(w,key=w.get)
            if b in("jaw",) or b.startswith(("paw","foot")): continue
            leg=b.startswith(("arm","thigh")); low=b.startswith(("fore","shank")); hd_=b=="head"
            if hd_ and q[1]<J["skull"][1]-.03: continue
            if low and hr.uniform()<.55: continue
            sz=(.45 if low else .75 if leg else .60 if hd_ else 1.0)*(1.45 if b in("neck","chest") else 1)*(1.15 if n_[2]<-.2 and not low else 1)*(1.3 if b.startswith("tail") else 1)
            if any((q[0]-c[0])**2+(q[1]-c[1])**2+(q[2]-c[2])**2<(LEN_*.30*sz)**2 for c in got): continue
            got.append(q); fd=np.array([0,1,-.25]) if not(leg or low) else np.array([0,.45,-1.0]); fd=fd if not hd_ else np.array([0,1,.1]); fd=fd+np.array([q[0]*.8,0,-.35 if abs(n_[0])>.6 and not low else 0])+hr.normal(0,.14,3); fd=un(fd-n_*(fd@n_)*.98); s=un(np.cross(n_,fd)); L=LEN_*sz*hr.uniform(.75,1.25); wd=L*hr.uniform(.30,.42); n1=len(P[0]); ROOT.append((n1,t[0])); ramp=(FUR[0],0,1/16); under=(n_[2]<-.35 or b in("neck","chest") and q[2]<J["chest"][2]+.02) and KIND!="warg"
            if under and KIND!="tusker": ramp=(paint("under")[0],0,1/16)
            elif hr.uniform()<.13 and n_[2]>.2: ramp=(paint("hair")[0],0,1/16)
            for r_,(a_,lift,wr) in enumerate(((-.12,-.010,.55),(.22,.070,1.0),(.62,.125,.78),(1.0,.085 if not leg else .05,.03))):
                c=q+fd*L*a_+n_*L*lift+np.array([0,0,-.10*L*a_*a_])
                for x_,h_ in((-.5,-.05),(0,.09),(.5,-.05)): P[0].append(tuple(c+s*wd*wr*x_+n_*L*h_*wr)); P[2].append(w); NOR.append(tuple(un(n_*.62+s*x_*1.1-fd*(.25-.35*a_)*.5)))
            for r_ in range(3):
                for c_ in range(2): a=n1+r_*3+c_; P[1].append([a,a+1,a+4,a+3]); P[3].append(ramp)
        print("FUR",len(got))
for a,b,r,w,c in LEAVES:
    d_=np.array(b-a); L=np.linalg.norm(d_); fd=d_/L; l,nn,_i,_d=SKIN.find_nearest(a); n_=un(np.array(nn)); s=un(np.cross(n_,fd)); q=np.array(l); n1=len(P[0]); j=min(range(len(vs)),key=lambda i:(V(vs[i])-l).length_squared); ROOT.append((n1,j))
    for r_,(a_,lift,wr) in enumerate(((-.08,-.010,.7),(.25,.09,1.0),(.62,.12,.78),(1.0,.05,.03))):
        c_=q+fd*L*a_+n_*L*lift
        for x_,h_ in((-.5,-.05),(0,.09),(.5,-.05)): P[0].append(tuple(c_+s*r*1.5*wr*x_+n_*L*h_*wr)); P[2].append(w); NOR.append(tuple(un(n_*.62+s*x_*1.1-fd*(.25-.35*a_)*.5)))
    for r_ in range(3):
        for c_ in range(2): f0_=n1+r_*3+c_; P[1].append([f0_,f0_+1,f0_+4,f0_+3]); P[3].append((c[0],0,1/16))
def shade_(vs,nr,fs,reach):
    rays=[V((math.sqrt(1-((i+.5)/18)**2)*math.cos(i*2.4),math.sqrt(1-((i+.5)/18)**2)*math.sin(i*2.4),(i+.5)/18)) for i in range(18)]; t=BT.FromPolygons(vs,fs); out=[]
    for v,n in zip(vs,nr):
        n=V(n); q=n.to_track_quat("Z","Y"); o=V(v)+n*.012; a=0;w=0
        for r in rays: h=t.ray_cast(o,q@r,reach); w+=r.z; a+=r.z*(1 if h[0] is None else (h[3]/reach)**.8)
        out.append(a/w)
    return out
