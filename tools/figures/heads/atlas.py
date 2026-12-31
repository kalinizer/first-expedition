"""Paints assets/figures/skin/face.png (faces, lashes, brows, irises) and detail.png (what cloth, leather, hair and steel look like from near).
Where each part of a face lies in it is written to heads/atlas.json for vhead.py. R of the irises is how much of the person's colour, G is light."""
import os,json,numpy as np
from PIL import Image,ImageFilter,ImageDraw
H=os.path.dirname(os.path.abspath(__file__)); OUT=os.path.join(H,"../../../assets/figures/skin"); N=1024
im=lambda n:np.asarray(Image.open(f"{H}/{n}.png").convert("RGBA")).astype(float)/255
A=np.zeros((N,N,4)); where={}
def put(name,pic,x,y,w,h,uv=(0,0,1,1)):
    u0,v0,u1,v1=uv; ph,pw=pic.shape[:2]; c=pic[int(v0*ph):int(np.ceil(v1*ph)),int(u0*pw):int(np.ceil(u1*pw))]
    a=c[...,3:]; pre=np.concatenate([c[...,:3]*a,a],2); r=np.stack([np.asarray(Image.fromarray(pre[...,i].astype(np.float32)).resize((w,h),Image.LANCZOS)) for i in range(4)],2).clip(0,1)
    r[...,:3]=np.where(r[...,3:]>.004,r[...,:3]/np.maximum(r[...,3:],.004),r[...,:3]); A[y:y+h,x:x+w]=r.clip(0,1); where[name]=[x/N,y/N,w/N,h/N,u0,v0,u1-u0,v1-v0]
def blur(a,r): return np.asarray(Image.fromarray((a.clip(0,1)*255).astype(np.uint8)).filter(ImageFilter.GaussianBlur(r))).astype(float)/255
def box(sex,k,pad=.006):
    d=np.load(f"{H}/{sex}.npz"); u=np.concatenate([d[q] for q in d if q.startswith(k) and q.endswith("_uv")]); return max(0,u[:,0].min()-pad),max(0,u[:,1].min()-pad),min(1,u[:,0].max()+pad),min(1,u[:,1].max()+pad)
for i,s in enumerate(("man","woman")):
    # skin: how much lighter or redder than the person's own colour. The mean of the cheeks is 0.8, so there is room above it
    p=im(s+"_skin"); ref=np.median(p[520:760,250:420,:3].reshape(-1,3),0); q=p.copy(); q[...,:3]=(p[...,:3]/ref)
    lum=q[...,:3].mean(2,keepdims=True); q[...,:3]=lum+(q[...,:3]-lum)*.85; q[...,:3]=(q[...,:3]*.8).clip(0,1); q[...,3]=1
    # lips: a little body under the line, since these are grown people
    yy,xx=np.mgrid[0:1024,0:1024]; my=.755*1024; hw=(62 if s=="man" else 58)
    t=((xx-512)/hw); up=np.exp(-((yy-(my-7+3*np.abs(t)))/7.0)**2)*(np.abs(t)<1)*(1-t**2).clip(0,1)**.5; lo=np.exp(-((yy-(my+13))/9.5)**2)*(np.abs(t)<.8)*(1-(t/.8)**2).clip(0,1)**.5
    m=((up*(.30 if s=="man" else .62)+lo*(.24 if s=="man" else .60)))[...,None].clip(0,1); q[...,:3]*=1-m*np.array([.12,.34,.30])
    put(s+"_skin",q,512*i,0,512,512)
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
        hi=np.exp(-(((dx+.30)/.22)**2+((dy+.36)/.20)**2)**2)+.55*np.exp(-(((dx-.30)/.16)**2+((dy-.42)/.11)**2)**2)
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
