# v394: el súper tiro tumba al portero. De pie: espalda, maroma, trompo, sentón. En el aire (iba lanzado): rollo, tronco, plancha.
# Mismo motor que el catálogo de caídas (tipos.py), pero arranca con las manos en el balón y el golpe entra por las manos.  python3 golpazo.py ver id f [tipos] | hornea carpeta ids
import sys; ARG=sys.argv[:]; sys.argv=['x','nada']
from lanzada import *
import types, zlib
src=open('tipos.py').read().split("def hornea(id,n,tipos=None):")[0]
src=src.replace("q0=R.from_rotvec([P.get('inc',0)*D,0,0]).as_quat()","q0=R.from_matrix(Q(0)).as_quat()")
src=src.replace("            if 'pies' in P and t<.05:","            if 'manos' in P and t<P['manos'][2]:\n                for b_,g_ in zip((M.bid[CU.index('LeftHand')],M.bid[CU.index('RightHand')]),P['manos'][1]): d.xfrc_applied[b_,:3]+=np.array(P['manos'][0])*g_*M.M/P['manos'][2]\n            if 'pies' in P and t<.05:")
src=src.replace("er=R.from_matrix(Q(np.clip(t/TA,0,1))@X.T).as_rotvec(); w=d.cvel[pe,:3]","u_=np.clip(t/TA,0,1); du_=.004/TA; Qa=Q(u_); wq=R.from_matrix(Q(min(u_+du_,1.))@Qa.T).as_rotvec()/.004; er=R.from_matrix(Qa@X.T).as_rotvec(); w=d.cvel[pe,:3]-wq")
TP=types.ModuleType('TP'); exec(compile(src,'tipos_gk','exec'),TP.__dict__)
A_=lambda esp,cab,hI,kI,hD,kD,cI=(-20,16,0),rI=44,cD=(-16,16,0),rD=40,tI=0,tD=0: dict(esp=esp,cab=cab,hI=hI,kI=kI,hD=hD,kD=kD,cI=cI,rI=rI,cD=cD,rD=rD,tI=tI,tD=tD)
TOPA=A_((8,0,0),(-10,0,0),(22,82,0),34,(22,82,0),34)                                  # las dos manos al frente, en el balón
TOPA1=A_((4,-14,0),(-10,10,0),(60,78,0),20,(10,60,0),50)
VUELA=A_((-30,0,0),(34,0,0),(118,-30,0),24,(108,-36,0),30,(-34,14,0),34,(-16,18,0),52,20,20)       # se le van las manos para atrás, la barbilla al pecho
AIRE_=A_((6,0,0),(30,0,0),(96,-20,0),30,(84,-30,0),38,(-64,14,0),30,(-46,18,0),52,26,26)
CAE_=A_((14,0,0),(28,0,0),(70,-20,0),34,(62,-28,0),42,(-70,12,0),34,(-54,14,0),50,20,20)
HECHO=A_((44,0,0),(38,0,0),(26,66,0),92,(26,66,0),92,(-84,12,0),84,(-80,14,0),90,20,20)
GIRA=A_((-10,34,0),(10,-20,0),(104,-40,0),16,(46,40,0),60,(-20,16,0),50,(-40,14,0),72,20,20)
ALARG=A_((-18,-10,8),(0,8,6),(134,20,0),12,(134,20,0),14,(-30,8,0),50,(6,18,0),34,30,30)
DOBLE=A_((22,16,0),(18,0,0),(100,-20,0),46,(84,-26,0),40,(-50,14,0),60,(-24,16,0),66,26,26)
RECOG=A_((26,0,0),(22,0,0),(40,60,0),88,(40,60,0),88,(-54,12,0),70,(-40,14,0),78,20,20)
def tipo(M,nom,rs):
    r=lambda a,b:rs.uniform(a,b); lado=rs.choice([-1,1]); hc=M.org['Hips'][1]; fE=TP.FE[rs.randint(3)]; fP=TP.FIN[rs.randint(4)]; s_=r(.03,.05); P=dict(lado=1,d=(0,0,-1),inc=0,flop=.3,gan=1.,arranque=1.,reparte=False)
    vy=lambda TA,e=0: TA*GR/2-.62*hc/TA+e
    if nom=='espalda':
        TA=r(.27,.33); a=r(-104,-86); b=lado*r(0,14)
        P.update(TA=TA,v=r(1.9,2.8),vy=vy(TA,r(-.1,.5)),gu=r(8,14),fin='s',dist=(2.5,.4),reb=r(.6,1.4),dur=1.5,giros=lambda u:(8+(a-8)*u**.8,b*u,0.,0.),golpe=((0,.3,-r(1.6,2.4)),(0,.05,.06),.04),manos=((0,.10,-r(.34,.46)),(1,1),.04),
          claves=[(0,TOPA,1.2),(.03,TOPA,.7),(.12,VUELA,1.0),(TA-.05,AIRE_,.7),(TA+.06,CAE_,.22),(TA+.22,fE,.08),(TA+.46,fE,s_),(1.6,fE,.04)])
    elif nom=='maroma':
        TA=r(.44,.51); a=r(-284,-262)
        P.update(TA=TA,v=r(1.9,2.8),vy=vy(TA,r(-.3,.3)),gu=r(20,34),fin='p',dist=(2.9,.4),flop=.2,reb=r(.5,1.2),dur=1.7,giros=lambda u:(8+(a-8)*u**.92,0.,0.,0.),golpe=((0,.8,-r(1.4,2.2)),(0,.08,.05),.04),manos=((0,.14,-r(.34,.46)),(1,1),.04),
          claves=[(0,TOPA,1.2),(.03,TOPA,.7),(.12,VUELA,1.1),(.24,HECHO,1.2),(TA*.70,HECHO,1.),(TA-.03,TP.AIRE,.6),(TA+.08,fP,.12),(TA+.36,fP,s_),(1.8,fP,.04)])
    elif nom=='trompo':      # le pega en una mano: el brazo se lo lleva y da la vuelta completa mientras cae
        TA=r(.36,.42); a=r(-98,-84); b=r(330,372)
        P.update(TA=TA,v=r(1.6,2.5),vy=vy(TA,r(-.5,.1)),gu=r(16,28),fin='s',dist=(2.7,.4),flop=.2,reb=r(.6,1.4),dur=1.6,giros=lambda u:(6+(a-6)*u**1.3,b*u**.9,0.,0.),golpe=((0,.3,-r(1.4,2.2)),(.12,.05,.06),.04),manos=((0,.06,-r(.55,.75)),(1,.1),.04),
          claves=[(0,TOPA1,1.2),(.03,TOPA1,.7),(.11,GIRA,1.2),(TA-.08,GIRA,.8),(TA-.02,CAE_,.6),(TA+.22,fE,.08),(TA+.48,fE,s_),(1.7,fE,.04)])
    elif nom=='senton':      # aguanta más: cae sentado y se va resbalando
        TA=r(.24,.30); a=r(-24,-8); se=dict(TP.SENT,hI=(30,-30,0),kI=30,hD=(24,-26,0),kD=36,cab=(14,0,0))
        P.update(TA=TA,v=r(3.0,4.0),vy=vy(TA,r(-.7,-.2)),gu=r(22,34),fin='t',dist=(2.0,.5),flop=0,sigue=r(.5,.8),dur=1.3,giros=lambda u:(8+(a-8)*u,0.,lado*5*u,0.),golpe=((0,0,-r(1.6,2.4)),(0,.03,.06),.04),manos=((0,.10,-r(.34,.46)),(1,1),.04),
          claves=[(0,TOPA,1.2),(.03,TOPA,.7),(.12,dict(VUELA,cI=(-50,14,0),cD=(-40,16,0)),1.1),(TA-.05,dict(se,hI=(96,-20,0),hD=(90,-24,0)),1.2),(TA+.10,dict(se,hI=(60,-20,0),hD=(56,-24,0)),1.1),(TA+.34,TP.SENT,1.0),(1.4,TP.SENT,.9)])
    else:                    # iba lanzado (+x) cuando le pegó
        f,l0,alza=dict(rollo=(-450,46,.70),tronco=(-270,78,.18),plancha=(-90,58,.42))[nom]; TA={'rollo':r(.40,.47),'tronco':r(.26,.32),'plancha':r(.32,.38)}[nom]; f+=r(-12,12); boca=nom=='tronco'; fn=fP if boca else fE; al=alza*M.H/2.6
        TG=TA+(.22 if boca else 0); q=TA/TG; y=r(-20,4)
        P.update(d=(.5,0,-.866),TA=TA,v=r(1.6,2.6),alza=al,vy=TA*GR/2-(al*1.0)/TA+r(-1.0,-.4),gu=r(16,28),fin='p' if boca else 's',dist=(2.3,.5),flop=.15,reb=r(.5,1.2),dur=1.6,sigue=.10,giros=lambda u:(-6*(1-u),f*u**.95,y*u,l0+(91-l0)*min(1,u*1.15)),
          golpe=((0,.2,-r(1.2,2.0)),(0,.06,.04),.04),manos=((0,.05,-r(.34,.46)),(1,1),.04),
          claves=[(0,ALARG,1.2),(.03,ALARG,.7),(.11,RECOG if nom=='rollo' else DOBLE,1.5 if nom=='rollo' else 1.1),(TA*.7,RECOG if nom!='plancha' else DOBLE,.9),(TA+.02,RECOG if nom!='plancha' else CAE_,.4),(TA+.20,fn,.09),(TA+.44,fn,s_),(1.7,fn,.04)])
    return P
def une(t,M,P,o,L,cache):
    f=P['fin']; modo='p' if f=='p' else 's'; n1=min(len(o),int((P['TA']+{'t':.46,'s':.50,'p':.46}[f])*FPS)+1); X=o[n1-1][1][3]; G,H=a_huesos(M,o[:n1])
    ys=np.array([baja(t,M,G[i],H[i]) for i in range(n1)]); H=H.copy(); H[:,1]+=gaussian_filter1d(maximum_filter1d(np.maximum(0,-ys-.01),5),2.); H[:,1]-=max(0,baja(t,M,G[-1],H[-1]))*suave(P['TA']+.1,n1/FPS,np.arange(n1)/FPS)
    v=X[:,2] if f=='t' else (X[:,1] if modo=='p' else -X[:,1]); yw=np.degrees(np.arctan2(v[0],v[2])); k=(modo,f=='t')
    if k not in cache: cache[k]=hlev(L,modo,'A',desde=.31 if f=='t' else (.20 if modo=='p' else .05))
    T2,G2,J2,Dz,_=cache[k]; ii=np.linspace(0,len(T2)-1,int(len(T2)/1.32)); i0=np.floor(ii).astype(int); T2=np.interp(ii,np.arange(len(T2)),T2)/1.32; fr_=ii-i0; i1=np.minimum(i0+1,len(G2)-1); Ga,Gb=G2[i0],G2[i1]; G2=np.array([[(R.from_rotvec(R.from_matrix(Gb[i,b]@Ga[i,b].T).as_rotvec()*fr_[i]).as_matrix()@Ga[i,b]) for b in range(Ga.shape[1])] for i in range(len(ii))]); J2=np.stack([np.interp(ii,np.arange(len(J2)),J2[:,q]) for q in range(3)],1); m=len(T2); u=T2/T2[-1]; gi=yw*(1-suave(.08,.60,u)); G3=np.einsum('nij,nbjk->nbik',R.from_rotvec(np.radians(gi)[:,None]*np.array([[0,1.,0]])).as_matrix(),G2)
    w=suave(0,.34,u); q0=C.locales(t,G[-1:]); q2=C.locales(t,G3); Gl=[]; Hl=np.zeros((m,3)); S=[Slerp([0,1],R.from_quat([q0[b,0],q0[b,0]])) for b in range(0)]
    for i in range(m):
        g,_=t.fk([Slerp([0,1],R.from_quat([q0[b,0],q2[b,i]]))(w[i]).as_matrix() for b in range(len(t.n))],[0,0,0]); hh=H[-1][1]*(1-w[i])+J2[i,1]*w[i]; yy=baja(t,M,g,np.array([0,hh,0])); Hl[i,1]=hh-(yy if yy<0 else yy*suave(0,.10,u[i])) if u[i]<.62 else hh-min(yy,0); Gl.append(g)
    Hl[:,1]=gaussian_filter1d(Hl[:,1],1.5,mode='nearest'); c,s_=np.cos(np.radians(gi)),np.sin(np.radians(gi)); dz=np.gradient(J2[:,2]); Hl[:,0]=H[-1][0]+np.cumsum(dz*s_)*w; Hl[:,2]=H[-1][2]+np.cumsum(dz*c)*w
    return np.concatenate([G,np.array(Gl)]),np.concatenate([H,Hl]),n1,yw
TODOS=['espalda','maroma','trompo','senton','rollo','tronco','plancha']; META=dict(rollo=70,tronco=70,plancha=70)
def busca(tM,L,nom,n,cache):
    t,M=tM; M.cuerpo=[g for g in M.cuerpo if mujoco.mj_id2name(M.m,5,g)!='gbola']; res=[]
    for k in range(n):
        P=tipo(M,nom,np.random.RandomState(zlib.crc32(nom.encode())%9999+k)); o=TP.cae(M,P)
        if o is None: continue
        s,c=TP.nota(M,P,o); X=o[min(len(o)-1,int((P['TA']+.5)*60))][1][3]; v=X[:,2] if P['fin']=='t' else (X[:,1] if P['fin']=='p' else -X[:,1]); yw=np.degrees(np.arctan2(v[0],v[2])); me=META.get(nom,0)*(1 if P['fin']=='p' else -1)
        s-=.03*max(0,abs(yw-me)-20); res.append((s,k,P,o,c,yw))
    res.sort(key=lambda x:-x[0]); return res
def ve(M,L,f,ncol=14,giro=60,cam=16):
    import matplotlib; matplotlib.use('Agg'); import matplotlib.pyplot as plt
    t=M.t; fig,ax=plt.subplots(len(L),ncol,figsize=(ncol*2.0,2.0*len(L)),squeeze=False); col=np.zeros(len(t.B))
    for kk,v in dict(pI=1,pD=2,bI=3,bD=4,cab=5).items(): col[t.sel[kk]]=v
    c,s=np.cos(cam*D),np.sin(cam*D); cg,sg=np.cos(giro*D),np.sin(giro*D)
    for r,(nom,G,H,B) in enumerate(L):
        for k,a in enumerate(ax[r]):
            i=int(round(k*(len(H)-1)/(ncol-1))) if not isinstance(B,int) else min(k*B,len(H)-1); P=pts(M,G[i],H[i]); x=P[:,0]*cg-P[:,2]*sg; z=P[:,0]*sg+P[:,2]*cg; y=P[:,1]*c-(z-H[i][0]*sg-H[i][2]*cg)*s; o=np.argsort(z*c+P[:,1]*s); hx=H[i][0]*cg-H[i][2]*sg
            a.scatter(x[o],y[o],s=1.6,c=col[o],cmap='Set1',vmin=0,vmax=8); a.axhline(0,c='k',lw=.5); a.set_xlim(hx-1.7,hx+1.7); a.set_ylim(-.7,2.7); a.set_aspect('equal'); a.set_xticks([]); a.set_yticks([]); a.set_title('%s %.2f z%.1f'%(nom if k==0 else '',i/60,H[i][2]),fontsize=7,pad=1)
    plt.tight_layout(pad=.15); plt.savefig(f,dpi=72); plt.close()
if __name__=='__main__':
    if ARG[1]=='ver':
        tM=prep(ARG[2]); L=Lev(tM[0]); ca={}; LL=[]
        for nom in (ARG[4].split(',') if len(ARG)>4 else TODOS):
            r_=busca(tM,L,nom,int(os.environ.get('N','24')),ca); s,k,P,o,c,yw=r_[0]; G,H,n1,yw=une(*tM,P,o,L,ca); ys=[baja(*tM,G[q],H[q]) for q in range(0,len(H),3)]
            print(nom,len(r_),[round(x[0],1) for x in r_[:4]],{a:round(float(b),1) for a,b in c.items() if abs(b)>.4},'rumbo %.0f dur %.2f cae %.2f fin (%.1f,%.1f) hunde %.2f'%(yw,len(H)/60,n1/60,H[-1][0],H[-1][2],min(ys)),flush=True); LL.append((nom,G,H,None))
        ve(tM[1],LL[:4],ARG[3]); ve(tM[1],LL[4:],ARG[3].replace('.png','b.png')) if LL[4:] else 0; np.save('/tmp/gp_LL.npy',np.array([(a,b,c) for a,b,c,_ in LL],object),allow_pickle=True)
def guarda(D_,nm,t,M,G,H,ta,piso):
    q=C.locales(t,G); un=t.uni; mv=[b for b in range(len(t.n)) if b in M.ix.values()]; n=len(H)
    for b in range(len(t.n)): q[b]=gaussian_filter1d(q[b],(2.6 if nm=='pg_rollo' else 1.7) if any(w in t.n[b] for w in('Arm','Hand','Shoulder')) else .9,axis=0,mode='nearest'); q[b]/=np.linalg.norm(q[b],axis=1)[:,None]
    # al levantarse la pierna daba un latigazo (la rodilla cambia de lado): ahí se reparte en más cuadros
    k0=int(piso*60)-2; vm=np.zeros(n)
    for b in range(len(t.n)):
        if any(w in t.n[b] for w in('UpLeg','Leg','Foot')): d_=np.abs((q[b][1:]*q[b][:-1]).sum(1)); vm[1:]=np.maximum(vm[1:],np.degrees(2*np.arccos(np.clip(d_,0,1))))
    vm[:k0]=0; w_=np.clip(gaussian_filter1d(maximum_filter1d((vm>13).astype(float),15),3.),0,1)[:,None]
    for b in range(len(t.n)):
        if any(w in t.n[b] for w in('UpLeg','Leg','Foot')): g_=gaussian_filter1d(q[b],5.,axis=0,mode='nearest'); q[b]=q[b]*(1-w_)+g_*w_; q[b]/=np.linalg.norm(q[b],axis=1)[:,None]
    # muñecas: tope suave de 58 grados respecto al antebrazo (al apoyarse se quebraban)
    for b in range(len(t.n)):
        if t.n[b] in('LeftHand','RightHand'):
            R0=R.from_matrix(t.Rl[b]); v=(R0.inv()*R.from_quat(q[b])).as_rotvec(); a=np.linalg.norm(v,axis=1); T_=np.radians(58); k=np.where(a>T_*.6,(T_*.6+T_*.4*np.tanh((a-T_*.6)/(T_*.4)))/np.maximum(a,1e-6),1.); v=gaussian_filter1d(v*k[:,None],1.2,axis=0,mode='nearest'); q[b]=(R0*R.from_rotvec(v)).as_quat()
            for i in range(1,n):
                if q[b][i]@q[b][i-1]<0: q[b][i]*=-1
    D_[nm]=dict(fps=60,n=n,h=[round(float((y-t.y0)/t.esc*un),5) for y in H[:,1]],x=[round(float(y/t.esc*un),5) for y in H[:,0]],z=[round(float(y/t.esc*un),5) for y in H[:,2]],q={t.nom.get(t.n[b],t.n[b]):np.round(q[b],4).tolist() for b in mv},bola=np.zeros((n,3)).tolist(),mano=[1.]*n,tc=0.,caer=ta,piso=piso,tj=0.)
if __name__=='__main__' and ARG[1]=='hornea':
    for id in ARG[3].split(','):
        tM=prep(id); L=Lev(tM[0]); ca={}; f_=ARG[2]+'/%s.json'%id; D_=json.load(open(f_))
        for nom in TODOS:
            r_=busca(tM,L,nom,int(os.environ.get('N','60')),ca); s,k,P,o,c,yw=r_[0]; G,H,n1,yw=une(*tM,P,o,L,ca); guarda(D_,'pg_'+nom,*tM,G,H,P['TA'],n1/60); print(id,nom,k,round(s,1),'n',len(H),'fin',np.round(H[-1]-H[0],1),flush=True)
        json.dump(D_,open(f_,'w'))
