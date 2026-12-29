# v388: atajadas cercanas. paso = un paso y el brazo (rasa: rodilla al piso); hinca = estaba tirado y el tiro va al cuerpo.
# Los pies quedan clavados y la cadera la lleva el plan; torso, brazos, cabeza y balón van con física (MuJoCo).  python3 cerca.py ver id f | hornea carpeta ids
import sys; ARG=sys.argv[:]; sys.argv=['x','nada']
from lanzada import *
from levanta import rx,ry,rz
from scipy.interpolate import PchipInterpolator as PC
LISTO=dict(esp=(24,0,0),cab=(-30,0,0),hI=(14,26,0),kI=48,hD=(14,26,0),kD=48); TIENE=dict(esp=(26,0,0),cab=(-30,0,0),hI=(4,74,0),kI=88,hD=(4,74,0),kD=88)
def cv(v):
    o=[v[0]]
    for k in v[1:]:
        if k[0]>o[-1][0]+.02: o.append(k)
    return PC([a for a,_ in o],np.array([b for _,b in o],float),axis=0)
def plan(M,L,fam,alt,at):
    al=L.Lt+L.Ls; ax=L.w*2.; ha=L.ha; hi=(L.kr+L.Lt*.985)/L.Jr[1]; V=lambda *a:np.array(a,float); y0=.765; z0=-.055*L.H; c={}
    if fam=='paso':
        TC={'raso':.24,'medio':.22,'alto':.24}[alt]; T_=1.02 if alt=='raso' else .88; s=al*{'raso':.42,'medio':.50,'alto':.40}[alt]; xf=s*.55; k=TC
        c['x']=[(0,0),(k*.35,-.03*al),(k,s*.86),(k+.12,s*1.0),(k+.30,s*.92),(T_-.12,xf),(T_,xf)]
        c['pp']=[(0,23),(k,{'raso':34,'medio':16,'alto':4}[alt]),(k+.2,{'raso':38,'medio':20,'alto':12}[alt]),(T_,23)]
        c['rp']=[(0,0),(k*.4,3),(k,{'raso':-10,'medio':-19,'alto':-15}[alt]),(k+.14,{'raso':-13,'medio':-22,'alto':-13}[alt]),(T_-.15,3),(T_,0)]
        c['yp']=[(0,0),(k,{'raso':20,'medio':-12,'alto':-8}[alt]),(k+.10,{'raso':26,'medio':-22,'alto':-16}[alt]),(T_-.15,4),(T_,0)]
        c['pi0']=[(0,V(ax,0,0)),(.03,V(ax,0,0)),(k*.55,V(ax+s*.75,.13*al,.03*al)),(k-.02,V(ax+s*1.25,0,.10*al)),(T_-.42,V(ax+s*1.25,0,.10*al)),(T_-.30,V(ax+s*.95,.08*al,.05*al)),(T_-.16,V(ax+xf,0,0)),(T_,V(ax+xf,0,0))]; c['pc0']=[(0,0),(T_,0)]
        if alt=='raso':
            c['y']=[(0,y0),(k*.4,.72),(k,hi*1.06),(k+.10,hi*.99),(k+.26,hi*.99),(T_-.30,.66),(T_-.12,.79),(T_,y0)]; c['z']=[(0,z0),(k,-.02*al),(k+.2,0),(T_-.2,z0),(T_,z0)]
            kx=s*.62-L.w*.4; c['pi1']=[(0,V(-ax,0,0)),(.05,V(-ax,0,0)),(k,V(kx*.6-ax*.4,.03*al,-L.Ls*.80)),(k+.08,V(kx*.6-ax*.4,.0,-L.Ls*.92)),(T_-.50,V(kx*.6-ax*.4,0,-L.Ls*.92)),(T_-.36,V(kx*.6-ax*.5,.09*al,-L.Ls*.5)),(T_-.16,V(xf-ax,0,0)),(T_,V(xf-ax,0,0))]; c['pc1']=[(0,0),(.05,0),(k,120),(k+.08,160),(T_-.50,160),(T_-.36,75),(T_-.16,0),(T_,0)]
        else:
            c['y']=[(0,y0),(k*.4,.70),(k,{'medio':.80,'alto':.90}[alt]),(k+.14,{'medio':.72,'alto':.80}[alt]),(T_-.25,.76),(T_,y0)]; c['z']=[(0,z0),(k,.03*al),(k+.12,-.03*al),(T_-.2,z0),(T_,z0)]
            c['pi1']=[(0,V(-ax,0,0)),(T_-.44,V(-ax,0,0)),(T_-.28,V(-ax+xf*.6,.08*al,0)),(T_-.13,V(xf-ax,0,0)),(T_,V(xf-ax,0,0))]; c['pc1']=[(0,0),(k*.5,0),(k,42 if alt=='alto' else 28),(k+.25,14),(T_-.44,20),(T_-.13,0),(T_,0)]
        E={'raso':dict(esp=(34,8,-20),cab=(-34,-8,6),hI=(52,40,0),kI=12,hD=(-6,62,0),kD=16),'medio':dict(esp=(4,-14,-26),cab=(-10,12,16),hI=(116,52,0),kI=10,hD=(56,112,0),kD=16),'alto':dict(esp=(-10,-8,-20),cab=(-22,10,12),hI=(128,40,0),kI=10,hD=(112,66,0),kD=22)}[alt]
        G={'raso':dict(esp=(44,16,-26),cab=(-30,-10,0),hI=(46,0,0),kI=46,hD=(4,20,0),kD=54),'medio':dict(esp=(-6,34,-14),cab=(-6,-20,10),hI=(84,-10,0),kI=60,hD=(34,56,0),kD=60),'alto':dict(esp=(-26,20,-10),cab=(-16,-14,8),hI=(136,-14,0),kI=48,hD=(118,14,0),kD=58)}[alt]
        C0=dict(esp=(28,0,10),cab=(-30,0,-6),hI=(24,14,0),kI=60,hD=(20,30,0),kD=56); K=[(0,LISTO,1.),(.03,C0,1.4),(k*.5,E,2.6),(k*.95,E,2.8)]
    else:
        TC=.24; k=TC; T_=1.12; zk=.10*al; bz=-L.Ls*.92; F=.38*al
        c['x']=[(0,0),(T_-.45,0),(T_-.30,.10*al),(T_,0)]; c['rp']=[(0,0),(k,0),(T_-.45,-4),(T_-.25,3),(T_,0)]; c['yp']=[(0,0),(k+.12,-6),(T_,0)]
        c['pp']=[(0,44),(k,8),(k+.10,-6),(k+.26,14),(T_-.4,30),(T_,23)]; c['y']=[(0,hi*.90),(k,hi*1.03),(k+.10,hi*.97),(T_-.50,hi*1.0),(T_-.28,.66),(T_-.10,.785),(T_,y0)]; c['z']=[(0,-.16*al),(k,.02*al),(k+.10,-.08*al),(T_-.5,0),(T_-.25,F*.75+z0),(T_,F+z0)]
        c['pi0']=[(0,V(ax,0,bz)),(T_-.66,V(ax,0,bz)),(T_-.55,V(ax*1.2,.10*al,-.05*al)),(T_-.44,V(ax*1.1,0,F)),(T_,V(ax,0,F))]; c['pc0']=[(0,160),(T_-.66,160),(T_-.55,60),(T_-.44,0),(T_,0)]
        c['pi1']=[(0,V(-ax,0,bz)),(T_-.40,V(-ax,0,bz)),(T_-.26,V(-ax*1.1,.12*al,F*.3)),(T_-.12,V(-ax,0,F)),(T_,V(-ax,0,F))]; c['pc1']=[(0,160),(T_-.42,160),(T_-.26,50),(T_-.12,0),(T_,0)]
        if alt=='alto': E=dict(esp=(-8,0,0),cab=(-26,0,0),hI=(120,74,0),kI=22,hD=(120,74,0),kD=22); G=dict(esp=(-24,8,0),cab=(-22,0,0),hI=(126,20,0),kI=60,hD=(126,20,0),kD=60)
        elif alt=='medio': E=dict(esp=(8,0,0),cab=(-14,0,0),hI=(20,82,0),kI=42,hD=(20,82,0),kD=42); G=dict(esp=(-12,8,0),cab=(6,0,0),hI=(34,40,0),kI=88,hD=(34,40,0),kD=88)
        else: E=dict(esp=(24,0,0),cab=(-26,0,0),hI=(12,64,0),kI=34,hD=(12,64,0),kD=34); G=dict(esp=(40,6,0),cab=(-24,0,0),hI=(20,14,0),kI=50,hD=(20,14,0),kD=50)
        K=[(0,dict(esp=(26,0,0),cab=(-40,0,0),hI=(20,40,0),kI=96,hD=(20,40,0),kD=96),1.),(k*.55,E,2.4),(k*.95,E,2.6)]
    K+=[(k+.02,E,1.0),(k+.10,G,1.3)]
    if at: K+=[(k+.24,TIENE,1.1),(T_,TIENE,1.)]
    else: K+=[(k+.20,G,1.1),(k+.46,LISTO,1.0),(T_,LISTO,1.)]
    return dict(TC=TC,T=T_,K=K,c={q:cv(v) for q,v in c.items()})
def sim(id,fam,alt,at,tM=None):
    t,M=tM or prep(id); L=Lev(t); P=plan(M,L,fam,alt,at); C_=P['c']; TC=P['TC']; T_=P['T']; m=M.m; d=mujoco.MjData(m); m.opt.timestep=.0005; m.opt.disableflags|=int(mujoco.mjtDisableBit.mjDSBL_CONTACT); K=[(a,M.pose(b),f) for a,b,f in P['K']]; tk=[k[0] for k in K]; d.qpos[M.qa]=K[0][1]
    bid={n:mujoco.mj_name2id(m,1,n) for n in('bola','LeftHand','RightHand')}; ba=m.jnt_qposadr[m.body_jntadr[bid['bola']]]; bd=m.jnt_dofadr[m.body_jntadr[bid['bola']]]; pa={'Left':M.palma[0],'Right':M.palma[1]}
    def base(tm): f=lambda q:float(C_[q](min(max(tm,0),T_))); return np.array([f('x'),f('y')*L.Jr[1],f('z')]),dict(pp=f('pp'),rp=f('rp'),yp=f('yp'))
    def pon(tm):
        J,k=base(tm); X=ry(k['yp'])@rx(k['pp'])@rz(k['rp']); e=1e-3; J2,k2=base(tm+e); X2=ry(k2['yp'])@rx(k2['pp'])@rz(k2['rp']); h=J-X@L.oj; h2=J2-X2@L.oj
        d.qpos[:3]=h; Q=R.from_matrix(X).as_quat(); d.qpos[3:7]=[Q[3],*Q[:3]]; d.qvel[:3]=(h2-h)/e; d.qvel[3:6]=X.T@R.from_matrix(X2@X.T).as_rotvec()/e
    pon(0); mujoco.mj_forward(m,d); d.eq_active[:]=0; lig=False; out=[];B=[]; n=int(round(T_*FPS))+1; fz=np.array([{'Spine':.85,'Spine01':.7,'Spine02':.6,'neck':1.6,'Head':1.6}.get(c,.55) for c in M.cj]); bv=34. if at else 0
    for i in range(n):
        while d.time<i/FPS-1e-6:
            tt=d.time; pon(tt)
            if tt>=TC and not lig:
                lig=True; ps=[d.xpos[bid[s+'Hand']]+d.xmat[bid[s+'Hand']].reshape(3,3)@pa[s] for s in pa]; b0=(ps[0]+ps[1])/2
                if at:
                    d.qpos[ba:ba+7]=[*b0,1,0,0,0]; d.qvel[bd:bd+6]=[0,0,-bv*.5,0,0,0]; ax_=ps[0]-ps[1]; ax_=ax_/max(np.linalg.norm(ax_),1e-6)
                    for s,e,sg in(('Left','eI',1),('Right','eD',-1)):
                        q=mujoco.mj_name2id(m,mujoco.mjtObj.mjOBJ_EQUALITY,e); m.eq_data[q,:3]=ax_*sg*.38+np.array([0,-.02,-.08]); m.eq_data[q,3:6]=pa[s]; d.eq_active[q]=1
            j=min(np.searchsorted(tk,tt,side='right'),len(K)-1); a,b=K[max(j-1,0)],K[j]; u=0 if b[0]==a[0] else np.clip((tt-a[0])/(b[0]-a[0]),0,1); u=u*u*(3-2*u); q=a[1]*(1-u)+b[1]*u; ff=a[2]*(1-u)+b[2]*u
            d.qfrc_applied[:]=0; d.xfrc_applied[:]=0; d.qfrc_applied[M.dofs]=M.fz*fz*ff*((q-d.qpos[M.qa])*9.-.32*d.qvel[M.dofs]/max(ff,1)**.5)
            if not at and TC<=tt<TC+.03:
                for s in pa: d.xfrc_applied[bid[s+'Hand'],2]-=.012*M.M*44/.03
            if at and lig:
                d.qfrc_applied[bd+1]+=m.body_mass[bid['bola']]*GR; g=np.clip((tt-TC-.05)/.12,0,1); pe=M.bid[3]; X=d.xmat[pe].reshape(3,3); ph=d.xpos[pe]+X@M.hold; Fz=g*.05*M.M*(120*(ph-d.xpos[bid['bola']])-14*(d.qvel[bd:bd+3]-d.cvel[pe,3:])); d.xfrc_applied[bid['bola'],:3]=Fz; d.xfrc_applied[pe,:3]=-Fz
            mujoco.mj_step(m,d)
        pon(d.time); mujoco.mj_forward(m,d); out.append((d.qpos[:3].copy(),np.array([d.xmat[b].reshape(3,3).copy() for b in M.bid]),0)); B.append(d.xpos[bid['bola']].copy())
    m.opt.disableflags&=~int(mujoco.mjtDisableBit.mjDSBL_CONTACT); G,_=a_huesos(M,out); pier=[b for b in range(len(t.n)) if t.raiz(b,['LeftUpLeg','RightUpLeg'])]; Hs=[]; Gs=[]; falta=0
    for i in range(n):
        tt=i/FPS; J,k=base(tt); kk=dict(J=J,**k,tp=0,rt=0,yt=0,cy=0,cp=0); kk['pie']=[]; kk['pc']=[]; kk['pr']=[]
        for q_ in(0,1):
            p=C_['pi%d'%q_](tt); pc=float(C_['pc%d'%q_](tt)); sx=L.sg[q_]; w=np.clip((pc-60)/60,0,1); kk['pc'].append(pc); kk['pie'].append(np.array([p[0],max(p[1],0)+L.altopie(q_,ry(sx*15)@rx(pc)@ry(-L.yr[q_])),p[2]])); kk['pr'].append(np.array([sx*.42,0,1.])*(1-w)+np.array([sx*.12,-.6,1.])*w)
        kk['py']=[L.sg[0]*15,L.sg[1]*15]; kk['pw']=[1,1]; kk['yr']=L.yr; kk['mb']=np.eye(3); kk['hom']=[(0,20,20)]*2; kk['mano']=[J,J]; kk['mw']=[0,0]; kk['mk']=[0,0]; kk['md']=[np.array([0,0,1.])]*2; kk['cd']=[np.array([0,0,-1.])]*2; kk['bf']=kk['ba']=kk['bc']=[0,0]
        g,O,_,_=L.arma(kk); falta=max(falta,max(np.linalg.norm(O[L.leg[q_][2]]-kk['pie'][q_]) for q_ in(0,1))); h=G[i].copy(); h[pier]=g[pier]; Gs.append(h); Hs.append(O[0])
    return t,M,np.array(Gs),np.array(Hs),np.array(B),P,falta
TODAS=[('paso',a,b) for a in('raso','medio','alto') for b in(1,0)]+[('hinca',a,b) for a in('raso','medio','alto') for b in(1,0)]
if __name__=='__main__' and ARG[1]=='ver':
    tM=prep(ARG[2]); L=[]
    for f,a,b in TODAS:
        t,M,G,H,B,P,fa=sim(ARG[2],f,a,b,tM); ys=[baja(t,M,G[q],H[q]) for q in range(0,len(H),3)]; i=int(P['TC']*60)+1; print(f,a,b,'pie falta %.2f'%fa,'hunde %.2f'%min(ys),'balon',np.round(B[i]-H[i],2)); L.append((f+a+str(b),G,H,B if b else None))
    vista(M,L,ARG[3],ncol=13,cam=14)
def guarda(D_,nm,t,M,G,H,B,tc,caer,piso,at):
    q=C.locales(t,G); un=t.uni; mv=[b for b in range(len(t.n)) if b in M.ix.values()]
    for b in range(len(t.n)): q[b]=gaussian_filter1d(q[b],.8,axis=0,mode='nearest'); q[b]/=np.linalg.norm(q[b],axis=1)[:,None]
    D_[nm]=dict(fps=60,n=len(H),h=[round(float((y-t.y0)/t.esc*un),5) for y in H[:,1]],x=[round(float(y/t.esc*un),5) for y in H[:,0]],z=[round(float(y/t.esc*un),5) for y in H[:,2]],q={t.nom.get(t.n[b],t.n[b]):np.round(q[b],4).tolist() for b in mv},bola=np.round(np.stack([B[:,0]-H[:,0],B[:,1],B[:,2]-H[:,2]],1) if at else np.zeros((len(H),3)),4).tolist(),mano=[1.]*len(H),tc=tc,caer=caer,piso=piso,tj=0.)
if __name__=='__main__' and ARG[1]=='hornea':
    for id in ARG[3].split(','):
        tM=prep(id); f_=ARG[2]+'/%s.json'%id; D_=json.load(open(f_))
        for f,a,b in TODAS:
            t,M,G,H,B,P,fa=sim(id,f,a,b,tM); guarda(D_,'pz_%s_%s_%s1'%(f,a,'a' if b else 'd'),t,M,G,H,B,P['TC'],.2,0.,b)
        json.dump(D_,open(f_,'w')); print(id,'cerca',len(D_))
