"""Cloth that folds, plate with rolled edges, straps, buckles and boots. Every piece is cut from the body it is worn on. Run by cast.py, which has the
body (W, w8, quads, J), the paint and the bones of everything that hangs loose."""
from mathutils.bvhtree import BVHTree as _BV
from mathutils.kdtree import KDTree as _KD
rnd=np.random.default_rng(3); unit=lambda v:np.asarray(v,float)/max(1e-9,float(np.linalg.norm(v))); JN=lambda b:np.array(J(b)); lerp=lambda a,b,t:a+(b-a)*t
_kd=_KD(13380); [_kd.insert(V(W[i]),i) for i in range(13380)]; _kd.balance(); BODYT=_BV.FromPolygons([tuple(v) for v in W[:13380]],[tuple(f) for f in quads["body"]])
AX=np.array([c0[0],c0[1],0])                                                    # the upright line through the hips and the ribs
def sewn(o,only=None):
    """Hangs a piece on the bones of the skin nearest to each of its corners."""
    up(); acc_=np.zeros((len(o.data.vertices),len(BONES)))
    for v in o.data.vertices:
        hits=_kd.find_n(o.matrix_world@v.co,4); s=0
        for c_,i,d in hits:
            if only and not MAINB[i].startswith(only): continue
            q=1/(d+.004); acc_[v.index]+=w8[i]*q; s+=q
        if s: acc_[v.index]/=s
        elif only: acc_[v.index][BONES.index(next(b for b in BONES if b.startswith(only)))]=1
    p._bind(o,acc_); return o
def pts_of(o): a=np.zeros(len(o.data.vertices)*3); o.data.vertices.foreach_get("co",a); return a.reshape(-1,3)
def put_pts(o,q): o.data.vertices.foreach_set("co",np.asarray(q,float).ravel()); o.data.update()
def nets(o):
    n=len(o.data.vertices); nb=[[] for _ in range(n)]; cnt={}
    for f in o.data.polygons:
        vs=list(f.vertices)
        for a,b in zip(vs,vs[1:]+vs[:1]): cnt[(min(a,b),max(a,b))]=cnt.get((min(a,b),max(a,b)),0)+1
    for a,b in cnt: nb[a].append(b); nb[b].append(a)
    return nb,[e for e,c in cnt.items() if c==1]
def normals_of(o): a=np.zeros(len(o.data.vertices)*3); o.data.vertices.foreach_get("normal",a); return a.reshape(-1,3)
def ropes(edges):
    nx={}
    for a,b in edges: nx.setdefault(a,[]).append(b); nx.setdefault(b,[]).append(a)
    out=[]; seen=set()
    for a in nx:
        if a in seen: continue
        l=[a]; seen.add(a)
        while True:
            b=next((q for q in nx[l[-1]] if q not in seen),None)
            if b is None: break
            l.append(b); seen.add(b)
        out.append(l)
    return out
JOINTS=[("lowerarm_l",.075,1.0),("lowerarm_r",.075,1.0),("upperarm_l",.085,.8),("upperarm_r",.085,.8),("calf_l",.095,.9),("calf_r",.095,.9),("thigh_l",.10,.7),("thigh_r",.10,.7),("hand_l",.07,.9),("hand_r",.07,.9),("foot_l",.10,1.0),("foot_r",.10,1.0)]
def creases(q,nr):
    """How cloth bunches: rings where a limb bends or a sleeve ends, slanted pulls over the chest and the waist."""
    out=np.zeros(len(q)); 
    for b,rad,much in JOINTS:
        c=JN(b); a_=unit(np.array(PBT[b])-c) if b in PBT else np.array([0,0,-1.]); d=q-c; along_=d@a_; w=np.exp(-(np.linalg.norm(d,axis=1)/(rad*1.35*k))**2); tw=np.arctan2(d@np.cross(a_,[1,.2,0]),d@np.cross(np.cross(a_,[1,.2,0]),a_)); out+=w*much*(np.sin(along_/k*230+1.7*np.sin(tw+c[0]*9)+c[2]*7)*.62+np.sin(along_/k*131+2.6*np.sin(tw*1.0+1))*.45)
    x,y,z=q[:,0]/k,q[:,1]/k,q[:,2]/k; tz=(pz/k); w=np.exp(-((z-tz-.09)/.085)**2)*(np.abs(x)<.24); out+=w*.75*np.sin(z*120+3.0*np.sin(x*11+y*9))
    ch=np.exp(-((z-nk.z/k+.20)/.12)**2)*(np.abs(x)<.26); out+=ch*.40*np.sin((np.abs(x)*.9+z*.9)*85+2*np.sin(x*8))
    return out
PBT={b.name:tuple(b.tail_local) for b in arm.data.bones}
def suit(ok,off,ramp,src="helper-tights",z=(-9,9),keep=None,relax=3,fold=0.0,sub=1,how=None,trim=None,bead=.0045,thick=.006,shape=None,fine_=1.0,step=None):
    """A layer over the body, smooth like cloth on a person and not like paint on muscles. trim: a rolled edge in another ramp along every opening."""
    test=ok if callable(ok) else lambda b:b.startswith(tuple(ok)); q=[f for f in quads[src] if any(test(MAINB[i]) for i in f) and z[0]<=W[f][:,2].mean()<=z[1] and (keep is None or keep(W[f].mean(0)))]
    if not q: raise SystemExit("nothing for "+str(ok))
    ids=sorted(set(sum(q,[]))); nw={a:i for i,a in enumerate(ids)}; N=NB if src=="body" else NT; m=paint(ramp,how,step) if isinstance(ramp,str) else ramp
    o=mesh("suit",W[ids]+N[ids]*off,[[nw[i] for i in f] for f in q],m); p._bind(o,w8[ids])
    if sub: s_=o.modifiers.new("s","SUBSURF"); s_.levels=sub; s_.render_levels=sub; o.modifiers.move(len(o.modifiers)-1,0); o=bake(o)
    q_=pts_of(o); nb,ed=nets(o); rim=ropes(ed); base_=q_.copy(); onrim=set(sum(rim,[]))
    for _ in range(4):                                                            # the openings are cut along the squares of the body: make them run clean
        for l in rim:
            a=q_[l]; closed=len(l)>3 and any({l[0],l[-1]}=={x,y} for x,y in ed); m_=(np.roll(a,1,0)+np.roll(a,-1,0))/2 if closed else np.vstack([a[:1],(a[:-2]+a[2:])/2,a[-1:]]); q_[l]=lerp(a,m_,.6)
    for _ in range(relax):
        q2=q_.copy()
        for i,l in enumerate(nb):
            if i not in onrim: q2[i]=lerp(q_[i],q_[l].mean(0),.55)
        q_=q2
    if relax:                                                                     # never into the body again
        for i in range(len(q_)):
            l,n_,_i,d=BODYT.find_nearest(V(q_[i])); s=(np.array(q_[i])-np.array(l))@np.array(n_)
            if s<off*.72: q_[i]=q_[i]+np.array(n_)*(off*.72-s)
    put_pts(o,q_); nr=normals_of(o)
    if shape is not None: q_=q_+nr*np.asarray(shape(q_,nr))[:,None]
    if fold: q_=q_+nr*(creases(q_,nr)*fold*1.7*k)[:,None]
    put_pts(o,q_); o["fine"]=fine_
    for l in rim:
        if len(l)<6: continue
        closed=any({l[0],l[-1]}=={x,y} for x,y in ed)
        if trim: rope([q_[i]+nr[i]*bead*.2 for i in l],bead*k,paint(trim) if isinstance(trim,str) else trim,closed,like=(o,l))
        elif thick: turned(o,l,q_,nr,thick,closed)
    return o
def bake(o):
    """Applies what a mesh is modified with, but keeps the bones."""
    arms_=[m for m in o.modifiers if m.type=="ARMATURE"]; [setattr(m,"show_viewport",False) for m in arms_]; up(); dg=bpy.context.evaluated_depsgraph_get(); me=bpy.data.meshes.new_from_object(o.evaluated_get(dg),preserve_all_data_layers=True,depsgraph=dg); old=o.data; o.data=me; 
    for m in list(o.modifiers):
        if m.type!="ARMATURE": o.modifiers.remove(m)
    [setattr(m,"show_viewport",True) for m in arms_]; return o
def like_weights(o,src,ids,per):
    g={q.index:q.name for q in src.vertex_groups}
    for a,i in enumerate(ids):
        for x in src.data.vertices[i].groups: (o.vertex_groups.get(g[x.group]) or o.vertex_groups.new(name=g[x.group])).add(list(range(a*per,a*per+per)),x.weight,"REPLACE")
    m=o.modifiers.new("arm","ARMATURE"); m.object=p.rig; o.parent=p.rig
    if src.get("loose"): o["loose"]=1
def rope(pts,r,m,closed=False,n=5,like=None,flat=1.0,bone=None):
    """A round edge along a line of points."""
    P_=np.array(pts,float); c=P_.mean(0); v=[]; L=len(P_)
    for i in range(L):
        t=unit(P_[(i+1)%L]-P_[i-1]) if closed or 0<i<L-1 else unit(P_[min(i+1,L-1)]-P_[max(i-1,0)]); a_=unit(np.cross(t,[.13,.21,.97] if abs(t[2])<.9 else [1,.1,0])); b_=np.cross(t,a_); v+=[P_[i]+(a_*math.cos(q)+b_*math.sin(q)*flat)*r for q in[2*math.pi*j/n for j in range(n)]]
    f=[(i*n+j,i*n+(j+1)%n,((i+1)%L)*n+(j+1)%n,((i+1)%L)*n+j) for i in range(L if closed else L-1) for j in range(n)]
    o=mesh("rope",v,f,m); fix(o)
    if like: like_weights(o,like[0],like[1],n)
    elif bone: on(bone,o)
    return o
def fix(o):
    import bmesh; b=bmesh.new(); b.from_mesh(o.data); bmesh.ops.recalc_face_normals(b,faces=b.faces); b.to_mesh(o.data); b.free(); return o
def turned(o,l,q_,nr,th,closed):
    """The inside of an opening, so that cloth has a thickness there."""
    L=len(l); v=[q_[i] for i in l]+[q_[i]-nr[i]*th for i in l]; f=[(i,(i+1)%L,L+(i+1)%L,L+i) for i in range(L if closed else L-1)]; e=mesh("edge",v,f,o.data.materials[0]); like_weights(e,o,l+l,1) if False else None
    g={q.index:q.name for q in o.vertex_groups}
    for a,i in enumerate(l+l):
        for x in o.data.vertices[i].groups: (e.vertex_groups.get(g[x.group]) or e.vertex_groups.new(name=g[x.group])).add([a],x.weight,"REPLACE")
    m=e.modifiers.new("arm","ARMATURE"); m.object=p.rig; e.parent=p.rig; return e
sew=lambda r_:paint(r_,SOFT) if r_ in('gold','steel') else paint(r_)              # gold thread, not gold
# ---------- on the surface of what is already worn
def layer(*objs):
    up(); v=[];f=[]                                                             # without the arms, which hang beside the ribs
    for o in objs:
        n=len(v); v+=[tuple(o.matrix_world@q.co) for q in o.data.vertices]; arm_=[MAINB[_kd.find(V(q))[1]].startswith(("upperarm","lowerarm","hand","index","middle","ring","pinky","thumb")) for q in v[n:]]
        f+=[tuple(i+n for i in q.vertices) for q in o.data.polygons if not any(arm_[i] for i in q.vertices)]
    return _BV.FromPolygons(v,f)
def surf(tree,a,z,out=0.0):
    """The surface seen from outside: a is the direction from above in degrees, 0 in front, 90 at the person's left."""
    d=np.array([math.sin(R(a)),-math.cos(R(a)),0]); c=np.array([AX[0],AX[1],z]); h=tree.ray_cast(V(c+d*.8),V(-d),1.2)
    if h[0] is None: return c+d*.15*k,d
    n_=np.array(h[1]); n_=n_ if n_@d>0 else -n_; return np.array(h[0])+n_*out,n_
def strap(tree,line,w,ramp,out=.003,t=.005,closed=False,n=None,edge=None,how=None,only=None):
    """A band that lies on the surface. line: (direction, height) in degrees and metres."""
    P_=[];N_=[]; seg=len(line) if closed else len(line)-1
    for i in range(seg):
        a,b=line[i],line[(i+1)%len(line)]; da=b[0]-a[0]; m=n or max(2,int(max(abs(da)/6,abs(b[1]-a[1])/(.017*k)))); 
        for j in range(m): u=j/m; q=surf(tree,a[0]+da*u,lerp(a[1],b[1],u),out+.0025*k); P_.append(q[0]); N_.append(q[1])
    if not closed: q=surf(tree,line[-1][0],line[-1][1],out+.0025*k); P_.append(q[0]); N_.append(q[1])
    P_=np.array(P_); N_=np.array(N_)
    for _ in range(3): 
        P_=lerp(P_,(np.roll(P_,1,0)+np.roll(P_,-1,0))/2,.5) if closed else np.vstack([P_[:1],lerp(P_[1:-1],(P_[:-2]+P_[2:])/2,.5),P_[-1:]]); N_=(np.roll(N_,1,0)+np.roll(N_,-1,0)+N_) if closed else np.vstack([N_[:1],N_[:-2]+N_[2:]+N_[1:-1],N_[-1:]]); N_/=np.linalg.norm(N_,axis=1,keepdims=True)
    return band(P_,N_,w,t,ramp,closed,edge,how,only)
def band(P_,N_,w,t,ramp,closed=False,edge=None,how=None,only=None,bone=None):
    L=len(P_); v=[]
    for i in range(L):
        d=unit(P_[(i+1)%L]-P_[i-1]) if closed or 0<i<L-1 else unit(P_[min(i+1,L-1)]-P_[max(i-1,0)]); s=unit(np.cross(d,N_[i])); 
        for x,y in((-.5,0),(-.46,1),(-.36,1),(.36,1),(.46,1),(.5,0)): v.append(P_[i]+s*x*w*k+N_[i]*y*t*k)
    f=[(i*6+j,i*6+j+1,((i+1)%L)*6+j+1,((i+1)%L)*6+j) for i in range(L if closed else L-1) for j in range(5)]+([] if closed else [(0,1,2,3,4,5),tuple((L-1)*6+j for j in range(6))])
    o=mesh("band",v,f,paint(ramp,how))
    if edge: o.data.materials.append(sew(edge)); o.data.polygons.foreach_set("material_index",[int(j in(0,1,3,4)) for i in range(L if closed else L-1) for j in range(5)]+([] if closed else [0,0]))
    out_=np.array([q.normal for q in o.data.polygons]); 
    if (out_[2]@N_[0])<0: o.data.flip_normals()
    return on(bone,o) if bone else sewn(o,only)
def rbox(sz,ramp,at,rot=(0,0,0),bev=.25,to=None,how=None,n=2):
    m=ramp if not isinstance(ramp,str) else paint(ramp,how); o=box(tuple(s*1.0 for s in sz),m,at,rot); b=o.modifiers.new("b","BEVEL"); b.width=min(sz)*bev; b.segments=n; b.limit_method="NONE"; bake(o); return on(to,o) if to else o
def facing(o,at,n_,upw=(0,0,1)):
    """Turns a thing made flat (x across, z up, -y out) onto a surface."""
    y=-unit(n_); x=unit(np.cross(y,upw)); z=np.cross(x,y); o.matrix_world=M(((x[0],y[0],z[0],at[0]),(x[1],y[1],z[1],at[1]),(x[2],y[2],z[2],at[2]),(0,0,0,1)))@o.matrix_basis; return o
def stud(at,n_,r,ramp="gold",bone=None):
    o=lathe([(r*k,0),(r*.9*k,r*.35*k),(r*.5*k,r*.62*k),(.0004,r*.7*k)],paint(ramp),7); o.matrix_world=V(n_).to_track_quat("Z","Y").to_matrix().to_4x4(); o.location=V(at); return on(bone,o) if bone else sewn(o)
def buckle(tree,a,z,w=.050,h=.050,ramp="gold",bone="pelvis",out=.010):
    q,n_=surf(tree,a,z,out*k); fr=[(-.5,-.5),(.5,-.5),(.5,.5),(-.5,.5)]; pts=[]
    for i in range(4):
        a_,b_=np.array(fr[i]),np.array(fr[(i+1)%4]); pts+=[lerp(a_,b_,u) for u in(.12,.5,.88)]
    x=unit(np.cross([0,0,1],n_)); o=rope([q+x*c[0]*w*k+np.array([0,0,1])*c[1]*h*k for c in pts],.0062*k,paint(ramp),True,6); on(bone,o); on(bone,rope([q-x*w*.45*k,q+x*w*.5*k],.0045*k,paint(ramp),False,5))
def girdle(tree,z,w=.05,ramp="lea",metal="gold",a=0,tilt=0,tail=True,edge=None,out=.012,bone="pelvis"):
    """A belt that follows the body, with a buckle and the end of the strap hanging from it."""
    o=strap(tree,[(q,z+tilt*k*math.sin(R(q))) for q in range(0,360,15)],w,ramp,out*k,.006,True,1,edge)
    if metal: buckle(tree,a,z+tilt*k*math.sin(R(a)),w*.95,w*1.18,metal,bone,out+.009)
    if tail:
        q,n_=surf(tree,a+13,z,.012*k); P_=np.array([q+np.array([.002*j,0,0])*k-np.array([0,0,1])*k*(.012+.030*j)+n_*k*.004*math.sin(j) for j in range(6)]); band(P_,np.array([n_]*6),w*.55,.004,ramp,bone=bone)
    return o
def pouch(tree,a,z,s=1.0,ramp="lea",metal="gold"):
    q,n_=surf(tree,a,z,.022*s*k); b=rbox((.085*s*k,.046*s*k,.090*s*k),ramp,(0,0,0),bev=.38,n=3); facing(b,q,n_); on("pelvis",b); f=rbox((.090*s*k,.052*s*k,.046*s*k),ramp,(0,-.002*k,.026*s*k),bev=.36,n=3,how=DIM); facing(f,q,n_); on("pelvis",f); stud(q+n_*.028*s*k-np.array([0,0,.004*k]),n_,.009*s,metal,"pelvis")
# ---------- round a limb
def ringof(c,ax_,off,seg,open_=None):
    """The outline of the body round a point of a limb."""
    a_=unit(np.cross(ax_,[0,1,.001])); b_=np.cross(ax_,a_); out=[]; r_=[]
    for j in range(seg):
        t=2*math.pi*j/seg; d=a_*math.cos(t)+b_*math.sin(t); h=BODYT.ray_cast(V(c),V(d),.16*k); r_.append(h[3] if h[0] is not None else None)
    ok_=[x for x in r_ if x]; m_=float(np.median(ok_)) if ok_ else .05*k; r_=[min(x or m_,m_*1.35) for x in r_]; r_=[(r_[j-1]+r_[j]*2+r_[(j+1)%seg])/4 for j in range(seg)]
    return [c+(a_*math.cos(2*math.pi*j/seg)+b_*math.sin(2*math.pi*j/seg))*(r_[j]+off) for j in range(seg)]
def tube_(A,B,ts,offs,ramp,bone,seg=16,bead=None,how=None,r=.0045,both=True,end=None,ridge=0.0,inner=True):
    """A sleeve of cloth or plate round a limb from A to B. ts: how far along; offs: how far off the skin, in metres, at each."""
    A,B=np.array(A),np.array(B); ax_=unit(B-A); rings=[ringof(lerp(A,B,t),ax_,o_*k,seg) for t,o_ in zip(ts,offs)]; v=sum(rings,[]); 
    if ridge:
        for i,ring_ in enumerate(rings):
            j=min(range(seg),key=lambda q:ring_[q][1]); c=np.mean(ring_,0); v[i*seg+j]=ring_[j]+unit(ring_[j]-c)*ridge*k
    n=len(rings); f=[(i*seg+j,i*seg+(j+1)%seg,(i+1)*seg+(j+1)%seg,(i+1)*seg+j) for i in range(n-1) for j in range(seg)]
    if inner:
        for i,s in((0,1),(n-1,-1)): c=np.mean(rings[i],0); b=len(v); v+=[q+unit(c-q)*.010*k for q in rings[i]]; f+=[(i*seg+j,i*seg+(j+1)%seg,b+(j+1)%seg,b+j) for j in range(seg)]
    o=mesh("tube",v,f,paint(ramp,how)); fix(o); on(bone,o)
    if bead: [on(bone,rope(rings[i],r*k,paint(bead),True,5)) for i in((0,n-1) if both else (n-1,))]
    return o
def lames(sd,ramp="steel",n=4,r=.080,trim=None,spread=112,out=.034,long=.040,spike=0,how=None):
    """A shoulder of plates that slide over each other down the arm."""
    sg=-1 if sd=="r" else 1; s=JN("upperarm_"+sd); e=JN("lowerarm_"+sd); ax_=unit(e-s); outw=unit(np.array([sg*.72,-.10,.70])); outw=unit(outw-ax_*(outw@ax_)); bk=np.cross(ax_,outw); seg=13
    def lame(a0,a1,r0,r1,cap=False):
        v=[]; rows=5
        for j in range(rows):
            u=j/(rows-1); al=lerp(a0,a1,u); rad=lerp(r0,r1,u) if not cap else r1*math.sin(math.pi*.5*(.10+.90*u)); al=al if not cap else a1-(a1-a0)*math.cos(math.pi*.5*(.10+.90*u))
            for i in range(seg): t=R(lerp(-spread,spread,i/(seg-1))); sq=1+.10*math.cos(t*2)*0; v.append(s+ax_*(al+.018*(1-math.cos(t))*.6)*k+(outw*math.cos(t)*1.0+bk*math.sin(t)*1.06)*rad*k*sq+outw*.012*k)
        f=[(j*seg+i,j*seg+i+1,(j+1)*seg+i+1,(j+1)*seg+i) for j in range(rows-1) for i in range(seg-1)]; low=v[(rows-1)*seg:]; b=len(v); v+=[q-(outw*math.cos(R(lerp(-spread,spread,i/(seg-1))))+bk*math.sin(R(lerp(-spread,spread,i/(seg-1)))))*.012*k for i,q in enumerate(low)]; f+=[((rows-1)*seg+i,(rows-1)*seg+i+1,b+i+1,b+i) for i in range(seg-1)]
        o=mesh("lame",v,f,paint(ramp,how)); fix(o); c_=np.mean(pts_of(o),0); q0=o.data.polygons[len(o.data.polygons)//3]
        if (np.array(q0.center)-s-ax_*((np.array(q0.center)-s)@ax_))@np.array(q0.normal)<0: o.data.flip_normals()
        on("upperarm_"+sd,o); on("upperarm_"+sd,rope(low,.0042*k,paint(trim or ramp),False,5))
    for i in range(n-1,-1,-1): a=.030+long*i; lame(a-.016,a+long*.98,r-.004*i,r+.007-.0055*i)
    lame(-.075,.034,0,r+.010,True)
    for i in range(spike): a_=R(-38+38*i); q=s+(outw*math.cos(a_)+bk*math.sin(a_))*(r+.004)*k+ax_*-.012*k; on("upperarm_"+sd,cone(q,q+(outw*math.cos(a_)*1.0+bk*math.sin(a_)-ax_*.3)*.085*k,.017*k,paint("steel"),7))
def cop(bone,at,way,r=.056,ramp="steel",wing=0,trim=None,sq=(1,1,1.15)):
    """A cup over a knee or an elbow, with a fan at the outside."""
    o=lathe([(r*k,-.012*k),(r*1.03*k,-.002*k),(r*.94*k,.016*k),(r*.66*k,.034*k),(r*.26*k,.045*k),(.0005,.047*k)],paint(ramp),12); o.scale=sq; o.matrix_world=V(way).to_track_quat("Z","Y").to_matrix().to_4x4()@o.matrix_basis; o.location=V(at); on(bone,o)
    o=lathe([(r*.99*k,-.006*k),(r*1.09*k,-.001*k),(r*.99*k,.004*k)],paint(trim or ramp),12); o.scale=sq; o.matrix_world=V(way).to_track_quat("Z","Y").to_matrix().to_4x4()@o.matrix_basis; o.location=V(at); on(bone,o)
    if wing: q=np.array(at)+np.array([wing*r*.95*k,.020*k,0]); o=lathe([(r*.72*k,-.004*k),(r*.60*k,.008*k),(r*.2*k,.014*k),(.0005,.015*k)],paint(ramp),10); o.scale=(1,1.25,1); o.matrix_world=V((wing,-.2,0)).to_track_quat("Z","Y").to_matrix().to_4x4()@o.matrix_basis; o.location=V(q); on(bone,o)
def knee(ramp="steel",trim=None,r=.058,wings=True): [cop("calf_"+sd,JN("calf_"+sd)+np.array([0,-.040,.006])*k,(sg*.06,-1,.05),r,ramp,sg if wings else 0,trim) for sd,sg in SIDES]
def elbow(ramp="steel",trim=None,r=.044):
    for sd,sg in SIDES: s,e,h=JN("upperarm_"+sd),JN("lowerarm_"+sd),JN("hand_"+sd); w_=unit(unit(e-s)-unit(h-e)); cop("lowerarm_"+sd,e+w_*.030*k,w_,r,ramp,0,trim,(1,1,1))
def vambrace(ramp="steel",t0=.18,t1=.90,trim=None,off=.024,how=None,sides="rl",straps=None):
    for sd in sides:
        e,h=JN("lowerarm_"+sd),JN("hand_"+sd); tube_(e,h,[t0,t0+.05,.45,.72,t1-.05,t1],[off+.006,off+.001,off,off-.001,off,off+.006],ramp,"lowerarm_"+sd,14,trim or ramp,how,.0038)
        if straps: [tube_(e,h,[t-.035,t+.035],[off+.004,off+.004],straps,"lowerarm_"+sd,14) for t in(.36,.68)]
def greave(ramp="steel",trim=None,t0=.10,t1=.86,off=.014,how=None):
    for sd,_ in SIDES: a,b=JN("calf_"+sd),JN("foot_"+sd); tube_(a,b,[t0,t0+.05,.35,.60,t1-.06,t1],[off+.008,off+.002,off,off,off,off+.005],ramp,"calf_"+sd,16,trim or ramp,how,.0042,ridge=.010)
def cuisse(ramp="steel",trim=None,t0=.22,t1=.88):
    for sd,_ in SIDES: a,b=JN("thigh_"+sd),JN("calf_"+sd); tube_(a,b,[t0,t0+.06,.45,.70,t1-.05,t1],[.016,.012,.012,.012,.013,.018],ramp,"thigh_"+sd,16,trim or ramp,None,.0045,ridge=.008)
def boot(ramp="lea",top=.62,cuff=.10,flare=.020,straps=2,metal="gold",sole=True,how=None):
    """High boots: soft at the ankle, a turned cuff, straps, and a sole to stand on."""
    zt=JN("calf_l")[2]*top; ank=JN("foot_l")[2]
    def form(q,nr): low=np.clip((ank*.55-q[:,2])/(ank*.55),0,1); return low*.004*k
    o=suit(("foot","ball","calf"),.013*k,ramp,z=(-9,zt),relax=2,fold=.0045,how=how,shape=form,thick=0,sub=1,fine_=.62)
    q=pts_of(o); q[:,2]=np.maximum(q[:,2],.004*k); put_pts(o,q)
    for sd,sg in SIDES:
        a,b=JN("calf_"+sd),JN("foot_"+sd); L_=(a-b)[2]; t=1-(zt-b[2])/L_; h_=cuff*k/L_
        if cuff: tube_(a,b,[t-.02,t+h_*.15,t+h_*.8,t+h_],[.018+flare,.016+flare*.8,.017+flare*.35,.019+flare*.3],ramp,"calf_"+sd,16,None,DIM)
        for i in range(straps): u=t+h_+.10+i*(.92-t-h_-.10)/max(1,straps); tube_(a,b,[u-.022,u+.022],[.0290,.0290],"lea","calf_"+sd,14,None,DIM); c=lerp(a,b,u); r=ringof(c,unit(b-a),.034*k,14); j=max(range(14),key=lambda z_:r[z_][0]*sg-r[z_][1]*.6); on("calf_"+sd,rbox((.018*k,.008*k,.022*k),metal,tuple(r[j]),(0,0,sg*50),n=1))
        if sole:
            f0,f1=JN("foot_"+sd),JN("ball_"+sd); s_=[i for i in range(len(q)) if q[i][2]<.020*k and (q[i][0]>0)==(sg>0)]; pt=q[s_]; ax_=unit((f1-f0)*np.array([1,1,0])); cr=np.array([ax_[1],-ax_[0],0]); al=(pt-f0)@ax_; w_=(pt-f0)@cr; n=12; v=[]
            for zz,g in((-.001,.004),(.014,.006)):
                for i in range(n+1):
                    u=lerp(al.min(),al.max(),.5-.5*math.cos(math.pi*i/n)); m_=np.abs(al-u)<.022*k; lo,hi=(w_[m_].min(),w_[m_].max()) if m_.any() else (-.01,.01); z0=f0*np.array([1,1,0])+ax_*u; v+=[z0+cr*(lo-g*k)+np.array([0,0,zz*k]),z0+cr*(hi+g*k)+np.array([0,0,zz*k])]
            N_=(n+1)*2; f=[(2*i,2*i+1,2*i+3,2*i+2) for i in range(n)]+[(N_+2*i,N_+2*i+2,N_+2*i+3,N_+2*i+1) for i in range(n)]+[(2*i,2*i+2,N_+2*i+2,N_+2*i) for i in range(n)]+[(2*i+1,N_+2*i+1,N_+2*i+3,2*i+3) for i in range(n)]+[(0,N_,N_+1,1),(2*n,2*n+1,N_+2*n+1,N_+2*n)]
            so=mesh("sole",v,f,paint("lea",DIM,0)); fix(so); sewn(so,("foot","ball"))
    return o
# ---------- what hangs
_legs=[f for f in quads["body"] if not any(MAINB[i].startswith(("upperarm","lowerarm","hand","index","middle","ring","pinky","thumb","head","neck")) for i in f)]; HIPT=_BV.FromPolygons([tuple(v) for v in W[:13380]],[tuple(f) for f in _legs])
def girth(t,z):
    """How far out a person is at this height in this direction, counted from behind."""
    d=np.array([math.sin(R(t)),math.cos(R(t)),0]); c=np.array([c0[0],c0[1],z]); h=HIPT.ray_cast(V(c+d*.8),V(-d),.8); return 0.0 if h[0] is None else float((np.array(h[0])-c)@d)
def clear(v,at,per,gap):
    """Cloth hangs from the widest place above it, and never through what is under it."""
    e=[0.0]*per
    for j in range(len(v)//per):
        g=[max(girth(at[j*per+i][0]+x,v[j*per+i][2]+y*k) for x in(-4,0,4) for y in(0,.02)) if v[j*per+i][2]>JN("calf_l")[2]+.10*k else 0 for i in range(per)]
        for i in range(per):
            q=np.array(v[j*per+i]); d=q[:2]-np.array([c0[0],c0[1]]); r=np.linalg.norm(d); e[i]=max(e[i],g[i]+gap*k)
            if r<e[i]: q[:2]=np.array([c0[0],c0[1]])+d/r*e[i]; v[j*per+i]=tuple(q)
    return v
def drape(part,long,ramp,a=(-180,180),back=True,hem=None,flare=1.12,top=0.0,out=0.008,torn=0.0,pleat=1.0,how=None,lining=None,rows=11,hemw=.05,each=7.5,bump_=None,cut=0.0,waves=9):
    """Cloth from the hips, in folds that open toward the hem. Angles from behind, as round_ counts them."""
    PART[0]=part; n=max(4,int((a[1]-a[0])/each)); v=[];at=[]; ph=rnd.uniform(0,6); ring_=abs(a[1]-a[0])>=359
    for j in range(rows+1):
        u0=j/rows
        for i in range(n+1):
            t=a[0]+(a[1]-a[0])*i/n; x=R(t); e=torn*(math.sin(i*2.3+ph)+math.sin(i*5.1))*.5*u0**3; ed=abs(2*i/n-1); u=top+(long*(1-cut*ed**3)-top)*(u0+e); deep=(u-top)/max(1e-6,1.0)
            w_=math.sin(x*waves+ph+.8*math.sin(x*3))*.62+math.sin(x*(waves*1.9)+1.3*ph)*.25; f=pleat*(.007+.044*deep**.8)*w_*k; v.append((c0[0]+(BR[0]+out*k+(.115*flare*u)*k+f)*math.sin(x),c0[1]+(BR[1]+out*k+(.135*flare*u)*k+f)*math.cos(x),pz-.012-LONG*u)); at.append((t,u))
    v=clear(v,at,n+1,.015+out*.8)
    fs=[(j*(n+1)+i,j*(n+1)+i+1,(j+1)*(n+1)+i+1,(j+1)*(n+1)+i) for j in range(rows) for i in range(n)]
    o=mesh("skirt",v,fs,paint(ramp,LINED if back and how is None else how)); q0=o.data.polygons[len(fs)//2]
    if np.array(q0.normal)@(np.array(q0.center)-np.array([c0[0],c0[1],q0.center[2]]))<0: o.data.flip_normals()
    def hold(o_,at_):
        for i,(t,u) in enumerate(at_):
            for b,x in round_(t,u).items():
                if x>.004: (o_.vertex_groups.get(b) or o_.vertex_groups.new(name=b)).add([i],x,"REPLACE")
        o_["loose"]=1; o_["fine"]=1.0
    hold(o,at)
    if hem:                                                                        # a border sewn on, not a stripe of paint
        q=pts_of(o); nr=normals_of(o); per=n+1; nm=max(1,round(hemw/ (long-top)*rows)); v2=[];a2=[];rs=[rows-nm+x*nm/2 for x in range(3)]
        for r_ in rs:
            j=min(rows,int(math.floor(r_))); f_=r_-j; j2=min(rows,j+1)
            for i in range(per): v2.append(lerp(q[j*per+i],q[j2*per+i],f_)+lerp(nr[j*per+i],nr[j2*per+i],f_)*.0035*k); a2.append((at[j*per+i][0],lerp(at[j*per+i][1],at[j2*per+i][1],f_)))
        h_=mesh("hem",v2,[(j*per+i,j*per+i+1,(j+1)*per+i+1,(j+1)*per+i) for j in range(2) for i in range(n)],sew(hem)); 
        if np.array(h_.data.polygons[n//2].normal)@np.array(o.data.polygons[(rows-1)*n+n//2].normal)<0: h_.data.flip_normals()
        hold(h_,a2)
        for s_ in ([] if ring_ else [0,n]):                                       # and up the open sides
            v3=[];a3=[]
            for j in range(rows+1): i2=s_+(1 if s_==0 else -1); v3+=[q[j*per+s_]+nr[j*per+s_]*.0032*k,lerp(q[j*per+s_],q[j*per+i2],.55)+nr[j*per+s_]*.0032*k]; a3+=[at[j*per+s_],at[j*per+s_]]
            e_=mesh("side",v3,[(2*j,2*j+1,2*j+3,2*j+2) for j in range(rows)],sew(hem)); 
            if np.array(e_.data.polygons[2].normal)@np.array(o.data.polygons[2*n+min(s_,n-1)].normal)<0: e_.data.flip_normals()
            hold(e_,a3)
    return o
def tasset(part,t,long,ramp="steel",w=44,out=.022,trim=None,bands=3):
    """Hip plates in bands that overlap downwards."""
    PART[0]=part
    for b_ in range(bands):
        u0=long*b_/bands*.94; u1=long*(b_+1)/bands+.02; n=6; v=[];at=[]
        for j in range(4):
            for i in range(n+1): s=2*i/n-1; x=R(t+s*w/2*(1-.10*b_)); u=lerp(u0,u1,j/3)-(.03*s*s if j==3 else 0)*(b_==bands-1)*-1.0; o_=(out+.010*(j/3)+.012*(1-s*s)+.004*b_)*k; v.append((c0[0]+(BR[0]+o_+.115*u*k)*math.sin(x),c0[1]+(BR[1]+o_+.135*u*k)*math.cos(x),pz-.012-LONG*u)); at.append((t+s*w/2,u))
        v=clear(v,at,n+1,.020+out*.6+.004*b_); o=mesh("tasset",v,[(j*(n+1)+i,j*(n+1)+i+1,(j+1)*(n+1)+i+1,(j+1)*(n+1)+i) for j in range(3) for i in range(n)],paint(ramp)); q0=o.data.polygons[8]
        if np.array(q0.normal)@(np.array(q0.center)-np.array([c0[0],c0[1],q0.center[2]]))<0: o.data.flip_normals()
        l=[3*(n+1)+i for i in range(n+1)]; r_=rope([v[i] for i in l],.0045*k,paint(trim or ramp),False,5); 
        for q_,a_,per in((o,at,1),(r_,[at[i] for i in l],5)):
            for i,(tt,u) in enumerate(a_):
                for bn,x in round_(tt,u).items():
                    if x>.004: (q_.vertex_groups.get(bn) or q_.vertex_groups.new(name=bn)).add(list(range(i*per,i*per+per)),x,"REPLACE")
            q_["loose"]=1; q_["fine"]=1.0
def mantle(part,long,ramp,wide=1.0,hem=None,torn=0.0,x0=-1.0,x1=1.0,collar=None,n=18,rows=13,how=None):
    """A cloak: it lies over the shoulders, then falls in long folds."""
    PART[0]=part; v=[];at=[]; per=n+1
    for j in range(rows+1):
        u0=j/rows
        for i in range(per):
            s=x0+(x1-x0)*i/n; u=long*u0; e=torn*math.sin(i*2.6)*u0**3; w_=math.sin(s*8.5+.6)*.6+math.sin(s*17+1)*.22; sh=min(1,u/.10); x=s*(.198+.125*u*wide)*k; y=BACK+(.030+.105*u)*k+w_*(.006+.030*u)*k-(1-sh)*.0*k-.095*k*s*s*(1-.55*min(1,u*1.6)); z=ctop+(.030-.075*s*s*(1-min(1,u*1.4)))*k-CAPE*(u+e); v.append((x,y,z)); at.append((s,u))
    o=mesh("cape",v,[(j*per+i,j*per+i+1,(j+1)*per+i+1,(j+1)*per+i) for j in range(rows) for i in range(n)],paint(ramp,LINED if how is None else how))
    if o.data.polygons[len(o.data.polygons)//2].normal.y<0: o.data.flip_normals()
    def hold(o_,at_,g=1):
        for i,(s,u) in enumerate(at_):
            c=max(0,min(1.999,s+1)); q=int(c); f=c-q; w={}
            for a_,x in((q,1-f),(q+1,f)):
                for j,y in spread(u,4): w[f"cape_{a_}_{j}"]=w.get(f"cape_{a_}_{j}",0)+x*y
            if u<.05: w={"spine_03":1.0}
            for b,x in w.items():
                if x>.004: (o_.vertex_groups.get(b) or o_.vertex_groups.new(name=b)).add(list(range(i*g,i*g+g)),x,"REPLACE")
        o_["loose"]=1; o_["fine"]=1.0
    hold(o,at); q=pts_of(o); nr=normals_of(o)
    if hem:
        v2=[];a2=[]
        for r_ in(rows-1.0,rows-.5,rows-.0): j=min(rows-1,int(r_)); f_=r_-j; v2+=[tuple(lerp(q[j*per+i],q[(j+1)*per+i],f_)+nr[j*per+i]*.004*k) for i in range(per)]; a2+=[(at[j*per+i][0],lerp(at[j*per+i][1],at[(j+1)*per+i][1],f_)) for i in range(per)]
        h_=mesh("hem",v2,[(j*per+i,j*per+i+1,(j+1)*per+i+1,(j+1)*per+i) for j in range(2) for i in range(n)],sew(hem)); 
        if h_.data.polygons[n//2].normal.y<0: h_.data.flip_normals()
        hold(h_,a2)
    r_=rope([q[i]+np.array([0,.0,.004])*k for i in range(per)],.012*k,paint(collar or ramp),False,6); hold(r_,at[:per],6); return o
def fur(part,ramp="under",n=26,r=.055,bone="spine_03"):
    """A collar of fur: tufts round the neck, longer at the back."""
    PART[0]=part
    for ring_ in range(2):
        for i in range(n): a=2*math.pi*(i+.5*ring_)/n; d=np.array([math.sin(a)*1.25,-math.cos(a),0]); q=np.array([nk.x,nk.y+.012*k,nk.z-.012*k-.020*k*ring_])+d*(.070+.030*ring_)*k; on(bone,cone(q,q+(d*(.055+.02*ring_)+np.array([0,0,-.030-.012*ring_+.02*rnd.random()]))*k,.022*k,paint(ramp),5,(0,0,.012)))
def collar(ramp,h=.055,out=.010,flare=.012,trim=None,gap=0,bone="neck_01",z0=-.030,how=None):
    """A standing collar. gap: how wide it is open in front, in degrees."""
    seg=22; v=[]; rows=5; full=gap==0; m=seg if full else seg+1
    for j in range(rows):
        u=j/(rows-1); c=np.array([nk.x,nk.y-.006*k-.022*k*u,nk.z+(z0+h*u)*k])
        for i in range(m): a=R(gap/2+(360-gap)*i/seg); d=np.array([math.sin(a),-math.cos(a),0]); rr_=(.071 if MAN else .061)+out+flare*u*u; v.append(c+d*np.array([1.0,.98,1])*rr_*k+np.array([0,0,(.012*(-math.cos(a)*-1))*k*u]))
        top_z=min(q[2] for q in HEADP if q[1]<HX[1]+.03*SC)-.010*k if HERO else 99                   # never up to the chin
        for i in range(j*m,j*m+m): f_=max(0,min(1,(nk.y+.01*k-v[i][1])/(.05*k))); v[i]=v[i] if v[i][2]<top_z else np.array([v[i][0],v[i][1],lerp(v[i][2],top_z+.002*k*j,f_)])
    f=[(j*m+i,j*m+(i+1)%m,(j+1)*m+(i+1)%m,(j+1)*m+i) for j in range(rows-1) for i in range(m if full else m-1)]; o=mesh("collar",v,f,paint(ramp,how)); q0=o.data.polygons[0]
    if np.array(q0.normal)@(np.array(q0.center)-np.array([nk.x,nk.y,q0.center[2]]))<0: o.data.flip_normals()
    w_=on(bone,o) if bone!="both" else sewn(o,("neck","spine_03","clavicle")); top_=v[(rows-1)*m:]; e_=rope(top_,.0042*k,paint(trim or ramp),full,5); on(bone,e_) if bone!="both" else sewn(e_,("neck","spine_03","clavicle")); return o
def harness_chest(ramp="steel",trim="gold",off=.026,ridge=.016,part_z=.30):
    """A breastplate and a back plate that follow the ribs, with a ridge down the middle, and bands over the belly."""
    form=lambda q,nr:(ridge*np.exp(-(q[:,0]/(.040*k))**2)*(nr[:,1]<0)*np.clip((nk.z-.04*k-q[:,2])/(.10*k),0,1)+.010*np.exp(-((np.abs(q[:,0])-.085*k)/(.050*k))**2-((q[:,2]-(nk.z-.17*k))/(.060*k))**2)*(nr[:,1]<0))*k
    a=suit(("spine_02","spine_03","clavicle"),off*k,ramp,z=(nk.z-part_z*k,nk.z-.035*k),relax=12,trim=trim,bead=.0062,shape=form,keep=lambda c:abs(c[0])<.185*k,fine_=.9)
    b=[suit(("spine_01","spine_02","pelvis"),(off-.004-.0045*i)*k,ramp,z=(nk.z-part_z*k-.055*k*(i+1)-.012*k,nk.z-part_z*k-.055*k*i+.012*k),relax=6,trim=ramp,bead=.0042,shape=lambda q,nr:form(q,nr)*.6,fine_=.9) for i in range(2)]; return a,b
