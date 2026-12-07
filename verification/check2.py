import os
import sys; sys.path.insert(0,os.path.dirname(os.path.abspath(__file__)))
from gen import *
from scipy.ndimage import convolve
names=['empty_scene','1_target_45m']+[f'2_targets_{d}m' for d in (15,10,9,8,7,6,5)]
# 1. cropped vs full-map CFAR decisions on displayed cells (PMCW)
tot=0; diff=0
for n in names:
    S=realign(loadmat(f'{D}PMCW_data/PMCW_{n}.mat')); w,P,vel,rng=proc(S); bg=S['bg_power'].T.astype(float)
    M=len(vel); rows=np.arange(M//2-128,M//2+128); cols=np.r_[np.arange(288,300),np.arange(120)]
    disp_r=np.where(np.abs(vel)<=100)[0]; disp_c=np.where(rng<=400)[0]
    for k in range(10):
        p=P[max(0,k-3):k+1].mean(0); lin=10**(np.clip(10*np.log10((p+1e-12)/(bg+1e-12)),-5,30)/10)
        dfull,_=cfar(lin)
        dc,_=cfar(lin[np.ix_(rows,cols)]); dcrop=np.zeros_like(dfull); dcrop[np.ix_(rows,cols[12:])]=dc[:,12:]
        a=dfull[np.ix_(disp_r,disp_c)]; b=dcrop[np.ix_(disp_r,disp_c)]
        tot+=a.size; diff+=(a!=b).sum()
print('PMCW displayed cells compared',tot,'differences',diff)
# 2. empty-scene counts on displayed region 10-400 m, |v|<=100
for w in ('PMCW','FMCW'):
    S=loadmat(f'{D}{w}_data/{w}_empty_scene.mat')
    if w=='PMCW': S=realign(S)
    _,vel,rng,out=offline(S)
    r=np.where(np.abs(vel)<=100)[0]; c=np.where((rng>=10)&(rng<=400))[0]
    print(w,'display region: vel bins',r[0],r[-1],len(r),' range bins',c[0],c[-1],len(c),' cells',len(r)*len(c),
          ' det per frame',[int(o['det'][np.ix_(r,c)].sum()) for o in out])
    # noise rms comparison empty vs a target capture at far range
    sel_r=np.where((np.abs(vel)>20)&(np.abs(vel)<=100))[0]; sel_c=np.where((rng>=200)&(rng<=400))[0]
    e=np.array([o['dl'][np.ix_(sel_r,sel_c)] for o in out[3:]]); 
    S2=loadmat(f'{D}{w}_data/{w}_2_targets_5m.mat')
    if w=='PMCW': S2=realign(S2)
    _,_,_,out2=offline(S2); t=np.array([o['dl'][np.ix_(sel_r,sel_c)] for o in out2[3:]])
    print('   noise-region Δ: empty mean %.2f std %.2f | 5 m capture mean %.2f std %.2f'%(e.mean(),e.std(),t.mean(),t.std()))
