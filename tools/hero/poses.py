"""How the finely made hero stands when somebody looks at him: written to assets/star/poses.json as turns of the bones. python3 poses.py, after hero.py"""
import json,struct,os
import numpy as np
from rig import _m,SWAP
HERE=os.path.dirname(os.path.abspath(__file__)); GAME=os.path.join(HERE,"../.."); unit=lambda v: np.asarray(v,float)/np.linalg.norm(v)
from fit import back,WHO; HOME=os.path.join(GAME,"assets/star/her/" if WHO=="woman" else "assets/star/"); SMALL=1/1.075 if WHO=="woman" else 1          # the places below are a man's; hers are where the same height of her body is
raw=open(HOME+"man.glb","rb").read(); k_=struct.unpack("<I",raw[12:16])[0]; G=json.loads(raw[20:20+k_]); N=G["nodes"]; PAR={c:i for i,n in enumerate(N) for c in n.get("children",[])}; IX={n.get("name"):i for i,n in enumerate(N)}
def acc(i):
    a=G["accessors"][i]; v=G["bufferViews"][a["bufferView"]]; c={"SCALAR":1,"VEC2":2,"VEC3":3,"VEC4":4}[a["type"]]; t={5126:np.float32,5123:np.uint16,5121:np.uint8,5125:np.uint32}[a["componentType"]]; o=28+k_+v.get("byteOffset",0)+a.get("byteOffset",0); return np.frombuffer(raw,t,a["count"]*c,o).reshape(-1,c)
SPAN=json.load(open(HOME+"star.json"))["spans"]; AN=G["animations"][0]; TR={(c["target"]["node"],c["target"]["path"]):AN["samplers"][c["sampler"]] for c in AN["channels"]}
def local(i,t=None):
    n=N[i]; q,p=n.get("rotation",[0,0,0,1]),n.get("translation",[0,0,0])
    if t is not None:
        for w in("rotation","translation"):
            s=TR.get((i,w))
            if s: a=acc(s["input"])[:,0]; o=acc(s["output"]); v=o[min(np.searchsorted(a,t),len(a)-1)]; q,p=(v,p) if w=="rotation" else (q,v)
    return _m(q,p,[1,1,1])
T4=np.eye(4); T4[:3,:3]=SWAP
def world(t=None):
    W={}
    def w(i):
        if i not in W: W[i]=(w(PAR[i]) if i in PAR else T4)@local(i,t)
        return W[i]
    return {n:w(i) for n,i in IX.items() if n}
REST=world(); BONES=[N[i]["name"] for i in G["skins"][0]["joints"]]; IDLE=world(SPAN["idle"][0]+.0333)
def quat(m):
    w=np.sqrt(max(0,1+m[0,0]+m[1,1]+m[2,2]))/2; x=np.sqrt(max(0,1+m[0,0]-m[1,1]-m[2,2]))/2*np.sign(m[2,1]-m[1,2] or 1); y=np.sqrt(max(0,1-m[0,0]+m[1,1]-m[2,2]))/2*np.sign(m[0,2]-m[2,0] or 1); z=np.sqrt(max(0,1-m[0,0]-m[1,1]+m[2,2]))/2*np.sign(m[1,0]-m[0,1] or 1); q=np.array([x,y,z,w]); return q/np.linalg.norm(q)
def turn(x=0,y=0,z=0):
    """Degrees: x bows forward, y leans to their left, z turns to their left."""
    x,y,z=np.radians([x,y,z]); c,s=np.cos,np.sin; return np.array([[c(z),-s(z),0],[s(z),c(z),0],[0,0,1]])@np.array([[c(y),0,s(y)],[0,1,0],[-s(y),0,c(y)]])@np.array([[1,0,0],[0,c(x),-s(x)],[0,s(x),c(x)]])
def frame(a,b): a=unit(a); b=unit(np.asarray(b)-a*(a@np.asarray(b))); return np.stack([a,b,np.cross(a,b)],1)
at=lambda W,n: W[n][:3,3]
# which way the blade goes from the hand that holds it, at rest
_s=[m for m in N if m.get("name")=="wear_sword_vigil"][0]; _v=acc(G["meshes"][_s["mesh"]]["primitives"][0]["attributes"]["POSITION"])@SWAP.T; _h=at(REST,"hand_r"); _far=_v[np.argmax(np.linalg.norm(_v-_h,axis=1))]; _c=_v-_v.mean(0); _ax=np.linalg.svd(_c[::7],full_matrices=False)[2][0]; BLADE=_ax*np.sign(_ax@(_far-_h)); _al=(_v-_h)@BLADE; GRIP=(_v[np.abs(_al-np.percentile(_al,1)-.10)<.02].mean(0)-_h); REACH=_al.max(); POMMEL=-_al.min()
def stand(pelvis=(0,0,0),hips=(0,0,0),chest=(0,0,0),head=(0,0,0),shrug=(0,0),feet=None,hands=None,fingers={},there=False):
    """pelvis: how far it moves from standing straight; hips, chest, head: degrees as in turn(), the world's. feet: {l,r: (place of the ankle, which way the toes go in degrees, lift of the heel)}.
    hands: {l,r: (place of the wrist, towards where the elbow points, way of the fingers, way from the little finger to the index)}"""
    D={n:None for n in BONES}; P={}; W={}
    H=turn(*hips); C=turn(*chest); A=turn(*head); mix=lambda a,b,u: turn(*(np.array(a)*(1-u)+np.array(b)*u))
    D.update({"Root":np.eye(3),"pelvis":H,"spine_01":mix(hips,chest,.3),"spine_02":mix(hips,chest,.65),"spine_03":C,"neck_01":mix(chest,head,.45),"head":A,"clavicle_l":C@turn(y=-shrug[0]),"clavicle_r":C@turn(y=shrug[1])})
    def place(n):
        if n in P: return P[n]
        i=PAR[IX[n]]; up=N[i]["name"]
        if n=="pelvis": P[n]=at(REST,n)+np.array(pelvis)*SMALL
        elif up not in BONES: P[n]=at(REST,n)
        else: P[n]=place(up)+D[up]@(at(REST,n)-at(REST,up))
        return P[n]
    for l,f in(("l",1),("r",-1)):
        for a,b,c,goal in((f"thigh_{l}",f"calf_{l}",f"foot_{l}","leg"),(f"upperarm_{l}",f"lowerarm_{l}",f"hand_{l}","arm")):
            p=place(a); x0=at(REST,b)-at(REST,a); y0=at(REST,c)-at(REST,b); L1,L2=np.linalg.norm(x0),np.linalg.norm(y0)
            if goal=="leg": to,yaw,heel=feet[l]; to=np.array(to,float)*[SMALL,SMALL,1]; pole=turn(z=yaw)@np.array([0,-1.,0]); h0=np.array([1.,0,0])
            else: to,pole,fing,side=hands[l]; to=np.array(to,float) if there else back(to); pole=np.array(pole,float); h0=unit(np.cross(y0,x0))
            d=to-p; L=min(np.linalg.norm(d),(L1+L2)*.998); d=unit(d); pole=unit(pole-d*(pole@d)); ca=(L1*L1+L*L-L2*L2)/(2*L1*L); e=p+L1*(d*ca+pole*np.sqrt(max(0,1-ca*ca))); x1=e-p; y1=p+d*L-e
            h1=unit(np.cross(pole,d)) if goal=="leg" else unit(np.cross(y1,x1)); D[a]=frame(x1,h1)@frame(x0,h0).T; D[b]=frame(y1,h1)@frame(y0,h0).T; P[b]=e; P[c]=p+d*L
            if goal=="leg": D[c]=turn(z=yaw)@turn(x=heel); D[f"ball_{l}"]=turn(z=yaw)
            else: f0=at(REST,f"middle_01_{l}")-at(REST,c); s0=at(REST,f"index_01_{l}")-at(REST,f"pinky_01_{l}"); D[c]=frame(fing,side)@frame(f0,s0).T
    out={}
    for n in BONES:
        if D[n] is None: continue
        i=IX[n]; up=N[PAR[i]]["name"]; U=D[up]@REST[up][:3,:3] if D.get(up) is not None else REST[up][:3,:3]; out[n]=[round(float(x),5) for x in quat(U.T@(D[n]@REST[n][:3,:3]))]
    for n in BONES:                                                                # fingers as they are in the idle movement, or as told
        if n.startswith(("index","middle","ring","pinky","thumb")): out[n]=[round(float(x),5) for x in quat((np.linalg.inv(local(IX[n]))@np.eye(4))[:3,:3].T if fingers.get(n[-1])=="open" else local(IX[n],SPAN["idle"][0]+.0333)[:3,:3])]
    U=REST[N[PAR[IX["pelvis"]]]["name"]]; p=np.linalg.inv(U)@np.append(place("pelvis"),1); return {"turns":out,"pelvis":[round(float(x),5) for x in p[:3]]},P
def grip(blade,back):
    """Ways of the fingers and the index for a sword hand, so that the blade goes this way. back: where the back of the hand looks, more or less."""
    f0=unit(at(REST,"middle_01_r")-at(REST,"hand_r")); s0=at(REST,"index_01_r")-at(REST,"pinky_01_r"); n0=unit(np.cross(s0,f0)); R=frame(blade,back)@frame(BLADE,n0).T; return R@f0,R@s0,R
if __name__=="__main__":
    print("blade at rest",BLADE.round(2),"reach",REACH.round(3),"pommel",POMMEL.round(3)); an=at(REST,"foot_l")[2]; book={}
    fl,sl,_=grip((-.10,-.34,-.94),(-1,0,0)); book["ease"]=stand((-.034,.005,-.010),(0,-3.5,6),(-2,3,-4),(2,-1,-8),(0,0),{"r":((-.100,.030,an),-12,0),"l":((.150,-.085,an),24,0)},{"r":((-.352,-.020,.925),(-.55,.8,0),fl,sl),"l":((.212,-.052,1.085),(.85,.52,0),(-.45,-.62,-.52),(-.55,-.50,.30))},{"l":"open"})
    fr,sr,R=grip((-.02,.02,-1.0),(-.25,-.95,0)); tip=np.array([-.005,-.300,0]); w=tip+np.array([0,0,REACH+.012])-R@(GRIP-BLADE*(GRIP@BLADE)); book["plant"]=stand((0,.010,-.006),(1,0,0),(3,0,0),(0,0,0),(4,4),{"r":((-.165,.020,an),-20,0),"l":((.165,.020,an),20,0)},{"r":(w,(-.9,.35,-.2),fr,sr),"l":(w+np.array([.030,-.020,.060]),(.9,.35,-.2),(-.75,-.50,-.42),(-.55,.75,.10))},there=True)
    fs,ss,_=grip((.10,.74,.66),(-.85,-.20,.1)); book["shoulder"]=stand((.030,.0,-.010),(0,3.5,-4),(-2,-4,8),(1,3,-4),(0,5),{"l":((.100,.030,an),12,0),"r":((-.165,-.070,an),-26,0)},{"r":((-.215,-.285,1.300),(-.50,.25,-.9),fs,ss),"l":((.325,-.055,.965),(.45,.85,0),(.05,-.30,-.95),(-.45,-.85,.25))})
    json.dump({k:v[0] for k,v in book.items()},open(HOME+"poses.json","w"),separators=(",",":"))
    for k,(b,P) in book.items(): print(k,{n:P[n].round(3).tolist() for n in("pelvis","hand_l","hand_r","foot_l","foot_r")})
