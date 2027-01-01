# portero moviéndose: guardia viva, galope de lado, reversa y al frente. Cadera y pies planeados con peso (empuja, vuela, cae y se comprime);
# torso, cabeza y brazos los mueve la física (MuJoCo) y llegan tarde.  python3 gk_mueve.py ver id f | hornea carpeta ids
import sys; ARG=sys.argv[:]; sys.argv=['x','nada']
import lanzada as Z
from lanzada import *
from levanta import rx,ry,rz
# manos: guardia = bajas y abiertas al frente; en movimiento = brazos abiertos a los lados (equilibrio)
GUA=dict(esp=(30,0,0),cab=(-48,0,0),cI=(-50,12,0),rI=60,cD=(-50,12,0),rD=60,hI=(-20,32,-58),kI=36,hD=(-20,32,-58),kD=36,mI=(-28,0),mD=(-28,0))
ABR=dict(GUA,esp=(24,0,0),cab=(-40,0,0),hI=(12,28,-24),kI=36,hD=(12,28,-24),kD=36,mI=(-14,0),mD=(-14,0))
# ph 0 = cae el primer pie. T s, V m/s (x izquierda, z frente)
E={'gm_guardia':dict(T=.92,V=(0,0),H=GUA,y=.70,reb=.036,pp=27,an=2.3,kb=.55),
   'gm_lado':   dict(T=.42,V=(3.9,0),H=ABR,y=.76,reb=.060,pp=20,an=1.5,kb=.30),
   'gm_atras':  dict(T=.52,V=(0,-3.3),H=ABR,y=.76,reb=.042,pp=20,an=1.45,kb=.30),
   'gm_frente': dict(T=.50,V=(0,3.3),H=ABR,y=.76,reb=.045,pp=27,an=1.45,kb=.30)}
def pul(x,c,s): d=(x-c+.5)%1-.5; return np.exp(-.5*(d/s)**2)
def pelvis(L,e,t):
    a=2*np.pi*t/e['T']; ph=(t/e['T'])%1; H=L.H; x=z=0.; pp=e['pp']; rp=yp=0.
    if e['V']==(0,0):   # rebota en las puntas y pasa el peso de un lado a otro
        x=.020*H*np.sin(a); y=e['y']+e['reb']*np.cos(2*a)*.5; rp=-2.6*np.sin(a); yp=3*np.sin(a+.5); pp+=2.2*np.cos(2*a+.6); z=-.05*H
    elif e['V'][0]:     # galope: comprime al juntar los pies, vuela al abrirlos
        y=e['y']+e['reb']*(np.cos(a-2*np.pi*.93)*.85+.25*np.cos(2*(a-2*np.pi*.93))); x=.012*H*np.sin(a+.6); rp=-7.5+5.5*np.cos(a-2*np.pi*.62); yp=7+9*np.cos(a-2*np.pi*.05); pp+=3*np.cos(a-2*np.pi*.45); z=-.045*H
    else:
        s=np.sign(e['V'][1]); x=.030*H*np.sin(a+.25)*1.; y=e['y']+e['reb']*np.cos(2*a-2*np.pi*.86); rp=-5*np.sin(a+.1); yp=s*11*np.cos(a+.2); pp+=2.5*np.cos(2*a-1.2); z=-.05*H
    return np.array([x,y*L.Jr[1],z]),dict(pp=pp,rp=rp,yp=yp)
def pies(L,e,t):
    """-> por pie: (x,z de tobillo, alto, cabeceo, apoyado)"""
    ph=(t/e['T'])%1; r=[]; W=L.w*e['an']; T_=e['T']
    for q in(0,1):
        sg=L.sg[q]
        if e['V']==(0,0):
            u=(ph-(.25 if q else .75))%1; al=0.; r.append((sg*W,0.,.0,6+5*np.cos(4*np.pi*ph)*0,1)); continue
        if e['V'][0]:   # va hacia +x: el izquierdo abre, el derecho cierra
            ini,du=(0.,.44) if q==0 else (.38,.42); S=e['V'][0]*T_; x0=.40*S+W*.10 if q==0 else -.045*S; 
            x0=x0 if q==0 else -.085*S-W*.35
            alto=.085 if q==0 else .075
        else:
            ini,du=(0. if q==0 else .5),.46; S=abs(e['V'][1])*T_; alto=.13
        u=(ph-ini)%1
        def pos(u):
            if e['V'][0]: return np.array([x0-S*u,0.])
            s=np.sign(e['V'][1]); return np.array([sg*W,s*(S*du*.5-S*u)+(-.02 if s<0 else .03)*L.H])
        if u<=du: p=pos(u); k=u/du; pc=(12*suave(.62,1,k) if e['V'][1]>=0 or e['V'][0] else 12*(1-suave(0,.35,k))); r.append((p[0],p[1],0.,pc,1)); continue
        k=(u-du)/(1-du); a_,b_=pos(du),pos(0); vf=pos(1e-3)-pos(0); m=vf/1e-3*(1-du)   # sale y llega con la velocidad del pasto
        h00=2*k**3-3*k**2+1; h10=k**3-2*k*k+k; h01=-2*k**3+3*k*k; h11=k**3-k*k; p=a_*h00+m*h10*.55+b_*h01+m*h11*.55
        ex=k**.85; r.append((p[0],p[1],alto*L.H*np.sin(np.pi*ex)**1.15,(12+16*np.sin(np.pi*min(1,k*1.5)))*(1-k) if e['V'][0] else ((30*np.sin(np.pi*k**.7)+12*(1-k)) if e['V'][1]>0 else 26*np.sin(np.pi*k**1.1)*.9+12*k),0))
    return r
def sim(id,nm):
    e=E[nm]; t,M=prep(id); L=Lev(t); m=M.m; d=mujoco.MjData(m); m.opt.timestep=.0005; m.opt.disableflags|=int(mujoco.mjtDisableBit.mjDSBL_CONTACT); q=M.pose(e['H']); d.qpos[M.qa]=q; T_=e['T']
    def pon(tm):
        J,k=pelvis(L,e,tm); X=ry(k['yp'])@rx(k['pp'])@rz(k['rp']); h_=1e-3; J2,k2=pelvis(L,e,tm+h_); X2=ry(k2['yp'])@rx(k2['pp'])@rz(k2['rp']); h=J-X@L.oj; h2=J2-X2@L.oj
        d.qpos[:3]=h; Q=R.from_matrix(X).as_quat(); d.qpos[3:7]=[Q[3],*Q[:3]]; d.qvel[:3]=(h2-h)/h_; d.qvel[3:6]=X.T@R.from_matrix(X2@X.T).as_rotvec()/h_
        return X
    pon(0); mujoco.mj_forward(m,d); bb=mujoco.mj_name2id(m,1,'bola'); ba=m.jnt_qposadr[m.body_jntadr[bb]]
    n=int(round(T_*FPS)); vu=max(5,int(3.2/T_)); out=[]; FU={'Spine':.95,'Spine01':.8,'Spine02':.7,'neck':1.7,'Head':1.7}; f=np.array([FU.get(c,e['kb']) for c in M.cj]); am=np.array([.30 if c in FU else .17 for c in M.cj])
    pl=[i for i,c in enumerate(M.cj) if c in('UpLeg','Leg','Foot')]
    for i in range(n*vu):
        while d.time<i*T_/n-1e-6:
            X=pon(d.time); qo=q.copy(); yw=pelvis(L,e,d.time)[1]
            # el pecho y la cabeza compensan el giro de la cadera: siguen viendo al balón
            for k,(nn,_) in enumerate(M.jn):
                if nn in('Spine_1','Spine01_1','Spine02_1'): qo[k]=q[k]-yw['yp']*D*.42
                if nn in('Spine_2','Spine01_2','Spine02_2'): qo[k]=q[k]-yw['rp']*D*.22
            d.qfrc_applied[:]=0; d.qfrc_applied[M.dofs]=M.fz*f*((qo-d.qpos[M.qa])*7.-am*d.qvel[M.dofs])+d.qfrc_bias[M.dofs]*0
            # se quita parte de la gravedad de los brazos: que cuelguen con peso pero no se caigan
            d.xfrc_applied[:]=0
            for b in M.bid: d.xfrc_applied[b,1]=m.body_mass[b]*GR*.55
            d.qpos[ba:ba+3]=[30,1,0]; mujoco.mj_step(m,d)
        if i>=n*(vu-1): out.append((d.qpos[:3].copy(),np.array([d.xmat[b].reshape(3,3).copy() for b in M.bid]),0))
    G,_=a_huesos(M,out); pier=[b for b in range(len(t.n)) if t.raiz(b,['LeftUpLeg','RightUpLeg'])]; Hs=[];Gs=[];Fi=[]
    for i in range(n):
        tm=i*T_/n; J,k=pelvis(L,e,tm); P=pies(L,e,tm); kk=dict(J=J,**k,tp=0,rt=0,yt=0,cy=0,cp=0); ab=9 if e['V'][0] else 15
        kk['pie']=[np.array([P[q_][0],L.altopie(q_,ry(L.sg[q_]*ab)@rx(P[q_][3])@ry(-L.yr[q_]))+P[q_][2],P[q_][1]]) for q_ in(0,1)]; kk['pc']=[P[0][3],P[1][3]]; kk['py']=[L.sg[0]*ab,L.sg[1]*ab]; kk['pw']=[1,1]; kk['yr']=L.yr; kk['pr']=[np.array([L.sg[q_]*.40,0,1.]) for q_ in(0,1)]
        kk['mb']=np.eye(3); kk['hom']=[(0,20,20)]*2; kk['mano']=[J,J]; kk['mw']=[0,0]; kk['mk']=[0,0]; kk['md']=[np.array([0,0,1.])]*2; kk['cd']=[np.array([0,0,-1.])]*2; kk['bf']=kk['ba']=kk['bc']=[0,0]
        g,O,_,fi=L.arma(kk); h=G[i].copy(); h[pier]=g[pier]; h[0]=g[0]; Gs.append(h); Hs.append(O[0]); Fi.append((*fi,P[0][4],P[1][4]))
    return t,M,np.array(Gs),np.array(Hs),np.array(Fi)
if __name__=='__main__' and ARG[1]=='ver':
    V=[]
    for nm in (ARG[4].split(',') if len(ARG)>4 else E):
        t,M,G,H,F=sim(ARG[2],nm); o0=np.linalg.norm(G[0]-G[-1]); print(nm,'H%.2f'%M.H,'cierre %.2f paso %.2f'%(o0,np.linalg.norm(G[1]-G[0])),'rodilla',F[:,:2].min(0).round(),F[:,:2].max(0).round()); V+=[(nm,G,H,None),(nm+' L',G,H,None)] if 0 else [(nm,G,H,None)]
    vista(M,V,ARG[3],ncol=10,cam=14,giro=0); vista(M,V,ARG[3].replace('.png','_l.png'),ncol=10,cam=14,giro=65)
if __name__=='__main__' and ARG[1]=='hornea':
    for id in ARG[3].split(','):
        f=ARG[2]+'/%s.json'%id; D_=json.load(open(f))
        for nm in E:
            t,M,G,H,F=sim(id,nm); q=C.locales(t,G); un=t.uni; I=list(range(len(H)))+[0]; mv=[b for b in range(len(t.n)) if b in M.ix.values()]; T_=E[nm]['T']
            D_[nm]=dict(fps=round(len(H)/T_,6),n=len(I),h=[round(float((H[i,1]-t.y0)/t.esc*un),5) for i in I],x=[round(float(H[i,0]/t.esc*un),5) for i in I],z=[round(float(H[i,2]/t.esc*un),5) for i in I],q={t.nom.get(t.n[b],t.n[b]):np.round(q[b][I],4).tolist() for b in mv},bola=[],mano=[],tc=0.,caer=0.,piso=0.,tj=0.); print(id,nm,len(H))
        json.dump(D_,open(f,'w'))
