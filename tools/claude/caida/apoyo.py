import json,os,sys,numpy as np
from scipy.spatial.transform import Rotation as R
from scipy.spatial import ConvexHull
from esq import *
from levanta import suave
DD=sys.argv[1] if len(sys.argv)>1 else 'out4'; S={}
def fuera(p,Q):
    if len(Q)<3: return np.linalg.norm(Q-p,axis=1).min()
    try: e=ConvexHull(Q).equations; return max(0,(e[:,:2]@p+e[:,2]).max())
    except Exception: return np.linalg.norm(Q-p,axis=1).min()
for f in sorted(os.listdir(DD)):
    t=T(f[:-5]); d=json.load(open(DD+'/'+f)); inv={v:k for k,v in t.nom.items()}; h=np.ptp(t.pts(t.G0,t.O0)[:,1]); ix=t.ix; w=t.sel['tor']|t.sel['cab']
    for n,A in d['avance'].items():
        for k,a in enumerate(A):
            c=d['clips']['%s%d_l'%(n,k+1)]; q={inv.get(x,x):v for x,v in c['q'].items()}; r=[]; pie=[]
            for i in range(c['n']):
                G,O=t.fk([R.from_quat(q[x][i]).as_matrix() if x in q else t.Rl[b] for b,x in enumerate(t.n)],[c['x'][i]/t.uni,c['h'][i]/t.uni+t.base[1],(c['z'][i]+suave(.40,.92,i/(c['n']-1))*a.get('dz',0)*t.uni/t.esc)/t.uni]); P=t.pts(G,O)
                cm=.6*P[w].mean(0)+.4*P.mean(0); Q=P[P[:,1]<.045*h][:,[0,2]]; r.append(fuera(cm[[0,2]],Q)/h if len(Q) else 1)
                pie.append([P[t.B==ix[s+'Foot']].mean(0) if (t.B==ix[s+'Foot']).any() else O[ix[s+'Foot']]*t.esc for s in('Left','Right')])
            pie=np.array(pie)
            v=np.linalg.norm(np.diff(pie[:,:,[0,2]],axis=0),axis=2); abajo=(pie[1:,:,1]<.09*h) 
            if os.environ.get('VER')==f[:-5]+' '+n: print(n,a['pose'],np.round(r,2))
            S.setdefault(a['pose'],[]).append((max(r),np.mean(np.array(r)>.06)*100,(v*abajo).sum()/h,f[:-5],n))
for k,x in S.items(): print({'p':'boca abajo','s':'boca arriba','t':'sentado'}[k],len(x),'sin apoyo: %% del tiempo %.0f'%np.mean([y[1] for y in x]),'| peor desbalance %.2f'%np.mean([y[0] for y in x]),'| patinan pies %.2f alturas'%np.mean([y[2] for y in x]))
