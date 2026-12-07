import os
import sys; sys.path.insert(0,os.path.dirname(os.path.abspath(__file__)))
from gen import *
def proc_fmcw(S,rwin):
    raw=S['raw_iq'].astype(complex); fs=float(np.ravel(S['sample_rate'])[0]); sf=float(np.ravel(S['signal_freq'])[0])
    bw=float(np.ravel(S['chirp_BW'])[0]); ramp=float(np.ravel(S['ramp_time_us'])[0])*1e-6; pri=float(np.ravel(S['PRI_ms'])[0])*1e-3; fo=float(np.ravel(S['output_freq'])[0])
    F,M,N=raw.shape; beat=(np.arange(N)-N//2)*fs/N; rng=(beat-sf)*c/(2*bw/ramp); vel=(np.arange(M)-M//2)/(pri*M)*(c/fo)/2
    rw=(np.hanning(N) if rwin=='hann' else np.ones(N))[None,:]; dw=np.hanning(M)[:,None]
    P=np.array([np.abs(np.fft.fftshift(np.fft.fft(np.fft.fft(raw[k]*rw*dw,axis=1),axis=0),axes=(0,1)))**2 for k in range(F)])
    return P,vel,rng
E=loadmat(f'{D}FMCW_data/FMCW_empty_scene.mat'); Pe,_,_=proc_fmcw(E,'rect'); bg=Pe.mean(0)
for n in ['empty_scene','1_target_45m']+[f'2_targets_{d}m' for d in (15,10,9,8,7,6,5)]:
    S=loadmat(f'{D}FMCW_data/FMCW_{n}.mat'); P,vel,rng=proc_fmcw(S,'rect')
    M=len(vel); rows=np.arange(M//2-128,M//2+128); v0=np.argmin(abs(vel)); res=[]
    for k in range(10):
        p=P[max(0,k-3):k+1].mean(0); dl=np.clip(10*np.log10((p+1e-12)/(bg+1e-12)),-5,30); lin=10**(dl/10)
        det=np.zeros_like(dl,bool); d,_=cfar(lin[rows]); det[rows]=d; det[:,rng<10]=False
        pdb=10*np.log10(p[rows]+1e-12); det[rows]&=pdb>=pdb.max(0)-30
        res.append(np.round(rng[det[v0]&(rng>=0)&(rng<=80)],1).tolist())
    sel=(rng>15)&(rng<75)
    print(n,'f7 det:',res[6],' f3:',res[2]); print('   Δ f7:',' '.join(f'{r:.0f}:{x:.1f}' for r,x in zip(rng[sel],dl[v0,sel])))
    praw=P[3:7].mean(0)[v0]; print('   raw dB:',' '.join(f'{r:.0f}:{10*np.log10(x):.0f}' for r,x in zip(rng[sel],praw[sel])))
