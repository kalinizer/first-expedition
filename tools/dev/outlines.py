"""How different people are as black shapes: outlines.py <sheet.png> <columns> <rows>. Same height, feet together; share of the two shapes that is not common."""
import sys
import numpy as np
from PIL import Image
im=np.asarray(Image.open(sys.argv[1]).convert("RGB")).astype(int); c,r=int(sys.argv[2]),int(sys.argv[3]); back=im[2,2]; mask=(abs(im-back).sum(2)>24)
cols=mask.any(0); H,W=mask.shape; got=[]
for j in range(r):
    band=mask[H*j//r:H*(j+1)//r]
    for i in range(c):
        q=band[:,W*i//c:W*(i+1)//c]
        if q.sum()<500: continue
        y,x=np.nonzero(q); q=q[y.min():y.max()+1,x.min():x.max()+1]; n=Image.fromarray((q*255).astype("uint8")); n=n.resize((max(1,round(n.width*200/n.height)),200)); a=np.asarray(n)>127
        o=np.zeros((200,500),bool); m=int(np.nonzero(a[150:])[1].mean()); o[:,250-m:250-m+a.shape[1]]=a; got.append(o)
d=sorted((1-(a&b).sum()/(a|b).sum(),i,k) for i,a in enumerate(got) for k,b in enumerate(got) if i<k)
print(len(got),"shapes; least different %.0f %% (%d and %d), middle %.0f %%"%(d[0][0]*100,d[0][1]+1,d[0][2]+1,d[len(d)//2][0]*100))
