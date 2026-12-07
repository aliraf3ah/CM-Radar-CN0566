import os
os.makedirs('out',exist_ok=True)
import sys; sys.path.insert(0,os.path.dirname(os.path.abspath(__file__)))
from gen import *
import matplotlib; matplotlib.use('Agg')
import matplotlib.pyplot as plt
OUT='out/'
caps={'empty':('empty_scene',7),'one':('1_target_45m',7),'15':('2_targets_15m',3),'10':('2_targets_10m',6),
      '9':('2_targets_9m',3),'8':('2_targets_8m',5),'7':('2_targets_7m',3),'6':('2_targets_6m',6),'5':('2_targets_5m',10)}
data={}
for key,(n,fr) in caps.items():
    S=loadmat(f'{D}FMCW_data/FMCW_{n}.mat'); w,vel,rng,out=offline(S); bg=S['bg_power'].T.astype(float)
    o=out[fr-1]; data[key]=(vel,rng,o,fr,bg)
    img=np.where(o['det'],o['dl'],-5)
    fig=plt.figure(figsize=(7.13,5.11),dpi=100)
    ax=fig.add_axes([0.095,0.1,0.76,0.88])
    dv=vel[1]-vel[0]; dr=rng[1]-rng[0]
    im=ax.imshow(img.T,origin='lower',aspect='auto',cmap='inferno',vmin=-5,vmax=30,interpolation='nearest',
        extent=[vel[0]-dv/2,vel[-1]+dv/2,rng[0]-dr/2,rng[-1]+dr/2])
    ax.set_xlim(-100,100); ax.set_ylim(0,400)
    ax.set_xlabel('Velocity [m/s]',fontsize=11); ax.set_ylabel('Range [m]',fontsize=11)
    ax.tick_params(labelsize=10); ax.set_xticks(range(-100,101,20))
    cax=fig.add_axes([0.885,0.1,0.025,0.88]); cb=fig.colorbar(im,cax=cax); cb.set_label('Change vs empty scene [dB]',fontsize=9)
    fig.savefig(OUT+f'rdc_fmcw_{key}.png'); plt.close(fig)
plt.rcParams.update({'font.family':'serif','font.serif':['DejaVu Serif']})
order=[('one','One target'),('15','15 m apart'),('10','10 m apart'),('9','9 m apart'),('8','8 m apart'),('7','7 m apart'),('6','6 m apart'),('5','5 m apart')]
fig,axs=plt.subplots(2,4,figsize=(16,6.67),sharex=True,sharey=True)
for ax,(k,t) in zip(axs.ravel(),order):
    vel,rng,o,fr,bg=data[k]; v0=np.argmin(np.abs(vel)); sel=(rng>=5)&(rng<=90)
    ref=10*np.log10(np.median(o['p']))
    pw=10*np.log10(o['p'][v0,sel])-ref
    th=10*np.log10(o['thr'][v0,sel]*bg[v0,sel])-ref
    ax.plot(rng[sel],pw,'-o',color='#e8743b',ms=4,lw=2.2,label='Zero-Doppler echo')
    ax.plot(rng[sel],th,'--',color='#c0392b',lw=1.8,label='CFAR threshold')
    dm=o['det'][v0,sel]
    ax.plot(rng[sel][dm],pw[dm],'o',mfc='none',mec='#222',ms=10,mew=1.8,label='CFAR detection')
    ax.axvline(45,color='#666',ls='--',lw=1.5,label='Far board (45 m)')
    if k!='one': ax.axvline(45-int(k),color='#666',ls=':',lw=1.5,label='Near board')
    ax.set_title(f'{t} (frame {fr})',fontsize=15); ax.grid(alpha=0.3); ax.tick_params(labelsize=12)
for ax in axs[1]: ax.set_xlabel('Range (m)',fontsize=13)
for ax in axs[:,0]: ax.set_ylabel('Power (dB)',fontsize=13)
axs[0,0].set_xlim(0,90)
h,l=axs[0,1].get_legend_handles_labels()
fig.legend(h,l,loc='lower center',ncol=5,fontsize=12,frameon=False)
fig.suptitle('FMCW zero-Doppler plot',fontsize=17,fontweight='bold')
fig.tight_layout(rect=[0,0.06,1,0.97]); fig.savefig(OUT+'meas_zero_doppler_fmcw.jpg',dpi=100)
print('done')
