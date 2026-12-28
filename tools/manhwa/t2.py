from face2 import *
p=Pen(1500,760,1.0,'3b4250')
for i,(m) in enumerate((0,1)):
    p.push(330+720*i,150); hair_back(p,20+60*i); neck(p); head(p,mouth=m); hair_front(p,20+60*i); p.pop()
p.save('/tmp/h2.png')
