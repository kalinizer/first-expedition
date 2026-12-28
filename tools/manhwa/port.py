import sys
from fig import *
from pix import *
import face2 as F
def bust(p):
    """Head space units; the shoulders are the same torso drawn at the head's scale."""
    s=1/.372
    p.push(330,120)
    W.scarf(p,[(-120,560),(-230,520),(-330,600),(-460,540)],w=110)
    F.hair_back(p,30); F.neck(p)
    p.push(6,482,-2,s); lw=p.lw; p.lw=lw/s*1.1
    arm(p,(112,36),(150,160),(150,240),'222b3a',True)
    torso(p,0,0,0)
    arm(p,(-96,40),(-130,160),(-130,260),COAT['base'],rim=('7b9693',1.3,5,0))
    pauldron(p,-100,34,-14,.95); p.lw=lw
    p.pop()
    lw=p.lw
    F.head(p,mouth=0,iris='5aa8f0'); F.hair_front(p,30)
    p.pop()
if __name__=='__main__':
    p=Pen(700,860,1,'2b3140'); bust(p); p.save('/tmp/bust.png')
    PX=128; u=700/PX*1.0; n=8
    a=edge(clean(cells(flat(bust,700,860,n/u,1.5),n,ink_at=.40),1))
    import stamp
    for st,x,y in ((stamp.P_NEAR,-34,212),(stamp.P_FAR,78,210),(stamp.P_MOUTH,43,331),(stamp.P_NOSE,46,284)):
        stamp.put(a,st,(330+x)/u,(120+y)/u)
    np.save('/tmp/bust.npy',a); print(a.shape)
    show(a,'/tmp/bustp.png',6,bg=(43,49,64))
