"""Weapons and shields with edges, fullers, wrapped grips and rolled rims. Run by moves.py after its own simple ones, which these replace by name.
The fist is at the origin, the business end up (+z), the edge toward +x."""
STL=paint("steel",STEEL)
def rows_of(o,n=11):
    """An outline cut into rows: [(z, left, right)]."""
    zs=sorted({round(z,4) for _,z in o}|{lerp(min(z for _,z in o),max(z for _,z in o),i/n) for i in range(n+1)}); out=[]; m=len(o)
    for z in zs:
        z_=min(max(z,min(q[1] for q in o)+1e-4),max(q[1] for q in o)-1e-4); xs=[]
        for (x0,z0),(x1,z1) in zip(o,o[1:]+o[:1]):
            if (z0-z_)*(z1-z_)<0: xs.append(x0+(x1-x0)*(z_-z0)/(z1-z0))
        if len(xs)>=2: out.append((z,min(xs),max(xs)))
    return out
def loft(rings,m,closed_ends=True):
    n=len(rings[0]); v=sum(rings,[]); f=[(i*n+j,i*n+(j+1)%n,(i+1)*n+(j+1)%n,(i+1)*n+j) for i in range(len(rings)-1) for j in range(n)]+([tuple(range(n))[::-1],tuple((len(rings)-1)*n+j for j in range(n))] if closed_ends else []); return fix(mesh("loft",v,f,m))
def blade(o,m=None,t=.0085,full=.0):
    """Two edges ground from a flat middle, with a groove if full is how far up it runs."""
    r=[]; top_=max(q[1] for q in o); low=min(q[1] for q in o)
    for z,a,b in rows_of(o):
        w=b-a; c=(a+b)/2; th=t*min(1,w/.05); g=th*(.35 if full and z<low+(top_-low)*full else 1); r.append([(a,0,z),(a+w*.26,-th,z),(c-w*.10,-th,z),(c,-g,z),(c+w*.10,-th,z),(b-w*.26,-th,z),(b,0,z),(b-w*.26,th,z),(c+w*.10,th,z),(c,g,z),(c-w*.10,th,z),(a+w*.26,th,z)])
    return loft(r,m or STL)
def wedge(o,t=.016,m=None,back=.6):
    """One edge, on the +x side, and a thick back."""
    r=[]
    for z,a,b in rows_of(o): w=b-a; r.append([(a,-t*back,z),(a+w*.55,-t*.8,z),(b-min(.030,w*.3),-t*.42,z),(b,0,z),(b-min(.030,w*.3),t*.42,z),(a+w*.55,t*.8,z),(a,t*back,z)])
    return loft(r,m or STL)
def wound(a,b,r=.0165,m=None,step=.020):
    n=max(3,int((b-a)/step)); pr=[(.001,a)]
    for i in range(n): z=lerp(a,b,i/n); pr+=[(r*.92,z+.001),(r*1.10,z+step*.35),(r*1.06,z+step*.65)]
    return lathe(pr+[(r*.95,b),(.001,b)],m or LE,9)
def guard(z,w,dip=.012,r=.010,m=GO): tube([(-w/2,0,z+dip),(-w*.30,0,z+dip*.15),(0,0,z),(w*.30,0,z+dip*.15),(w/2,0,z+dip)],r,m,7); [ball((s*w/2,0,z+dip),r*1.55,m,8) for s in(1,-1)]; lathe([(.001,-.016),(.024,-.014),(.028,0),(.024,.014),(.001,.016)],m,10,(0,0,z))
def pommel(z,r=.024,m=GO): lathe([(.001,-r),(r*.7,-r*.75),(r,0),(r*.7,r*.75),(.012,r*1.05),(.001,r*1.05)],m,10,(0,0,z)); ball((0,0,z-r*1.02),r*.34,m,6)
def grip(a=-.14,b=.09,g=None,pommel_=True):
    wound(a,b)
    if pommel_: pommel(a-.018)
    if g: guard(b+.004,g)
def sword(L=1.02): blade([(-.027,.10),(.027,.10),(.025,L*.60),(.021,L*.86),(0,L),(-.021,L*.86),(-.025,L*.60)],full=.68); grip(g=.21)
def stub(): blade([(-.027,.10),(.027,.10),(.026,.30),(.010,.27),(-.004,.36),(-.026,.24)]); grip(g=.21)
def sabre(L=.80): wedge([(-.016,.08),(.018,.08),(.040,.40),(.030,L*.80),(-.022,L+.05),(-.010,L*.75),(.006,.40)],.010); grip(); lathe([(.001,-.006),(.046,-.004),(.050,.004),(.001,.008)],GO,12,(.008,0,.088)); tube([(.052,0,.088),(.076,0,.02),(.070,0,-.07),(.018,0,-.145)],.0075,GO,6)
def knife(): wedge([(-.012,.06),(.018,.06),(.024,.22),(-.006,.40),(-.013,.30)],.009); grip(-.10,.055,.085)
def greatsword(L=1.38): blade([(-.040,.19),(.040,.19),(.038,L*.55),(.034,L*.88),(0,L),(-.034,L*.88),(-.038,L*.55)],t=.012,full=.60); blade([(-.024,.12),(.024,.12),(.024,.20),(.050,.215),(.030,.235),(-.030,.235),(-.050,.215),(-.024,.20)],t=.012); wound(-.32,.11,.018); pommel(-.345,.030); guard(.118,.34,.020,.013)
def cleaver(s=1.0): wedge([(-.030*s,.09*s),(.030*s,.09*s),(.052*s,.18*s),(.115*s,.30*s),(.135*s,.50*s),(.120*s,.62*s),(.030*s,.70*s),(-.034*s,.62*s)],.017*s,ST); wound(-.15*s,.085*s,.019*s); rod(.070*s,.098*s,.026*s,ST,8); lathe([(.016*s,-.004),(.022*s,0),(.016*s,.004)],GO,8,(0,0,-.16*s)); ball((.045*s,0,.60*s),.017*s,INK(),8)
def shaft(a,b,r=.0155,wraps=((-.16,.12),),m=LE):
    lathe([(.001,a),(r,a)]+[(r*(1+.05*math.sin(i*2.1)),lerp(a,b,i/12)) for i in range(1,12)]+[(r*.92,b),(.001,b)],m,9); [wound(p_,q_,r*1.12,UN) for p_,q_ in wraps]
def spear(): shaft(-.74,1.0); blade([(-.013,.98),(.013,.98),(.040,1.08),(.028,1.20),(0,1.36),(-.028,1.20),(-.040,1.08)],t=.011); lathe([(.016,.90),(.024,.93),(.020,.98),(.026,1.0),(.012,1.02)],GO,10); [cone((math.cos(a)*.012,math.sin(a)*.012,.93),(math.cos(a)*.045,math.sin(a)*.045,.76),.015,AC,6,(math.cos(a)*.02,math.sin(a)*.02,0)) for a in[i*1.05 for i in range(6)]]; lathe([(.001,-.82),(.012,-.76),(.020,-.72),(.017,-.69)],ST,9)
def fork(): shaft(-.72,1.0); lathe([(.016,.94),(.024,.97),(.020,1.04)],ST,10); tube([(-.10,0,1.14),(-.085,0,1.07),(0,0,1.04),(.085,0,1.07),(.10,0,1.14)],.011,ST,7); [cone((x,0,1.12 if x else 1.04),(x*1.12,0,1.36+(.05 if x==0 else 0)),.012,ST,7) for x in(-.10,0,.10)]
def staff():
    shaft(-.74,.86,.0165,((-.18,.14),(.60,.72))); [lathe([(.017,-.016),(.026,-.008),(.026,.008),(.017,.016)],GO,10,(0,0,z)) for z in(-.70,.58,.74)]
    for s in(1,-1): tube([(s*.010,0,.84),(s*.060,0,.90),(s*.105,0,.99),(s*.100,0,1.10),(s*.055,0,1.18),(s*.030,0,1.15)],.0145,GO,7,.005); tube([(0,s*.010,.84),(0,s*.045,.92),(0,s*.050,1.00)],.010,GO,6,.004)
    lathe([(.001,-.105),(.030,-.045),(.046,.012),(.030,.075),(.001,.125)],GL,6,(0,0,1.03)); [box((.030,.004,.17),AC,(sx*.050,0,.75),(0,sx*-8,0)) for sx in(1,-1)]
def crook(): shaft(-.72,.88,.0165); tube([(0,0,.87),(.012,0,.98),(.060,0,1.075),(.130,0,1.095),(.185,0,1.04),(.185,0,.96),(.135,0,.920),(.105,0,.945)],.016,LE,8,.008); ring_g(.82)
def wand(): lathe([(.001,-.10),(.014,-.09),(.010,-.05),(.012,.10),(.008,.26),(.001,.26)],LE,8); lathe([(.010,-.010),(.017,0),(.010,.010)],GO,8,(0,0,.24)); lathe([(.001,-.045),(.022,0),(.001,.070)],GL,6,(0,0,.32)); [cone((s*.010,0,.25),(s*.024,0,.33),.005,GO,5) for s in(1,-1)]
def axe(s=1.0): shaft(-.24*s,.64*s,.0165*s,((-.12*s,.10*s),)); wedge([(-.060*s,.47*s),(.030*s,.485*s),(.110*s,.375*s),(.165*s,.345*s),(.205*s,.44*s),(.212*s,.54*s),(.185*s,.66*s),(.120*s,.655*s),(.030*s,.565*s),(-.060*s,.575*s)],.020*s,ST); cone((-.05*s,0,.523*s),(-.135*s,0,.50*s),.026*s,ST,6); [lathe([(.018*s,-.010*s),(.027*s,0),(.018*s,.010*s)],GO,9,(0,0,z*s)) for z in(.42,.615)]
def pick(): shaft(-.24,.62,.017); tube([(-.24,0,.44),(-.12,0,.55),(0,0,.585),(.13,0,.55),(.27,0,.41)],.021,ST,7,.004); lathe([(.020,-.034),(.032,-.026),(.032,.026),(.020,.034)],ST,9,(0,0,.585))
def hammer(s=1.0):
    shaft(-.28*s,.62*s,.0175*s,((-.16*s,.10*s),)); o=rbox((.20*s,.125*s,.135*s),ST,(0,0,.585*s),bev=.16); [rbox((.045*s,.150*s,.160*s),ST,(x*s,0,.585*s),bev=.30) for x in(-.120,.120)]; [box((.020*s,.134*s,.144*s),GO,(x*s,0,.585*s)) for x in(-.080,.080)]; lathe([(.001,0),(.020*s,.002),(.014*s,.03*s),(.001,.05*s)],ST,8,(0,0,.65*s))
def club():
    lathe([(.001,-.15),(.024,-.145),(.018,-.12),(.020,.10),(.044,.34),(.062,.50),(.056,.60),(.030,.645),(.001,.65)],LE,11); wound(-.11,.09,.0195,UN); [lathe([(r-.004,-.012),(r+.004,0),(r-.004,.012)],ST,11,(0,0,z)) for r,z in((.041,.30),(.062,.52))]
    for i in range(12): a=i*2.4; z=.34+.021*i; r=.044+.012*min(1,i/7); q=V((math.cos(a),math.sin(a),0)); cone(q*r+V((0,0,z)),q*(r+.050)+V((0,0,z+.008)),.012,ST,6)
def bow():
    v=[(.004,0,-.08),(.022,0,-.20),(.016,0,-.38),(-.048,0,-.56),(-.135,0,-.70),(-.128,0,-.77),(-.100,0,-.79)]
    for s in(1,-1): tube([(x,0,z*s) for x,_,z in v],.017,LE,7,.007); [lathe([(.016,-.007),(.021,0),(.016,.007)],GO,9,(.018,0,s*z)) for z in(.115,.30)]
    wound(-.095,.095,.021,AC)
def crossbow():
    rbox((.040,.036,.50),LE,(-.03,0,.10),bev=.30); rbox((.055,.040,.12),LE,(-.052,0,-.14),bev=.3)
    for s in(1,-1): tube([(-.05,s*.01,.325),(-.05,s*.10,.325),(-.05,s*.20,.285),(-.05,s*.275,.205)],.012,ST,7,.006); tube([(-.05,s*.27,.21),(-.056,0,.11)],.003,UN,4)
    rod(.09,.46,.005,UN,6,(-.060,0)); cone((-.060,0,.45),(-.060,0,.52),.010,ST,5); rbox((.018,.052,.050),GO,(-.03,0,.325),bev=.3); tube([(.0,0,.02),(.030,0,.0),(.030,0,-.06)],.005,ST,5)
def flask(): lathe([(.001,-.03),(.040,-.022),(.062,.025),(.066,.065),(.050,.110),(.022,.140),(.019,.185),(.026,.192),(.001,.195)],GL,14); lathe([(.021,.150),(.026,.158),(.021,.166)],GO,10); lathe([(.001,.185),(.015,.185),(.018,.225),(.001,.228)],LE,9); [tube([(math.cos(a)*.067,math.sin(a)*.067,.06),(math.cos(a)*.052,math.sin(a)*.052,.115),(math.cos(a)*.022,math.sin(a)*.022,.158)],.004,GO,5) for a in(0,1.57,3.14,4.71)]
def dished(o,bend,th,m,nx=8,n=9,rim_=None,r=.011,yo=0.0):
    """A shield cut from an outline and curved round the arm."""
    rs=rows_of(o,n); v=[]; Y=lambda x: yo+bend*(1-(x/max(abs(q[0]) for q in o))**2)
    for y_ in(0,-th):
        for z,a,b in rs: v+=[(lerp(a,b,i/nx),Y(lerp(a,b,i/nx))+y_,z) for i in range(nx+1)]
    M_=nx+1; A=len(rs)*M_; f=[(i*M_+j,i*M_+j+1,(i+1)*M_+j+1,(i+1)*M_+j) for i in range(len(rs)-1) for j in range(nx)]; f=f+[tuple(A+q for q in x[::-1]) for x in f]; e=mesh("sh",v,f,m); fix(e)
    if rim_: pts=[]; [pts.extend([(lerp(p_[0],q_[0],u),Y(lerp(p_[0],q_[0],u))-th/2,lerp(p_[1],q_[1],u)) for u in(0,.34,.67)]) for p_,q_ in zip(o,o[1:]+o[:1])]; rope(pts,r,rim_,True,6)
    return e
def round_shield():
    dish(.30,AC,.075,24); rim(.30,ST,.016,24); lathe([(.001,.052),(.034,.048),(.062,.028),(.076,.004),(.080,-.004)],ST,16,(0,.066,0),(-90,0,0)); lathe([(.196,.034),(.202,.041),(.208,.034)],GO,24,(0,0,0),(-90,0,0)); [on_face(a) for a in(0,90,180,270)]; [ball((math.sin(R(a))*.285,.014,math.cos(R(a))*.285),.011,GO,7) for a in range(0,360,30)]
def buckler(): dish(.18,ST,.055,18); rim(.18,GO,.016,18); lathe([(.001,.045),(.026,.040),(.046,.018),(.052,0)],GO,14,(0,.045,0),(-90,0,0))
def kite(): dished([(x*1.02,z*1.02) for x,z in KITE],.075,.022,AC,10,11,ST,.0125); dished([(0,.20),(.050,.07),(.040,-.10),(0,-.20),(-.040,-.10),(-.050,.07)],.012,.012,GO,4,7,yo=.074); dished([(-.150,.030),(-.150,-.020),(.150,-.020),(.150,.030)],.030,.010,GO,8,2,yo=.052); [ball((s*.17,.028,z),.011,GO,7) for s in(1,-1) for z in(.20,-.05)]
def tower():
    dished([(-.27,.50),(0,.54),(.27,.50),(.27,-.52),(0,-.55),(-.27,-.52)],.085,.026,AC,12,8,ST,.015); [dished([(-.268,z+.026),(.268,z+.026),(.268,z-.026),(-.268,z-.026)],.085,.012,ST,12,1,yo=.012) for z in(.30,-.34)]; lathe([(.001,.055),(.046,.048),(.078,.022),(.090,-.004)],ST,16,(0,.090,-.01),(-90,0,0)); [ball((x,.098-.085*(x/.27)**2+.004,z),.012,GO,7) for z in(.30,-.34) for x in(-.22,-.11,.11,.22)]
ARMS_R.update({n:globals()[n] for n in list(ARMS_R) if n in globals() and n not in("standard","banner","pot")})
if CHIEF: ARMS_R["cleaver"]=lambda:cleaver(1.55)
for n_,f_ in(("round",round_shield),("buckler",buckler),("kite",kite),("tower",tower)):
    if n_ in SHIELD: SHIELD[n_]=f_
