from pix import *; from fxpix import *
from PIL import Image
a=np.load('/tmp/a.npy'); b=np.load('/tmp/b.npy'); f=np.load('/tmp/bust.npy')
W,H=530,208
def bg(top,bot):
    t=np.linspace(0,1,H)[:,None,None]; g=np.array(h2(top))*(1-t)+np.array(h2(bot))*t
    g=np.round(np.broadcast_to(g,(H,W,3))); return g.astype(np.uint8)
im=Image.fromarray(bg('2b3346','2b3346')).convert('RGBA')
im.paste((27,32,46,255),(0,184,W,H))
s=np.full((208,250),-1); s=over(s,b,20,45)
# u=7.89: slash centre at (800,520)/u
sl=crescent(250,230,20+101,45+66,81,.42,-205,16,19,-12)
s=over(sl[:208],b,20,45)
im.alpha_composite(Image.fromarray(rgba(a)),(146,45)) ; im.alpha_composite(Image.fromarray(rgba(s)),(278,0))
card=Image.fromarray(np.zeros((H,150,3),np.uint8)).convert('RGBA')
p=Image.new('RGBA',(128,157),(43,52,74,255))
for y in range(157):
    c=[int(p*(1-y/157)+q*y/157)//5*5 for p,q in zip((38,46,70),(92,58,62))]; p.paste((*c,255),(0,y,128,y+1))
p.alpha_composite(Image.fromarray(rgba(f)))
fr=Image.new('RGBA',(134,163),(176,138,74,255)); fr.paste((20,17,28,255),(1,1,133,162)); fr.paste(p,(3,3)); im.paste(fr,(12,20))
im.convert('RGB').resize((W*4,H*4),0).save('/tmp/sheet.png'); print(a.shape,b.shape)
