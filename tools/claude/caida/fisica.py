# v349: caídas con física de cuerpo articulado (MuJoCo). Cada titán con sus medidas; músculos que se van aflojando.
import numpy as np, mujoco, sys, json, os
from scipy.spatial.transform import Rotation as R
from esq import *
from levanta import eje_rodilla
D=np.pi/180
CU=['Hips','Spine','Spine01','Spine02','neck','Head']+[s+n for s in('Left','Right') for n in('UpLeg','Leg','Foot','Arm','ForeArm','Hand')]
PADRE={'Spine':'Hips','Spine01':'Spine','Spine02':'Spine01','neck':'Spine02','Head':'neck'}
for s in('Left','Right'): PADRE.update({s+'UpLeg':'Hips',s+'Leg':s+'UpLeg',s+'Foot':s+'Leg',s+'Arm':'Spine02',s+'ForeArm':s+'Arm',s+'Hand':s+'ForeArm'})
MASA=dict(Hips=.15,Spine=.10,Spine01=.09,Spine02=.17,neck=.02,Head=.09,UpLeg=.075,Leg=.04,Foot=.018,Arm=.028,ForeArm=.018,Hand=.01)
corto=lambda n:n.replace('Left','').replace('Right','')
GR=22.0
ROD={'peq':90,'med':86,'atl':80,'gra':74}   # v352: hasta dónde dobla la rodilla (piernas cortas y gruesas, menos)
RMIN=6
class Mod:
    def __init__(s,t):
        s.er=eje_rodilla(t); s.t=t; t.B3=t.B[::5]; t.P3=t.P[::5]; t.sel3={k:v[::5] for k,v in t.sel.items()}; s.ix={n:t.ix[n if n in t.ix else {'neck':'Neck'}[n]] for n in CU}
        W=t.pts(t.G0,t.O0)-[0,t.y0,0]; s.org={n:t.O0[s.ix[n]]*t.esc for n in CU}
        # a qué cuerpo pertenece cada vértice (hueso o su ancestro simulado)
        inv={v:k for k,v in s.ix.items()}
        def due(b):
            while b not in inv: b=t.pa[b]
            return inv[b]
        dv=np.array([due(b) for b in range(len(t.n))])[t.B]
        s.H=W[:,1].max()-W[:,1].min(); t.cola=(dv=='Hips')&(np.linalg.norm(W-s.org['Hips'],axis=1)>.24*s.H); s.M={'peq':45.,'med':70.,'atl':110.,'gra':150.}[t.g]
        x=['<mujoco><option timestep="0.001" gravity="0 -%g 0" integrator="implicitfast" cone="elliptic" impratio="3"><flag midphase="disable"/></option><compiler angle="degree"/><default><geom friction="%g 0.02 0.001" solref="0.012 1.0" solimp="0.9 0.97 0.01"/><joint limited="true" solreflimit="0.02 1"/></default><worldbody><geom name="piso" type="plane" size="50 50 .1" zaxis="0 1 0" contype="1" conaffinity="1"/><geom name="muro" type="plane" size="50 50 .1" pos="0 0 -90" contype="1" conaffinity="15" friction="0.12 0.02 0.001"/><geom name="muro2" type="plane" size="50 50 .1" pos="0 0 90" zaxis="0 0 -1" contype="1" conaffinity="15" friction="0.12 0.02 0.001"/>'%(GR,.85)]
        s.jn=[]
        def hijo(n):
            o=s.org[n]; p=PADRE.get(n); rel=o-(s.org[p] if p else 0); c=corto(n); L=1 if n.startswith('Left') else -1
            x.append('<body name="%s" pos="%f %f %f">'%(n,*rel))
            ks=s.M*s.H**2     # escala de par
            def j(eje,a,b,dm,arm=.0006,ext=''):
                nm='%s_%d'%(n,sum(q[0].startswith(n+'_') for q in s.jn)); s.jn.append((nm,c))
                x.append('<joint name="%s" type="hinge" axis="%f %f %f" range="%g %g" damping="%f" armature="%f" %s/>'%(nm,*eje,a,b,dm*ks,arm*ks,ext))
            if p is None: x.append('<freejoint name="raiz"/>')
            elif c in('Spine','Spine01','Spine02'): j((1,0,0),-16,24,.03); j((0,1,0),-16,16,.03); j((0,0,1),-13,13,.03)
            elif c in('neck','Head'): j((1,0,0),-30,28,.006); j((0,1,0),-38,38,.006); j((0,0,1),-18,18,.006)
            elif c=='UpLeg': fx={'peq':-86,'med':-88,'atl':-80,'gra':-80}[t.g]; j((1,0,0),fx,13,.034,.0006,'stiffness="%f" springref="0"'%(.07*ks)); j((0,0,1),*((-5,24) if L>0 else (-24,5)),.045); j((0,1,0),-9,9,.045)   # v351: cadera de persona panzona
            elif c=='Leg': j(tuple(s.er[0 if L>0 else 1]),RMIN,ROD[t.g],.034,.0022,'stiffness="%f" springref="12" solreflimit="0.008 1"'%(.045*ks))   # v352: rodilla con peso; suelta, tiende a quedar casi estirada
            elif c=='Foot': j((1,0,0),-14,44,.0035); j((0,0,1),-7,7,.0035)
            elif c=='Arm': j((0,0,1),*((-42,95) if L>0 else (-95,42)),.007); j((0,1,0),*((-105,40) if L>0 else (-40,105)),.007); j((1,0,0),-70,70,.007)
            elif c=='ForeArm':
                da=s.org[n]-s.org[p]; e=np.cross(da,[0,0,1.]); e/=np.linalg.norm(e); j(e,2,138,.0035)
            elif c=='Hand': j((1,0,0),-40,40,.0012); j((0,0,1),-45,45,.0012)
            V=W[dv==n]-o
            m=MASA[c]*s.M
            if c=='Hips' and len(V)<8:   # v352: sin malla en la cadera (Gigante): se toma lo que la rodea
                V=np.random.RandomState(1).uniform([-.12,-.09,-.06],[.12,.09,.10],(60,3))*s.H
            if len(V)<8: V=np.random.RandomState(0).randn(20,3)*.05
            lo=np.percentile(V,3,axis=0); hi=np.percentile(V,97,axis=0); ce=(lo+hi)/2; h=np.maximum((hi-lo)/2,.03)
            if c=='Hips':   # sin contar colas ni capas
                lim=np.array([.17,.12,.15])*s.H; q_=np.clip(ce,-.05*s.H,.05*s.H); ce=np.where(h>lim,q_,ce); h=np.minimum(h,lim)
            if c in('UpLeg','Leg','Arm','ForeArm'):
                k={'UpLeg':'Leg','Leg':'Foot','Arm':'ForeArm','ForeArm':'Hand'}[c]; q=s.org[n[:len(n)-len(c)]+k]-o; ln=np.linalg.norm(q); u=q/ln
                d=np.linalg.norm(V-np.outer(V@u,u),axis=1); r=np.clip(np.percentile(d,70),.04,min(ln*.8,.105*s.H if t.id=='gigante' and c=='UpLeg' else 9))
                a,b=u*min(r*.4,ln*.3),q-u*min(r*.4,ln*.3)
                g='type="capsule" fromto="%f %f %f %f %f %f" size="%f"'%(*a,*b,r)
            elif c=='Foot': g='type="box" pos="%f %f %f" size="%f %f %f"'%(*ce,*h)
            else: g='type="ellipsoid" pos="%f %f %f" size="%f %f %f"'%(*ce,*(h*1.06))
            # brazos y piernas chocan contra el piso y contra el torso contrario; vecinos no
            # 1 piso y muro, 2 torso, 4 cabeza, 8 muslos, 16 espinilla izq, 32 espinilla der
            if c in('Hips','Spine','Spine01','Spine02'): ct,ca=2,1
            elif c in('neck','Head'): ct,ca=4,1
            elif c=='UpLeg': ct,ca=8,1|2
            elif c in('Leg','Foot'): ct,ca=(16,1|2|4|8) if L>0 else (32,1|2|4|8|16)
            elif c in('ForeArm','Hand'): ct,ca=0,1|2|4|8|16|32
            else: ct,ca=0,1
            x.append('<geom name="g%s" %s mass="%f" contype="%d" conaffinity="%d"/>'%(n,g,m,ct,ca))
            for k in CU:
                if PADRE.get(k)==n: hijo(k)
            x.append('</body>')
        hijo('Hips'); x.append('</worldbody>')
        # lo que ya se encima estando de pie no choca (muslos gruesos, panza)
        m0=mujoco.MjModel.from_xml_string(''.join(x)+'</mujoco>'); d0=mujoco.MjData(m0); d0.qpos[1]=50; ex=set()
        for q in(0.,.35):
            for k in range(m0.njnt):
                if m0.jnt_type[k]==3: lo_,hi_=m0.jnt_range[k]; nk=mujoco.mj_id2name(m0,3,k); d0.qpos[m0.jnt_qposadr[k]]=np.clip(q if 'Leg_0' in nk and 'Up' not in nk else (-q if 'UpLeg_0' in nk else 0),lo_,hi_)
            mujoco.mj_forward(m0,d0)
            for cc in d0.contact[:d0.ncon]:
                if cc.dist<-.01: ex.add(tuple(sorted((m0.geom_bodyid[cc.geom1],m0.geom_bodyid[cc.geom2]))))
        x.append('<contact>'+''.join('<exclude body1="%s" body2="%s"/>'%(mujoco.mj_id2name(m0,1,a),mujoco.mj_id2name(m0,1,b)) for a,b in ex if a and b)+'</contact></mujoco>'); s.excl=len(ex)
        s.m=mujoco.MjModel.from_xml_string(''.join(x)); s.gmuro=mujoco.mj_name2id(s.m,5,'muro'); s.gmuro2=mujoco.mj_name2id(s.m,5,'muro2'); s.cuerpo=[g for g in range(s.m.ngeom) if s.m.geom_type[g]!=0]; s.margen=.52; s.bid=[mujoco.mj_name2id(s.m,1,n) for n in CU]
        s.ja={n:s.m.jnt_qposadr[mujoco.mj_name2id(s.m,3,n)] for n,_ in s.jn}; s.dofs=np.array([s.m.jnt_dofadr[mujoco.mj_name2id(s.m,3,n)] for n,_ in s.jn]); s.qa=np.array([s.ja[n] for n,_ in s.jn])
        s.rng=np.array([s.m.jnt_range[mujoco.mj_name2id(s.m,3,n)] for n,_ in s.jn]); s.cj=[c for _,c in s.jn]; s.y0=0
        s.fz=np.array([{'Spine':1.,'Spine01':1.,'Spine02':1.,'neck':.16,'Head':.13,'UpLeg':.7,'Leg':.32,'Foot':.05,'Arm':.2,'ForeArm':.09,'Hand':.02}[c] for c in s.cj])*s.M*s.H**2
    def pose(s,d):
        """grados por articulación: espalda (x,y,z), cabeza, c?(cadera flex,abre,giro) r? t? h?(brazo sube,atrás-adelante,giro) k? m? ; ?=I/D, simétrico"""
        q=np.zeros(len(s.jn)); I={n:i for i,(n,_) in enumerate(s.jn)}
        def p(n,v):
            for k,a in enumerate(np.atleast_1d(v)): q[I['%s_%d'%(n,k)]]=a*D
        for n in('Spine','Spine01','Spine02'): p(n,np.array(d.get('esp',(0,0,0)))/3)
        for n in('neck','Head'): p(n,np.array(d.get('cab',(0,0,0)))/2)
        for l,N,L in(('I','Left',1),('D','Right',-1)):
            a=d.get('c'+l,(0,8,0)); p(N+'UpLeg',(a[0],a[1]*L,a[2]*L)); p(N+'Leg',d.get('r'+l,8)); p(N+'Foot',(d.get('t'+l,0),0))
            a=d.get('h'+l,(-20,-10,0)); p(N+'Arm',(a[0]*L,-a[1]*L,a[2])); p(N+'ForeArm',d.get('k'+l,20)); p(N+'Hand',d.get('m'+l,(0,0)))
        return np.clip(q,s.rng[:,0],s.rng[:,1])
def cae(M,P,dur=1.7,fps=60):
    """P: t claves [(t,pose,fuerza)], v (m/s adelante), vy, w (giro xyz), golpe (fx,fy,fz por masa, punto xyz en el pecho, duración)"""
    m=M.m; d=mujoco.MjData(m); K=[(a,M.pose(b),c) for a,b,c in P['claves']]; tk=[k[0] for k in K]
    d.qpos[M.qa]=K[0][1]; d.qpos[3:7]=[1,0,0,0]; inc=P.get('inc',12)*D; d.qpos[3:7]=[np.cos(inc/2),np.sin(inc/2),0,0]
    d.qpos[:3]=0; mujoco.mj_forward(m,d)
    # parado en el piso
    lo=min(d.geom_xpos[g][1]-(m.geom_size[g][0] if m.geom_type[g]!=6 else np.abs(d.geom_xmat[g].reshape(3,3)[1])@m.geom_size[g]) for g in M.cuerpo); d.qpos[1]=-lo+.01
    d.qvel[:3]=[P.get('vx',0),P['vy'],P['v']*.45]; d.qvel[3:6]=np.array(P.get('w',(0,0,0)))
    n=int(dur*fps)+1; out=[]; pe=M.bid[3]; gb=1000//fps; paso=0; G=P['golpe']; kd=.055
    for i in range(n):
        obj=i/fps
        out.append((d.qpos[:3].copy(),np.array([d.xmat[b].reshape(3,3).copy() for b in M.bid]),d.qvel[:3].copy()))
        while d.time<(i+1)/fps-1e-6:
            t=d.time; j=min(np.searchsorted(tk,t,side='right'),len(K)-1); a,b=K[max(j-1,0)],K[j]; u=0 if b[0]==a[0] else np.clip((t-a[0])/(b[0]-a[0]),0,1); u=u*u*(3-2*u)
            q=a[1]*(1-u)+b[1]*u; f=a[2]*(1-u)+b[2]*u
            e=q-d.qpos[M.qa]; d.qfrc_applied[:]=0; d.qfrc_applied[M.dofs]=M.fz*f*(e*9.0-kd*7*d.qvel[M.dofs]*np.sqrt(max(f,.02)))
            d.xfrc_applied[:]=0
            if t<G[2]:
                F=np.array(G[0])*M.M/G[2]; r=d.xmat[pe].reshape(3,3)@(np.array(G[1])*M.H); d.xfrc_applied[pe,:3]=F; d.xfrc_applied[pe,3:]=np.cross(r+d.xpos[pe]-d.xipos[pe],F)
            if t<P['TA']+.12:      # guía suave en el aire: llega de pecho, un poco de lado
                k=1. if t<P['TA'] else 1-(t-P['TA'])/.12
                u=np.clip(t/P['TA'],0,1); X=d.xmat[pe].reshape(3,3); Q=R.from_euler('xyz',[P['rol']*u,P['yaw']*u,0][:0] or [0,0,0]).as_matrix()
                Q=R.from_rotvec([(P['inc']+(P['pit']-P['inc'])*u**.8)*D,0,0]).as_matrix()@R.from_euler('y',P['rol']*u,degrees=True).as_matrix(); Q=R.from_euler('y',P['yaw']*u,degrees=True).as_matrix()@Q
                er=R.from_matrix(Q@X.T).as_rotvec(); w=d.cvel[pe,:3]
                d.xfrc_applied[pe,3:]+=k*M.M*M.H**2*(er*P['gu']-w*P['gu']*.07)
            mujoco.mj_step(m,d)
            if not np.isfinite(d.qpos).all() or abs(d.qpos[1])>6: return None
    return out
CORRE=dict(esp=(12,0,0),cab=(-6,0,0),cI=(-42,4,0),rI=38,cD=(18,4,0),rD=52,hI=(-34,-35,0),kI=70,hD=(-34,30,0),kD=70)
GOLPE=dict(esp=(-42,0,0),cab=(-46,0,0),cI=(6,8,0),rI=45,cD=(24,8,0),rD=72,tI=30,tD=30,hI=(15,-34,0),kI=30,hD=(5,-38,0),kD=40)
AIRE=dict(esp=(-26,0,0),cab=(-30,0,0),cI=(14,12,0),rI=28,cD=(24,14,0),rD=52,tI=45,tD=45,hI=(62,20,0),kI=35,hD=(48,-10,0),kD=30)
AIRE_L=dict(esp=(-20,6,0),cab=(-20,0,0),cI=(4,10,0),rI=60,cD=(26,14,0),rD=95,tI=45,tD=45,hI=(58,30,0),kI=50,hD=(44,-20,0),kD=35)
FIN=[dict(esp=(4,8,6),cab=(2,34,6),cI=(2,6,-8),rI=4,cD=(-12,20,6),rD=34,tI=52,tD=40,hI=(70,35,0),kI=105,hD=(8,-6,30),kD=35,mI=(20,20),mD=(-15,10)),
     dict(esp=(6,-8,-8),cab=(4,-36,-6),cI=(-14,22,6),rI=38,cD=(0,2,4),rD=10,tI=45,tD=52,hI=(-12,22,0),kI=95,hD=(74,10,0),kD=55,mI=(25,0),mD=(-20,-20)),
     dict(esp=(8,10,-4),cab=(6,30,8),cI=(4,-6,0),rI=6,cD=(6,-4,10),rD=34,tI=54,tD=48,hI=(60,70,0),kI=118,hD=(55,60,0),kD=112,mI=(10,20),mD=(10,-20)),
     dict(esp=(4,-6,8),cab=(2,-30,-8),cI=(2,22,10),rI=26,cD=(4,18,-6),rD=4,tI=50,tD=54,hI=(30,-14,20),kI=28,hD=(66,30,0),kD=80,mI=(-20,10),mD=(20,-10))]
for f_ in FIN:   # v352
    for l_ in 'ID': c_=f_['c'+l_]; f_['c'+l_]=(max(c_[0],-8),min(c_[1],14),c_[2]); f_['r'+l_]=min(f_['r'+l_],22)
TUCK=dict(esp=(30,0,0),cab=(10,20,0),cI=(-72,12,0),rI=70,cD=(-48,16,0),rD=88,tI=30,tD=30,hI=(60,20,0),kI=60,hD=(35,0,0),kD=45)
def params(M,rs,g):
    pes=g in('gra','atl'); r=lambda a,b:rs.uniform(a,b); f=FIN[rs.randint(len(FIN))]
    TA=r(.25,.30)
    K=[(0,CORRE,1.0),(.05,GOLPE,1.3),(.14,GOLPE,.9),(TA-.02,AIRE if pes else AIRE_L,.55)]
    if pes: K+=[(TA+.08,f,.07),(TA+.4,f,.045)]
    else: K+=[(TA+.10,TUCK,.24*r(.5,1.2)),(TA+.28,TUCK,.10*r(.5,1.2)),(TA+.42,f,.045),(TA+.7,f,.045)]
    K+=[(1.7,f,.04)]
    lado=rs.choice([-1,1])
    P_=_params(M,r,K,TA,lado,pes)
    if M.t.id in('muralla','yeti'): P_.update(rol=lado*r(0,9),yaw=lado*r(-4,4),pit=r(80,96),gu=r(16,26)); P_['golpe']=((0,0,r(4.2,5)),(0,0,-.05),.045); P_['w']=(0,0,0)
    return P_
def _params(M,r,K,TA,lado,pes):
    return dict(claves=K,TA=TA,v=r(7.4,8.6),vy=TA*GR/2-.62*M.org['Hips'][1]/TA+r(-.6,.1),inc=r(8,16),w=(0,lado*r(0,1.5),0),pit=r(88,108) if not pes else r(82,96),rol=lado*(r(5,28) if not pes else r(14,38)),yaw=lado*r(-6,14),gu=r(5,11),
      golpe=((lado*r(.0,.5),r(-.2,.2),r(4.2,5.0)),(lado*r(.02,.10),r(-.02,.06),-.05),.045))
def nota(M,P,out):
    N={n:i for i,n in enumerate(CU)}; X=np.array([o[1] for o in out]); p=np.array([o[0] for o in out]); T=np.arange(len(out))/60; e=[]
    ch=X[:,N['Spine02']]; pit=np.degrees(np.arccos(np.clip(ch[:,1,1],-1,1)))
    G,H=a_huesos(M,out[::3]); PT=[pts(M,G[i],H[i],1) for i in range(len(H))]; t3=T[::3]; sel=M.t.sel3
    alto={k:np.array([np.percentile(q[sel[k],1],60) for q in PT]) for k in('pI','pD','bI','bD','cab','tor')}; bajo=np.array([np.percentile(q[:,1],1.5) for q in PT])
    h=M.H; s=0; c={}
    c['cara']=-3*max(0,.8+ch[-1,1,2])                     # pecho hacia abajo
    c['ade']=-3*max(0,.8-ch[-1,2,1])                      # cabeza hacia adelante
    c['maroma']=-.06*max(0,pit.max()-125)
    for k in('pI','pD'): c['f'+k]=-9*max(0,np.percentile(PT[-1][sel[k],1],88)/h-.17)-9*max(0,alto[k][-1]/h-.11)
    for k in('bI','bD'): c['f'+k]=-9*max(0,alto[k][-1]/h-.11)
    v=np.array([np.maximum(alto['pI'],alto['pD'])[(t3>.33)&(t3<.65)].max()/h])[0]; c['patas']=5*min(v,.36 if M.t.g in('peq','med') else .28)
    c['turno']=2*min(abs(np.argmax(alto['pI'][6:])-np.argmax(alto['pD'][6:]))*.05,.15)
    a,b=X[-1,N['LeftUpLeg']],X[-1,N['RightUpLeg']]; a2,b2=X[-1,N['LeftArm']],X[-1,N['RightArm']]; F=np.diag([-1,1,1])
    c['dispar']=.9*min(np.linalg.norm(a-F@b@F),1.2)+.7*min(np.linalg.norm(a2-F@b2@F),1.4)
    c['lejos']=-1.2*max(0,abs(p[-1,2]-4.6)-.7)-1.5*max(0,abs(p[-1,0])-.5)
    c['hunde']=-5*max(0,-bajo.min()/h-.02); c['quieto']=-3*np.linalg.norm(out[72][2]) if len(out)>72 else 0
    vol=t3[(alto['tor']<.2*h)]; c['vuelo']=-6*max(0,.24-(vol[0] if len(vol) else 1))-3*max(0,(vol[0] if len(vol) else 1)-.38)
    return sum(c.values()),c
def busca(M,n,sem=0):
    L=[]
    for k in range(n):
        rs=np.random.RandomState(sem*10000+k); P=params(M,rs,M.t.g); o=cae(M,P)
        if o is None: continue
        L.append((*nota(M,P,o),k))
    L.sort(key=lambda x:-x[0]); return L
def a_huesos(M,out):
    """-> rotaciones globales por hueso y cadera (m)"""
    t=M.t; Gs=[];H=[]
    bi={M.ix[n]:k for k,n in enumerate(CU)}
    for p,X,*_ in out:
        G=[None]*len(t.n)
        for b,pa in enumerate(t.pa): G[b]=X[bi[b]]@t.G0[b] if b in bi else G[pa]@t.Rl[b]
        Gs.append(np.array(G)); H.append(p)
    return np.array(Gs),np.array(H)
def pts(M,G,h,poco=0):
    t=M.t; B=t.B3 if poco else t.B; Pp=t.P3 if poco else t.P; O=[None]*len(t.n)
    for b,pa in enumerate(t.pa): O[b]=h/t.esc if pa<0 else O[pa]+G[pa]@t.ro[b]
    return (np.einsum('nij,nj->ni',G[B],Pp)+np.array(O)[B])*t.esc
def tira(M,out,f,paso=4,ncol=10,filas=3,cam=35):
    import matplotlib; matplotlib.use('Agg'); import matplotlib.pyplot as plt
    G,H=a_huesos(M,out); fig,ax=plt.subplots(filas,ncol,figsize=(26,filas*2.4)); c,s=np.cos(cam*D),np.sin(cam*D)
    col=np.zeros(len(M.t.B))
    for kk,v in dict(pI=1,pD=2,bI=3,bD=4,cab=5).items(): col[M.t.sel[kk]]=v
    for k,a in enumerate(ax.flat):
        i=min(k*paso,len(out)-1); P=pts(M,G[i],H[i]); y=P[:,1]*c-P[:,0]*s; pr=P[:,1]*s+P[:,0]*c; o=np.argsort(pr)
        z=P[:,2]-H[i][2]; a.scatter(z[o],y[o],s=2,c=col[o],cmap='Set1',vmin=0,vmax=8); a.set_xlim(-2.6,2.6); a.set_ylim(-1.2,3); a.set_aspect('equal'); a.set_xticks([]);a.set_yticks([]); a.set_title('%.2f z%.1f min%.2f'%(i/60,H[i][2],P[:,1].min()),fontsize=7)
    plt.tight_layout(); plt.savefig(f,dpi=56); plt.close()
def hornea(id,n):
    import caida as C
    t=T(id); M=Mod(t); L=busca(M,n); el=[]; vis=[]
    for a in L:      # tres distintas entre sí
        rs=np.random.RandomState(a[2]); P=params(M,rs,t.g); o=cae(M,P); q=np.concatenate([o[-1][1][k].ravel() for k in range(6,18)])
        if all(np.linalg.norm(q-w)>2.6 for w in vis): vis.append(q); el.append((a,P,o))
        if len(el)==3: break
    S=C.Pose(t); p={'peq':0.,'med':.25,'atl':.75,'gra':1.}[t.g]; out={}; av=[]
    dl,K2=C.claves_levanta(p); T2,G2,H2,_,_=C.hornea(t,K2,dl,{},lambda x:1. if x<.16 else 0.); q2=C.locales(t,G2)
    d3,K3=C.claves_embiste(p); T3,G3,H3,_,_=C.hornea(t,K3,d3,{k:(60,.8) for k in C.BR},lambda x:0.); q3=C.locales(t,G3)
    from scipy.spatial.transform import Slerp
    def baja(G,h):   # nada de cuerpo bajo el piso (deja pasar cuernos y pelos sueltos)
        P=pts(M,G,h); m=t.sel['tor']|t.sel['pI']|t.sel['pD']; y=min(np.percentile(P[m,1],.6),np.percentile(P[:,1],2.0)); return y
    def guarda(nm,q,h,x):
        mv=[b for b in range(len(t.n)) if b<14 or np.abs(np.abs((q[b]*R.from_matrix(t.Rl[b]).as_quat()).sum(1))-1).max()>1e-6]
        out[nm]=dict(n=q.shape[1],h=[round((v-t.y0)/t.esc,5) for v in h],x=[round(v/t.esc,5) for v in x],q={t.n[b]:np.round(q[b],4).tolist() for b in mv})
    for v,(a,P,o) in enumerate(el):
        G,H=a_huesos(M,o); n1=min(len(H),85); G=G[:n1]; H=H[:n1]; ys=np.array([baja(G[i],H[i]) for i in range(n1)]); sube=np.maximum(0,-ys-.01)
        from scipy.ndimage import gaussian_filter1d,maximum_filter1d
        sube=gaussian_filter1d(maximum_filter1d(sube,5),2.); h=H[:,1]+sube
        fin=np.maximum(0,ys[-1]+sube[-1]-.0); h=h-fin*C.suave(.6,1.0,np.arange(n1)/60)
        q=C.locales(t,G); guarda('caida%d'%(v+1),q,h,H[:,0])
        # levantarse desde como quedó
        m=len(T2); w=C.suave(0,.34*dl/.98,T2); ql=np.zeros((len(t.n),m,4))
        for b in range(len(t.n)):
            for i in range(m): ql[b,i]=Slerp([0,1],R.from_quat([q[b,-1],q2[b,i]]))(w[i]).as_quat() if w[i]<1 else q2[b,i]
            for i in range(1,m):
                if ql[b,i]@ql[b,i-1]<0: ql[b,i]=-ql[b,i]
        hl=np.zeros(m)
        for i in range(m):
            if w[i]>=1: hl[i]=H2[i]; continue
            Gl,_=t.fk([R.from_quat(ql[b,i]).as_matrix() for b in range(len(t.n))],[0,0,0]); hh=h[-1]*(1-w[i])+H2[i]*w[i]
            yy=baja(Gl,np.array([0,hh,0])); hl[i]=hh-min(yy,0) if yy<0 else hh-yy*np.clip(1-abs(2*w[i]-1),0,1)*.8
        guarda('levanta%d'%(v+1),ql,hl,H[-1,0]*(1-C.suave(.3,.75*dl/.98,T2)))
        z=H[:,2]; at=[np.percentile(pts(M,G[i],np.array([0,h[i],0]))[t.sel['tor'],1],3) for i in range(n1)]; ta=next((i for i in range(8,n1) if at[i]<.05*M.H),18)/60; ta=ta if ta<.45 else .33
        al=np.array([max(np.percentile(pts(M,G[i],np.array([0,h[i],0]))[t.sel[k],1],70) for k in('pI','pD')) for i in range(n1)]); pk=int(ta*60); tp=next((i for i in range(pk+6,n1) if al[i]<al[-1]+.06*M.H),50)/60
        av.append(dict(ta=round(ta,3),tp=round(tp,3),z=[round(float(x),3) for x in z[::2]]))
    guarda('embiste',q3,H3,H3*0)
    os.makedirs('out2',exist_ok=True); json.dump(dict(clips=out,avance=av),open('out2/%s.json'%id,'w'))
    print(id,len(el),[round(e[0][0],2) for e in el],[(a['ta'],a['tp'],a['z'][-1]) for a in av],flush=True)
if __name__=='__main__':
    if sys.argv[1]=='hornea':
        for i in sys.argv[3:]: hornea(i,int(sys.argv[2]))
        sys.exit()
    t=T(sys.argv[1]); M=Mod(t); L=busca(M,int(sys.argv[2])); print(t.id,[round(l[0],2) for l in L[:6]],{k:round(float(v),2) for k,v in L[0][1].items()})
    for q in range(int(sys.argv[4])):
        rs=np.random.RandomState(L[q][2]); tira(M,cae(M,params(M,rs,t.g)),sys.argv[3]+'%d.png'%q,filas=2)
