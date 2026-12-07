import os
os.makedirs('out',exist_ok=True)
import sys; sys.path.insert(0,os.path.dirname(os.path.abspath(__file__)))
from gen import *
import matplotlib; matplotlib.use('Agg')
import matplotlib.pyplot as plt
plt.rcParams.update({'font.family':'serif','font.serif':['STIXGeneral'],'mathtext.fontset':'stix','font.size':9})
ds=[10,9,8,7]; fr={'FMCW':{10:6,9:3,8:5,7:3},'PMCW':{10:10,9:5,8:1,7:5}}
fig,ax=plt.subplots(2,4,figsize=(7.16,3.0),sharex=True,sharey=True)
for r,w in enumerate(('FMCW','PMCW')):
    for c,d in enumerate(ds):
        S=loadmat(f'{D}{w}_data/{w}_2_targets_{d}m.mat')
        if w=='PMCW': S=realign(S)
        _,vel,rng,out=offline(S); o=out[fr[w][d]-1]
        img=np.ma.masked_where(~o['det'],o['dl'])
        dv=vel[1]-vel[0]; dr=rng[1]-rng[0]
        A=ax[r,c]; A.set_facecolor('black')
        A.pcolormesh(np.r_[vel-dv/2,vel[-1]+dv/2],np.r_[rng-dr/2,rng[-1]+dr/2],img.T,cmap='inferno',vmin=-5,vmax=30,shading='flat')
        A.set_xlim(-10,10); A.set_ylim(0,75)
        for y in (45,45-d): A.axhline(y,color='w',ls=':',lw=0.7)
        if r==0: A.set_title(f'$d={d}$ m',fontsize=9)
        if r==1: A.set_xlabel('Velocity (m/s)')
        A.set_xticks([-10,-5,0,5,10]); A.set_yticks([0,20,40,60])
ax[0,0].set_ylabel('FMCW\nRange (m)'); ax[1,0].set_ylabel('CM (PMCW)\nRange (m)')
plt.tight_layout(pad=0.3,w_pad=0.6,h_pad=0.6)
plt.savefig('out/meas_sweep.pdf'); plt.savefig('out/meas_sweep.png',dpi=150)
