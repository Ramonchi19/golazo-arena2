# v358: trote y carrera propios de cada titán. Se planean las pisadas (la cadera avanza a V y el pie apoyado no se mueve del pasto),
# el cuerpo sube y baja como un cuerpo que brinca, y torso, brazos y cabeza salen de los números de CIC. Todo en ciclo cerrado.
import json,os,sys
from movs import *
# V m/s; f pasos/s; d parte del ciclo con cada pie en el piso; ade dónde cae el pie (× pierna, adelante de la cadera); y altura media de la cadera; reb rebote (× pierna)
# tp torso, pp cadera (grados al frente); cab cabeza respecto al torso; mec se mece de lado; gc giro de cadera; gp giro de pecho; an separación de pies (× cadera)
# pat qué tan atrás/arriba queda el pie al patear; rod qué tan arriba va la rodilla; br [base, vaivén, abrir, codo, codo que se mueve, retraso]
CIC={
 'leon':{ # Kragor: rey presumido. Trota con el pecho afuera; corre pesado, zancada enorme, puños cerrados cerca de la cara
  'trote':dict(V=3.5,f=3.3,d=.40,ade=.26,y=.945,reb=.035,tp=-3,pp=0,cab=4,mec=5,gc=9,gp=15,an=1.05,pat=(.10,.20),rod=.16,br=[-4,24,26,38,14,.06],cabm=2,cae=6),
  'carrera':dict(V=7.0,f=3.7,d=.29,ade=.40,y=.925,reb=.115,tp=50,pp=28,cab=-40,mec=5,gc=13,gp=20,an=.90,pat=(.34,.46),rod=.40,br=[8,62,24,84,26,.05],cabm=4,cae=4)},
 'turbo':{ # Volt: flaco alto. Nunca se encoge: cadera alta, espalda recta, tijera completa y brazos largos que llegan tarde
  'trote':dict(V=3.6,f=3.9,d=.36,ade=.24,y=.965,reb=.045,tp=3,pp=1,cab=-1,mec=2.5,gc=8,gp=12,an=.90,pat=(.16,.26),rod=.20,br=[0,30,16,34,18,.10],cabm=2,cae=14),
  'carrera':dict(V=7.2,f=3.9,d=.25,ade=.52,y=1.012,reb=.105,tp=48,pp=26,cab=-38,mec=2,gc=16,gp=18,an=.85,pat=(.46,.34),rod=.30,br=[-4,74,18,30,24,.10],cabm=4,cae=22)},
 'yeti':{ # Yeti: bola de nieve en dos patas. Trota balanceándose como pingüino; corre brincando, brazos abiertos, cae pesado
  'trote':dict(V=3.4,f=3.0,d=.42,ade=.24,y=.945,reb=.040,tp=6,pp=2,cab=-6,mec=12,gc=10,gp=12,an=1.12,pat=(.08,.20),rod=.18,br=[8,18,44,34,10,.05],cabm=4,cae=2),
  'carrera':dict(V=6.8,f=3.4,d=.28,ade=.40,y=.925,reb=.165,tp=36,pp=18,cab=-30,mec=11,gc=12,gp=16,an=1.12,pat=(.26,.42),rod=.44,br=[14,40,62,50,16,.07],cabm=8,cae=2)},
}
def ciclo(s,E):
    al=s.Lt+s.Ls; w=s.w; V=E['V']; N=2*int(round(FPS/E['f'])); T_=N/FPS; n=3*N+1; t=np.arange(n)/FPS; ph=t/T_; d=E['d']; a=E['ade']*al; b=V*d*T_-a     # sale a -b
    P=[];Y=[];X=[];ap=[]
    pz,py=E['pat']; kr=E['rod']
    for q in(0,1):
        f=(ph+.5*q)%1.; w_=np.clip((f-d)/(1-d),0,1); so=f<d
        # vuelo del pie respecto a la cadera: patea atrás, pasa doblado por debajo y cae
        vz=-V*(1-d)*T_*.55
        kz=PchipInterpolator([0,.20,.52,.84,1],[-b,-b-pz*al,.02*al+.10*kr*al,a+.10*al,a]); kh=PchipInterpolator([0,.24,.52,.82,1],[0,py*al,(.22+.45*kr)*al,(.10+.22*kr)*al,0])
        z=np.where(so,a-V*f*T_,kz(w_)); h=np.where(so,0,kh(w_)); of=PchipInterpolator([0,.24,.55,.85,1],[62,96,48,-6,-E['cae']*-1.0]); lb=E['cae']
        pt=np.where(so,lb*(1-suave(0,.22,f/d))+62*suave(.52,1.,f/d)**1.4,of(w_))
        P.append(np.stack([s.sg[q]*w*E['an']*np.ones(n),h,z],1)); Y.append(s.sg[q]*3.*np.ones(n)); X.append(pt); ap.append(so.astype(float))
    c=lambda k,fa,ar=1: k*np.cos(2*np.pi*(ar*ph-fa))
    med=d/2           # a la mitad del apoyo izquierdo la cadera va más abajo
    y=E['y']-0; J=np.zeros((n,3)); su=-np.cos(2*np.pi*2*(ph-med-.02)); J[:,1]=y*s.Jr[1]+E['reb']*al*(su*.5+.10*np.cos(4*np.pi*2*(ph-med)))*1.0
    J[:,0]=c(min(.32*w*(E['mec']/6.),.22*w),med+.02)
    J[:,2]=-.02*al*np.sin(4*np.pi*(ph-med))
    # pie izquierdo al frente en ph=0: cadera izquierda adelantada = giro negativo en y
    yp=-c(E['gc'],0.); yt=c(E['gp'],.02); rp=c(E['mec']*.55,med); rt=-c(E['mec'],med+.03); tpm=E['tp']+c(E['cabm']*.8,med+.10,2); ppm=E['pp']+c(2.5,med+.05,2); cp=E['cab']-c(E['cabm'],med+.16,2); cy=-yt*.8; 
    # que el pie apoyado alcance: baja la cadera
    baj=np.zeros(n); dm=s.dmin*1.04
    for i in range(n):
        Rp=ry(yp[i])@rx(ppm[i])@rz(rp[i])
        for q in(0,1):
            hj=J[i]+Rp@[s.sg[q]*w,0,0]; f=(ph[i]+.5*q)%1.; k=0. if ap[q][i]>.5 else np.sin(np.pi*np.clip((f-d)/(1-d),0,1))**.6
            P[q][i,0]=P[q][i,0]*(1-k)+(hj[0]+s.sg[q]*.02*al)*k          # v358: en el aire el pie pasa por debajo de su cadera (antes la espinilla se iba para afuera)
            P[q][i,1]+=s.altopie(q,ry(Y[q][i])@rx(X[q][i])@ry(-s.yr[q])); v=P[q][i]-hj; hz=np.hypot(v[0],v[2])
            if ap[q][i]<.5:
                if np.linalg.norm(v)<dm: P[q][i,1]=hj[1]-np.sqrt(max(dm*dm-hz*hz,0))     # no puede doblar más: baja el pie, no lo saca de lado
                continue
            mx=.985*al
            if np.linalg.norm(v)>mx and hz<mx: baj[i]=max(baj[i],-v[1]-np.sqrt(mx*mx-hz*hz))
    from scipy.ndimage import maximum_filter1d
    baj=np.minimum(gaussian_filter1d(maximum_filter1d(baj,5),3.2,mode='wrap'),.20*al); J[:,1]-=baj
    Gs=[];Js=[]; B=E['br']; Os=[]
    for i in range(n):
        Rp=ry(yp[i]); fw=Rp[:,2]; k=dict(J=J[i],yp=yp[i],pp=ppm[i],rp=rp[i],yt=yt[i],tp=tpm[i],rt=rt[i],cy=cy[i],cp=cp[i],pie=[P[0][i],P[1][i]],pc=[X[0][i],X[1][i]],py=[Y[0][i],Y[1][i]],pw=[.95,.95],yr=s.yr)
        k['pr']=[n1(np.array([s.sg[q]*.03,0,1.])) for q in(0,1)]; k['mb']=ry(yt[i])@rz(rt[i])@rx(tpm[i]*.62)
        h=[]
        for q in(0,1):     # el brazo va contrario a su pierna; el codo se cierra al frente y se suelta atrás, un poco tarde
            o=-np.cos(2*np.pi*(ph[i]+.5*q-B[5]*.6)); o2=-np.cos(2*np.pi*(ph[i]+.5*q-B[5]*.6-.06-B[5])); h.append((np.clip(B[0]+B[1]*o,-78,92),B[2]+5*abs(o),np.clip(B[3]+B[4]*o2,6,130)))
        k['hom']=h; G,O,_,_=s.arma(k); Gs.append(G); Js.append(O[0]); Os.append([O[l[2]] for l in s.leg])
    Gs=np.array(Gs); Js=np.array(Js); t_=s.t; L=np.array([Gs[:,b] if p<0 else np.einsum('nji,njk->nik',Gs[:,p],Gs[:,b]) for b,p in enumerate(t_.pa)])
    for b in range(len(t_.n)):
        q=R.from_matrix(L[b]).as_quat()
        for i in range(1,len(q)):
            if q[i]@q[i-1]<0: q[i]=-q[i]
        q=gaussian_filter1d(q,1.5,axis=0,mode='nearest'); L[b]=R.from_quat(q/np.linalg.norm(q,axis=1)[:,None]).as_matrix()
    for b,p in enumerate(t_.pa): Gs[:,b]=L[b] if p<0 else np.einsum('nij,njk->nik',Gs[:,p],L[b])
    sl=slice(N,2*N+1); return T_,Gs[sl],Js[sl],baj.max()/al,np.array(ap)[:,sl]
def dib(ids,f,ncol=12):
    import matplotlib; matplotlib.use('Agg'); import matplotlib.pyplot as plt
    F=[(i,m) for i in ids for m in('trote','carrera')]; fig,ax=plt.subplots(len(F),ncol,figsize=(30,2.6*len(F)),squeeze=False)
    for r,(i,m) in enumerate(F):
        t=T(i); s=Lev(t); T_,G,J,bj,ap=ciclo(s,CIC[i][m]); print(i,m,'ciclo %.2f baja %.2f'%(T_,bj)); col=np.zeros(len(s.Bm)); n=len(J)
        for kk,v in dict(pI=1,pD=2,bI=3,bD=4,cab=5).items(): col[t.sel[kk][::3]]=v
        for k,a in enumerate(ax[r]):
            q=int(k*(n-1)/ncol); O=[None]*len(t.n)
            for b,p in enumerate(t.pa): O[b]=J[q] if p<0 else O[p]+G[q][p]@t.ro[b]*t.esc
            Pt=s.malla(G[q],np.array(O)); h=Pt[:,2]; pr=Pt[:,0]; o=np.argsort(-pr if 0 else pr); a.scatter(h[o],Pt[o,1],s=3,c=col[o],cmap='Set1',vmin=0,vmax=8); a.axhline(0,lw=.5); a.set_xlim(-1.9,1.9); a.set_ylim(-.3,3.2); a.set_aspect('equal'); a.set_xticks([]); a.set_yticks([])
        ax[r][0].set_title(i+' '+m,fontsize=10)
    plt.tight_layout(pad=.2); plt.savefig(f,dpi=54); plt.close()
if __name__=='__main__' and sys.argv[1]=='ver': dib(sys.argv[2].split(','),sys.argv[3])
if __name__=='__main__' and sys.argv[1]=='hornea':   # python3 ciclo.py hornea movs leon,turbo,yeti -> agrega trote y carrera al json de cada titán
    from tipos import self_g
    class H_: pass
    for id in sys.argv[3].split(','):
        s=H_(); s.t=t=T(id); L=Lev(t); R0=L.R0[L.ix['Hips']]; f=sys.argv[2]+'/%s.json'%id; D_=json.load(open(f))
        for m in('trote','carrera'):
            T_,G,J,_,_=ciclo(L,CIC[id][m]); q=np.array(C.locales(t,G)); c=self_g(s,q,J[:,1],J-R0); c['fps']=60; c['v']=CIC[id][m]['V']; D_[m]=c
        json.dump(D_,open(f,'w'))
    print('ok',sys.argv[3])
