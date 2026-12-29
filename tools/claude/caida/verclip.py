import json,sys,numpy as np,matplotlib; matplotlib.use('Agg'); import matplotlib.pyplot as plt
from esq import *; from scipy.spatial.transform import Rotation as R
t=T(sys.argv[1]); d=json.load(open('out3/%s.json'%t.id))['clips']; ns=sys.argv[2].split(','); fig,ax=plt.subplots(len(ns),14,figsize=(28,2*len(ns)))
col=np.zeros(len(t.B)); 
for kk,v in dict(pI=1,pD=2,bI=3,bD=4,cab=5).items(): col[t.sel[kk]]=v
for r,n in enumerate(ns):
    c=d[n]
    for k,a in enumerate(ax[r]):
        i=int(k*(c['n']-1)/13); Rl=[R.from_quat(c['q'][m][i]).as_matrix() if m in c['q'] else t.Rl[b] for b,m in enumerate(t.n)]; G,O=t.fk(Rl,[c['x'][i],c['h'][i],c['z'][i]]); P=t.pts(G,O); o=np.argsort(-P[:,0])
        a.scatter(P[o,2],P[o,1],s=1.5,c=col[o],cmap='Set1',vmin=0,vmax=8); a.axhline(0,lw=.5); a.set_xlim(-2.4,2.4); a.set_ylim(-.5,3.3); a.set_aspect('equal'); a.set_xticks([]); a.set_yticks([])
plt.tight_layout(pad=.2); plt.savefig(sys.argv[3],dpi=62)
