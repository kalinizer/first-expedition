"""The warg, the mire toad, the drake, the old dragon and what lives in the snow: skeletons of their own, bodies wound round the bones, poses given as the places of their joints.
blender -b --python beasts.py -- warg|toad|drake|dragon|egg|wolf|stag|hart|tusker|moth|worm|statue|castellan      Colours as in cast.py. The rider of a warg is a goblin that sits on it (LiveFigures)."""
import sys,os,json; H=os.path.dirname(os.path.abspath(__file__)); sys.path[:0]=[H,H+"/../art"]; sys.dont_write_bytecode=True
KIND=sys.argv[sys.argv.index("--")+1]
import bpy,math,random
from mathutils import Vector as V, Matrix as M, Quaternion as Q
from mats import RAMPS
bpy.ops.wm.read_factory_settings(use_empty=True)
OUT=os.path.join(H,"../../assets/figures"); RN=list(RAMPS); S=bpy.context.scene; C=S.collection; R=math.radians; FPS=30; up=bpy.context.view_layer.update
PLAIN,STEEL,SOFT,LINED,DIM=range(5); WOLF=KIND=="wolf"; WARG=KIND=="warg" or WOLF; DRAGON=KIND=="dragon"; SCALY=KIND in("drake","dragon"); HART=KIND=="hart"; DEER=KIND=="stag" or HART; TUSK=KIND=="tusker"; MAN=KIND in("statue","castellan"); LORD=KIND=="castellan"; FOUR=WARG or SCALY or DEER or TUSK
def paint(ramp,how=PLAIN,flat=None): return((0 if ramp=="ink" else RN.index(ramp)+1)/16,(0 if flat is None else flat+1)/16,how/16)
INK=paint("ink",0,0); BONE=paint("under",PLAIN,4)
P=([],[],[],[])                                                    # points, faces, weights, colours
FLESH=[]; FLESHY=[True]; CLAY=lambda c:c==FUR or KIND in("stag","hart","tusker") and FLESHY[0]=="jaw" or KIND=="toad" and c==paint("under")
def put(v,f,w,c):
    FLESH.extend([bool(FLESHY[0]) and len(v)>12 and not(WARG and (w=={"jaw":1} or isinstance(w,list) and w[0]=={"jaw":1})) and CLAY(q) for q in (c if isinstance(c,list) else [c]*len(f))]); n=len(P[0]); P[0].extend(tuple(q) for q in v); P[1].extend([n+i for i in q] for q in f); P[2].extend(w if isinstance(w,list) else [w]*len(v)); P[3].extend(c if isinstance(c,list) else [c]*len(f))
def loft(rings,c,n=10,caps=True):
    """rings: (centre, half width, half height, direction, weights)"""
    n=n if n<9 else max(n,16); v=[];w=[]
    for at,rx,rz,d,b in rings:
        d=V(d).normalized(); x=V((1,0,0)) if abs(d.x)<.9 else V((0,1,0)); x=(x-d*x.dot(d)).normalized(); z=x.cross(d)*-1
        if z.z<0 and abs(d.z)<.8: z=-z
        for i in range(n): a=2*math.pi*i/n; v.append(V(at)+x*rx*math.cos(a)+z*rz*math.sin(a)); w.append(b)
    m=len(rings); f=[(j*n+i,j*n+(i+1)%n,(j+1)*n+(i+1)%n,(j+1)*n+i) for j in range(m-1) for i in range(n)]
    if caps: f+=[tuple(range(n))[::-1],tuple((m-1)*n+i for i in range(n))]
    put(v,f,w,c)
def cone(a,b,r,w,c,n=5):
    """A tooth, a claw, a spine: round, and thinning late."""
    was=FLESHY[0]; FLESHY[0]=False; d=V(b)-V(a); loft([(V(a),r,r,d,w),(V(a)+d*.30,r*.86,r*.86,d,w),(V(a)+d*.65,r*.52,r*.52,d,w),(V(b),r*.03,r*.03,d,w)],c,max(n,6)); FLESHY[0]=was
LEAVES=[]                                                          # locks of fur set by hand: (from, to, how wide, bones, colour)
def leaf(a,b,r,w,c,n=5): LEAVES.append((V(a),V(b),r,w,c))
def ball(at,r,w,c,n=8,sq=(1,1,1)):
    if c==paint("glow",5,3) and not KIND in("worm","moth") and not MAN:                    # an eye: a dark rim, a colour that glows, a slit
        at=V(at); x=(1 if at.x>0 else -1); f=V((x*.72,-.66,.10)).normalized() if KIND!="toad" else V((x*.45,-.88,.05)).normalized(); FLESHY[0],was=False,FLESHY[0]; c=paint("glow",5,2); at=at+f*r*(.35 if KIND=='drake' else 0); ball0(at-f*r*.30,r*(1.22 if KIND!='toad' else 1.06),w,INK,12,sq); ball0(at,r,w,c,14,sq); q=at+f*r*.62
        wide=V((0,0,1)) if KIND!="toad" else f.cross(V((0,0,1))).normalized(); up__=f.cross(wide).normalized(); pts=[q+(wide*math.cos(t)*r*.72+up__*math.sin(t)*r*(.24 if KIND!="toad" else .30)) for t in[2*math.pi*i/12 for i in range(12)]]; put([p_+f*r*.36*(1-((p_-q).length/(r*1.0))**2*.55) for p_ in pts]+[q+f*r*.46],[(i,(i+1)%12,12) for i in range(12)],w,INK); FLESHY[0]=was; return
    ball0(at,r,w,c,n,sq)
def ball0(at,r,w,c,n=8,sq=(1,1,1)):
    n=max(n,12) if r>.03 else n; at=V(at); v=[at+V((r*sq[0]*math.sin(t)*math.cos(a),r*sq[1]*math.sin(t)*math.sin(a),r*sq[2]*math.cos(t))) for t in[math.pi*(j+.02)/6.04 for j in range(7)] for a in[2*math.pi*i/n for i in range(n)]]
    put(v,[((j+1)*n+i,(j+1)*n+(i+1)%n,j*n+(i+1)%n,j*n+i) for j in range(6) for i in range(n)],w,c)
def tube(js,bones,rs,c,n=8):
    """A limb: joints, the bone from each to the next, radii at the joints and in the middle of each bone."""
    out=[];k=0
    for i in range(len(js)-1):
        a,b=V(js[i]),V(js[i+1]); d=b-a
        for t in(0,.35,.75): out.append((a.lerp(b,t),rs[k],rs[k]*1.15,d,{bones[i]:1.0} if t or i==0 else {bones[i-1]:.5,bones[i]:.5})); k+=1
    out.append((V(js[-1]),rs[k],rs[k],d,{bones[-1]:1.0})); loft(out,c,n)
SD=(("l",1),("r",-1)); FUR=paint("cloth",SOFT) if WARG else paint("skin",DIM if SCALY else SOFT)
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
    if WOLF:
        for ring,(y,z,rx,rz,b,l) in enumerate(((-.30,.86,.19,.20,{"chest":1},.20),(-.42,.93,.165,.185,{"chest":.6,"neck":.4},.21),(-.53,1.00,.135,.155,{"neck":1},.17))):      # a ruff, three rows of it
            for i in range(11): a=2*math.pi*(i+.5*(ring%2))/11; q=V((rx*math.cos(a),y,z+rz*math.sin(a))); leaf(q,q+V((math.cos(a)*l*.55,l*.95,math.sin(a)*l*.45-.02)),.066,b,paint("under"),5)
        for i,(y,l) in enumerate(((.42,.12),(.26,.17),(.10,.14),(-.06,.21),(-.20,.24))): q=V(((-1)**i*.035,y,.93+(.03 if y<0 else 0))); cone(q-V((0,0,.05)),q+V(((-1)**i*.05,.09,l)),.040,{"hips":1} if y>.14 else {"waist":1} if y>-.15 else {"chest":1},paint("glow",PLAIN,3),5)      # ice it has never shaken off
        for i in range(7): t_=i/6; q=h_=V(J["t0"]).lerp(V(J["t3"]),t_); leaf(q,q+V((0,.14,-.12)),.075*(1-.5*t_),{"tail_%d"%min(2,int(t_*3)):1},paint("under"),5)
    KNEE={"arm":V((0,1,.1)),"thigh":V((0,-1,.1))}
elif DEER or TUSK:
    if DEER: J=dict(hips=(0,.46,1.06),waist=(0,.12,1.04),chest=(0,-.28,1.06),nape=(0,-.50,1.26),skull=(0,-.74,1.66),snout=(0,-1.02,1.54),jawh=(0,-.74,1.58),jawt=(0,-.96,1.48),t0=(0,.60,1.08),t1=(0,.68,1.00),t2=(0,.74,.90),t3=(0,.78,.82))
    else: J=dict(hips=(0,.46,.66),waist=(0,.12,.72),chest=(0,-.26,.74),nape=(0,-.52,.80),skull=(0,-.70,.80),snout=(0,-1.04,.64),jawh=(0,-.70,.68),jawt=(0,-.96,.54),t0=(0,.72,.66),t1=(0,.80,.58),t2=(0,.84,.50),t3=(0,.86,.44))
    for s,x in SD:
        if DEER: J.update({"sh"+s:(x*.15,-.30,.96),"el"+s:(x*.16,-.20,.66),"wr"+s:(x*.15,-.28,.31),"pa"+s:(x*.15,-.31,.04),"hi"+s:(x*.14,.46,.98),"kn"+s:(x*.17,.30,.70),"ho"+s:(x*.15,.58,.38),"ft"+s:(x*.15,.50,.04)})
        else: J.update({"sh"+s:(x*.28,-.32,.58),"el"+s:(x*.33,-.20,.36),"wr"+s:(x*.31,-.30,.14),"pa"+s:(x*.31,-.38,.04),"hi"+s:(x*.26,.42,.54),"kn"+s:(x*.34,.26,.34),"ho"+s:(x*.30,.50,.16),"ft"+s:(x*.30,.42,.04)})
    BN=dict(hips=("hips","waist",None),waist=("waist","chest","hips"),chest=("chest","nape","waist"),neck=("nape","skull","chest"),head=("skull","snout","neck"),jaw=("jawh","jawt","head"),tail_0=("t0","t1","hips"),tail_1=("t1","t2","tail_0"),tail_2=("t2","t3","tail_1"))
    for s,_ in SD: BN.update({"arm_"+s:("sh"+s,"el"+s,"chest"),"fore_"+s:("el"+s,"wr"+s,"arm_"+s),"paw_"+s:("wr"+s,"pa"+s,"fore_"+s),"thigh_"+s:("hi"+s,"kn"+s,"hips"),"shank_"+s:("kn"+s,"ho"+s,"thigh_"+s),"foot_"+s:("ho"+s,"ft"+s,"shank_"+s)})
    hd={"head":1}; SNOW=paint("under"); ICE=paint("glow",PLAIN,3); rr=random.Random(7)
    if DEER:
        m=1.12 if HART else 1.0
        loft([((0,.62,1.05),.06,.07,(0,-1,0),{"hips":1}),((0,.52,1.045),.155*m,.175*m,(0,-1,0),{"hips":1}),((0,.34,1.03),.185*m,.20*m,(0,-1,0),{"hips":1}),((0,.10,1.01),.165*m,.19*m,(0,-1,0),{"hips":.5,"waist":.5}),((0,-.10,1.0),.18*m,.225*m,(0,-1,0),{"waist":1}),((0,-.30,1.02),.195*m,.265*m,(0,-1,.2),{"waist":.4,"chest":.6}),((0,-.45,1.15),.155*m,.215*m,(0,-1,.8),{"chest":1}),((0,-.56,1.33),.115*m,.15*m,(0,-.6,1),{"chest":.4,"neck":.6}),((0,-.65,1.50),.092,.118,(0,-.5,1),{"neck":1}),((0,-.73,1.63),.085,.10,(0,-1,.6),{"neck":.5,"head":.5})],FUR,12)
        loft([((0,-.66,1.685),.070,.075,(0,-1,-.3),hd),((0,-.76,1.68),.088,.085,(0,-1,-.4),hd),((0,-.87,1.63),.062,.060,(0,-1,-.4),hd),((0,-.98,1.572),.046,.044,(0,-1,-.4),hd),((0,-1.05,1.54),.036,.032,(0,-1,-.4),hd)],FUR,10)
        ball((0,-1.055,1.545),.034,hd,INK,6); loft([((0,-.74,1.595),.055,.03,(0,-1,-.4),{"jaw":1}),((0,-.86,1.545),.042,.024,(0,-1,-.4),{"jaw":1}),((0,-.985,1.495),.026,.016,(0,-1,-.4),{"jaw":1})],SNOW,8)
        for ring in range(6 if HART else 5):                                                    # a mane that hangs down the throat
            z=1.54-.085*ring; y=-.69+.05*ring; k=1.25 if HART else 1
            for i in range(13): a=math.pi*(1.02+.96*i/12); q=V((.105*math.cos(a)*m,y+.02+.10*math.sin(a),z)); leaf(q,q+V((math.cos(a)*.05,-.05+.05*abs(math.cos(a)),-.25*k)),.060,{"neck":.7,"chest":.3} if ring<2 else {"chest":1},SNOW,5)
        for i in range(9): y=.50-.10*i; q=V(((-1)**i*.05,y,1.19*(1.02 if HART else 1)+(.02 if y<0 else 0))); ball(q,rr.uniform(.07,.11),{"hips":1} if y>.14 else {"waist":1} if y>-.15 else {"chest":1},SNOW,7,(1.3,1.2,.55))       # snow lying on it
        A=1.42 if HART else 1.0
        for s,x in SD:
            o=V((x*.045,-.71,1.745)); at=lambda dx,dy,dz:o+V((x*dx*A,dy*A,dz*A)); beam=[at(0,0,0),at(.22,.10,.22),at(.44,.02,.52),at(.40,-.20,.80)]
            r_=(.036,.034,.030,.028,.027,.024,.022,.019,.014,.004); tube(beam,["head"]*3,[q*(1.25 if HART else 1) for q in r_],BONE,7)
            for a,b in(((.04,.02,.05),(.10,-.24,.16)),((.22,.10,.22),(.34,-.12,.36)),((.33,.07,.36),(.60,.10,.50)),((.44,.02,.52),(.66,-.06,.72)),((.43,-.06,.62),(.30,-.02,.86)))+((((.12,.05,.13),(.02,.14,.42)),((.42,-.12,.70),(.62,-.26,.90))) if HART else ()): cone(at(*a),at(*b),.022*(1.3 if HART else 1),hd,BONE,5)
            if HART:
                for a,l in(((.30,.08,.30),.16),((.42,.03,.48),.22),((.44,-.05,.62),.13),((.18,.08,.18),.12)): q=at(*a); cone(q+V((0,0,.01)),q-V((0,0,l)),.026,hd,ICE,5)
            ball((x*.070,-.80,1.690),.021,hd,paint("glow",5,3),6,(.7,1.2,.9)); cone((x*.075,-.66,1.72),(x*.24,-.58,1.74),.046,hd,FUR,5)
            a=["sh","el","wr","pa"]; tube([J[q+s] for q in a],["arm_"+s,"fore_"+s,"paw_"+s],[q*m for q in(.115,.095,.066,.050,.044,.036,.036,.034,.036,.042)],FUR); a=["hi","kn","ho","ft"]; tube([J[q+s] for q in a],["thigh_"+s,"shank_"+s,"foot_"+s],[q*m for q in(.14,.145,.10,.066,.050,.040,.040,.036,.036,.042)],FUR)
            for bone,q in(("paw_","pa"),("foot_","ft")): c=V(J[q+s]); loft([(c+V((0,.015,.055)),.043*m,.05*m,(0,-.3,-1),{bone+s:1}),(c+V((0,-.02,-.035)),.055*m,.075*m,(0,-.3,-1),{bone+s:1})],INK,8)
        tube([J[q] for q in("t0","t1","t2","t3")],["tail_0","tail_1","tail_2"],(.05,.055,.06,.06,.055,.05,.04,.03,.02,.005),SNOW,7)
    else:
        loft([((0,.76,.66),.10,.12,(0,-1,0),{"hips":1}),((0,.62,.68),.30,.29,(0,-1,0),{"hips":1}),((0,.40,.72),.41,.37,(0,-1,0),{"hips":1}),((0,.12,.76),.47,.43,(0,-1,0),{"hips":.4,"waist":.6}),((0,-.14,.80),.46,.42,(0,-1,0),{"waist":.6,"chest":.4}),((0,-.36,.82),.38,.35,(0,-1,0),{"chest":1}),((0,-.54,.82),.28,.26,(0,-1,-.1),{"chest":.4,"neck":.6}),((0,-.68,.80),.225,.21,(0,-1,-.2),{"neck":.4,"head":.6})],FUR,14)
        loft([((0,-.64,.82),.19,.18,(0,-1,-.2),hd),((0,-.78,.79),.20,.17,(0,-1,-.4),hd),((0,-.92,.72),.17,.13,(0,-1,-.5),hd),((0,-1.05,.64),.13,.085,(0,-1,-.5),hd),((0,-1.10,.61),.07,.045,(0,-1,-.5),hd)],FUR,12)
        ball((0,-1.095,.665),.05,hd,INK,7,(1.5,.8,.7)); loft([((0,-.70,.665),.14,.06,(0,-1,-.4),{"jaw":1}),((0,-.84,.60),.12,.05,(0,-1,-.4),{"jaw":1}),((0,-.98,.545),.07,.03,(0,-1,-.4),{"jaw":1})],SNOW,10)
        ball((0,.06,.55),.42,{"waist":1},ICE,12,(1.03,1.20,.86))                                  # what it is full of
        for i in range(9): a=R(200+140*i/8); y=rr.uniform(-.25,.40); q=V((.44*math.cos(a),y,.56+.36*math.sin(a))); cone(q,q+V((.05*math.cos(a),0,-.17)),.05,{"waist":1},paint("glow"),5)
        for i in range(12): y=.58-.095*i; q=V((rr.uniform(-.16,.16),y,1.12-.55*(y-.05)**2)); cone(q-V((0,0,.10)),q+V((q.x*.6,.12,rr.uniform(.12,.30))),.07,{"hips":1} if y>.2 else {"waist":1} if y>-.15 else {"chest":1},paint("hair"),5)
        for s,x in SD:
            tube([(x*.12,-.98,.66),(x*.20,-1.12,.44),(x*.25,-1.30,.42),(x*.24,-1.42,.62)],["head"]*3,(.050,.052,.050,.046,.043,.038,.034,.026,.016,.004),BONE,7); cone((x*.09,-1.02,.62),(x*.11,-1.10,.44),.022,hd,BONE,5)
            ball((x*.145,-.86,.86),.026,hd,paint("glow",5,3),6,(.7,1.2,.8)); put([(x*.08,-.92,.87),(x*.19,-.88,.89),(x*.20,-.78,.95),(x*.08,-.80,.95)],[(0,1,2,3)],hd,FUR); cone((x*.17,-.68,.92),(x*.33,-.60,.96),.06,hd,FUR,5)
            for i in range(5): q=V((x*(.10+.02*i),-1.05+.05*i,.655-.01*i)); cone(q,q+V((x*.05,-.02,-.22)),.012,hd,SNOW,4)
            a=["sh","el","wr","pa"]; tube([J[q+s] for q in a],["arm_"+s,"fore_"+s,"paw_"+s],(.19,.18,.15,.125,.115,.10,.10,.10,.11,.09),FUR); a=["hi","kn","ho","ft"]; tube([J[q+s] for q in a],["thigh_"+s,"shank_"+s,"foot_"+s],(.21,.21,.17,.13,.12,.10,.10,.10,.11,.09),FUR)
            for bone,q in(("paw_","pa"),("foot_","ft")): c=V(J[q+s]); ball(c+V((0,0,.02)),.125,{bone+s:1},FUR,8,(1.05,1.2,.55)); [cone(c+V((dx,-.12,.015)),c+V((dx*1.3,-.22,-.02)),.032,{bone+s:1},INK,5) for dx in(-.07,0,.07)]
        tube([J[q] for q in("t0","t1","t2","t3")],["tail_0","tail_1","tail_2"],(.06,.055,.05,.04,.035,.03,.03,.04,.05,.01),FUR,7)
    KNEE={"arm":V((0,1,.1)),"thigh":V((0,-1,.1))}
elif KIND=="worm":
    PT=[(0,.26,-.20),(0,.30,.28),(0,.26,.76),(0,.08,1.20),(0,-.24,1.46),(0,-.62,1.40)]; J={"p%d"%i:q for i,q in enumerate(PT)}; J.update(b0=(0,.26,0),b1=(0,.26,.30)); BN={"s%d"%i:("p%d"%i,"p%d"%(i+1),"s%d"%(i-1) if i else None) for i in range(5)}; BN["base"]=("b0","b1",None)
    v=[V(q) for q in PT]; rings=[]; rad=(.25,.28,.275,.255,.225,.25); sh_=paint("hair")
    for i in range(5):
        d=v[i+1]-v[i]
        for u in(0,.5): q=v[i].lerp(v[i+1],u); r_=rad[i]*(1-u)+rad[i+1]*u; w={"s%d"%i:1.0} if u or i==0 else {"s%d"%(i-1):.5,"s%d"%i:.5}; rings.append((q,r_,r_,d if u or i==0 else v[i+1]-v[i-1],w))
    d5=(v[5]-v[4]).normalized(); rings.append((v[5],.27,.27,d5,{"s4":1})); loft(rings,FUR,12)
    for i in range(5):                                                                    # plates down its back, bristles between them
        for u in(.05,.38,.71):
            q=v[i].lerp(v[i+1],u); d=(v[i+1]-v[i]).normalized(); r_=(rad[i]*(1-u)+rad[i+1]*u); back=V((0,1,0))-d*d.y; back=(back if back.length>.2 else V((0,0,1))).normalized(); loft([(q+back*r_*.28-d*.02,r_*.92,r_*.86,d,{"s%d"%i:1}),(q+back*r_*.22+d*.11,r_*.80,r_*.80,d,{"s%d"%i:1})],sh_,10)
            for x in(-1,1): cone(q+V((x*r_*.85,0,0)),q+V((x*(r_+.16),.02,0))-d*.12,.030,{"s%d"%i:1},BONE,4)
    side=V((1,0,0)); upv=side.cross(d5)*-1; loft([(v[5]+d5*.012,.225,.225,d5,{"s4":1}),(v[5]+d5*.018,.20,.20,d5,{"s4":1})],paint("accent"),12); loft([(v[5]+d5*.02,.11,.11,d5,{"s4":1}),(v[5]+d5*.024,.10,.10,d5,{"s4":1})],INK,10)
    for i in range(12): a=2*math.pi*i/12; e=side*math.cos(a)+upv*math.sin(a); cone(v[5]+e*.225,v[5]+e*(.12 if i%2 else .17)+d5*(.13 if i%2 else .20),.036,{"s4":1},BONE,5)
    for i in range(4): a=R(45+90*i); e=side*math.cos(a)+upv*math.sin(a); cone(v[5]+e*.24-d5*.05,v[5]+e*.42+d5*.16,.05,{"s4":1},FUR,5)
    for x in(-1,1): [ball(v[5]-d5*(.14+.09*k)+upv*.20+side*x*(.12+.03*k),.028-.005*k,{"s4":1},paint("glow",5,3),6) for k in range(3)]
    rr=random.Random(3); ball((0,.26,.02),.52,{"base":1},paint("under"),14,(1.15,1.0,.42))
    for i in range(11): a=2*math.pi*i/11+rr.uniform(-.2,.2); r_=rr.uniform(.46,.66); ball((r_*math.cos(a),.26+r_*.9*math.sin(a),rr.uniform(.0,.10)),rr.uniform(.09,.17),{"base":1},paint("under"),7,(1,1,.8))
    KNEE={}
elif KIND=="moth":
    J=dict(tx=(0,.02,1.22),hd=(0,-.20,1.26),ns=(0,-.36,1.22),ab=(0,.44,1.04)); BN=dict(body=("tx","hd",None),head=("hd","ns","body"),abdomen=("tx","ab","body"))
    for s,x in SD: J.update({"wa"+s:(x*.07,-.06,1.30),"wb"+s:(x*.52,-.20,1.42),"wc"+s:(x*.92,-.08,1.36)}); BN.update({"wing_"+s:("wa"+s,"wb"+s,"body"),"wingtip_"+s:("wb"+s,"wc"+s,"wing_"+s)})
    b={"body":1}; ab={"abdomen":1}; loft([((0,.10,1.20),.10,.10,(0,-1,.1),b),((0,-.02,1.235),.135,.135,(0,-1,.1),b),((0,-.14,1.255),.12,.12,(0,-1,.1),b),((0,-.22,1.255),.075,.08,(0,-1,.1),b)],FUR,10)
    loft([((0,.04,1.21),.10,.10,(0,1,-.4),ab),((0,.16,1.165),.125,.12,(0,1,-.4),ab),((0,.28,1.11),.105,.10,(0,1,-.45),ab),((0,.40,1.05),.06,.06,(0,1,-.5),ab),((0,.46,1.02),.01,.01,(0,1,-.5),ab)],FUR,10)
    for i in range(3): y=.12+.10*i; loft([((0,y,1.18-.045*i),.128-.012*i,.125-.012*i,(0,1,-.4),ab),((0,y+.035,1.165-.045*i),.122-.012*i,.118-.012*i,(0,1,-.4),ab)],paint("hair"),10)
    for i in range(16): a=2*math.pi*i/16; q=V((.105*math.cos(a),-.13,1.255+.105*math.sin(a))); cone(q,q+V((.075*math.cos(a),-.045+.08*(i%2),.075*math.sin(a))),.045,b,paint("under"),5)      # a collar of down
    ball((0,-.27,1.25),.085,{"head":1},FUR,8)
    for s,x in SD:
        ball((x*.062,-.305,1.265),.046,{"head":1},paint("glow",5,3),8); q0=V((x*.03,-.31,1.32)); q1=V((x*.20,-.44,1.56)); cone(q0,q1,.014,{"head":1},paint("hair"),4); [cone(q0.lerp(q1,.25+.15*k),q0.lerp(q1,.25+.15*k)+V((x*.09,.02,.01)),.010,{"head":1},paint("hair"),4) for k in range(5)]
        for k in range(3): r0=V((x*.07,-.10+.08*k,1.14)); r1=r0+V((x*.09,-.04+.04*k,-.12)); cone(r0,r1,.018,b,paint("hair"),4); cone(r1-V((0,0,-.02)),r1+V((x*.01,.03,-.14)),.012,b,paint("hair"),4)
        A,B,Cc=V(J["wa"+s]),V(J["wb"+s]),V(J["wc"+s]); w0,w1={"wing_"+s:1},{"wingtip_"+s:1}; tube([A,B,Cc],["wing_"+s,"wingtip_"+s],(.030,.026,.022,.020,.016,.012,.004),paint("hair"),6)
        def sheet(pts,ws,c,z=0.0):
            m_=len(pts); nn=V((0,0,.006)); put([V(q)+nn+V((0,0,z)) for q in pts]+[V(q)-nn+V((0,0,z)) for q in pts],[tuple(range(m_)),tuple(range(2*m_-1,m_-1,-1))]+[(i,(i+1)%m_,m_+(i+1)%m_,m_+i) for i in range(m_)],ws+ws,c)
        q=lambda a,b,c:V((x*a,b,c)); sheet([A,B,q(.52,.30,1.36),q(.10,.12,1.26)],[w0,w0,w0,w0],paint("cloth")); sheet([B,Cc,q(.86,.20,1.34),q(.72,.34,1.35),q(.52,.30,1.36)],[w0,w1,w1,w1,w0],paint("cloth"))
        sheet([q(.09,.10,1.25),q(.46,.26,1.33),q(.56,.52,1.27),q(.40,.74,1.20),q(.22,.62,1.17)],[w0]*5,paint("cloth"),-.02)
        ball((x*.56,.06,1.395),.10,w0,paint("glow",PLAIN,3),10,(1.1,1.2,.16)); ball((x*.56,.06,1.405),.048,w0,INK,8,(1.1,1.2,.22)); ball((x*.38,.46,1.265),.075,w0,paint("glow",PLAIN,3),9,(1,1.2,.2)); ball((x*.38,.46,1.273),.034,w0,INK,7,(1,1.2,.3))
        for k in range(4): e=q(.86,.20,1.34).lerp(q(.52,.30,1.36),k/3); cone(e,e+V((x*.03,.11,-.02)),.03,w1 if k<2 else w0,paint("under"),4)
    KNEE={}
elif MAN:
    g=1.32 if LORD else 1.0
    J=dict(pel=(0,0,.96),wai=(0,0,1.14),che=(0,0,1.40),nek=(0,-.01,1.62),hea=(0,-.02,1.68),top=(0,-.02,1.94))
    for s,x in SD: J.update({"sh"+s:(x*.24*g,0,1.52),"el"+s:(x*.34*g,.04,1.24),"wr"+s:(x*.33*g,-.08,.98),"ha"+s:(x*.33*g,-.12,.88),"hi"+s:(x*.12*g,0,.94),"kn"+s:(x*.145*g,-.03,.52),"an"+s:(x*.15*g,.02,.11),"to"+s:(x*.15*g,-.17,.04)})
    J.update(w0=(-.33*g,-.12,.88),w1=(-.33*g,-.62,.94)); BN=dict(hips=("pel","wai",None),spine=("wai","che","hips"),chest=("che","nek","spine"),head=("hea","top","chest"),weapon=("w0","w1","hand_r"))
    for s,_ in SD: BN.update({"arm_"+s:("sh"+s,"el"+s,"chest"),"fore_"+s:("el"+s,"wr"+s,"arm_"+s),"hand_"+s:("wr"+s,"ha"+s,"fore_"+s),"thigh_"+s:("hi"+s,"kn"+s,"hips"),"shank_"+s:("kn"+s,"an"+s,"thigh_"+s),"foot_"+s:("an"+s,"to"+s,"shank_"+s)})
    BN=dict(sorted(BN.items(),key=lambda e:e[0]=="weapon")); U=(0,0,1); hd={"head":1}; ICE=paint("skin"); DEEP=paint("hair"); SNOW=paint("under"); CLOTH=paint("cloth"); LIT=paint("glow",5,3); rr=random.Random(11)
    n_=8 if not LORD else 10; bodyc=ICE if not LORD else CLOTH
    loft([((0,.0,.84),.19*g,.15*g,U,{"hips":1}),((0,0,.98),.20*g,.155*g,U,{"hips":1}),((0,0,1.12),.165*g,.135*g,U,{"hips":.4,"spine":.6}),((0,-.01,1.28),.21*g,.165*g,U,{"spine":1}),((0,-.02,1.44),.245*g,.18*g,U,{"chest":1}),((0,0,1.55),.21*g,.15*g,U,{"chest":1}),((0,0,1.62),.09*g,.085*g,U,{"chest":1})],bodyc,n_)
    # a skirt of plates or a coat, front and back
    for i in range(10):
        a=2*math.pi*(i+.5)/10; e=V((math.cos(a)*.20*g,math.sin(a)*.155*g,0)); l=.42 if not LORD else .58; w={"hips":.55,("thigh_l" if e.x>0 else "thigh_r"):.45}; q=V((0,0,.99))+e; o=q+e*.42+V((0,0,-l)); tn=V((-math.sin(a),math.cos(a),0))*.075*g; nn=e.normalized()*.018
        put([q-tn+nn,q+tn+nn,o+tn*1.35+nn,o-tn*1.35+nn,q-tn-nn,q+tn-nn,o+tn*1.35-nn,o-tn*1.35-nn],[(0,1,2,3),(7,6,5,4),(0,4,5,1),(1,5,6,2),(2,6,7,3),(3,7,4,0)],w,DEEP if (i%2==0)!=LORD else bodyc)
    # breastplate, with a ridge down the middle
    plate=DEEP if not LORD else ICE; loft([((0,-.035*g,1.16),.165*g,.13*g,U,{"spine":1}),((0,-.055*g,1.30),.215*g,.165*g,U,{"spine":.6,"chest":.4}),((0,-.06*g,1.44),.24*g,.17*g,U,{"chest":1}),((0,-.03*g,1.545),.19*g,.13*g,U,{"chest":1})],plate,6)
    # head: a face in a helmet
    loft([((0,-.02,1.62),.085,.09,U,hd),((0,-.03,1.70),.115,.125,U,hd),((0,-.02,1.80),.125,.135,U,hd),((0,0,1.89),.10,.11,U,hd),((0,.01,1.945),.04,.045,U,hd)],ICE if not LORD else paint("accent"),9)
    if not LORD:
        loft([((0,.015,1.70),.135,.13,U,hd),((0,.015,1.82),.142,.145,U,hd),((0,.02,1.92),.105,.115,U,hd),((0,.02,1.99),.02,.03,U,hd)],DEEP,9); put([(-.012,-.17,1.70),(.012,-.17,1.70),(.018,-.155,1.90),(-.018,-.155,1.90)],[(0,1,2,3)],hd,DEEP)
        for i in range(6): a=.15+.24*i; cone((0,.05-.06*i+.10,1.93+.05*math.sin(i)),(0,.16-.05*i+.08,2.12-.02*i),.045,hd,ICE,5)
    else:
        loft([((0,.01,1.79),.145,.15,U,hd),((0,.01,1.85),.150,.155,U,hd)],paint("gold"),10)
        for i in range(9): a=2*math.pi*i/9; e=V((math.cos(a)*.14,.01+math.sin(a)*.145,1.84)); cone(e,e+V((math.cos(a)*.05,math.sin(a)*.05,.22 if i%2 else .32)),.036,hd,ICE,5)       # ice has grown up through the crown
        for i in range(13): a=math.pi*(1.02+.96*i/12); e=V((.10*math.cos(a),-.04+.115*math.sin(a),1.665)); cone(e,e+V((.05*math.cos(a),-.03,-rr.uniform(.20,.36))),.030,hd,SNOW if i%3 else ICE,5)      # and down through the beard
        for s,x in SD: cone((x*.09,.10,1.70),(x*.13,.16,1.42),.06,hd,SNOW,5)
    for s,x in SD:
        ball((x*.050,-.140,1.745),.021,hd,LIT,6)
        a=["sh","el","wr"]; tube([J[q+s] for q in a],["arm_"+s,"fore_"+s],[q*g for q in(.085,.092,.080,.070,.078,.068,.055)],bodyc,8); ball(J["ha"+s],.068*g,{"hand_"+s:1},ICE if not LORD else paint("lea"),7,(1,1,1.1)); q=V(J["wr"+s]); loft([(q+V((0,.03,.12)),.088*g,.088*g,(0,-.4,-1),{"fore_"+s:1}),(q,.075*g,.075*g,(0,-.4,-1),{"fore_"+s:1})],plate,7)
        c=V(J["sh"+s]); ball(c+V((x*.02,0,.02)),.125*g,{"arm_"+s:.5,"chest":.5},plate,8,(1.1,1.05,.85)); ball(c+V((x*.015,.01,.085*g)),.105*g,{"arm_"+s:.4,"chest":.6},SNOW,8,(1.15,1.1,.5))
        for k in range(3 if not LORD else 5): e=c+V((x*(.05+.035*k)*g,-.07+.045*k,-.02)); cone(e,e+V((x*.03,0,-rr.uniform(.12,.26))),.026,{"arm_"+s:1},paint("glow",PLAIN,3),4)
        a=["hi","kn","an"]; tube([J[q+s] for q in a],["thigh_"+s,"shank_"+s],[q*g for q in(.115,.115,.095,.082,.088,.074,.064)],bodyc,8); ball(V(J["kn"+s])+V((0,-.05*g,0)),.078*g,{"shank_"+s:1},plate,7,(1,.7,1.2))
        q=V(J["an"+s]); loft([(q+V((0,.09,-.03)),.065*g,.07*g,(0,-1,-.1),{"foot_"+s:1}),(q+V((0,-.04,-.03)),.080*g,.075*g,(0,-1,-.1),{"foot_"+s:1}),(q+V((0,-.20,-.06)),.062*g,.042*g,(0,-1,-.1),{"foot_"+s:1})],plate,7)
        if not LORD:                                                                     # what it stood on came with it
            for k in range(3): ball(q+V((rr.uniform(-.09,.09),rr.uniform(-.15,.12),-.05)),rr.uniform(.07,.11),{"foot_"+s:1},SNOW,5,(1,1,.6))
    # the cloak, frozen as it hung
    cl=CLOTH if LORD else DEEP; rows_=[(1.56,.20,.12),(1.30,.27,.20),(.98,.32,.26),(.62,.36,.30),(.22,.40,.36)]; vv=[];ww=[]
    for side_ in(0,.02):
        for z,w_,y in rows_:
            for i in range(7): f=i/6*2-1; vv.append(V((f*w_*g,y*g*(1-.35*f*f)+.02*((i%2)*2-1)+side_,z+(.05*(i%2) if z<.3 else 0)))); ww.append({"chest":1} if z>1.2 else {"spine":.5,"hips":.5} if z>.9 else {"hips":1})
    k_=len(rows_)*7; ff=[]
    for r_ in range(len(rows_)-1):
        for i in range(6): a=r_*7+i; ff.append((a,a+1,a+8,a+7)); ff.append((k_+a+7,k_+a+8,k_+a+1,k_+a))
    put(vv,ff,ww,cl)
    # in the right hand: a sword of ice, or a hammer that has been in the snow for forty years
    h0,h1=V(J["w0"]),V(J["w1"]); d=(h1-h0).normalized(); wp={"weapon":1}
    if LORD:
        tube([h0-d*.34,h0+d*.86],["weapon"],(.030,.030,.030,.032),paint("lea"),7); m_=h0+d*.86; loft([(m_-V((0,0,.21)),.115,.125,U,wp),(m_-V((0,0,.13)),.135,.145,U,wp),(m_+V((0,0,.13)),.135,.145,U,wp),(m_+V((0,0,.21)),.115,.125,U,wp)],paint("steel"),8)
        for i in range(8): e=m_+V((rr.uniform(-.12,.12),rr.uniform(-.12,.12),-.19)); cone(e,e+V((0,.02,-rr.uniform(.10,.26))),.035,wp,paint("glow",PLAIN,3),5)
        ball(m_+V((0,0,.20)),.13,wp,SNOW,8,(1,1,.4))
        k0=V((.20*g,-.17*g,.94))                                                          # the keys to everything
        for i in range(10): a=2*math.pi*i/10; b_=2*math.pi*(i+1)/10; tube([k0+V((.09*math.cos(a),0,.09*math.sin(a))),k0+V((.09*math.cos(b_),0,.09*math.sin(b_)))],["hips"],(.013,.013,.013,.013),paint("gold"),5)
        for i in range(4): e=k0+V((-.05+.035*i,-.01,-.085)); tube([e,e+V((.01*(i-1.5),-.01,-.15))],["hips"],(.013,.011,.011,.013),paint("gold"),5); ball(e+V((.01*(i-1.5),-.01,-.16)),.024,{"hips":1},paint("gold"),6,(1.4,.5,.8))
    else:
        tube([h0-d*.16,h0+d*.12],["weapon"],(.026,.026,.026,.026),DEEP,6); q=h0+d*.12; loft([(q-V((.13,0,0)),.02,.035,(1,0,0),wp),(q+V((.13,0,0)),.02,.035,(1,0,0),wp)],DEEP,6)
        loft([(q,.018,.055,d,wp),(q+d*.55,.016,.050,d,wp),(q+d*.80,.012,.038,d,wp),(q+d*.98,.002,.003,d,wp)],paint("glow",PLAIN,3),6)
    KNEE={}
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
        q=(.25,-.7,-1,.55,1,.95,.5,.15)[i]; f=max(q,0); w=max(-q,0); move(ALL,(0,-.20*f+.10*w,0)); move(FR,(0,0,-.13*w+.07*f)); move(RE,(0,0,.02*w-.06*f)); neck(-8*w+16*f); head(-16*(i in(2,3))+6*f)
        if DEER: neck(46*max(f,.35*w)); head(26*f)                                         # it comes in under its own crown
        jaw((6,22,34,44,8,6,10,8)[i])
        for x in("pal","par"): feet[x]=RP[x]+V((0,-.34*f+.04*w,.10*(i==3)))
        for x in("ftl","ftr"): feet[x]=RP[x]+V((0,-.05*f,0))
        turned(["t1","t2","t3"],j,j["t0"],X,18*f-10*w)
    elif st=="hit": q=(1,.8,.3)[i]; move(ALL,(0,.08*q,0)); move(FR,(0,0,.05*q)); neck(-24*q); head(-18*q); jaw(30*q); [feet.__setitem__(x,RP[x]+V((0,.03*q,.06*q if x=="pal" else 0))) for x in("pal","par","ftl","ftr")]
    elif st=="death":
        u=min(1,i/8); e=u*u*(3-2*u); move(FR+RE+["waist"],(0,0,-(.50 if WARG else .56 if DRAGON else .80 if DEER else .34 if TUSK else .28)*e)); neck((10 if WARG else 52 if DRAGON else 58 if DEER else 24)*e); head((22 if WARG else -34 if DRAGON else -14)*e); jaw(20*e)
        for s_,sx in SD: feet["pa"+s_]=RP["pa"+s_]+V((sx*.10*e,-.30*e,.02*e)); feet["ft"+s_]=RP["ft"+s_]+V((sx*.12*e,.02*e,.02*e)); toes["ft"+s_]=40*e
        if not SCALY and not TUSK: turned(ALL,j,V((0,0,.2)),V((0,1,0)),38*e); move(ALL,(0,0,-.03*e)); feet={k:v for k,v in feet.items()}
    if DRAGON:
        # wings: half open and breathing, spread for a blow, down when she falls
        a={"idle":4*s,"ready":10+5*s,"walk":7*math.sin(2*t),"limp_walk":-12+4*s,"panicked":26*s,"attack":(-6,-14,-20,22,34,26,12,3)[i%8],"hit":(18,14,6)[i%3],"death":-58*min(1,i/8)}[st]
        for s_,x in SD:
            q=V((0,1,0)); turned(["wb"+s_,"wc"+s_],j,j["wa"+s_],q,-x*a); turned(["wc"+s_],j,j["wb"+s_],q,-x*a*.5)
    legs(j,feet,toes); return j
def worm(st,i,n):
    j={k:v.copy() for k,v in RP.items()}; t=2*math.pi*i/n; s=math.sin(t); X=V((1,0,0)); Z=V((0,0,1)); up_=lambda k:["p%d"%q for q in range(k,6)]
    bend=lambda k,a,ax=X:turned(up_(k+1),j,j["p%d"%k],ax,a)
    if st in("idle","ready"): [bend(k,3.5*math.sin(t-.7*k)) for k in range(1,5)]; bend(1,7*s,V((0,1,0)))
    elif st in("walk","limp_walk","panicked"): [bend(k,(6 if st!="panicked" else 9)*math.sin(t-.9*k)) for k in range(1,5)]; bend(1,12*s,V((0,1,0))); bend(2,10,X)
    elif st=="attack": q=(-.2,-.7,-1,.5,1,.95,.5,.1)[i]; f=max(q,0); w=max(-q,0); bend(1,24*f-16*w); bend(2,34*f-20*w); bend(3,12*f-22*w); bend(4,-14*f-10*w)
    elif st=="hit": q=(1,.8,.3)[i]; bend(1,-14*q); bend(3,-22*q)
    elif st=="death": u=min(1,i/8); e=u*u*(3-2*u); bend(1,46*e); bend(2,34*e); bend(3,8*e); bend(4,-30*e); bend(1,16*e,V((0,1,0)))
    return j
def moth(st,i,n):
    j={k:v.copy() for k,v in RP.items()}; t=2*math.pi*i/n; s=math.sin(t); Y=V((0,1,0)); f=(1,-1)[i%2]; al=list(j); mv=lambda d:[j.__setitem__(q,j[q]+V(d)) for q in al]; a={"idle":34,"ready":34,"walk":38,"limp_walk":26,"panicked":46,"attack":42,"hit":20,"death":0}[st]*f; drop=0
    for s_,x in SD: turned(["wb"+s_,"wc"+s_],j,j["wa"+s_],Y,-x*(a+8)); turned(["wc"+s_],j,j["wb"+s_],Y,-x*a*.4)
    if st in("idle","ready"): mv((0,0,.05*s-.02*f))
    elif st in("walk","limp_walk","panicked"): turned(al,j,V((0,0,1.22)),V((1,0,0)),12); mv((.05*math.cos(t),0,.07*s-.03*f))
    elif st=="attack": q=(-.3,-.8,-1,.4,1,.9,.4,.1)[i]; turned(al,j,V((0,0,1.22)),V((1,0,0)),24*max(q,0)-16*max(-q,0)); mv((0,-.36*max(q,0)+.12*max(-q,0),-.16*max(q,0)+.14*max(-q,0)))
    elif st=="hit": q=(1,.8,.3)[i]; turned(al,j,V((0,0,1.22)),V((1,0,0)),-26*q); mv((0,.10*q,.03*q))
    elif st=="death":
        u=min(1,i/6); e=u*u; turned(al,j,V((0,0,1.22)),Y,150*e); mv((0,0,-1.10*e))
        for s_,x in SD: turned(["wb"+s_,"wc"+s_],j,j["wa"+s_],Y,-x*(60*(1-u)-40*e))
    return j
def figure(st,i,n):
    """The two who walk upright. Slow, heavy, nothing about them bends more than it must."""
    j={k:v.copy() for k,v in RP.items()}; t=2*math.pi*i/n; c,s=math.cos(t),math.sin(t); X=V((1,0,0)); Y=V((0,1,0)); Z=V((0,0,1)); g_=1.32 if LORD else 1.0
    TOP=["wai","che","nek","hea","top","shl","shr"]; ch=["nek","hea","top","shl","shr"]; feet={"l":V(RP["anl"]),"r":V(RP["anr"])}; lift={"l":0,"r":0}; drop=0
    hand={"l":V(RP["wrl"]),"r":V(RP["wrr"])}; aim=V((0,-1,.12)); lean=0; turn_=0; fall=0
    if st in("idle","ready"):
        drop=.012*(1+s); lean=3; hand["l"]+=V((.04,-.10,.02+.01*s)); hand["r"]+=V((-.04,-.12,.12+.01*s)); aim=V((.10,-.55,.85)) if st=="ready" or LORD else V((0,-.75,-.60)); 
        if st=="ready": lean=8; drop+=.03; feet["l"]+=V((0,-.14,0)); feet["r"]+=V((0,.12,0)); hand["r"]+=V((0,-.02,.16))
    elif st in("walk","limp_walk","panicked"):
        k=dict(walk=.24,limp_walk=.13,panicked=.32)[st]; lean=dict(walk=7,limp_walk=10,panicked=14)[st]; drop=.02+.02*math.cos(2*t)
        for q,p in(("l",0),("r",math.pi)): up_=max(0,math.sin(t+p)); feet[q]+=V((0,-k*math.cos(t+p),.12*up_)); lift[q]=26*up_
        turn_=8*c; hand["l"]+=V((0,.14*c-.06,.03)); hand["r"]+=V((0,-.10*c-.10,.10)); aim=V((.05,-.62,.78))
    elif st=="attack":
        q=(-.35,-.8,-1,.45,1,1,.6,.2)[i]; f=max(q,0); w=max(-q,0); lean=-10*w+24*f; turn_=-22*w+20*f; drop=.02*w+.07*f; feet["l"]+=V((0,-.22*(f if f else .4*w),0)); feet["r"]+=V((0,.12,0))
        hand["r"]=V(RP["shr"])+V((.02*g_-.02*w,-.10-.40*f+.12*w,.34*w+(.10 if i==3 else -.20*f)))*1.0; hand["l"]=hand["r"]+V((.16,-.02,-.06)) if LORD else hand["l"]+V((.05,-.12,.10)); aim=V((0,.35,.95)) if w>.5 else V((.05,-.2,1)) if i in(0,7) else V((0,-.95,.30)) if i==3 else V((.05,-.92,-.42))
    elif st=="hit": q=(1,.8,.3)[i]; lean=-15*q; turn_=9*q; hand["l"]+=V((.10*q,-.10*q,.22*q)); hand["r"]+=V((-.10*q,-.06*q,.12*q)); drop=.03*q; aim=V((-.2,-.8,.5))
    elif st=="death": u=min(1,i/8); e=u*u*(3-2*u); fall=e; lean=16*e; drop=.42*min(1,u*1.8); hand["r"]+=V((-.05,-.20*e,-.10*e)); hand["l"]+=V((.05,-.24*e,-.05*e)); aim=V((-.3,-.9,-.1)); feet["l"]+=V((0,.10*e,0)); feet["r"]+=V((0,.16*e,0))
    for q in["pel","wai","che","nek","hea","top","shl","shr","hil","hir"]: j[q]=j[q]-V((0,0,drop))
    for q in("l","r"): hand[q]=hand[q]-V((0,0,drop*.9))
    turned(TOP,j,j["pel"],X,lean); turned(ch,j,j["che"],Z,turn_); turned(["top"],j,j["hea"],X,-lean*.6)
    for q,x in SD:
        a=j["sh"+q]; j["el"+q],j["wr"+q]=two(a,LEN("sh"+q,"el"+q),LEN("el"+q,"wr"+q),hand[q],V((x*.7,.8,-.4))); d_=(j["wr"+q]-j["el"+q]).normalized(); j["ha"+q]=j["wr"+q]+d_*LEN("wr"+q,"ha"+q)
        j["kn"+q],an=two(j["hi"+q],LEN("hi"+q,"kn"+q),LEN("kn"+q,"an"+q),feet[q],V((x*.12,-1,0))); j["an"+q]=an; v=V(RP["to"+q])-V(RP["an"+q]); v.rotate(Q(X,R(-lift[q]))); j["to"+q]=an+v
    j["w0"]=j["har"].copy(); j["w1"]=j["w0"]+aim.normalized()*LEN("w0","w1")
    if fall: turned(list(j),j,V((0,-.10,.05)),X,72*max(0,fall-.25)/.75); turned(list(j),j,V((0,0,0)),Z,16*fall)
    return j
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
exec(open(H+"/hide.py").read())
import bmesh
d=bpy.data.meshes.new("body_"+KIND); d.from_pydata(P[0],[],P[1]); o=bpy.data.objects.new("body_"+KIND,d); C.objects.link(o); d.polygons.foreach_set("use_smooth",[True]*len(P[1]))
bm=bmesh.new(); bm.from_mesh(d); bm.faces.ensure_lookup_table(); nf=len(P[1]); lone=[f for f in bm.faces if all(NOR is None or NOR[v.index] is None for v in f.verts)]; bmesh.ops.recalc_face_normals(bm,faces=lone); bm.to_mesh(d); bm.free(); d.update()
if NOR: nr=[NOR[i] or tuple(v.normal) for i,v in enumerate(d.vertices)]
else: nr=[tuple(v.normal) for v in d.vertices]
open_=shade_([V(v.co) for v in d.vertices],nr,[tuple(p.vertices) for p in d.polygons],.30)
for n1,t_ in ROOT:                                               # a lock is as light as the place it grows from, and lighter toward its tip
    for q in range(12): open_[n1+q]=min(1,open_[t_]*.5+(.18,.36,.48,.55)[q//3])
at=d.color_attributes.new("Col","FLOAT_COLOR","CORNER"); d.color_attributes.active_color=at; col=[]
for f,c in zip(d.polygons,P[3]):
    for i in f.vertices: col+=[*c,open_[i]]
at.data.foreach_set("color",col)
if NOR: d.normals_split_custom_set_from_vertices(nr)
else: d.set_sharp_from_angle(angle=R(50))
for i,w in enumerate(P[2]):
    for b,x in w.items(): (o.vertex_groups.get(b) or o.vertex_groups.new(name=b)).add([i],float(x),"REPLACE")
o.data.materials.append(bpy.data.materials.new("figure")); o.parent=arm; a=o.modifiers.new("arm","ARMATURE"); a.object=arm; print("TRIS",sum(len(f)-2 for f in P[1]))
# ---------- movements, timed as everybody's
TB=json.load(open(H+"/../../data/sprite_frames.json"))["states"]; f0=1; spans={}; prev={}; arm.animation_data_create(); arm.animation_data.action=bpy.data.actions.new("all")
for st in("idle","ready","walk","limp_walk","panicked","attack","hit","death"):
    r=TB[st]; n=len(r["drawings"]); ks=list(range(n))+([0] if r.get("loop") else [])
    for q,i in enumerate(ks):
        show((warg if FOUR else egg if KIND=="egg" else worm if KIND=="worm" else moth if KIND=="moth" else figure if MAN else toad)(st,i,n)); f=f0+q*FPS/r["fps"]
        for b in PB:
            if b.name in prev and b.rotation_quaternion.dot(prev[b.name])<0: b.rotation_quaternion.negate()
            prev[b.name]=b.rotation_quaternion.copy(); b.keyframe_insert("rotation_quaternion",frame=f); b.keyframe_insert("location",frame=f)
    spans[st]=[(f0-1)/FPS,(len(ks)-1)/r["fps"],bool(r.get("loop"))]; f0=math.ceil(f)+4
for a,b in(("weapon_swing","attack"),("chop","attack"),("shoot","attack"),("cast","attack"),("block","hit")): spans[a]=spans[b]
S.frame_start=1; S.frame_end=f0; S.render.fps=FPS
bpy.ops.export_scene.gltf(filepath=f"{OUT}/{KIND}.glb",export_format="GLB",export_yup=True,export_apply=False,export_animations=True,export_animation_mode="ACTIVE_ACTIONS",export_force_sampling=True,export_vertex_color="ACTIVE",export_all_vertex_colors=False,export_materials="EXPORT",export_skins=True,export_def_bones=False,export_optimize_animation_size=True)
json.dump({"spans":spans,"tall":{"warg":1.3,"toad":.57,"drake":.85,"egg":.8,"dragon":1.85,"wolf":1.3,"stag":2.4,"hart":2.75,"tusker":1.2,"worm":1.6,"moth":1.6,"statue":2.0,"castellan":2.1}[KIND],"parts":["body_"+KIND]},open(f"{OUT}/{KIND}.json","w")); print("DONE",KIND,len(P[0]),f0)
