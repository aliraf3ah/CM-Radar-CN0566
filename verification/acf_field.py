import os, numpy as np, matplotlib
matplotlib.use('Agg'); import matplotlib.pyplot as plt
from scipy.io import loadmat
D=os.environ.get('EE497_DATA', os.path.join(os.path.dirname(os.path.abspath(__file__)),'..','data'))+os.sep
os.makedirs('out',exist_ok=True)
plt.rcParams.update({'font.family':'serif','font.serif':['STIXGeneral'],'mathtext.fontset':'stix','font.size':8})
x=loadmat(D+'PMCW_data/PMCW_2_targets_9m.mat')['tx_code'].ravel(); N=len(x)
acf=lambda c: np.abs(np.fft.ifft(np.abs(np.fft.fft(c))**2))/N
xr=np.exp(2j*np.pi*np.random.default_rng(1).random(N))
k=np.arange(N); k=np.where(k>N//2,k-N,k); o=np.argsort(k)
a=20*np.log10(acf(x)+1e-12); b=20*np.log10(acf(xr)+1e-12); psl=a[1:].max()
print('PSL %.1f dB, ISL/N^2 %.1f dB'%(psl,10*np.log10((acf(x)[1:]**2).sum())))
fig,ax=plt.subplots(figsize=(3.5,1.7))
ax.plot(k[o]*5,b[o],color='0.6',lw=0.6,label='random-phase code')
ax.plot(k[o]*5,a[o],color='#1f5fb4',lw=0.7,label=f'transmitted CM code (PSL {psl:.1f} dB)')
ax.set_xlim(-750,750); ax.set_ylim(-80,3); ax.set_xlabel('Range offset from target (m)'); ax.set_ylabel('$|r(k)|/N$ (dB)')
ax.legend(fontsize=6.5,loc='lower right'); ax.grid(alpha=0.3); fig.tight_layout(pad=0.2); fig.savefig('out/acf_field.pdf')
