import os
import numpy as np, sys, json
from scipy.io import loadmat
from scipy.ndimage import convolve
import os
D=os.environ.get('EE497_DATA', os.path.join(os.path.dirname(os.path.abspath(__file__)),'..','data'))+os.sep
c=3e8
def proc(S):
    raw=S['raw_iq'].astype(np.complex128)
    if 'tx_code' in S:
        code=S['tx_code'].ravel(); fs=float(np.ravel(S['sample_rate'])[0]); fo=float(np.ravel(S['output_freq'])[0])
        F,M,N=raw.shape; rng=np.arange(N)/fs*c/2; PRF=fs/N
        vel=(np.arange(M)-M//2)*PRF/M*(c/fo)/2
        w=np.hanning(M)[:,None]; tf=np.fft.fft(code,N)
        P=[]
        for k in range(F):
            m=np.fft.ifft(np.fft.fft(raw[k],N,axis=1)*np.conj(tf),axis=1)*w
            P.append(np.abs(np.fft.fftshift(np.fft.fft(m,axis=0),axes=0))**2)
        return 'PMCW',np.array(P),vel,rng
    fs=float(np.ravel(S['sample_rate'])[0]); sf=float(np.ravel(S['signal_freq'])[0]); bw=float(np.ravel(S['chirp_BW'])[0]); ramp=float(np.ravel(S['ramp_time_us'])[0])*1e-6
    pri=float(np.ravel(S['PRI_ms'])[0])*1e-3; fo=float(np.ravel(S['output_freq'])[0])
    F,M,N=raw.shape; slope=bw/ramp
    beat=(np.arange(N)-N//2)*fs/N; rng=(beat-sf)*c/(2*slope)
    vel=(np.arange(M)-M//2)/(pri*M)*(c/fo)/2
    rw=np.hanning(N)[None,:]; dw=np.hanning(M)[:,None]
    P=[]
    for k in range(F):
        d=raw[k]*rw*dw
        P.append(np.abs(np.fft.fftshift(np.fft.fft(np.fft.fft(d,axis=1),axis=0),axes=(0,1)))**2)
    return 'FMCW',np.array(P),vel,rng
def cfar(m,g=4,t=8,pfa=1e-4):
    W=2*(t+g)+1; k=np.ones((W,W)); k[t:t+2*g+1,t:t+2*g+1]=0; n=k.sum(); k/=n
    a=n*(pfa**(-1/n)-1); thr=a*convolve(m,k,mode='wrap'); return m>thr,thr
def matlab_like(S,rmax=400,vmin=-100,vmax=100):
    w,P,vel,rng=proc(S); bg=S['bg_power'].T.astype(float)
    out=[]
    rows=np.where((vel>=vmin)&(vel<=vmax))[0]; cols=np.where((rng>=0)&(rng<=rmax))[0]
    for k in range(P.shape[0]):
        p=P[max(0,k-3):k+1].mean(0)
        dl=np.clip(10*np.log10((p+1e-12)/(bg+1e-12)),-5,30); lin=10**(dl/10)
        det=np.zeros_like(dl,bool); sub=lin[np.ix_(rows,cols)]
        d,thr=cfar(sub); det[np.ix_(rows,cols)]=d
        det[:,rng<10]=False
        pdb=10*np.log10(p[rows,:]+1e-12); det[rows,:]&=pdb>=pdb.max(0)-30
        out.append((dl,det,p))
    return w,vel,rng,out
