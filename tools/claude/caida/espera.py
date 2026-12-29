# v387: espera con el balón en las manos. La cadera cambia el peso de un pie al otro; torso, brazos, cabeza y balón reaccionan con física (MuJoCo). Ciclo cerrado.  python3 espera.py ver id f | hornea carpeta ids
import sys; ARG=sys.argv[:]; sys.argv=['x','nada']
import lanzada as Z
from lanzada import *
from levanta import rx,ry,rz
TT=2.6; HOLD=dict(esp=(26,0,0),cab=(-30,0,0),cI=(-50,12,0),rI=60,cD=(-50,12,0),rD=60,hI=(4,74,0),kI=88,hD=(4,74,0),kD=88)
def pelvis(L,t):
    a=2*np.pi*t/TT; H=L.H; x=.062*H*np.sin(a)*(1+.12*np.cos(2*a)); y=(.765+.022*np.cos(2*a+.5)-.010*np.cos(a))*L.Jr[1]; z=-.055*H+.010*H*np.sin(2*a+.8)
    return np.array([x,y,z]),dict(pp=23+3.5*np.cos(2*a+.2),rp=-4.6*np.sin(a),yp=7*np.sin(a+.6))
def sim(id):
    t,M=prep(id); L=Lev(t); m=M.m; d=mujoco.MjData(m); m.opt.timestep=.0005; m.opt.disableflags|=int(mujoco.mjtDisableBit.mjDSBL_CONTACT); q=M.pose(HOLD); d.qpos[M.qa]=q
    bid={n:mujoco.mj_name2id(m,1,n) for n in('bola','LeftHand','RightHand')}; ba=m.jnt_qposadr[m.body_jntadr[bid['bola']]]; bd=m.jnt_dofadr[m.body_jntadr[bid['bola']]]; pa={'Left':M.palma[0],'Right':M.palma[1]}
    def pon(tm):
        J,k=pelvis(L,tm); X=ry(k['yp'])@rx(k['pp'])@rz(k['rp']); e=1e-3; J2,k2=pelvis(L,tm+e); X2=ry(k2['yp'])@rx(k2['pp'])@rz(k2['rp']); h=J-X@L.oj; h2=J2-X2@L.oj
        d.qpos[:3]=h; Q=R.from_matrix(X).as_quat(); d.qpos[3:7]=[Q[3],*Q[:3]]; d.qvel[:3]=(h2-h)/e; d.qvel[3:6]=X.T@R.from_matrix(X2@X.T).as_rotvec()/e; return X,h
    pon(0); mujoco.mj_forward(m,d); X=d.xmat[M.bid[3]].reshape(3,3); d.qpos[ba:ba+7]=[*(d.xpos[M.bid[3]]+X@M.hold),1,0,0,0]; mujoco.mj_forward(m,d)
    for s,e in(('Left','eI'),('Right','eD')):
        i=mujoco.mj_name2id(m,mujoco.mjtObj.mjOBJ_EQUALITY,e); sg=1 if s=='Left' else -1; m.eq_data[i,:3]=[sg*.38,-.02,-.10]; m.eq_data[i,3:6]=pa[s]; d.eq_active[i]=1
    out=[];B=[]; n=int(TT*FPS)
    for i in range(n*4):
        while d.time<i/FPS-1e-6:
            pon(d.time); e_=q-d.qpos[M.qa]; d.qfrc_applied[:]=0; f=np.array([{'Spine':.85,'Spine01':.7,'Spine02':.6,'neck':1.6,'Head':1.6}.get(c,.55) for c in M.cj]); d.qfrc_applied[M.dofs]=M.fz*f*(e_*7.-.32*d.qvel[M.dofs]); d.qfrc_applied[bd+1]+=m.body_mass[bid['bola']]*GR
            pe=M.bid[3]; X=d.xmat[pe].reshape(3,3); ph=d.xpos[pe]+X@M.hold; F=.05*M.M*(120*(ph-d.xpos[bid['bola']])-14*(d.qvel[bd:bd+3]-d.cvel[pe,3:])); d.xfrc_applied[:]=0; d.xfrc_applied[bid['bola'],:3]=F; d.xfrc_applied[pe,:3]=-F
            mujoco.mj_step(m,d)
        if i>=n*3: out.append((d.qpos[:3].copy(),np.array([d.xmat[b].reshape(3,3).copy() for b in M.bid]),0)); B.append(d.xpos[bid['bola']].copy())
    G,_=a_huesos(M,out); pier=[b for b in range(len(t.n)) if t.raiz(b,['LeftUpLeg','RightUpLeg'])]; Hs=[]; Gs=[]
    for i in range(n):
        J,k=pelvis(L,i/FPS); ax=L.w*2.0; kk=dict(J=J,**k,tp=0,rt=0,yt=0,cy=0,cp=0); kk['pie']=[np.array([L.sg[q_]*ax,L.altopie(q_,ry(L.sg[q_]*15)@ry(-L.yr[q_])),0.]) for q_ in(0,1)]; kk['pc']=[0,0]; kk['py']=[L.sg[0]*15,L.sg[1]*15]; kk['pw']=[1,1]; kk['yr']=L.yr; kk['pr']=[np.array([L.sg[q_]*.42,0,1.]) for q_ in(0,1)]
        kk['mb']=np.eye(3); kk['hom']=[(0,20,20)]*2; kk['mano']=[J,J]; kk['mw']=[0,0]; kk['mk']=[0,0]; kk['md']=[np.array([0,0,1.])]*2; kk['cd']=[np.array([0,0,-1.])]*2; kk['bf']=kk['ba']=kk['bc']=[0,0]
        g,O,_,_=L.arma(kk); h=G[i].copy(); h[pier]=g[pier]; h[0]=g[0]; Gs.append(h); Hs.append(O[0])
    return t,M,np.array(Gs),np.array(Hs),np.array(B)
if __name__=='__main__' and ARG[1]=='ver':
    t,M,G,H,B=sim(ARG[2]); print('cierre',np.abs(G[0]-G[-1]).max(),np.abs(B[0]-B[-1]).max()); vista(M,[('espera',G,H,B),('lado',G,H,B)],ARG[3],ncol=12,giro=30)
if __name__=='__main__' and ARG[1]=='hornea':
    for id in ARG[3].split(','):
        t,M,G,H,B=sim(id); f=ARG[2]+'/%s.json'%id; D_=json.load(open(f)); q=C.locales(t,G); un=t.uni; I=list(range(len(H)))+[0]; mv=[b for b in range(len(t.n)) if b in M.ix.values()]
        for b in range(len(t.n)): q[b]=gaussian_filter1d(q[b],1.,axis=0,mode='wrap'); q[b]/=np.linalg.norm(q[b],axis=1)[:,None]
        D_['pk_espera']=dict(fps=60,n=len(I),h=[round(float((H[i,1]-t.y0)/t.esc*un),5) for i in I],x=[round(float(H[i,0]/t.esc*un),5) for i in I],z=[round(float(H[i,2]/t.esc*un),5) for i in I],q={t.nom.get(t.n[b],t.n[b]):np.round(q[b][I],4).tolist() for b in mv},bola=[],mano=[],tc=0.,caer=0.,piso=0.,tj=0.)
        json.dump(D_,open(f,'w')); print(id,'espera',len(D_))
