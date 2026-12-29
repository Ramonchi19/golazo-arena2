# v353: rehace solo las levantadas (con la pose en que quedó cada caída). uso: relev.py carpeta [todo|ids]
import json,os,sys,zlib,numpy as np
from tipos import *
import levanta as LV, caida as C
DD=sys.argv[1]; ids=sorted(x[:-5] for x in os.listdir(DD)) if len(sys.argv)<3 else sys.argv[2].split(',')
class H_: pass
for id in ids:
    f=DD+'/%s.json'%id; d=json.load(open(f)); s=H_(); s.t=t=T(id); s.M=Mod(t); s.L=LV.Lev(t); cache={}; U=t.uni/t.esc; inv={v:k for k,v in t.nom.items()}; R0=s.L.R0[s.L.ix['Hips']]; cam=0
    s.baja=lambda G,h:Horno.baja(s,G,h)
    for nom,A in d['avance'].items():
        for v,a in enumerate(A):
            c=d['clips']['%s%d'%(nom,v+1)]; q={inv.get(x,x):y for x,y in c['q'].items()}; Lq=[R.from_quat(q[n][-1]).as_matrix() if n in q else t.Rl[b] for b,n in enumerate(t.n)]; G,_=t.fk(Lq,[0,0,0])
            cl=a['pose']; ch=G[t.ix['Spine02']]@t.G0[t.ix['Spine02']].T
            if nom=='senton' and cl!='t': cl='t'; cam+=1
            v_=ch[:,2] if cl=='t' else (ch[:,1] if cl=='p' else -ch[:,1]); giro=np.arctan2(v_[0],v_[2]); Rg=ry(-giro)
            var='A' if cl=='t' else 'AB'[(v+zlib.crc32((id+nom).encode()))%2]; kk=(cl,var)
            if kk not in cache: cache[kk]=LV.hornea(s.L,'s' if cl=='t' else cl,var,.31 if cl=='t' else 0.)
            T2,G2,J2,Dz,_=cache[kk]; dl=T2[-1]; m=len(T2); u=T2/T2[-1]; h1=(c['h'][-1]+t.base[1])/U+t.y0; rs=np.array([c['x'][-1]/U,0,c['z'][-1]/U])
            ql0=np.array([R.from_matrix(Rg@Lq[b] if t.pa[b]<0 else Lq[b]).as_quat() for b in range(len(t.n))]); q2=C.locales(t,G2); w=C.suave(0,.24*dl if cl!='t' else .20*dl,T2); ql=np.zeros((len(t.n),m,4))
            for b in range(len(t.n)):
                for i in range(m): ql[b,i]=Slerp([0,1],R.from_quat([ql0[b],q2[b,i]]))(w[i]).as_quat() if w[i]<1 else q2[b,i]
                for i in range(1,m):
                    if ql[b,i]@ql[b,i-1]<0: ql[b,i]=-ql[b,i]
            hl=J2[:,1].copy()
            for i in range(m):
                if w[i]>=1: break
                Gl,_=t.fk([R.from_quat(ql[b,i]).as_matrix() for b in range(len(t.n))],[0,0,0]); hh=h1*(1-w[i])+J2[i,1]*w[i]; yy=Horno.baja(s,Gl,np.array([0,hh,0])); hl[i]=hh-yy*(1 if yy<0 else 1-w[i])
            fin2=(1-w)[:,None]*(Rg@rs)[None]+w[:,None]*(J2-R0)*[1,0,1]; fin2[:,2]-=C.suave(.40,.92,u)*Dz
            if nom+str(v+1)+'_l'=='frente1_l': print(id,'control: diferencia con lo horneado %.4f'%np.abs(np.array(self_g(s,ql,hl,fin2)['h'][:len(d['clips'][nom+'1_l']['h'])])-np.array(d['clips'][nom+'1_l']['h'])).max(),end=' ')
            d['clips']['%s%d_l'%(nom,v+1)]=self_g(s,ql,hl,fin2); a.update(pose=cl,giro=round(float(giro),4),lev=round(float(dl),3),dz=round(float(Dz),3))
    json.dump(d,open(f,'w')); print('sentones corregidos',cam,flush=True)
