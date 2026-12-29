import json,os,sys,numpy as np
from scipy.spatial.transform import Rotation as R
from esq import *
TI=['frente','espalda','lado','trompo','barrida','maroma','senton','rodillas','muro','muroe']; A={k:[] for k in TI}
def segd(p1,q1,p2,q2):
    s=np.linspace(0,1,7); a=p1+(q1-p1)*s[:,None]; b=p2+(q2-p2)*s[:,None]; return np.linalg.norm(a[:,None]-b[None],axis=2).min()
for f in sorted(os.listdir('out3')):
    t=T(f[:-5]); d=json.load(open('out3/'+f)); ix=t.ix; inv={v:k for k,v in t.nom.items()}
    rad={}
    for s in('Left','Right'):
        for a,b in(('UpLeg','Leg'),('Leg','Foot')):
            i=ix[s+a]; L=t.O0[ix[s+b]]-t.O0[i]; u=L/np.linalg.norm(L); V=np.einsum('ij,nj->ni',t.G0[i],t.P[t.B==i]); rad[s+a]=np.percentile(np.linalg.norm(V-np.outer(V@u,u),axis=1),50) if len(V)>5 else .02
    for n,c in d['clips'].items():
        k=n.rstrip('0123456789'); 
        if k not in A: continue
        q={inv.get(m,m):v for m,v in c['q'].items()}; r=[]
        for i in range(c['n']):
            G,O=t.fk([R.from_quat(q[m][i]).as_matrix() if m in q else t.Rl[b] for b,m in enumerate(t.n)],[0,c['h'][i]/t.uni+t.base[1],0]); e=[]
            P=G[ix['Hips']]@t.G0[ix['Hips']].T
            for s,g in(('Left',1),('Right',-1)):
                u=P.T@(O[ix[s+'Leg']]-O[ix[s+'UpLeg']]); u/=np.linalg.norm(u); e+= [np.degrees(np.arctan2(u[2],-u[1])), np.degrees(np.arcsin(np.clip(g*u[0],-1,1)))]
            cr=min(segd(O[ix['Left'+a]],O[ix['Left'+b]],O[ix['Right'+x]],O[ix['Right'+y]])/(rad['Left'+a]+rad['Right'+x]) for a,b in(('UpLeg','Leg'),('Leg','Foot')) for x,y in(('UpLeg','Leg'),('Leg','Foot')) if not(a==x=='UpLeg'))
            pie=max(O[ix['LeftFoot']][1],O[ix['RightFoot']][1])*t.esc/(np.ptp(t.pts(t.G0,t.O0)[:,1])); r.append(e+[cr,pie])
        r=np.array(r); ab=np.maximum(r[:,1],r[:,3]); fl=np.maximum(r[:,0],r[:,2]); A[k].append([ab.max(),np.minimum(r[:,1],r[:,3]).min(),fl.max(),(r[:,4]<.75).mean()*100,(r[12:,5]>.3).sum()/30])
print('tipo      abre_max cruza_min flexion_max %encimadas seg_pies_arriba')
for k in TI: m=np.array(A[k]); print('%-9s'%k,*['%8.1f'%x for x in m.mean(0)],' | % clips con piernas encimadas:',round((m[:,3]>8).mean()*100))
