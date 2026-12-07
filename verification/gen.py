import os
import numpy as np, sys
sys.path.insert(0,os.path.dirname(os.path.abspath(__file__)))
from verify import *
from run4 import realign
def offline(S,rmax=400,vmin=-100,vmax=100,region='live'):
    w,P,vel,rng=proc(S); bg=S['bg_power'].T.astype(float)
    npre=0
    if region=='live':
        M=len(vel); rows=np.arange(M//2-128,M//2+128)
        if w=='PMCW': N=len(rng); cols=np.r_[np.arange(N-12,N),np.arange(120)]; npre=12
        else: cols=np.arange(len(rng))
    else:
        rows=np.where((vel>=vmin)&(vel<=vmax))[0]; cols=np.where((rng>=0)&(rng<=rmax))[0]
    out=[]
    for k in range(P.shape[0]):
        p=P[max(0,k-3):k+1].mean(0)
        dl=np.clip(10*np.log10((p+1e-12)/(bg+1e-12)),-5,30); lin=10**(dl/10)
        det=np.zeros_like(dl,bool); thr=np.full_like(dl,np.nan)
        d,t=cfar(lin[np.ix_(rows,cols)]); det[np.ix_(rows,cols[npre:])]=d[:,npre:]; thr[np.ix_(rows,cols[npre:])]=t[:,npre:]
        det[:,rng<10]=False
        pdb=10*np.log10(p[rows,:]+1e-12); det[rows,:]&=pdb>=pdb.max(0)-30
        out.append(dict(dl=dl,det=det,thr=thr,p=p))
    return w,vel,rng,out
