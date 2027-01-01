# v391 (prueba): carrera de reversa. El titán mira a +z y avanza hacia -z. Cae de puntas atrás, asienta, y empuja con el pie ya adelante.
import json,sys
import ciclo as K
from movs import *
from scipy.ndimage import maximum_filter1d
# B (elegida 29 dic): tronco derecho; vai = se echa atrás en cada patada de la pierna de adelante; pat2 = cuánto patea al frente
RV={
 'leon':{'carrera':dict(V=5.2,f=3.9,d=.32,ade=.44,y=.900,reb=.095,tp=2,pp=1,cab=-1,vai=6,pat2=.18,mec=7,gc=15,gp=20,an=1.12,rod=.66,pat=.16,br=[-12,44,40,78,22,.06],cabm=2),
         'trote':dict(V=2.9,f=3.1,d=.42,ade=.25,y=.940,reb=.035,tp=3,pp=1,cab=-2,vai=2.5,pat2=.07,mec=5,gc=9,gp=12,an=1.10,rod=.24,pat=.06,br=[-6,22,30,46,12,.06],cabm=2)},
 'turbo':{'carrera':dict(V=5.4,f=4.0,d=.27,ade=.52,y=.990,reb=.110,tp=0,pp=0,cab=1,vai=6,pat2=.24,mec=3,gc=17,gp=19,an=1.05,rod=.82,pat=.22,br=[2,52,42,40,28,.11],cabm=3),
         'trote':dict(V=3.0,f=3.5,d=.37,ade=.26,y=.970,reb=.050,tp=1,pp=0,cab=0,vai=2.5,pat2=.10,mec=2.5,gc=9,gp=12,an=1.05,rod=.34,pat=.08,br=[2,28,30,32,16,.10],cabm=2)},
 'toro':{'carrera':dict(V=4.8,f=3.3,d=.36,ade=.40,y=.890,reb=.080,tp=4,pp=2,cab=-3,vai=5,pat2=.15,mec=10,gc=13,gp=16,an=1.18,rod=.58,pat=.14,br=[-14,28,52,66,16,.07],cabm=2),
         'trote':dict(V=2.6,f=2.7,d=.45,ade=.22,y=.925,reb=.035,tp=5,pp=2,cab=-4,vai=2,pat2=.06,mec=9,gc=8,gp=10,an=1.16,rod=.22,pat=.05,br=[-8,16,44,42,10,.06],cabm=2)},
 'zurdito':{'carrera':dict(V=5.4,f=4.9,d=.28,ade=.48,y=.910,reb=.115,tp=1,pp=0,cab=0,vai=7,pat2=.20,mec=5,gc=17,gp=21,an=1.10,rod=.80,pat=.18,br=[-6,50,46,86,26,.06],cabm=3),
         'trote':dict(V=2.8,f=4.0,d=.38,ade=.25,y=.940,reb=.050,tp=2,pp=1,cab=-1,vai=3,pat2=.08,mec=5,gc=10,gp=13,an=1.10,rod=.32,pat=.07,br=[-4,26,34,56,16,.06],cabm=2)},
 # Zombi y Momia: flacos alargados. Cadera altísima, tijera enorme, rodilla al pecho, brazos largos que llegan tarde
 'zombi':{'carrera':dict(V=5.2,f=3.5,d=.27,ade=.60,y=.995,reb=.125,tp=-3,pp=-2,cab=5,vai=5,pat2=.22,mec=9,gc=17,gp=24,an=1.12,rod=1.05,pat=.30,br=[8,62,30,26,22,.17],brd=[34,14,14,62],cabm=6),
         'trote':dict(V=2.9,f=2.9,d=.38,ade=.32,y=.985,reb=.060,tp=-2,pp=-1,cab=4,vai=3,pat2=.12,mec=5,gc=5,gp=15,an=1.55,rab=.22,rod=.55,pat=.10,br=[6,34,22,18,14,.15],cabm=5)},
 'momia':{'carrera':dict(V=5.2,f=3.6,d=.28,ade=.56,y=.985,reb=.105,tp=0,pp=0,cab=0,vai=5,pat2=.20,mec=6,gc=9,gp=19,an=1.30,rab=.16,rod=.95,pat=.26,br=[30,42,24,34,20,.15],cabm=5),
         'trote':dict(V=2.9,f=3.0,d=.39,ade=.30,y=.975,reb=.055,tp=1,pp=0,cab=0,vai=2.5,pat2=.10,mec=5,gc=5,gp=12,an=1.45,rab=.20,rod=.48,pat=.09,br=[30,22,20,30,12,.14],cabm=4)},
}
# los demás salen del molde de su cuerpo con su propio toque: (molde, cambios de la carrera, cambios del trote)
OT={
 'ruleta':('leon',dict(tp=-1,mec=4,br=[-6,50,30,58,26,.09],f=3.8),dict(mec=3,br=[-2,26,24,38,14,.08])),
 'rey':('leon',dict(f=3.6,mec=8,reb=.080,rod=.58,br=[-14,38,46,70,18,.06]),dict(f=2.9,mec=7,br=[-8,18,38,42,10,.06])),
 'perro':('leon',dict(f=4.3,tp=7,pp=3,cab=-6,rod=.76,reb=.110,ade=.47,br=[-4,52,44,92,20,.05]),dict(f=3.4,tp=7,pp=3,cab=-6,br=[0,24,36,66,12,.05])),
 'sangre':('toro',dict(tp=6,cab=-5,mec=7,br=[-4,36,48,74,14,.07]),dict(tp=7,cab=-6,mec=6)),
 'yeti':('toro',dict(f=3.2,reb=.110,mec=12,br=[0,30,62,46,16,.08]),dict(mec=12,br=[2,18,54,36,10,.07])),
 'cazador':('toro',dict(f=3.5,mec=6,rod=.64,br=[-10,36,40,78,18,.06]),dict(f=2.9,mec=5,br=[-6,20,36,52,12,.06])),
 'remiendo':('toro',dict(f=3.0,mec=13,vai=7,br=[4,34,40,34,20,.12],brd=[-12,20,54,70]),dict(mec=12,vai=4,br=[2,20,34,28,14,.11])),
 'campeon':('zurdito',dict(f=4.2,mec=4,rod=.74,br=[-8,48,34,88,18,.05]),dict(f=3.5,mec=4,br=[-4,26,28,62,12,.05])),
 'expreso':('zurdito',dict(f=4.7,mec=3,gc=13,gp=14,br=[-6,58,24,90,8,.02]),dict(f=3.9,mec=3,br=[-4,30,22,80,6,.02])),
 'ciclon':('zurdito',dict(f=4.4,gc=20,gp=26,br=[0,48,54,62,24,.10]),dict(f=3.6,gp=17,br=[0,26,42,46,16,.09])),
 'malabares':('zurdito',dict(f=4.3,vai=9,mec=8,reb=.130,br=[4,54,58,44,30,.13]),dict(f=3.6,vai=4,mec=7,reb=.060,br=[2,28,46,40,18,.12])),
 'valkiria':('zurdito',dict(f=4.2,mec=4,rod=.78,br=[-10,46,40,84,16,.05]),dict(f=3.4,mec=4,br=[-6,24,34,58,12,.05])),
 'vampira':('zurdito',dict(f=4.0,mec=3,reb=.085,tp=-2,cab=3,br=[-10,40,40,48,20,.12]),dict(f=3.2,mec=3,reb=.035,tp=-1,cab=2,br=[-8,20,34,36,12,.11])),
 'princesa':('zurdito',dict(f=4.4,mec=5,rod=.70,br=[-8,34,56,64,18,.08]),dict(f=3.6,mec=5,br=[-6,18,50,48,12,.08])),
 'reina':('zurdito',dict(f=4.0,mec=5,rod=.66,tp=-1,cab=2,br=[-8,36,48,58,18,.08]),dict(f=3.2,mec=5,tp=0,cab=1,br=[-6,18,42,44,12,.08])),
 'nebula':('zurdito',dict(f=3.9,reb=.140,mec=4,br=[0,42,58,40,22,.14]),dict(f=3.2,reb=.070,mec=4,br=[0,22,48,34,14,.13])),
 'vikingo':('zurdito',dict(V=5.0,f=4.4,mec=9,rod=.66,ade=.42,br=[-10,40,52,74,18,.06]),dict(V=2.6,f=3.7,mec=8,br=[-6,20,44,52,12,.06])),
 'goblin':('zurdito',dict(V=5.2,f=5.3,tp=10,pp=5,cab=-9,mec=6,y=.88,br=[-2,50,50,96,20,.05]),dict(V=2.7,f=4.5,tp=10,pp=5,cab=-9,y=.90)),
 'duende':('zurdito',dict(V=5.2,f=5.4,tp=8,pp=4,cab=-7,mec=9,y=.88,reb=.125,br=[4,54,56,80,24,.07]),dict(V=2.7,f=4.6,tp=8,pp=4,cab=-7,mec=8,y=.90)),
 'hongo':('zurdito',dict(V=5.0,f=5.5,mec=10,y=.90,rod=.62,ade=.40,br=[0,40,64,54,18,.07]),dict(V=2.6,f=4.8,mec=10,y=.92,br=[0,20,56,40,12,.07])),
 'monje':('zurdito',dict(V=5.2,f=4.7,mec=3,tp=0,br=[-20,24,30,104,10,.05]),dict(V=2.8,f=3.9,mec=3,tp=1,br=[-18,14,24,98,6,.05])),
}
for _i,(_b,_c,_t) in OT.items():
    RV[_i]={'carrera':dict(RV[_b]['carrera'],**_c),'trote':dict(RV[_b]['trote'],**_t)}
# cada quien con su salero: el brazo no cruza el cuerpo de los anchos
def ciclo(s,E):
    al=s.Lt+s.Ls; w=s.w; V=E['V']; N=2*int(round(FPS/E['f'])); T_=N/FPS; n=3*N+1; t=np.arange(n)/FPS; ph=t/T_; d=E['d']; a=E['ade']*al; b=V*d*T_-a
    P=[];Y=[];X=[];ap=[]; kr=E['rod']; pz=E['pat']
    for q in(0,1):
        f=(ph+.5*q)%1.; w_=np.clip((f-d)/(1-d),0,1); so=f<d
        # vuelo: el pie sale de adelante, sube la rodilla al frente, pasa por debajo y se estira hacia atrás a buscar el pasto
        kz=PchipInterpolator([0,.18,.50,.82,1],[b,b+E["pat2"]*al,.06*al,-a-pz*al,-a]); kh=PchipInterpolator([0,.22,.50,.80,1],[0,(.10+.22*kr)*al,(.20+.40*kr)*al,(.12+.18*kr)*al,0])
        z=np.where(so,-a+V*f*T_,kz(w_)); h=np.where(so,0,kh(w_)); of=PchipInterpolator([0,.22,.5,.8,1],[16,30,34,40,30])
        pt=np.where(so,30*(1-suave(0,.38,f/d))+16*suave(.62,1.,f/d),of(w_))
        P.append(np.stack([s.sg[q]*w*E['an']*np.ones(n),h,z],1)); Y.append(s.sg[q]*6.*np.ones(n)); X.append(pt); ap.append(so.astype(float))
    c=lambda k,fa,ar=1: k*np.cos(2*np.pi*(ar*ph-fa))
    med=d/2; J=np.zeros((n,3)); su=-np.cos(2*np.pi*2*(ph-med-.02)); J[:,1]=E['y']*s.Jr[1]+E['reb']*al*su*.5
    J[:,0]=c(min(.32*w*(E['mec']/6.),.22*w),med+.02); J[:,2]=.02*al*np.sin(4*np.pi*(ph-med))
    yp=c(E['gc'],0.); yt=-c(E['gp'],.02); rp=c(E['mec']*.55,med); rt=-c(E['mec'],med+.03); tpm=E['tp']+c(E['cabm']*.8,med+.10,2); ppm=E['pp']+c(2.5,med+.05,2); cp=E['cab']-c(E['cabm'],med+.16,2); cy=-yt*.9
    kp=d+.18*(1-d); tpm=tpm-c(E['vai'],kp,2); ppm=ppm-c(E['vai']*.4,kp,2); cp=cp+c(E['vai']*.9,kp,2)
    baj=np.zeros(n); dm=s.dmin*1.04
    for i in range(n):
        Rp=ry(yp[i])@rx(ppm[i])@rz(rp[i])
        for q in(0,1):
            hj=J[i]+Rp@[s.sg[q]*w,0,0]; f=(ph[i]+.5*q)%1.; k=0. if ap[q][i]>.5 else np.sin(np.pi*np.clip((f-d)/(1-d),0,1))**.6
            P[q][i,0]=P[q][i,0]*(1-k)+(hj[0]+s.sg[q]*.03*al)*k
            P[q][i,1]+=s.altopie(q,ry(Y[q][i])@rx(X[q][i])@ry(-s.yr[q])); v=P[q][i]-hj; hz=np.hypot(v[0],v[2])
            if ap[q][i]<.5:
                if np.linalg.norm(v)<dm: P[q][i,1]=hj[1]-np.sqrt(max(dm*dm-hz*hz,0))
                continue
            mx=.985*al
            if np.linalg.norm(v)>mx and hz<mx: baj[i]=max(baj[i],-v[1]-np.sqrt(mx*mx-hz*hz))
    baj=np.minimum(gaussian_filter1d(maximum_filter1d(baj,5),3.2,mode='wrap'),.20*al); J[:,1]-=baj
    Gs=[];Js=[]; B=E['br']
    for i in range(n):
        k=dict(J=J[i],yp=yp[i],pp=ppm[i],rp=rp[i],yt=yt[i],tp=tpm[i],rt=rt[i],cy=cy[i],cp=cp[i],pie=[P[0][i],P[1][i]],pc=[X[0][i],X[1][i]],py=[Y[0][i],Y[1][i]],pw=[.95,.95],yr=s.yr)
        k['pr']=[n1(np.array([s.sg[q]*E.get('rab',.06),0,1.])) for q in(0,1)]; k['mb']=ry(yt[i])@rz(rt[i])@rx(tpm[i]*.62); h=[]
        for q in(0,1):
            B=E['brd'][:1]+E['brd'][1:2]+E['brd'][2:]+[E['br'][4],E['br'][5]] if q and 'brd' in E else E['br']; o=np.cos(2*np.pi*(ph[i]+.5*q-B[5]*.6)); o2=np.cos(2*np.pi*(ph[i]+.5*q-B[5]*.6-.06-B[5])); h.append((np.clip(B[0]+B[1]*o,-78,92),B[2]+7*abs(o),np.clip(B[3]+B[4]*o2,6,130)))
        k['hom']=h; G,O,_,_=s.arma(k); Gs.append(G); Js.append(O[0])
    Gs=np.array(Gs); Js=np.array(Js); t_=s.t; L=np.array([Gs[:,b] if p<0 else np.einsum('nji,njk->nik',Gs[:,p],Gs[:,b]) for b,p in enumerate(t_.pa)])
    for b in range(len(t_.n)):
        q=R.from_matrix(L[b]).as_quat()
        for i in range(1,len(q)):
            if q[i]@q[i-1]<0: q[i]=-q[i]
        q=gaussian_filter1d(q,1.5,axis=0,mode='nearest'); L[b]=R.from_quat(q/np.linalg.norm(q,axis=1)[:,None]).as_matrix()
    for b,p in enumerate(t_.pa): Gs[:,b]=L[b] if p<0 else np.einsum('nij,njk->nik',Gs[:,p],L[b])
    sl=slice(N,2*N+1); return T_,Gs[sl],Js[sl],baj.max()/al,np.array(ap)[:,sl]
if __name__=='__main__':
    from tipos import self_g
    class H_: pass
    ids=list(RV) if sys.argv[3]=='todos' else sys.argv[3].split(',')
    for id in ids:      # python3 reversa.py hornea movs todos -> agrega 'reversa' y 'reversat' al json de movimientos de cada titán
        s=H_(); s.t=t=T(id); L=Lev(t); f=sys.argv[2]+'/%s.json'%id; D_=json.load(open(f))
        for m,k in(('carrera','reversa'),('trote','reversat')):
            T_,G,J,bj,_=ciclo(L,RV[id][m]); c=self_g(s,np.array(C.locales(t,G)),J[:,1],J-L.R0[L.ix['Hips']]); c['fps']=60; c['v']=RV[id][m]['V']
            for h in('LeftShoulder','RightShoulder'):
                if h not in c['q'] and h in t.n: c['q'][h]=[[0,0,0,1]]*c['n']
            D_[k]=c
            if bj>.12: print('ojo',id,m,'baja %.2f'%bj)
        json.dump(D_,open(f,'w'))
    print('ok',len(ids))
