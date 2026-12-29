import json,os,sys,numpy as np
from scipy.spatial.transform import Rotation as R
from esq import *
DD=sys.argv[1] if len(sys.argv)>1 else 'out4'; S={}; peor=[]
for f in sorted(os.listdir(DD)):
    t=T(f[:-5]); d=json.load(open(DD+'/'+f)); ix=t.ix; inv={v:k for k,v in t.nom.items()}
    for n,c in d['clips'].items():
        lev=n.endswith('_l'); k=('_lev ' if lev else '')+n.replace('_l','').rstrip('0123456789')
        q={inv.get(m,m):v for m,v in c['q'].items()}
        for s in('Left','Right'):
            b=ix[s+'Leg']; p=ix[s+'UpLeg']; m=s+'Leg'
            if m not in q: continue
            r=[]; G0=t.G0; ax=[]
            for i in range(c['n']):
                L=R.from_quat(q[m][i]).as_matrix(); D_=G0[p]@L@t.Rl[b].T@G0[p].T   # giro de la espinilla respecto al muslo, en ejes del mundo de reposo
                v=np.degrees(R.from_matrix(D_).as_rotvec()); r.append(v)
            r=np.array(r); fx=r[:,0]; off=np.linalg.norm(r[:,1:],axis=1); vel=np.abs(np.diff(fx)).max()*30; ac=np.abs(np.diff(fx,2)).max()*30
            S.setdefault(k,[]).append([fx.max(),fx.min(),off.max(),vel,fx[-1] if not lev else fx[0],np.sum(np.abs(np.diff(np.sign(np.where(np.abs(np.diff(fx))>2,np.diff(fx),0))))>1)]); peor.append((off.max(),f[:-5],n,s,round(fx.max()),round(fx.min())))
print('tipo              fxmax fxmin fuera_eje vel°/s final vaivenes')
for k,v in S.items(): v=np.array(v); print('%-16s'%k,*['%7.0f'%x for x in v.mean(0)],'| p95',*['%5.0f'%x for x in np.percentile(v,95,axis=0)],'| min',round(v[:,1].min()))
peor.sort(reverse=True); print(*peor[:14],sep='\n')
