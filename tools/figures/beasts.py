"""The warg, the mire toad, the drake and the old dragon: skeletons of their own, bodies wound round the bones, poses given as the places of their joints.
blender -b --python beasts.py -- warg|toad|drake|dragon|egg      Colours as in cast.py. The rider of a warg is a goblin that sits on it (LiveFigures)."""
import sys,os,json; H=os.path.dirname(os.path.abspath(__file__)); sys.path[:0]=[H,H+"/../art"]; sys.dont_write_bytecode=True
KIND=sys.argv[sys.argv.index("--")+1]
import bpy,math,random
from mathutils import Vector as V, Matrix as M, Quaternion as Q
from mats import RAMPS
bpy.ops.wm.read_factory_settings(use_empty=True)
OUT=os.path.join(H,"../../assets/live"); RN=list(RAMPS); S=bpy.context.scene; C=S.collection; R=math.radians; FPS=30; up=bpy.context.view_layer.update
PLAIN,STEEL,SOFT,LINED,DIM=range(5); WARG=KIND=="warg"; DRAGON=KIND=="dragon"; SCALY=KIND in("drake","dragon"); FOUR=WARG or SCALY
def paint(ramp,how=PLAIN,flat=None): return((0 if ramp=="ink" else RN.index(ramp)+1)/16,(0 if flat is None else flat+1)/16,how/16)
INK=paint("ink",0,0); BONE=paint("under",PLAIN,4)
P=([],[],[],[])                                                    # points, faces, weights, colours
def put(v,f,w,c):
    n=len(P[0]); P[0].extend(tuple(q) for q in v); P[1].extend([n+i for i in q] for q in f); P[2].extend(w if isinstance(w,list) else [w]*len(v)); P[3].extend(c if isinstance(c,list) else [c]*len(f))
def loft(rings,c,n=10,caps=True):
    """rings: (centre, half width, half height, direction, weights)"""
    v=[];w=[]
    for at,rx,rz,d,b in rings:
        d=V(d).normalized(); x=V((1,0,0)) if abs(d.x)<.9 else V((0,1,0)); x=(x-d*x.dot(d)).normalized(); z=x.cross(d)*-1
        if z.z<0 and abs(d.z)<.8: z=-z
        for i in range(n): a=2*math.pi*i/n; v.append(V(at)+x*rx*math.cos(a)+z*rz*math.sin(a)); w.append(b)
    m=len(rings); f=[(j*n+i,j*n+(i+1)%n,(j+1)*n+(i+1)%n,(j+1)*n+i) for j in range(m-1) for i in range(n)]
    if caps: f+=[tuple(range(n))[::-1],tuple((m-1)*n+i for i in range(n))]
    put(v,f,w,c)
def cone(a,b,r,w,c,n=5): d=V(b)-V(a); loft([(V(a),r,r,d,w),(V(a)+d*.55,r*.62,r*.62,d,w),(V(b),r*.03,r*.03,d,w)],c,n)
def ball(at,r,w,c,n=8,sq=(1,1,1)):
    at=V(at); v=[at+V((r*sq[0]*math.sin(t)*math.cos(a),r*sq[1]*math.sin(t)*math.sin(a),r*sq[2]*math.cos(t))) for t in[math.pi*(j+.02)/6.04 for j in range(7)] for a in[2*math.pi*i/n for i in range(n)]]
    put(v,[((j+1)*n+i,(j+1)*n+(i+1)%n,j*n+(i+1)%n,j*n+i) for j in range(6) for i in range(n)],w,c)
def tube(js,bones,rs,c,n=8):
    """A limb: joints, the bone from each to the next, radii at the joints and in the middle of each bone."""
    out=[];k=0
    for i in range(len(js)-1):
        a,b=V(js[i]),V(js[i+1]); d=b-a
        for t in(0,.35,.75): out.append((a.lerp(b,t),rs[k],rs[k]*1.15,d,{bones[i]:1.0} if t or i==0 else {bones[i-1]:.5,bones[i]:.5})); k+=1
    out.append((V(js[-1]),rs[k],rs[k],d,{bones[-1]:1.0})); loft(out,c,n)
SD=(("l",1),("r",-1)); FUR=paint("cloth") if WARG else paint("skin")
# ---------- joints at rest. A bone is (from joint, to joint, parent)
if WARG:
    J=dict(hips=(0,.44,.78),waist=(0,.12,.80),chest=(0,-.24,.80),nape=(0,-.46,.96),skull=(0,-.66,1.04),snout=(0,-.92,.95),jawh=(0,-.64,.97),jawt=(0,-.86,.88),t0=(0,.50,.80),t1=(0,.70,.74),t2=(0,.88,.62),t3=(0,1.02,.56))
    for s,x in SD: J.update({"sh"+s:(x*.14,-.26,.72),"el"+s:(x*.16,-.16,.46),"wr"+s:(x*.155,-.24,.16),"pa"+s:(x*.155,-.34,.035),"hi"+s:(x*.13,.44,.72),"kn"+s:(x*.16,.28,.46),"ho"+s:(x*.15,.54,.25),"ft"+s:(x*.15,.42,.035)})
    BN=dict(hips=("hips","waist",None),waist=("waist","chest","hips"),chest=("chest","nape","waist"),neck=("nape","skull","chest"),head=("skull","snout","neck"),jaw=("jawh","jawt","head"),tail_0=("t0","t1","hips"),tail_1=("t1","t2","tail_0"),tail_2=("t2","t3","tail_1"))
    for s,_ in SD: BN.update({"arm_"+s:("sh"+s,"el"+s,"chest"),"fore_"+s:("el"+s,"wr"+s,"arm_"+s),"paw_"+s:("wr"+s,"pa"+s,"fore_"+s),"thigh_"+s:("hi"+s,"kn"+s,"hips"),"shank_"+s:("kn"+s,"ho"+s,"thigh_"+s),"foot_"+s:("ho"+s,"ft"+s,"shank_"+s)})
    loft([((0,.60,.78),.05,.06,(0,-1,0),{"hips":1}),((0,.50,.77),.15,.16,(0,-1,0),{"hips":1}),((0,.34,.76),.17,.18,(0,-1,0),{"hips":1}),((0,.14,.775),.145,.155,(0,-1,0),{"hips":.5,"waist":.5}),((0,-.04,.77),.165,.19,(0,-1,0),{"waist":1}),((0,-.22,.775),.20,.235,(0,-1,.1),{"waist":.4,"chest":.6}),((0,-.36,.85),.175,.215,(0,-1,.6),{"chest":1}),((0,-.50,.96),.135,.165,(0,-1,.7),{"chest":.4,"neck":.6}),((0,-.62,1.03),.115,.13,(0,-1,.2),{"neck":.5,"head":.5})],FUR,12)
    loft([((0,-.56,1.04),.09,.10,(0,-1,0),{"head":1}),((0,-.66,1.045),.115,.105,(0,-1,-.1),{"head":1}),((0,-.75,1.02),.085,.072,(0,-1,-.3),{"head":1}),((0,-.86,.975),.055,.045,(0,-1,-.3),{"head":1}),((0,-.945,.945),.036,.030,(0,-1,-.3),{"head":1})],FUR,10)
    ball((0,-.955,.955),.026,{"head":1},INK,6); loft([((0,-.60,.965),.075,.035,(0,-1,-.3),{"jaw":1}),((0,-.74,.925),.058,.028,(0,-1,-.3),{"jaw":1}),((0,-.885,.878),.026,.018,(0,-1,-.3),{"jaw":1})],FUR,8)
    put([(x,y,z) for x,y,z in((-.06,-.62,.99),(.06,-.62,.99),(.045,-.78,.945),(.02,-.88,.905),(-.02,-.88,.905),(-.045,-.78,.945))],[(0,1,2,3,4,5)],{"jaw":1},paint("accent"))
    for s,x in SD:
        for y,z,l in((-.90,.945,.060),(-.84,.965,.032),(-.78,.985,.030)): cone((x*(.030+(.90+y)*.25),y,z),(x*(.030+(.90+y)*.25),y-.005,z-l),.011,{"head":1},BONE,4)
        for y,z,l in((-.865,.893,.050),(-.80,.912,.026)): cone((x*(.022+(.865+y)*.25),y,z),(x*(.022+(.865+y)*.25),y-.005,z+l),.010,{"jaw":1},BONE,4)
        ball((x*.068,-.755,1.045),.022,{"head":1},paint("glow",5,3),6,(.7,1.2,.8)); put([(x*.045,-.80,1.050),(x*.085,-.77,1.062),(x*.100,-.70,1.085),(x*.05,-.72,1.095)],[(0,1,2,3)],{"head":1},FUR)
        cone((x*.070,-.60,1.10),(x*.115,-.555,1.30),.050,{"head":1},FUR,5); put([(x*.052,-.640,1.12),(x*.100,-.632,1.12),(x*.110,-.585,1.25)],[(0,1,2)],{"head":1},paint("accent",DIM))
        a=["sh","el","wr","pa"]; tube([J[q+s] for q in a],["arm_"+s,"fore_"+s,"paw_"+s],(.115,.10,.075,.058,.052,.042,.045,.055,.062,.045),FUR); a=["hi","kn","ho","ft"]; tube([J[q+s] for q in a],["thigh_"+s,"shank_"+s,"foot_"+s],(.13,.135,.10,.070,.055,.042,.040,.040,.055,.045),FUR)
        for bone,q in(("paw_","pa"),("foot_","ft")):
            y=J[q+s][1]; ball((x*.155,y-.01,.040),.062,{bone+s:1},FUR,8,(.95,1.35,.65)); [cone((x*.155+dx,y-.075,.035),(x*.155+dx,y-.125,.010),.014,{bone+s:1},BONE,4) for dx in(-.034,0,.034)]
    rr=random.Random(4)
    for i in range(13):
        t=i/12; y=.40-1.02*t; z=(.955 if y>-.05 else .985 if y>-.30 else 1.02+(-.30-y)*.42); b={"hips":1} if y>.14 else {"waist":1} if y>-.20 else {"chest":1} if y>-.46 else {"neck":1}; cone((rr.uniform(-.01,.01),y,z-.05),(rr.uniform(-.02,.02),y+.085,z+.075+.035*math.sin(t*3)),.032,b,paint("hair"),4)
    tube([J[q] for q in("t0","t1","t2","t3")],["tail_0","tail_1","tail_2"],(.055,.065,.075,.080,.078,.070,.060,.045,.026,.006),FUR,7)
    KNEE={"arm":V((0,1,.1)),"thigh":V((0,-1,.1))}
elif SCALY:
    # A drake is long and low, with its elbows out. The old one stands on her legs, with a neck and wings. Same bones, so the same movements.
    if DRAGON: J=dict(hips=(0,.50,.86),waist=(0,.12,.90),chest=(0,-.26,.92),nape=(0,-.50,1.06),mid=(0,-.70,1.36),skull=(0,-.94,1.58),snout=(0,-1.34,1.44),jawh=(0,-.96,1.50),jawt=(0,-1.28,1.36),t0=(0,.60,.84),t1=(0,1.00,.62),t2=(0,1.42,.36),t3=(0,1.84,.22))
    else: J=dict(hips=(0,.40,.44),waist=(0,.10,.45),chest=(0,-.22,.47),nape=(0,-.40,.55),mid=(0,-.52,.62),skull=(0,-.64,.68),snout=(0,-.98,.60),jawh=(0,-.64,.61),jawt=(0,-.92,.54),t0=(0,.48,.43),t1=(0,.82,.34),t2=(0,1.12,.22),t3=(0,1.40,.16))
    for s,x in SD:
        if DRAGON: J.update({"sh"+s:(x*.24,-.28,.82),"el"+s:(x*.34,-.12,.52),"wr"+s:(x*.30,-.24,.18),"pa"+s:(x*.30,-.38,.04),"hi"+s:(x*.22,.46,.78),"kn"+s:(x*.38,.26,.50),"ho"+s:(x*.32,.58,.26),"ft"+s:(x*.32,.42,.04),"wa"+s:(x*.14,-.18,1.08),"wb"+s:(x*.62,.02,1.66),"wc"+s:(x*1.02,.62,1.30)})
        else: J.update({"sh"+s:(x*.15,-.24,.41),"el"+s:(x*.31,-.16,.30),"wr"+s:(x*.27,-.27,.10),"pa"+s:(x*.27,-.37,.03),"hi"+s:(x*.14,.36,.39),"kn"+s:(x*.31,.22,.31),"ho"+s:(x*.27,.44,.14),"ft"+s:(x*.27,.32,.03)})
    BN=dict(hips=("hips","waist",None),waist=("waist","chest","hips"),chest=("chest","nape","waist"),neck=("nape","mid","chest"),neck_1=("mid","skull","neck"),head=("skull","snout","neck_1"),jaw=("jawh","jawt","head"),tail_0=("t0","t1","hips"),tail_1=("t1","t2","tail_0"),tail_2=("t2","t3","tail_1"))
    for s,_ in SD:
        BN.update({"arm_"+s:("sh"+s,"el"+s,"chest"),"fore_"+s:("el"+s,"wr"+s,"arm_"+s),"paw_"+s:("wr"+s,"pa"+s,"fore_"+s),"thigh_"+s:("hi"+s,"kn"+s,"hips"),"shank_"+s:("kn"+s,"ho"+s,"thigh_"+s),"foot_"+s:("ho"+s,"ft"+s,"shank_"+s)})
        if DRAGON: BN.update({"wing_"+s:("wa"+s,"wb"+s,"chest"),"wingtip_"+s:("wb"+s,"wc"+s,"wing_"+s)})
    g=1.0 if DRAGON else .72; h=lambda n:V(J[n]); lift=lambda q,z:tuple(V(q)+V((0,0,z))); LOW=paint("under")
    # trunk and neck in one, and a paler belly laid under it
    trunk=[(lift(J["hips"],-.02)+(),.17*g,.17*g,(0,-1,0),{"hips":1}),(tuple(h("hips").lerp(h("waist"),.45)),.225*g,.235*g,(0,-1,0),{"hips":.6,"waist":.4}),(J["waist"],.25*g,.27*g,(0,-1,0),{"waist":1}),(tuple(h("waist").lerp(h("chest"),.6)),.265*g,.30*g,(0,-1,0),{"waist":.5,"chest":.5}),(J["chest"],.24*g,.28*g,(0,-1,.2),{"chest":1}),(J["nape"],.165*g,.19*g,h("mid")-h("chest"),{"chest":.5,"neck":.5}),(J["mid"],.12*g,.135*g,h("skull")-h("nape"),{"neck":.5,"neck_1":.5}),(tuple(h("mid").lerp(h("skull"),.8)),.105*g,.115*g,h("skull")-h("mid"),{"neck_1":.7,"head":.3})]
    loft(trunk,FUR,14)
    for i in range(1,len(trunk)-1):                                                          # plates across the belly, each over the next
        a,b=V(trunk[i][0]),V(trunk[i+1][0]); d=(b-a).normalized(); dn=V((0,0,-1))-d*V((0,0,-1)).dot(d); dn.normalize()
        for u in(0,.34,.67): e=a.lerp(b,u); rx=trunk[i][1]*(1-u)+trunk[i+1][1]*u; rz=trunk[i][2]*(1-u)+trunk[i+1][2]*u; loft([(e+dn*rz*.42-d*.02,rx*.80,rz*.66,d,trunk[i][4]),(e+dn*rz*.40+d*.075*g,rx*.74,rz*.62,d,trunk[i][4])],LOW,12)
    k,n=h("skull"),h("snout"); d=(n-k); u=d.normalized(); hd={"head":1}
    loft([(k-u*.10*g,.10*g,.10*g,u,hd),(k+u*.02,.145*g,.115*g,u,hd),(k+d*.34,.120*g,.092*g,u,hd),(k+d*.62,.085*g,.060*g,u,hd),(k+d*.88,.072*g,.052*g,u,hd),(n,.040*g,.030*g,u,hd)],FUR,12)
    a,b=h("jawh"),h("jawt"); e=b-a; jw={"jaw":1}; loft([(a+V((0,.03,.01)),.115*g,.045*g,e,jw),(a+e*.5,.085*g,.038*g,e,jw),(b,.040*g,.022*g,e,jw)],LOW,10)
    loft([(a+e*.1+V((0,0,.035*g)),.07*g,.012,e,jw),(a+e*.85+V((0,0,.026*g)),.035*g,.010,e,jw)],paint("accent"),8)
    for s,x in SD:
        for i in range(6):
            t=.38+.11*i; q=k+d*t; r=(.105-.075*(t-.3))*g; cone(q+V((x*r*.80,0,-.035*g)),q+V((x*r*.80,-.01,-(.105 if i in(4,1) else .075)*g)),.013*g,hd,BONE,4)
            if i<5: q=a+e*(.30+.14*i); cone(q+V((x*r*.70,0,.025*g)),q+V((x*r*.72,0,.080*g)),.011*g,jw,BONE,4)
        ball(k+d*.30+V((x*.098*g,0,.052*g)),.026*g,hd,paint("glow",5,3),7,(.7,1.3,.8)); q=k+d*.30; put([q+V((x*.06*g,-.06*g,.075*g)),q+V((x*.125*g,-.03*g,.082*g)),q+V((x*.135*g,.07*g,.115*g)),q+V((x*.06*g,.06*g,.12*g))],[(0,1,2,3)],hd,FUR)
        cone(k+d*.95+V((x*.03*g,0,.03*g)),k+d*.99+V((x*.035*g,.01,.06*g)),.016*g,hd,INK,5)
        # horns: the old one has two pairs, a drake has a frill of spines
        if DRAGON:
            for w,z,l,y in((.085,.085,.46,.34),(.115,.0,.24,.24)): r0=k+V((x*w,.02,z)); r1=r0+V((x*.09,y*.62,l*.42)); tube([r0,r1,r1+V((x*.03,y*.75,l*.30))],["head","head"],(.050,.044,.036,.030,.020,.012,.003),BONE,7)
        else:
            for i in range(4): cone(k+V((x*.075,.02,.06-.045*i)),k+V((x*(.15+.02*i),.17,.16-.085*i)),.026,hd,paint("hair"),4)
        a_=["sh","el","wr","pa"]; m=1.0 if DRAGON else .70; tube([J[q+s] for q in a_],["arm_"+s,"fore_"+s,"paw_"+s],[r*m for r in(.15,.14,.105,.085,.080,.066,.066,.070,.075,.05)],FUR); a_=["hi","kn","ho","ft"]; tube([J[q+s] for q in a_],["thigh_"+s,"shank_"+s,"foot_"+s],[r*m for r in(.19,.20,.145,.105,.090,.066,.062,.062,.070,.05)],FUR)
        for bone,q in(("paw_","pa"),("foot_","ft")):
            c=V(J[q+s]); ball(c+V((0,.01,.012)),.085*m,{bone+s:1},FUR,8,(1.05,1.3,.60)); [cone(c+V((dx*m,-.085*m,.012)),c+V((dx*1.5*m,-.19*m,-.018)),.024*m,{bone+s:1},BONE,5) for dx in(-.055,0,.055)]
    # spines from the head to the tail
    line=[("skull","mid","neck_1",.7),("mid","nape","neck",1),("nape","chest","chest",1.05),("chest","waist","waist",1.1),("waist","hips","hips",1.0),("t0","t1","tail_0",.8),("t1","t2","tail_1",.6),("t2","t3","tail_2",.4)]
    top={"skull":.10,"mid":.12,"nape":.17,"chest":.26,"waist":.25,"hips":.15,"t0":.13,"t1":.095,"t2":.065,"t3":.03}
    for a_,b_,bone,z in line:
        for i in range(3): q=h(a_).lerp(h(b_),i/3); r=(top[a_]*(1-i/3)+top[b_]*i/3)*g; cone(q+V((0,0,r-.05*g)),q+V((0,.09*g,r+(.17 if i%2==0 else .11)*z*g)),.044*z*g,{bone:1},paint("hair"),4)
    tube([J[q] for q in("t0","t1","t2","t3")],["tail_0","tail_1","tail_2"],[r*g for r in(.155,.150,.130,.110,.095,.080,.066,.050,.032,.012)],FUR,10)
    if DRAGON:
        q=h("t3"); d=(q-h("t2")).normalized(); loft([(q-d*.06,.02,.015,d,{"tail_2":1}),(q+d*.04,.11,.02,d,{"tail_2":1}),(q+d*.26,.004,.004,d,{"tail_2":1})],paint("hair"),6)
        for s,x in SD:
            A,B,Cc=h("wa"+s),h("wb"+s),h("wc"+s); w0,w1={"wing_"+s:1},{"wingtip_"+s:1}
            tube([A,B,Cc],["wing_"+s,"wingtip_"+s],(.075,.062,.050,.044,.034,.022,.008),FUR,7); cone(B,B+V((x*.03,-.10,.13)),.028,w0,BONE,5)
            F=[B+V((x*.24,1.02,-.44)),B+V((x*-.06,1.16,-.62))]                              # two more fingers behind the leading one
            for q in F: tube([B,q],["wingtip_"+s],(.030,.024,.016,.006),FUR,5)
            root=V((x*.12,.46,.98)); pts=[A,B,Cc,F[0],F[1],root]; ws=[w0,w1,w1,w1,{"wingtip_"+s:.6,"wing_"+s:.4},{"waist":1}]
            sag=lambda p_,q_,r_:(p_+q_)/2*.86+r_*.14
            for a_,b_ in((2,3),(3,4),(4,5)):                                                # a sheet between two fingers, hanging in at the edge
                m_=sag(pts[a_],pts[b_],B); v=[pts[1],pts[a_],m_,pts[b_]] if b_!=5 else [pts[1],pts[a_],m_,pts[b_],A]; ww=[w1,ws[a_],{"wingtip_"+s:1} if b_!=5 else {"wing_"+s:1},ws[b_]]+([w0] if b_==5 else [])
                nn=(v[1]-v[0]).cross(v[3]-v[0]).normalized()*.008; m=len(v); put([q+nn for q in v]+[q-nn for q in v],[tuple(range(m)),tuple(range(2*m-1,m-1,-1))]+[(i,(i+1)%m,m+(i+1)%m,m+i) for i in range(m)],ww+ww,paint("cloth"))
    KNEE={"arm":V((.5,1,.15)),"thigh":V((.6,-1,.1))}
elif KIND=="egg":
    J=dict(low=(0,0,.05),top=(0,0,.80)); BN=dict(shell=("low","top",None)); b={"shell":1}; r=[(.02,.16),(.10,.27),(.22,.335),(.36,.345),(.50,.305),(.63,.225),(.74,.125),(.80,.03)]
    loft([((0,0,z),q,q,(0,0,1),b) for z,q in r],FUR,14); rr=random.Random(5)
    for i in range(16):                                                                     # plates on the shell, like the parent
        a=rr.uniform(0,6.28); k=rr.randrange(1,6); z=(r[k][0]+r[k+1][0])/2; q=(r[k][1]+r[k+1][1])/2; ball((q*.93*math.cos(a),q*.93*math.sin(a),z),rr.uniform(.05,.09),b,paint("accent" if i%3==0 else "hair"),7,(1,1,.8))
    for i in range(9): a=2*math.pi*i/9; cone((.36*math.cos(a),.36*math.sin(a),0),(.52*math.cos(a+.5),.52*math.sin(a+.5),.17),.055,b,paint("cloth"),5)      # what it lies in
    KNEE={}
else:
    J=dict(body=(0,.10,.22),mouth=(0,-.36,.24),jawh=(0,-.02,.17),jawt=(0,-.36,.15))
    for s,x in SD: J.update({"sh"+s:(x*.24,-.20,.17),"el"+s:(x*.35,-.16,.12),"wr"+s:(x*.31,-.31,.025),"hi"+s:(x*.24,.26,.18),"kn"+s:(x*.40,.06,.21),"ho"+s:(x*.38,.30,.05),"ft"+s:(x*.42,.10,.02)})
    BN=dict(body=("body","mouth",None),jaw=("jawh","jawt","body"))
    for s,_ in SD: BN.update({"arm_"+s:("sh"+s,"el"+s,"body"),"fore_"+s:("el"+s,"wr"+s,"arm_"+s),"thigh_"+s:("hi"+s,"kn"+s,"body"),"shank_"+s:("kn"+s,"ho"+s,"thigh_"+s),"foot_"+s:("ho"+s,"ft"+s,"shank_"+s)})
    b={"body":1}; loft([((0,.42,.17),.07,.06,(0,-1,0),b),((0,.34,.22),.24,.17,(0,-1,.2),b),((0,.18,.29),.335,.235,(0,-1,.1),b),((0,.0,.32),.345,.235,(0,-1,0),b),((0,-.16,.31),.31,.185,(0,-1,-.1),b),((0,-.29,.265),.235,.110,(0,-1,-.3),b),((0,-.385,.225),.12,.045,(0,-1,-.4),b)],FUR,14)
    j={"jaw":1}; loft([((0,.26,.13),.20,.08,(0,-1,0),b),((0,.06,.12),.31,.10,(0,-1,0),{"body":.6,"jaw":.4}),((0,-.14,.135),.30,.085,(0,-1,0),j),((0,-.28,.155),.23,.060,(0,-1,.1),j),((0,-.375,.18),.11,.028,(0,-1,.1),j)],paint("under"),14)
    put([(.28*math.sin(a),-.05-.31*math.cos(a),.196) for a in[R(-80+20*i) for i in range(9)]],[tuple(range(9))],j,paint("accent")); loft([((0,-.02,.20),.07,.02,(0,-1,0),j),((0,-.20,.215),.08,.025,(0,-1,0),j),((0,-.32,.215),.05,.02,(0,-1,0),j)],paint("accent",PLAIN,3),8)
    rr=random.Random(9)
    for i in range(17): a=rr.uniform(0,6.28); t=rr.uniform(.1,.85); x,y=.30*t*math.cos(a),.12+.27*t*math.sin(a); z=.32+.225*math.sqrt(max(0,1-(x/.345)**2-((y-.04)/.44)**2)); ball((x,y,z-.004),rr.uniform(.020,.042),b,paint("accent"),6)
    for s,x in SD:
        ball((x*.155,-.19,.475),.082,b,FUR,9); ball((x*.172,-.222,.488),.060,b,paint("glow",5,3),8); ball((x*.182,-.268,.488),.024,b,paint("ink",5,0),6,(1.7,.7,.6))
        tube([J[q+s] for q in("sh","el","wr")],["arm_"+s,"fore_"+s],(.085,.080,.062,.055,.048,.040,.040),FUR); tube([J[q+s] for q in("hi","kn","ho","ft")],["thigh_"+s,"shank_"+s,"foot_"+s],(.12,.13,.10,.075,.065,.050,.045,.045,.040,.030),FUR)
        for bone,q in(("fore_","wr"),("foot_","ft")):
            c=V(J[q+s]); [cone(c+V((0,.02,.012)),c+V((dx+x*.01,-.105,.0)),.022,{bone+s:1},FUR,4) for dx in(-.055,0,.055)]
    KNEE={"arm":V((1,.4,.3)),"thigh":V((.6,-1,.5))}
# ---------- skeleton
ad=bpy.data.armatures.new(KIND); arm=bpy.data.objects.new(KIND,ad); C.objects.link(arm); bpy.context.view_layer.objects.active=arm; bpy.ops.object.mode_set(mode="EDIT")
for n,(a,b,q) in BN.items(): e=ad.edit_bones.new(n); e.head=J[a]; e.tail=J[b]; e.parent=ad.edit_bones[q] if q else None
bpy.ops.object.mode_set(mode="OBJECT"); PB=arm.pose.bones; REST={b.name:b.matrix_local.copy() for b in ad.bones}
for b in PB: b.rotation_mode="QUATERNION"
RP={k:V(v) for k,v in J.items()}; LEN=lambda a,b:(RP[a]-RP[b]).length
def two(a,la,lb,t,pole):
    d=t-a; L=min(max(d.length,.02),(la+lb)*.999); u=d.normalized(); x=(la*la-lb*lb+L*L)/(2*L); h=math.sqrt(max(la*la-x*x,0)); q=pole-u*pole.dot(u); return a+u*x+q.normalized()*h,a+u*L
def legs(j,feet,toes=None):
    """feet: name of the last joint -> where it stands"""
    for s,sx in SD:
        for a,b,c,e,kn in((("sh","el","wr","pa","arm"),("hi","kn","ho","ft","thigh")) if FOUR else (("sh","el","wr",None,"arm"),("hi","kn","ho","ft","thigh"))):
            last=(e or c)+s; at=V(feet.get(last,RP[last])); tilt=(toes or {}).get(last,0); off=(RP[c+s]-RP[last]) if e else V((0,0,0)); off.rotate(Q((1,0,0),R(tilt))); ank=at+off; po=KNEE[kn].copy(); po.x*=sx
            j[b+s],j[c+s]=two(j[a+s],LEN(a+s,b+s),LEN(b+s,c+s),ank,po)
            if e: j[last]=j[c+s]-off
def show(j):
    for n,(a,b,_) in BN.items():
        r=REST[n]; q=(RP[b]-RP[a]).rotation_difference(j[b]-j[a]); m=(q.to_matrix()@r.to_3x3()).to_4x4(); m.translation=j[a]; PB[n].matrix=m; up()
def turned(names,j,at,axis,deg):
    q=Q(axis,R(deg))
    for n in names: v=j[n]-at; v.rotate(q); j[n]=at+v
FR=["chest","nape","skull","snout","jawh","jawt","shl","shr"]; HE=["skull","snout","jawh","jawt"]; RE=["hips","t0","t1","t2","t3","hil","hir"]; ALL=list(RP)
if SCALY: FR.append("mid"); HE.append("mid")
if DRAGON: FR+=[q+s for q in("wa","wb","wc") for s,_ in SD]
def warg(st,i,n):
    j={k:v.copy() for k,v in RP.items()}; t=2*math.pi*i/n; c,s=math.cos(t),math.sin(t); X=V((1,0,0)); feet={};toes={};rot=0;shift=(0,0)
    move=lambda ns,d:[j.__setitem__(q,j[q]+V(d)) for q in ns]
    jaw=lambda a:turned(["jawt"],j,j["jawh"],X,a)
    head=lambda a:turned(["snout","jawh","jawt"],j,j["skull"],X,a)
    neck=lambda a:turned(HE,j,j["nape"],X,a)
    if st in("idle","ready"):
        low=.05 if st=="ready" else 0; move(FR+["waist"],(0,0,-low+.008*s)); move(RE,(0,0,-low*.6+.005*s)); neck(10 if low else 2*s); head(-6 if low else 0); jaw(14+4*s if low else 5+3*s); turned(["t1","t2","t3"],j,j["t0"],V((0,0,1)),14*s); turned(["t2","t3"],j,j["t1"],V((0,0,1)),14*math.sin(t-.8))
    elif st in("walk","limp_walk","panicked"):
        g=dict(walk=.26,limp_walk=.13,panicked=.34)[st]; b=dict(walk=.05,limp_walk=.02,panicked=.09)[st]; run=st=="panicked"
        for q,ph in(("pal",0),("ftr",.25 if not run else .1),("par",math.pi if not run else .5),("ftl",math.pi+.25 if not run else math.pi)):
            a=t+(ph if not run else {"pal":0,"par":.5,"ftl":math.pi,"ftr":math.pi+.5}[q]); lift=max(0,math.sin(a)); feet[q]=RP[q]+V((0,-g*math.cos(a),lift*(.13 if st!="limp_walk" else .06))); toes[q]=lift*50
        a=5*math.sin(2*t if not run else t); move(FR,(0,0,b*math.sin((2 if not run else 1)*t)-(.05 if st=="limp_walk" else 0))); move(RE,(0,0,b*math.sin((2 if not run else 1)*t+2.2)-.01)); neck(a+(16 if st=="limp_walk" else 4)); head(-a*.7); jaw(10+(8 if run else 0)); turned(["t1","t2","t3"],j,j["t0"],V((0,0,1)),9*s); turned(["t2","t3"],j,j["t1"],X,-14 if not run else -26)
    elif st=="attack":
        q=(.25,-.7,-1,.55,1,.95,.5,.15)[i]; f=max(q,0); w=max(-q,0); move(ALL,(0,-.20*f+.10*w,0)); move(FR,(0,0,-.13*w+.07*f)); move(RE,(0,0,.02*w-.06*f)); neck(-8*w+16*f); head(-16*(i in(2,3))+6*f); jaw((6,22,34,44,8,6,10,8)[i])
        for x in("pal","par"): feet[x]=RP[x]+V((0,-.34*f+.04*w,.10*(i==3)))
        for x in("ftl","ftr"): feet[x]=RP[x]+V((0,-.05*f,0))
        turned(["t1","t2","t3"],j,j["t0"],X,18*f-10*w)
    elif st=="hit": q=(1,.8,.3)[i]; move(ALL,(0,.08*q,0)); move(FR,(0,0,.05*q)); neck(-24*q); head(-18*q); jaw(30*q); [feet.__setitem__(x,RP[x]+V((0,.03*q,.06*q if x=="pal" else 0))) for x in("pal","par","ftl","ftr")]
    elif st=="death":
        u=min(1,i/8); e=u*u*(3-2*u); move(FR+RE+["waist"],(0,0,-(.50 if WARG else .56 if DRAGON else .28)*e)); neck((10 if WARG else 52 if DRAGON else 24)*e); head((22 if WARG else -34 if DRAGON else -14)*e); jaw(20*e)
        for s_,sx in SD: feet["pa"+s_]=RP["pa"+s_]+V((sx*.10*e,-.30*e,.02*e)); feet["ft"+s_]=RP["ft"+s_]+V((sx*.12*e,.02*e,.02*e)); toes["ft"+s_]=40*e
        if not SCALY: turned(ALL,j,V((0,0,.2)),V((0,1,0)),38*e); move(ALL,(0,0,-.03*e)); feet={k:v for k,v in feet.items()}
    if DRAGON:
        # wings: half open and breathing, spread for a blow, down when she falls
        a={"idle":4*s,"ready":10+5*s,"walk":7*math.sin(2*t),"limp_walk":-12+4*s,"panicked":26*s,"attack":(-6,-14,-20,22,34,26,12,3)[i%8],"hit":(18,14,6)[i%3],"death":-58*min(1,i/8)}[st]
        for s_,x in SD:
            q=V((0,1,0)); turned(["wb"+s_,"wc"+s_],j,j["wa"+s_],q,-x*a); turned(["wc"+s_],j,j["wb"+s_],q,-x*a*.5)
    legs(j,feet,toes); return j
def egg(st,i,n):
    j={k:v.copy() for k,v in RP.items()}; t=2*math.pi*i/n; w={"idle":2*math.sin(t),"ready":2*math.sin(t),"hit":(12,-8,3)[i%3],"attack":3*math.sin(t*2)}.get(st,3*math.sin(t)); q=Q((0,1,0),R(w)); v=j["top"]-j["low"]; v.rotate(q); j["top"]=j["low"]+v
    if st=="death": e=min(1,i/5); v=j["top"]-j["low"]; v.rotate(Q((1,0,0),R(78*e))); j["top"]=j["low"]+v
    return j
def toad(st,i,n):
    j={k:v.copy() for k,v in RP.items()}; t=2*math.pi*i/n; c,s=math.cos(t),math.sin(t); X=V((1,0,0)); feet={};toes={}; bod=["body","mouth","jawh","jawt","shl","shr","hil","hir"]
    move=lambda ns,d:[j.__setitem__(q,j[q]+V(d)) for q in ns]; jaw=lambda a:turned(["jawt"],j,j["jawh"],X,a); pitch=lambda a:turned(bod,j,V((0,.15,.15)),X,a); L=("wrl","wrr","ftl","ftr")
    if st in("idle","ready"): move(bod,(0,0,.012*s)); jaw(3+4*s)
    elif st in("walk","limp_walk","panicked"):
        h=dict(walk=.20,limp_walk=.07,panicked=.30)[st]; a=max(0,math.sin(t)); push=max(0,-math.cos(t))*(t<math.pi*.6); move(bod,(0,0,h*a-.05*max(0,-math.sin(t)))); pitch(-16*c*(a>0)+(-4))
        for x in L: hind=x[0]=="f"; feet[x]=RP[x]+V((0,(.22*max(0,math.sin(t+.5)) if hind else -.13*a),h*a*(.75 if hind else .95))); toes[x]=60*a if hind else 0
    elif st=="attack": q=(.1,-.6,-1,.6,1,.9,.4,.1)[i]; f=max(q,0); w=max(-q,0); move(bod,(0,-.20*f+.06*w,.07*f-.04*w)); pitch(-12*f+6*w); jaw((4,10,16,48,40,26,10,4)[i]); [feet.__setitem__(x,RP[x]+V((0,-.12*f,0))) for x in("wrl","wrr")]
    elif st=="hit": q=(1,.8,.3)[i]; move(bod,(0,.06*q,-.05*q)); pitch(-9*q); jaw(26*q)
    elif st=="death": u=min(1,i/8); e=u*u*(3-2*u); move(bod,(0,0,-.10*e)); jaw(14*e); pitch(4*e); [feet.__setitem__(x,RP[x]+V((.14*e*(1 if x[-1]=="l" else -1),(-.10 if x[0]=="w" else .16)*e,0))) for x in L]
    legs(j,feet,toes); return j
# ---------- mesh
d=bpy.data.meshes.new("body_"+KIND); d.from_pydata(P[0],[],P[1]); o=bpy.data.objects.new("body_"+KIND,d); C.objects.link(o); d.polygons.foreach_set("use_smooth",[True]*len(P[1]))
import bmesh
at=d.color_attributes.new("Col","FLOAT_COLOR","CORNER"); d.color_attributes.active_color=at; col=[]
for f,c in zip(d.polygons,P[3]): col+=[*c,1.0]*len(f.vertices)
at.data.foreach_set("color",col); bm=bmesh.new(); bm.from_mesh(d); bmesh.ops.recalc_face_normals(bm,faces=bm.faces); bm.to_mesh(d); d.update()
for i,w in enumerate(P[2]):
    for b,x in w.items(): (o.vertex_groups.get(b) or o.vertex_groups.new(name=b)).add([i],float(x),"REPLACE")
o.data.materials.append(bpy.data.materials.new("figure")); o.parent=arm; a=o.modifiers.new("arm","ARMATURE"); a.object=arm
# ---------- movements, timed as everybody's
TB=json.load(open(H+"/../../data/sprite_frames.json"))["states"]; f0=1; spans={}; prev={}; arm.animation_data_create(); arm.animation_data.action=bpy.data.actions.new("all")
for st in("idle","ready","walk","limp_walk","panicked","attack","hit","death"):
    r=TB[st]; n=len(r["drawings"]); ks=list(range(n))+([0] if r.get("loop") else [])
    for q,i in enumerate(ks):
        show((warg if FOUR else egg if KIND=="egg" else toad)(st,i,n)); f=f0+q*FPS/r["fps"]
        for b in PB:
            if b.name in prev and b.rotation_quaternion.dot(prev[b.name])<0: b.rotation_quaternion.negate()
            prev[b.name]=b.rotation_quaternion.copy(); b.keyframe_insert("rotation_quaternion",frame=f); b.keyframe_insert("location",frame=f)
    spans[st]=[(f0-1)/FPS,(len(ks)-1)/r["fps"],bool(r.get("loop"))]; f0=math.ceil(f)+4
for a,b in(("weapon_swing","attack"),("chop","attack"),("shoot","attack"),("cast","attack"),("block","hit")): spans[a]=spans[b]
S.frame_start=1; S.frame_end=f0; S.render.fps=FPS
bpy.ops.export_scene.gltf(filepath=f"{OUT}/{KIND}.glb",export_format="GLB",export_yup=True,export_apply=False,export_animations=True,export_animation_mode="ACTIVE_ACTIONS",export_force_sampling=True,export_vertex_color="ACTIVE",export_all_vertex_colors=False,export_materials="EXPORT",export_skins=True,export_def_bones=False,export_optimize_animation_size=True)
json.dump({"spans":spans,"tall":{"warg":1.3,"toad":.57,"drake":.85,"egg":.8,"dragon":1.85}[KIND],"parts":["body_"+KIND]},open(f"{OUT}/{KIND}.json","w")); print("DONE",KIND,len(P[0]),f0)
