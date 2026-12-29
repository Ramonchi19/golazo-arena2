# prueba: el portero camina y trota con el balón en las manos (pisadas planeadas de ciclo.py, brazos cargando). python3 camina.py ver id f | hornea carpeta ids
import sys; ARG=sys.argv[:]; sys.argv=['x','nada']
import ciclo as Y
from ciclo import *
E={'camina':dict(V=2.3,f=2.35,d=.60,ade=.36,y=.90,reb=.022,tp=16,pp=9,cab=-14,mec=8,gc=9,gp=7,an=1.15,pat=(.05,.13),rod=.10,br=[46,0,14,86,0,.05],cabm=2,cae=14),
   'trota':dict(V=4.7,f=3.15,d=.38,ade=.38,y=.885,reb=.060,tp=24,pp=14,cab=-20,mec=7,gc=10,gp=8,an=1.05,pat=(.16,.28),rod=.24,br=[46,3,14,88,4,.05],cabm=3,cae=8)}
for m in E: Y.CIC['x_'+m]=dict(trote=E[m],carrera=E[m])
if ARG[1]=='ver':
    Y.CIC[ARG[2]]=dict(trote=E['camina'],carrera=E['trota']); Y.dib([ARG[2]],ARG[3])
if ARG[1]=='hornea':
    from tipos import self_g
    class H_: pass
    for id in ARG[3].split(','):
        s=H_(); s.t=t=T(id); L=Lev(t); R0=L.R0[L.ix['Hips']]; f=ARG[2]+'/%s.json'%id; D_=json.load(open(f))
        for m in E:
            T_,G,J,_,_=ciclo(L,E[m]); q=np.array(C.locales(t,G)); c=self_g(s,q,J[:,1],J-R0); c['fps']=60; c.update(tc=E[m]['V'],caer=0.,piso=0.,tj=0.,bola=[],mano=[]); D_['pk_'+m]=c
        json.dump(D_,open(f,'w')); print(id,len(D_))
