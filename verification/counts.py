import os
import sys; sys.path.insert(0,os.path.dirname(os.path.abspath(__file__)))
from gen import *
def clusters(r):
    if len(r)==0: return []
    cl=[[r[0]]]
    for x in r[1:]:
        if x-cl[-1][-1]<=6: cl[-1].append(x)
        else: cl.append([x])
    return cl
for w in ('PMCW','FMCW'):
    for d in (15,10,9,8,7,6,5):
        S=loadmat(f'{D}{w}_data/{w}_2_targets_{d}m.mat')
        if w=='PMCW': S=realign(S)
        _,vel,rng,out=offline(S); v0=np.argmin(abs(vel)); dr=rng[1]-rng[0]
        cf=[];pf=[];dips=[]
        for o in out:
            r=rng[o['det'][v0]&(rng>=10)&(rng<=80)]
            cl=clusters(list(r))
            near=45-d
            ok=lambda c,R: min(abs(np.array(c)-R))<=dr*1.01
            cf.append(len(cl)>=2 and any(ok(c,near) for c in cl) and any(ok(c,45) for c in cl) and not any(ok(c,near) and ok(c,45) for c in cl))
            prof=o['dl'][v0]
            # peaks within +-1 bin of each board
            def pk(R):
                idx=np.where(abs(rng-R)<=dr*1.01)[0]; i=idx[np.argmax(prof[idx])]; return i
            i1,i2=sorted([pk(near),pk(45)])
            if i2-i1>=2:
                val=prof[i1+1:i2].min(); dip=min(prof[i1],prof[i2])-val
                islocal=prof[i1]>=prof[i1+1] and prof[i2]>=prof[i2-1]
            else: dip=0; islocal=False
            pf.append(dip>=3 and islocal); dips.append(round(dip,1))
        print(f'{w} {d:2d} m: CFAR pass {sum(cf)}/10 {["x" if c else "." for c in cf]}  profile pass {sum(pf)}/10  dips {dips}')
# empty-scene residuals and detections
for w in ('PMCW','FMCW'):
    S=loadmat(f'{D}{w}_data/{w}_empty_scene.mat')
    if w=='PMCW': S=realign(S)
    _,vel,rng,out=offline(S)
    M=len(vel); rows=np.arange(M//2-128,M//2+128); cols=np.where((rng>=10)&(rng<=595 if w=='PMCW' else rng>=10))[0]
    dets=[int(o['det'].sum()) for o in out]
    res=np.array([o['dl'][np.ix_(rows,cols)] for o in out[3:]])
    v0=np.argmin(abs(vel)); z=np.array([o['dl'][v0,cols] for o in out[3:]])
    print(w,'empty (whole CFAR region 10-595 m; see check2.py for the 10-400 m counts in the paper): detections per frame',dets,' cells tested per frame',len(rows)*len(cols),
      ' Δ rms(all, f4-10) %.2f dB, max %.1f; zero-vel 10-80 m max |Δ| %.2f'%(np.sqrt((res**2).mean()),res.max(),np.abs(z[:, (rng[cols]<=80)]).max()))
