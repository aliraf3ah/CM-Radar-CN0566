import os
import numpy as np, sys
sys.path.insert(0,os.path.dirname(os.path.abspath(__file__)))
from verify import *
names=['empty_scene','1_target_45m']+[f'2_targets_{d}m' for d in (15,10,9,8,7,6,5)]
def realign(S):
    raw=S['raw_iq'].astype(complex); code=S['tx_code'].ravel(); tf=np.conj(np.fft.fft(code))
    for k in range(raw.shape[0]):
        a=np.abs(np.fft.ifft(np.fft.fft(raw[k],axis=1)*tf,axis=1).mean(0))
        if a[299]>a[1]: raw[k]=np.roll(raw[k],1,axis=1)
    S=dict(S); S['raw_iq']=raw; return S
def online(S):
    w,P,vel,rng=proc(S); bg=S['bg_power'].T.astype(float)
    M=P.shape[1]; vr=np.arange(M//2-128,M//2+128)
    rc=np.r_[np.arange(288,300),np.arange(120)]
    res=[]
    for k in range(P.shape[0]):
        p=P[max(0,k-3):k+1].mean(0)
        dl=np.clip(10*np.log10((p+1e-12)/(bg+1e-12)),-5,30); lin=10**(dl/10)
        d,_=cfar(lin[np.ix_(vr,rc)]); res.append((dl[np.ix_(vr,rc)][:,12:],d[:,12:],p[np.ix_(vr,rc)][:,12:]))
    return vel[vr],rng[rc][12:],res
if __name__=="__main__":
 for n in names:
     S=realign(loadmat(f'{D}PMCW_data/PMCW_{n}.mat'))
     vel,rng,res=online(S); v0=np.argmin(np.abs(vel)); sel=(rng>=15)&(rng<=75)
     zs=[str(np.round(rng[d[v0]&(rng<=80)],0).astype(int).tolist()) for dl,d,p in res]
     far=[int((d.any(0)&(rng>80)).sum()) for dl,d,p in res]
     dl,d,p=res[9]
     print(f'{n}: zero-v det per frame: {" ".join(zs)}  far-range det cols: {far}')
     print('    f10 Δ :',' '.join(f'{r:.0f}:{x:.1f}' for r,x in zip(rng[sel],dl[v0,sel])))
     print('    f10 P :',' '.join(f'{r:.0f}:{10*np.log10(x):.0f}' for r,x in zip(rng[sel],p[v0,sel])))
