"""Colour a canvas the way the shader does. ink.py is a scratch viewer."""
import sys, numpy as np
from PIL import Image
sys.path.insert(0,'tools/sprites'); sys.dont_write_bytecode=True
def lin(h): 
    v=np.array([int(h[i:i+2],16) for i in (0,2,4)])/255
    return np.where(v<=0.04045,v/12.92,((v+0.055)/1.055)**2.4)
def srgb(v):
    v=np.clip(v,0,1); return np.where(v<=0.0031308,v*12.92,1.055*v**(1/2.4)-0.055)
def colour(px,pal,eye='3f7fd0'):
    out=np.zeros(px.shape,np.uint8)
    slot=px[...,0]//16; sh=px[...,1]//16
    for s in range(16):
        for h in range(16):
            m=(px[...,3]>0)&(slot==s)&(sh==h)
            if not m.any(): continue
            if s==0 and h>10: c=np.array({11:(.148,.003,.007),12:(.479,.009,.014),13:(.073,.04,.02),14:(.073,.04,.02),15:(.95,.94,.92)}[h])
            else:
                base=lin(pal[s]); 
                if s==0 and h in(1,2,3): base=lin(eye)*{1:.28,2:1.0,3:2.1}[h]; c=base
                else:
                    d=max(0,min(1,(8-h)/8)); c=base*2**((h-8)*.34)*(1-d*np.array([.18,.08,-.30]))
            out[m]=[*(srgb(c)*255).astype(int),255]
    return out
