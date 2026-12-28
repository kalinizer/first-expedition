import sys
from fig import *
from pix import *
import stamp
from PIL import Image
H=128; u=1010/H; n=8; k=n/u; lw=1.6
def hair_on_top(p,x,y,r,w,s=.372):
    p.push(x,y,r,s); p.push(-6,-482); lw,p.lw=p.lw,.8/s; F.hair_front(p,wind=w); p.lw=lw; p.pop(); p.pop()
a=edge(clean(cells(flat(stand,1000,1160,k,lw),n)))
b=edge(clean(cells(flat(lambda p:attack(p,False),1580,1160,k,lw),n)))
def face(a,st,x,y,r,dx=0,dy=0):
    q=stamp.at((44,212),x,y,r,.372,u); print(q)
    return stamp.put(a,st,q[0]+dx,q[1]+dy)
face(a,stamp.CALM,500,262,2); face(b,stamp.SHOUT,782,408,10)
np.save('/tmp/a.npy',a); np.save('/tmp/b.npy',b)
h=max(a.shape[0],b.shape[0]); c=np.full((h,a.shape[1]+b.shape[1]),-1); c[:a.shape[0],:a.shape[1]]=a; c[:b.shape[0],a.shape[1]:]=b
show(c,'/tmp/p4.png',5)
i=Image.open('/tmp/p4.png'); d=Image.new('RGB',(1500,620)); d.paste(i.crop((220,20,420,190)).resize((740,629),0),(0,0)); d.paste(i.crop((1040,110,1240,280)).resize((740,629),0),(760,0)); d.save('/tmp/hd.png')
