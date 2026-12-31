"""Shapes the heads of goblins and hobgoblins on the points of the body itself, before anything is cut from it. Run by cast.py right after the body stands."""
_ear={s:np.linalg.norm(T(f"ears/{s}-ear-scale-incr"),axis=1) for s in "lr"}; _e={s:(W[14598:14670] if s=="l" else W[14670:14742]).mean(0) for s in "lr"}; _ez=(_e["l"][2]+_e["r"][2])/2; _ey=(_e["l"][1]+_e["r"][1])/2; _hw=w8[:,BONES.index("head")]
sm=lambda a,b,x:(lambda t:t*t*(3-2*t))(np.clip((x-a)/(b-a),0,1))
def pull_ears(long,back,up_,droop=0.0,wide=1.0):
    for s,sg in(("l",1),("r",-1)):
        r=_ear[s]/_ear[s].max(); i=np.where(r>.02)[0]; c=W[i][r[i]<.25].mean(0) if (r[i]<.25).any() else W[i].mean(0); d=np.array([sg*1.0,back,up_]); d/=np.linalg.norm(d)
        for j in i:
            q=W[j]-c; hi=np.clip((q[2]/(.034*k)+.6)/1.6,0,1); t=r[j]; reach=long*k*(t**1.25)*(.30+.70*math.exp(-((hi-.70)/.42)**2)); W[j]=c+q*np.array([1,1,wide])+d*reach+np.array([0,.0,-droop*k*(reach/(long*k))**2])
def goblin():
    x,y,z=W[:,0]/k,(W[:,1]-_ey)/k,(W[:,2]-_ez)/k; f=_hw*(1-sm(-.02,.05,y)); a=np.abs(x)
    y=y+_hw*sm(.02,.12,z)*(.035*(1-sm(.0,.08,y)))                                      # the brow slopes back
    y=y-f*.016*np.exp(-((z+.075)/.030)**2-(a/.045)**2)                                  # the jaws come forward
    y=y-f*.008*np.exp(-((z-.024)/.010)**2-((a-.030)/.034)**2)                          # a shelf over the eyes
    x=x*(1+_hw*.10*np.exp(-((z+.050)/.030)**2)*(1-sm(.02,.08,y)))
    W[:,0]=x*k; W[:,1]=y*k+_ey; W[:,2]=z*k+_ez; pass
def brute(big=1.0):
    x,y,z=W[:,0]/k,(W[:,1]-_ey)/k,(W[:,2]-_ez)/k; f=_hw*(1-sm(-.02,.05,y)); a=np.abs(x)
    y=y-f*.012*big*np.exp(-((z-.026)/.012)**2-((a-.030)/.036)**2); y=y-f*.020*big*np.exp(-((z+.105)/.030)**2-(a/.050)**2); x=x*(1+_hw*(.17*big*np.exp(-((z+.072)/.026)**2)-.16*sm(-.095,-.135,z))*(1-sm(.03,.09,y))); x=x*(1+f*.09*np.exp(-((z+.018)/.016)**2)*sm(.03,.055,a))
    n_=np.exp(-(a/.030)**2-((z+.043)/.016)**2)*f*(y<-.0); x=x*(1+.55*n_); y=y+.007*n_-.006*f*np.exp(-(a/.010)**2-((z+.012)/.020)**2); z=z+.004*n_
    z=z+f*.020*big*sm(-.088,-.150,z)-f*.006*np.exp(-((z-.020)/.012)**2-(a/.014)**2)+f*.004*np.exp(-((z-.030)/.012)**2-((a-.050)/.016)**2)         # a short heavy chin, and a scowl
    y=y+_hw*sm(.03,.12,z)*.022*(1-sm(0,.08,y))
    W[:,0]=x*k; W[:,1]=y*k+_ey; W[:,2]=z*k+_ez; pass
goblin() if GOB else brute(1.0 if HOB else 1.25)
