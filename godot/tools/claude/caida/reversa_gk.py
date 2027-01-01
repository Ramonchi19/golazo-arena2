# v392: el portero retrocede de reversa en guardia (paso, trote y carrera). python3 reversa_gk.py hornea carpeta ids  -> agrega pr_paso, pr_trote y pr_carrera
import sys; ARG=sys.argv[:]; sys.argv=['x','nada']
from reversa import *
from tipos import self_g
# tronco derecho y un poco agachado, brazos abiertos con las manos al frente, pies separados
E={'pr_paso':dict(V=1.3,f=2.3,d=.56,ade=.17,y=.83,reb=.018,tp=27,pp=17,cab=-30,vai=1,pat2=.03,mec=8,gc=5,gp=6,an=1.32,rod=.12,pat=.03,rab=.14,br=[30,4,36,50,4,.06],cabm=1),
   'pr_trote':dict(V=2.9,f=2.8,d=.43,ade=.24,y=.845,reb=.040,tp=22,pp=13,cab=-25,vai=2,pat2=.06,mec=9,gc=7,gp=9,an=1.26,rod=.25,pat=.06,rab=.12,br=[24,9,42,54,8,.07],cabm=2),
   'pr_carrera':dict(V=5.4,f=3.6,d=.34,ade=.42,y=.865,reb=.070,tp=12,pp=6,cab=-13,vai=5,pat2=.15,mec=9,gc=12,gp=14,an=1.20,rod=.58,pat=.14,rab=.10,br=[16,20,54,56,14,.08],cabm=2)}
if ARG[1]=='hornea':
    class H_: pass
    for id in ARG[3].split(','):
        s=H_(); s.t=t=T(id); L=Lev(t); f=ARG[2]+'/%s.json'%id; D_=json.load(open(f))
        for m in E:
            T_,G,J,bj,_=ciclo(L,E[m]); c=self_g(s,np.array(C.locales(t,G)),J[:,1],J-L.R0[L.ix['Hips']]); c['fps']=60; c.update(tc=E[m]['V'],caer=0.,piso=0.,tj=0.,bola=[],mano=[]); D_[m]=c; print(id,m,c['n'],'baja %.2f'%bj)
        json.dump(D_,open(f,'w'))
