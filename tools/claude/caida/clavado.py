# v353: cuánto se mueve el pie de apoyo desde que se planta hasta que termina de pararse (en % de la estatura)
import json,os,sys,numpy as np
from scipy.spatial.transform import Rotation as R
from esq import *
from levanta import suave
DD=sys.argv[1] if len(sys.argv)>1 else 'out4'; S={}
for f in sorted(os.listdir(DD)):
    t=T(f[:-5]); d=json.load(open(DD+'/'+f)); inv={v:k for k,v in t.nom.items()}; h=np.ptp(t.pts(t.G0,t.O0)[:,1])
    for n,A in d['avance'].items():
        for k,a in enumerate(A):
            c=d['clips']['%s%d_l'%(n,k+1)]; q={inv.get(x,x):v for x,v in c['q'].items()}; r=[]
            for i in range(c['n']):
                u=i/(c['n']-1); G,O=t.fk([R.from_quat(q[x][i]).as_matrix() if x in q else t.Rl[b] for b,x in enumerate(t.n)],[c['x'][i]/t.uni,c['h'][i]/t.uni+t.base[1],c['z'][i]/t.uni+suave(.40,.92,u)*a.get('dz',0)/t.esc]); r.append(O[t.ix['LeftFoot']]*t.esc)
            r=np.array(r)[int(.66*c['n']):]; S.setdefault(a['pose'],[]).append((np.ptp(r[:,[0,2]],axis=0).max()/h*100,f[:-5],n,k+1))
for k,x in S.items(): x.sort(reverse=True); print(k,'pie de apoyo se mueve %.1f%% media'%np.mean([y[0] for y in x]),[(round(y[0],1),*y[1:]) for y in x[:4]])
