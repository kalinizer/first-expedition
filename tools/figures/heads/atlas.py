"""Paints assets/figures/skin/face.png (faces, lashes, brows, irises) and detail.png (what cloth, leather, hair and steel look like from near).
Where each part of a face lies in it is written to heads/atlas.json for vhead.py. R of the irises is how much of the person's colour, G is light."""
import os,json,numpy as np
from PIL import Image,ImageFilter,ImageDraw
H=os.path.dirname(os.path.abspath(__file__)); OUT=os.path.join(H,"../../../assets/figures/skin"); N=1024; TALL=1536                     # the lowest third: the same two faces after a hard life
im=lambda n:np.asarray(Image.open(f"{H}/{n}.png").convert("RGBA")).astype(float)/255
A=np.zeros((TALL,N,4)); where={}
def put(name,pic,x,y,w,h,uv=(0,0,1,1)):
    u0,v0,u1,v1=uv; ph,pw=pic.shape[:2]; c=pic[int(v0*ph):int(np.ceil(v1*ph)),int(u0*pw):int(np.ceil(u1*pw))]
    a=c[...,3:]; pre=np.concatenate([c[...,:3]*a,a],2); r=np.stack([np.asarray(Image.fromarray(pre[...,i].astype(np.float32)).resize((w,h),Image.LANCZOS)) for i in range(4)],2).clip(0,1)
    r[...,:3]=np.where(r[...,3:]>.004,r[...,:3]/np.maximum(r[...,3:],.004),r[...,:3]); A[y:y+h,x:x+w]=r.clip(0,1); where[name]=[x/N,y/TALL,w/N,h/TALL,u0,v0,u1-u0,v1-v0]
def blur(a,r): return np.asarray(Image.fromarray((a.clip(0,1)*255).astype(np.uint8)).filter(ImageFilter.GaussianBlur(r))).astype(float)/255
def box(sex,k,pad=.006):
    d=np.load(f"{H}/{sex}.npz"); u=np.concatenate([d[q] for q in d if q.startswith(k) and q.endswith("_uv")]); return max(0,u[:,0].min()-pad),max(0,u[:,1].min()-pad),min(1,u[:,0].max()+pad),min(1,u[:,1].max()+pad)
for i,s in enumerate(("man","woman")):
    # skin: how much lighter or redder than the person's own colour. The mean of the cheeks is 0.8, so there is room above it
    p=im(s+"_skin"); ref=np.median(p[520:760,250:420,:3].reshape(-1,3),0); q=p.copy(); q[...,:3]=(p[...,:3]/ref)
    lum=q[...,:3].mean(2,keepdims=True); q[...,:3]=lum+(q[...,:3]-lum)*(.45 if s=="man" else .75); q[...,:3]=(q[...,:3]*.8).clip(0,1); q[...,3]=1
    # lips: a little body under the line, since these are grown people
    yy,xx=np.mgrid[0:1024,0:1024]; my=.755*1024; hw=(62 if s=="man" else 58)
    t=((xx-512)/hw); up=np.exp(-((yy-(my-7+3*np.abs(t)))/7.0)**2)*(np.abs(t)<1)*(1-t**2).clip(0,1)**.5; lo=np.exp(-((yy-(my+13))/9.5)**2)*(np.abs(t)<.8)*(1-(t/.8)**2).clip(0,1)**.5
    m=((up*(.30 if s=="man" else .62)+lo*(.24 if s=="man" else .60)))[...,None].clip(0,1); q[...,:3]*=1-m*np.array([.12,.34,.30])
    man=s=="man"; soft=lambda cx,cy,sx,sy,rot=0:(lambda dx,dy,c,n_:np.exp(-((dx*c+dy*n_)/sx)**2-((dy*c-dx*n_)/sy)**2))(xx-cx,yy-cy,np.cos(np.radians(rot)),np.sin(np.radians(rot))); both=lambda cx,cy,sx,sy,rot=0:soft(cx,cy,sx,sy,rot)+soft(1024-cx,cy,sx,sy,-rot)
    def dark(q,m,much,tint=(.75,1.0,.95)): q[...,:3]*=1-(np.clip(m,0,1)*much)[...,None]*np.array(tint)
    def lines(ls,wid,r):
        l_=Image.new("L",(2048,2048)); d_=ImageDraw.Draw(l_)
        for pts in ls:
            for mir in(0,1):
                c_=[((1024-x if mir else x)*2,y*2) for x,y in pts]; t_=np.linspace(0,1,24); P=np.array(c_,float); cur=[(1-t)**2*P[0]+2*t*(1-t)*P[1]+t*t*P[2] for t in t_]
                for j in range(23): w_=wid*2*np.sin(np.pi*(.08+.84*(j+.5)/23)); d_.line([tuple(cur[j]),tuple(cur[j+1])],fill=255,width=max(1,int(round(w_))))
        return np.asarray(l_.filter(ImageFilter.GaussianBlur(r*2)).resize((1024,1024),Image.LANCZOS)).astype(float)/255
    # the single stroke of a drawn nose goes; a real one has a shadow under it, wings and a ridge
    patch=np.clip(soft(512,660,34,46)*2.2,0,1)[...,None]; q[...,:3]=q[...,:3]*(1-patch)+np.median(q[700:715,470:554,:3].reshape(-1,3),0)*patch; K=1.0 if man else .55
    dark(q,soft(512,694,30,9),.34*K); dark(q,both(497,687,8,4.5,14),.62*K); dark(q,both(478,668,7,15,-12),.20*K); dark(q,soft(537,612,9,58),.17*K); dark(q,soft(489,612,8,55),.06*K); q[...,:3]*=1+(soft(512,625,5,48)*.07+soft(512,664,8,8)*.09)[...,None]
    dark(q,both(436,522,34,20,-14),.26*K); dark(q,both(352,488,74,15),.13*K); dark(q,soft(512,836,52,11),.22*K); dark(q,soft(512,752,9,14),.09*K)          # under the brow, under the lip
    dark(q,both(262,770,46,96,-26),.17*K); q[...,:3]*=1+(both(300,650,60,26,10)*.06)[...,None]; dark(q,both(170,800,60,150,-20),.12*K); dark(q,lines([((300,622),(352,640),(410,612))],3,3),.30*K)
    rim=np.clip((np.hypot((xx-512)/400,(yy-545)/(400))-.74)/.26,0,1); rim=(rim*rim*(3-2*rim))[...,None]*((np.hypot(xx-512,yy-545)<620)[...,None]); q[...,:3]=q[...,:3]*(1-rim)+.8*rim      # toward the ears and the neck, the plain colour of the skin
    put(s+"_skin",q,512*i,0,512,512)
    o=q.copy(); keep_=where[s+"_skin"]; g_=np.random.default_rng(6+i); K_=1.0 if man else .75; L=lines([((452,690),(428,742),(436,806)),((286,640),(350,672),(424,634)),((300,615),(356,646),(416,606))],4.5,1.6); dark(o,L,.36*K_); dark(o,lines([((452,690),(420,742),(430,812))],16,8),.22*K_)
    dark(o,lines([((262,520),(238,512),(214,492)),((260,538),(236,540),(206,536)),((264,556),(244,572),(222,590))],3,1.2),.36*K_); dark(o,lines([((512,372),(430,362),(352,378)),((512,404),(440,396),(376,410)),((512,340),(450,332),(390,344)),((492,470),(488,452),(494,430))],3.4,1.5),.34*K_); dark(o,both(300,745,44,70,-24),.20); dark(o,both(352,630,60,16),.16)
    if man:
        beard=np.clip(soft(512,880,190,86)+both(330,850,80,90,-24)+soft(512,738,72,17)-soft(512,785,50,14)*.9-both(330,730,60,40),0,1); hairs=np.clip(.55+blur(g_.uniform(0,1,(1024,1024)),1.3)*0+g_.normal(0,.55,(1024,1024)),0,1); hairs=blur(hairs,.9); dark(o,beard*hairs,.62,(1.0,.92,.78))
    put(s+"_old",o,512*i,1024,512,512)
    l=im(s+"_lash" if s=="woman" else "woman_lash"); 
    put(s+"_lash",l,512*i,512,512,128,box(s,"lash"))
    put(s+"_line",im(s+"_line"),512*i,640,512,128,box(s,"line"))
    b=im(s+"_brow"); a=b[...,3]; k=22 if s=="man" else 9
    wide=np.asarray(Image.fromarray((a*255).astype(np.uint8)).filter(ImageFilter.MaxFilter(3)).resize((1024,256))).astype(float)/255
    acc=np.zeros_like(wide)
    for d in range(-k,k+1): acc=np.maximum(acc,np.roll(wide,d,0)*(1-(abs(d)/(k+1))**2.2))
    b=np.concatenate([np.ones_like(b[...,:3])*.8,blur(acc,1.2)[...,None].clip(0,1)],2); put(s+"_brow",b,512*i,768,512,128,box(s,"brow"))
    # irises
    u0,v0,u1,v1=box(s,"iris",0); d=np.load(f"{H}/{s}.npz"); uv=d["iris0_uv"]; pic=np.zeros((256,512,4)); yy,xx=np.mgrid[0:256,0:512]; g=np.random.default_rng(4)
    for side in(0,1):
        w=uv[(uv[:,0]<.5)==(side==0)]; c=((w.min(0)+w.max(0))/2-np.array([u0,v0]))/np.array([u1-u0,v1-v0])*[512,256]; r=((w.max(0)-w.min(0))/2)/np.array([u1-u0,v1-v0])*[512,256]
        dx=(xx-c[0])/r[0]; dy=(yy-c[1])/r[1]; rr=np.hypot(dx,dy); an=np.arctan2(dy,dx)
        rays=sum(np.cos(an*n+g.uniform(0,6))*.5**i_ for i_,n in enumerate((13,23,37)))*.10
        L=.30+.52*((dy+.35)/1.35).clip(0,1)**1.1+rays*(rr>.3)*(rr<.85); L*=1-.72*((rr-.76)/.18).clip(0,1); L*=1-.90*(1-((rr-.30)/.07).clip(0,1)); L*=1-.55*((-dy-.15)/.6).clip(0,1)
        sz=.62 if s=="man" else .85; hi=np.exp(-(((dx+.26)/.22/sz)**2+((dy+.30)/.20/sz)**2)**2)+(.25 if s=="man" else .45)*np.exp(-(((dx-.30)/.16)**2+((dy-.42)/.11)**2)**2)
        al=(1-((rr-.90)/.07)).clip(0,1); on=al>0; pic[on]=np.stack([L.clip(0,1),hi.clip(0,1),np.zeros_like(L),al],2)[on]
    put(s+"_iris",pic,256*i,896,256,128); where[s+"_iris"][4:]=[u0,v0,u1-u0,v1-v0]
    w=np.ones((256,256,4)); v=np.linspace(0,1,256)[:,None]; sh=(.52+.42*np.clip((v-.12)/.42,0,1)); w[...,0]=sh*1.0; w[...,1]=sh*.965; w[...,2]=sh*.95; put(s+"_white",w,512+128*i,896,128,128); where[s+"_white"][4:]=list((lambda b:(b[0],b[1],b[2]-b[0],b[3]-b[1]))(box(s,"white",0)))
    m=im(s+"_mouth"); m[...,3]=1; put(s+"_mouth",m,768+128*i,896,128,128)
os.makedirs(OUT,exist_ok=True); Image.fromarray((A*255+.5).astype(np.uint8),"RGBA").save(f"{OUT}/face.png",optimize=True); json.dump({k_:[float(q_) for q_ in v_] for k_,v_ in where.items()},open(f"{H}/atlas.json","w"))
# ---------- detail: tiles. R strands of hair, G woven cloth with folds, B leather, A worn steel. 0.5 changes nothing
n=512; g=np.random.default_rng(9)
def tile(fx,fy,seed,oct=5,rough=.55):
    r=np.random.default_rng(seed); out=np.zeros((n,n)); f=np.fft.rfft2(r.normal(size=(n,n))); ky=np.fft.fftfreq(n)*n; kx=np.fft.rfftfreq(n)*n; q=np.hypot(kx[None]/fx,ky[:,None]/fy); f*=np.exp(-.5*(q)**2)*(1/(1+q))**rough; f[0,0]=0; out=np.fft.irfft2(f,(n,n)); return out/out.std()
yy,xx=np.mgrid[0:n,0:n]/n
hair=np.tanh(tile(60,1.6,1)*.75+tile(22,1.2,2)*.65); cloth=tile(5,2.2,3)*.55+tile(14,7,4)*.25; weave=(np.sin(xx*2*np.pi*96)*np.sin(yy*2*np.pi*96))*.22; fine=tile(120,120,5)*.18
cell=np.full((n,n),9.0); cell2=cell.copy()
for p in g.uniform(0,1,(420,2)):
    d=np.hypot((xx-p[0]+.5)%1-.5,(yy-p[1]+.5)%1-.5); cell2=np.minimum(cell2,np.maximum(cell,d)); cell=np.minimum(cell,d)
lea=((cell2-cell)*38).clip(0,1)-.6+tile(4,4,6)*.28; steel=tile(3,3,7)*.35+tile(150,2,8)*.16+tile(2,140,11)*.12
D=np.stack([.5+hair*.30,.5+(cloth+weave+fine)*.17,.5+lea*.30,.5+steel*.24],2).clip(0,1); Image.fromarray((D*255).astype(np.uint8),"RGBA").save(f"{OUT}/detail.png",optimize=True)
