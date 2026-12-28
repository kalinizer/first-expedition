from view import *
from PIL import ImageDraw, ImageFont
import json, subprocess
meta=json.loads(subprocess.check_output(['git','-C','/home/user/game','show','main:assets/sprites.json']))
old=np.array(Image.open('/tmp/old.png').convert('RGBA'))
def oldfig(parts,pal,st,f):
    img=np.zeros((48,48,4),np.uint8)
    for n in parts:
        i=meta['variants'][n]*meta['frames_per_view']*2+meta['states'][st][0]+f
        x,y=i%meta['cols']*48,i//meta['cols']*48
        px=old[y:y+48,x:x+48].copy(); px[...,1]=8*16+8
        q=colour(px,pal); m=px[...,3]>0; img[m]=q[m]
    return img
GOB=["1a1420","38502a","5f8436","93b14c","38502a","5f8436","93b14c","4a2f28","75493a","9c6a4d","5a4d3a","c7b98f","4f5661","a7b0ba","5e432c","f7d046"]
HERO=["1a1420","a8624a","e0a07c","ffd8b4","4a3b30","8a6c48","c79f62","2c4038","45675a","6f9a80","3d3038","d8b98a","5a6472","b9c4cf","6b4a2f","fbbf24"]
T,D,S,ST=people.dress_up("tunic"),people.dress_up("dress"),held.weapon("sword"),held.weapon("staff")
new=[fig([T,anime.head("spiky"),S],HERO,"idle",0,False,eye="c98a2c"),fig([D,anime.head("long"),ST],GIRL,"idle",0,False,eye='4fb06a'),fig([monsters.goblin("plain"),anime_gob.goblin_head("plain"),held.weapon("club")],GOB,"idle",0,False),
     fig([T,anime.head("spiky"),S],HERO,"weapon_swing",4,False,eye="c98a2c"),fig([monsters.goblin("plain"),anime_gob.goblin_head("plain"),held.weapon("club")],GOB,"weapon_swing",4,False)]
body="body_robe" if "body_robe" in meta['variants'] else "body_tunic"
o=[oldfig(["body_tunic","head_spiky","main_sword"],HERO,"idle",0),oldfig(["body_robe","head_long","main_staff"],GIRL,"idle",0),oldfig(["body_goblin","head_goblin","main_club"],GOB,"idle",0),
   oldfig(["body_tunic","head_spiky","main_sword"],HERO,"weapon_swing",2),oldfig(["body_goblin","head_goblin","main_club"],GOB,"weapon_swing",2)]
def crop(i):
    ys,xs=np.nonzero(i[...,3]); return i[ys.min():ys.max()+1,xs.min():xs.max()+1]
W,H=1600,1240
out=Image.new('RGB',(W,H),(38,43,48)); d=ImageDraw.Draw(out)
F=lambda n:ImageFont.truetype('/usr/share/fonts/opentype/inter/InterDisplay-Medium.otf',n)
def put(i,cx,foot,h):
    i=crop(i); k=h
    im=Image.fromarray(i); im=im.resize((round(i.shape[1]*k),round(i.shape[0]*k)),0); out.paste(im,(round(cx-im.width/2),round(foot-im.height)),im)
cols=[190,470,750,1060,1360]
d.rectangle([0,470,W,980],fill=(52,60,58))
d.text((40,24),"Before",font=F(30),fill=(200,208,216)); d.text((24,500),"New",font=F(30),fill=(255,255,255)); d.text((40,1000),"New, at the size they have in a fight",font=F(26),fill=(200,208,216))
for x,i in zip(cols,o): put(i,x+60,440,8)
for x,i in zip(cols,new): put(i,x+60,965,4)
for x,i in zip(cols,new): put(i,x+60,1225,1.6)
out.save('/home/user/shots_s1/anime_sample.png')
