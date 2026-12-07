import os
os.makedirs('out',exist_ok=True)
import sys; sys.path.insert(0,os.path.dirname(os.path.abspath(__file__)))
from gen import *
import matplotlib; matplotlib.use('Agg')
import matplotlib.pyplot as plt
OUT='out/'; import os; os.makedirs(OUT,exist_ok=True)
caps={'empty':('empty_scene',7),'one':('1_target_45m',7),'15':('2_targets_15m',7),'10':('2_targets_10m',10),
      '9':('2_targets_9m',5),'8':('2_targets_8m',1),'7':('2_targets_7m',5),'6':('2_targets_6m',6),'5':('2_targets_5m',8)}
data={}
for key,(n,fr) in caps.items():
    S=realign(loadmat(f'{D}PMCW_data/PMCW_{n}.mat')); w,vel,rng,out=offline(S)
    data[key]=(vel,rng,out[fr-1],fr)
    o=out[fr-1]; img=np.where(o['det'],o['dl'],-5)
    fig=plt.figure(figsize=(7.13,5.11),dpi=100)
    ax=fig.add_axes([0.095,0.1,0.76,0.88])
    im=ax.imshow(img.T,origin='lower',aspect='auto',cmap='inferno',vmin=-5,vmax=30,interpolation='nearest',
        extent=[vel[0]-(vel[1]-vel[0])/2,vel[-1]+(vel[1]-vel[0])/2,rng[0]-2.5,rng[-1]+2.5])
    ax.set_xlim(-100,100); ax.set_ylim(0,400)
    ax.set_xlabel('Velocity [m/s]',fontsize=11); ax.set_ylabel('Range [m]',fontsize=11)
    ax.tick_params(labelsize=10); ax.set_xticks(range(-100,101,20))
    cax=fig.add_axes([0.885,0.1,0.025,0.88]); cb=fig.colorbar(im,cax=cax); cb.set_label('Change vs empty scene [dB]',fontsize=9)
    fig.savefig(OUT+f'rdc_cm_{key}.png'); plt.close(fig)
# zero-Doppler CM figure
plt.rcParams.update({'font.family':'serif','font.serif':['DejaVu Serif']})
order=[('one','One target'),('15','15 m apart'),('10','10 m apart'),('9','9 m apart'),('8','8 m apart'),('7','7 m apart'),('6','6 m apart'),('5','5 m apart')]
fig,axs=plt.subplots(2,4,figsize=(16,6.67),sharex=True,sharey=True)
for ax,(k,t) in zip(axs.ravel(),order):
    vel,rng,o,fr=data[k]; v0=np.argmin(np.abs(vel)); sel=rng<=90
    ax.plot(rng[sel],o['dl'][v0,sel],'-o',color='#2b7bd6',ms=4,lw=2.2,label='Zero-Doppler change vs empty scene')
    ax.plot(rng[sel],10*np.log10(o['thr'][v0,sel]),'--',color='#c0392b',lw=1.8,label='CFAR threshold')
    dm=o['det'][v0]&sel
    ax.plot(rng[dm],o['dl'][v0,dm],'o',mfc='none',mec='#222',ms=10,mew=1.8,label='CFAR detection')
    ax.axvline(45,color='#666',ls='--',lw=1.5,label='Far board (45 m)')
    if k!='one': ax.axvline(45-int(k),color='#666',ls=':',lw=1.5,label='Near board')
    ax.set_title(f'{t} (frame {fr})',fontsize=15); ax.grid(alpha=0.3); ax.set_ylim(-6,32)
    ax.tick_params(labelsize=12)
for ax in axs[1]: ax.set_xlabel('Range (m)',fontsize=13)
for ax in axs[:,0]: ax.set_ylabel('Change (dB)',fontsize=13)
h,l=axs[0,1].get_legend_handles_labels()
fig.legend(h,l,loc='lower center',ncol=5,fontsize=12,frameon=False)
fig.suptitle('CM (PMCW) zero-Doppler plot',fontsize=17,fontweight='bold')
fig.tight_layout(rect=[0,0.06,1,0.97]); fig.savefig(OUT+'meas_zero_doppler_cm.jpg',dpi=100)
print('done')
