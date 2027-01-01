"""What the years and the razor leave on a face, as masks over the picture of it (512 x 512, the whole face from the front). Numbers only, no sample of anybody's.
  python tools/hero/signs.py            writes assets/star/signs.png and assets/star/signs2.png
signs: red the whole beard, green what grows over the lip, blue the chin. signs2: red the lines of age, green freckles, blue a burn that has healed."""
import numpy as np
from PIL import Image, ImageDraw, ImageFilter
N=1024; Y,X=np.mgrid[0:N,0:N].astype(float); D=np.abs(X-512); g=np.random.default_rng(11); st=lambda a,b,x: (lambda t:t*t*(3-2*t))(np.clip((x-a)/(b-a),0,1))
soft=lambda a,r: np.asarray(Image.fromarray((np.clip(a,0,1)*255).astype(np.uint8)).filter(ImageFilter.GaussianBlur(r))).astype(float)/255
def strokes(many,long,wide,lean):
    """Hair drawn with a pen: short strokes that fall down and outwards."""
    im=Image.new("L",(N,N),0); d=ImageDraw.Draw(im)
    for x,y in zip(g.uniform(20,1004,many),g.uniform(540,1010,many)):
        s=(x-512)/512; l=long*g.uniform(.6,1.3); a=s*lean+g.normal(0,.16); pts=[(x+np.sin(a*(1+.5*t))*l*t,y+np.cos(a)*l*t) for t in np.linspace(0,1,5)]
        d.line(pts,fill=int(g.uniform(120,255)),width=wide)
    return np.asarray(im).astype(float)/255
top=np.interp(D,[0,60,92,125,200,300,380,425,470],[812,806,792,752,772,770,690,560,520])          # where the beard begins, from the middle to the ear
zone=st(-10,16,Y-top)*(1-st(930,1000,Y))*(1-st(440,475,D))*(1-st(840,900,Y)*st(300,340,D)); low=st(806,826,Y)*(1-st(930,990,Y))*(1-st(92,128,D+np.maximum(Y-850,0)*.35))
lip=np.interp(D,[0,10,50,95,118],[736,728,732,752,792]); tache=st(-3,9,Y-lip)*(1-st(762,772,Y-np.clip(D-70,0,60)*.9))*(1-st(104,126,D))*(.55+.45*st(2,16,D)); join=st(84,98,D)*(1-st(112,130,D))*st(735,765,Y)*(1-st(860,900,Y))
pen=strokes(15000,34,2,.9); fine=strokes(9000,20,2,1.1); k=lambda m,p: np.clip(soft(m,3)*(.50+.62*p),0,1)
beard,over,chin=k(zone,pen),k(tache,fine),k(np.maximum(low,join*.9),pen)
def line(pts,wide,much):
    im=Image.new("L",(N,N),0); d=ImageDraw.Draw(im)
    P=np.array(pts,float); t=np.linspace(0,1,40)[:,None]; q=(1-t)**2*P[0]+2*t*(1-t)*P[1]+t*t*P[2]
    for s in(1,-1):
        for i in range(39):
            w=wide*np.sin(np.pi*(i+1)/40)**.7; a,b=q[i].copy(),q[i+1].copy(); a[0]=512+s*(a[0]-512); b[0]=512+s*(b[0]-512); d.line([tuple(a),tuple(b)],fill=255,width=max(1,int(round(w))))
    return soft(np.asarray(im)/255.,1.6)*much
age=np.zeros((N,N))
for p,w,m in [([(556,690),(590,715),(622,772)],7,.95),([(594,604),(655,640),(735,612)],6,.75),([(600,622),(650,655),(700,640)],4,.35),([(752,548),(780,545),(806,530)],4,.7),([(752,560),(782,566),(806,568)],4,.7),
    ([(512,372),(600,352),(690,372)],5,.55),([(512,336),(590,320),(665,336)],4,.42),([(520,452),(528,470),(526,492)],5,.55),([(604,796),(620,818),(616,846)],5,.5)]: age=np.maximum(age,line(p,w,m))
age=np.maximum(age,.28*soft(np.exp(-((D-150)/70)**2-((Y-730)/60)**2),4))          # the cheek falls in a little
im=Image.new("L",(N,N),0); d=ImageDraw.Draw(im)
for _ in range(150):
    x,y=g.normal(0,135),g.normal(655,38); r=g.uniform(2.2,5.2)*(1-.3*abs(x)/300)
    if abs(x)<270 and 600<y<735: d.ellipse([512+x-r,y-r*.85,512+x+r,y+r*.85],fill=int(g.uniform(110,230)))
spots=soft(np.asarray(im)/255.,1.2)
n=sum(soft(g.random((N,N)),r)*w for r,w in((34,3.),(18,1.1),(7,.2))); n=(n-n.mean())/n.std(); E=np.hypot((X-742)/150,(Y-735)/165); burn=st(.25,-.35,E-1+n*.16)*np.clip(.62+.20*n,.3,1); rim=np.exp(-((E-1+n*.16)/.10)**2)*.35; burn=np.clip(np.maximum(burn,rim),0,1)
def save(c,to): Image.fromarray((np.stack(c,-1).clip(0,1)*255).astype(np.uint8)).resize((512,512),Image.LANCZOS).save("assets/star/"+to)
save([beard,over,chin],"signs.png"); save([age,spots,burn],"signs2.png")
