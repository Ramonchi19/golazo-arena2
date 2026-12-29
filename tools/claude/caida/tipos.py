# v350: catálogo de caídas con la misma física. Cada tipo = de dónde llega el golpe + cómo gira en el aire + qué hacen los músculos.
# Ejes del titán: +z a donde mira, +x su izquierda, +y arriba. 'd' = hacia dónde sale volando.
import numpy as np, mujoco, sys, json, os, zlib
from scipy.spatial.transform import Rotation as R, Slerp
from scipy.ndimage import gaussian_filter1d, maximum_filter1d
import fisica as F, caida as C, levanta as LV
from fisica import Mod, CU, D, GR, CORRE, GOLPE, AIRE, AIRE_L, TUCK, FIN, a_huesos, pts
from esq import *
OUT=os.environ.get('OUT','out4')
ALTO=float(os.environ.get("ALTO","3.2"))
PARADO=dict(esp=(6,0,0),cab=(0,0,0),cI=(-14,6,0),rI=16,cD=(6,6,0),rD=22,hI=(-32,-10,0),kI=40,hD=(-32,10,0),kD=40)
# --- de espaldas
G_ESP=dict(esp=(44,0,0),cab=(44,0,0),cI=(-46,8,0),rI=28,cD=(-24,8,0),rD=48,hI=(20,62,0),kI=20,hD=(12,55,0),kD=28)
A_ESP=dict(esp=(22,0,0),cab=(30,0,0),cI=(-62,12,0),rI=30,cD=(-38,16,0),rD=60,hI=(48,45,0),kI=22,hD=(70,20,0),kD=35)
S_ESP=dict(esp=(24,0,0),cab=(20,0,0),cI=(-66,8,0),rI=24,cD=(-50,10,0),rD=44,hI=(55,0,0),kI=25,hD=(68,-20,0),kD=35)
FE=[dict(esp=(2,8,4),cab=(-6,36,0),cI=(2,16,12),rI=8,cD=(-20,20,-6),rD=36,tI=35,tD=30,hI=(62,-20,0),kI=40,hD=(4,-10,0),kD=22,mI=(10,10),mD=(-10,0)),
    dict(esp=(4,-8,-4),cab=(-4,-32,4),cI=(-16,22,6),rI=32,cD=(0,8,14),rD=6,tI=30,tD=38,hI=(-14,10,0),kI=78,hD=(80,-10,0),kD=70),
    dict(esp=(0,0,6),cab=(-8,20,0),cI=(0,28,10),rI=14,cD=(2,24,-10),rD=22,tI=40,tD=36,hI=(40,-30,0),kI=18,hD=(52,-25,0),kD=60)]
for f_ in FE:   # v352: descanso con piernas casi estiradas
    for l_ in 'ID': c_=f_['c'+l_]; f_['c'+l_]=(max(c_[0],-8),min(c_[1],15),c_[2]); f_['r'+l_]=min(f_['r'+l_],22)
# --- de lado
G_LAD=dict(esp=(4,0,26),cab=(0,0,30),cI=(-10,30,0),rI=24,cD=(-6,0,0),rD=36,hI=(46,0,0),kI=30,hD=(20,20,0),kD=50)
A_LAD=dict(esp=(6,14,12),cab=(0,10,16),cI=(-14,20,0),rI=24,cD=(6,14,0),rD=34,hI=(70,20,0),kI=30,hD=(40,10,0),kD=40)
# --- barrida
G_BAR=dict(esp=(10,0,0),cab=(-24,0,0),cI=(26,6,0),rI=58,cD=(28,10,0),rD=84,tI=30,tD=30,hI=(38,72,0),kI=22,hD=(46,66,0),kD=30)
A_BAR=dict(esp=(-12,0,0),cab=(-34,0,0),cI=(22,12,0),rI=36,cD=(26,14,0),rD=70,tI=42,tD=42,hI=(66,62,0),kI=18,hD=(58,76,0),kD=26)
BOLA=dict(esp=(40,0,0),cab=(40,0,0),cI=(-96,10,0),rI=100,cD=(-88,12,0),rD=112,hI=(10,70,0),kI=95,hD=(8,72,0),kD=100)
ABRE=dict(esp=(4,0,0),cab=(16,0,0),cI=(-52,14,0),rI=30,cD=(-34,18,0),rD=44,hI=(62,10,0),kI=26,hD=(54,-6,0),kD=34)
# --- sentón
SENT=dict(esp=(26,0,0),cab=(8,0,0),cI=(-92,16,0),rI=26,cD=(-84,20,0),rD=48,tI=6,tD=6,hI=(-6,-52,0),kI=12,hD=(-10,-46,0),kD=16)
SENT2=dict(esp=(30,6,0),cab=(20,14,0),cI=(-88,20,0),rI=38,cD=(-86,14,0),rD=62,tI=6,tD=6,hI=(-12,-50,0),kI=14,hD=(-26,10,0),kD=70)
# --- rodillas
RODI=dict(esp=(10,0,0),cab=(-18,0,0),cI=(-24,8,0),rI=96,cD=(-6,10,0),rD=104,tI=46,tD=46,hI=(16,86,0),kI=20,hD=(22,82,0),kD=26)
GATE=dict(esp=(6,4,0),cab=(8,0,0),cI=(-86,10,0),rI=88,cD=(-72,12,0),rD=92,tI=50,tD=50,hI=(8,88,0),kI=14,hD=(14,84,0),kD=20)
# --- muro
PEGA_F=dict(esp=(-14,0,0),cab=(-20,30,0),cI=(4,30,30),rI=30,cD=(8,26,-30),rD=56,tI=30,tD=30,hI=(74,30,0),kI=34,hD=(66,36,0),kD=46)
PEGA_E=dict(esp=(-6,0,0),cab=(-10,0,0),cI=(-12,24,0),rI=18,cD=(-6,28,0),rD=30,hI=(60,-30,0),kI=20,hD=(70,-30,0),kD=28)
# --- poderes (v351)
VOLT=dict(esp=(16,0,0),cab=(12,0,0),cI=(-46,14,0),rI=56,cD=(-22,18,0),rD=74,hI=(66,20,0),kI=36,hD=(50,-14,0),kD=48)
VOLT2=dict(esp=(-10,6,0),cab=(-18,0,0),cI=(8,18,0),rI=30,cD=(-34,14,0),rD=62,hI=(74,-10,0),kI=28,hD=(62,30,0),kD=30)
DOBLA=dict(esp=(46,0,0),cab=(40,0,0),cI=(-84,8,0),rI=10,cD=(-78,10,0),rD=20,tI=20,tD=20,hI=(14,82,0),kI=12,hD=(8,80,0),kD=18)
RESB=dict(esp=(14,0,0),cab=(26,0,0),cI=(-70,8,0),rI=8,cD=(-52,12,0),rD=26,tI=10,tD=10,hI=(58,-30,0),kI=22,hD=(74,-20,0),kD=30)
TIESO=dict(esp=(-4,0,0),cab=(-4,0,0),cI=(0,10,0),rI=4,cD=(0,10,0),rD=4,tI=8,tD=8,hI=(-36,4,0),kI=10,hD=(-36,4,0),kD=10)
TRAPO=dict(esp=(-14,0,0),cab=(-20,0,0),cI=(4,14,0),rI=40,cD=(-26,16,0),rD=52,hI=(70,-20,0),kI=30,hD=(56,10,0),kD=36)
INCL={'peq':1.,'med':1.,'atl':.8,'gra':.65}
SENTM=dict(esp=(34,0,0),cab=(46,14,0),cI=(-88,20,0),rI=14,cD=(-80,24,0),rD=34,tI=10,tD=10,hI=(-26,-6,0),kI=14,hD=(-24,4,0),kD=20)
def tipo(M,nom,rs):
    r=lambda a,b:rs.uniform(a,b); g=M.t.g; pes=g in('gra','atl'); k=INCL[g]; lado=rs.choice([-1,1]); hc=M.org['Hips'][1]
    fE=FE[rs.randint(3)]; fP=FIN[rs.randint(4)]; P=dict(lado=lado,d=(0,0,1),inc=0,dist=(4.0,1.0),fin='p',flop=.3,gan=1.); suelto=r(.03,.05)
    def vy(TA,extra=0): return TA*GR/2-.62*hc/TA+extra
    if nom=='frente':
        P0=F.params(M,rs,g); P0.update(d=(0,0,1),fin='p',dist=(4.6,.7),flop=.3,lado=lado); a,b,c=P0['pit'],P0['rol'],P0['yaw']; i=P0['inc']; P0['giros']=lambda u:(i+(a-i)*u**.8,b*u,c*u,0.); return P0
    if nom=='espalda':
        TA=r(.25,.31); a=r(-100,-80); b=lado*r(0,22)
        P.update(d=(0,0,-1),TA=TA,v=r(7.2,8.6),vy=vy(TA,r(-.5,.2)),gu=r(6,12),fin='s',giros=lambda u:(a*u**.85,b*u,0.,0.),golpe=((0,r(-.1,.3),-r(4.2,5.2)),(lado*r(.0,.07),r(-.02,.06),.06),.045),
          claves=[(0,PARADO,1.),(.05,G_ESP,1.3),(.14,G_ESP,.8),(TA-.02,A_ESP,.5),(TA+.08,S_ESP,.16),(TA+.20,fE,suelto),(TA+.46,fE,suelto),(1.8,fE,.04)])
    elif nom=='lado':
        TA=r(.25,.31); a=r(70,95); s=rs.choice([-1,1])*r(20,110); sup=s<0
        P.update(d=(1,0,0),TA=TA,v=r(6.8,8.2),vy=vy(TA,r(-.5,.2)),gu=r(6,12),fin='x',dist=(3.8,1.0),giros=lambda u:(0.,s*u,0.,a*u**.85),golpe=((r(4.2,5.0),r(-.1,.3),0),(-.05,r(.0,.07),0),.045),
          claves=[(0,PARADO,1.),(.05,G_LAD,1.3),(.14,G_LAD,.8),(TA-.02,A_LAD,.5),(TA+.15,A_LAD,.18),(TA+.42,fE if sup else fP,suelto),(1.8,fE if sup else fP,.04)])
    elif nom=='trompo':
        TA=r(.32,.40); a=r(78,100); y=lado*r(260,400); P.update(TA=TA,v=r(6.6,8.0),vy=vy(TA,r(-.4,.3)),gu=r(14,24),fin='p',dist=(4.0,1.0),flop=.2,giros=lambda u:(a*u**.9,0.,y*u,0.),
          golpe=((lado*r(.5,1.2),r(0,.4),r(4,5)),(lado*r(.12,.17),.05,-.04),.05),claves=[(0,CORRE,1.),(.06,GOLPE,1.1),(.16,AIRE,.7),(TA-.02,AIRE,.45),(TA+.12,fP,.10),(TA+.45,fP,suelto),(1.8,fP,.04)])
    elif nom=='barrida':
        TA=r(.26,.32); a=r(84,102); b=lado*r(0,20)
        P.update(TA=TA,v=r(5.6,7.0),vy=vy(TA,r(-.2,.5)),gu=r(8,14),dist=(3.2,.9),flop=.3,giros=lambda u:(8+(a-8)*u**.75,b*u,0.,0.),golpe=((0,r(.3,.8),r(1.5,2.2)),(0,-.1,0),.045),pies=r(.8,1.6),
          claves=[(0,CORRE,1.),(.05,G_BAR,1.4),(.15,A_BAR,1.0),(TA,A_BAR,.7),(TA+.10,A_BAR,.35),(TA+.24,fP,.05),(TA+.6,fP,suelto),(1.8,fP,.04)])
    elif nom=='maroma':
        TA=r(.42,.52); a=r(255,300); b=lado*r(0,14)
        P.update(TA=TA,v=r(6.2,7.6),vy=vy(TA,r(.2,1.0)),gu=r(18,30),fin='s',dist=(4.6,1.0),flop=.25,giros=lambda u:(8+(a-8)*u**.95,b*u,0.,0.),golpe=((0,r(.6,1.2),r(1.8,2.6)),(0,-.1,0),.045),pies=r(1.2,2.2),
          claves=[(0,CORRE,1.),(.05,G_BAR,1.4),(.16,BOLA,1.2),(TA*.72,BOLA,.9),(TA-.02,ABRE,.6),(TA+.08,S_ESP,.12),(TA+.24,fE,suelto),(TA+.6,fE,suelto),(1.8,fE,.04)])
    elif nom=='senton':
        TA=r(.24,.30); a=r(-26,0); se=SENT if rs.rand()<.5 else SENT2
        P.update(d=(0,0,-1),TA=TA,v=r(3.0,4.2),vy=vy(TA,r(-.6,.0)),gu=r(18,30),fin='t',dist=(1.6,.6),flop=0,gan=1.,sigue=r(.6,1.1),giros=lambda u:(a*u,0.,lado*8*u,0.),golpe=((0,0,-r(2.,3.)),(0,.03,.06),.045),
          claves=[(0,PARADO,1.),(.05,G_ESP,1.2),(TA-.06,SENT,1.2),(TA+.05,SENT,1.0),(TA+.3,se,1.0),(1.8,se,.9)])
    elif nom=='rodillas':
        TA=r(.26,.33); a=r(26,46); P.update(TA=TA,v=r(4.2,5.6),vy=TA*GR/2-.42*hc/TA+r(-.3,.2),gu=r(16,28),fin='p',dist=(2.6,.8),flop=0,sigue=.25,giros=lambda u:(10+(a-10)*u,lado*5*u,0.,0.),golpe=((0,0,r(1.5,2.5)),(0,.03,-.06),.045),
          claves=[(0,CORRE,1.),(.05,GOLPE,.9),(TA-.05,RODI,1.3),(TA+.06,RODI,1.2),(TA+.22,GATE,.8),(TA+.42,GATE,.2),(TA+.7,fP,suelto),(1.8,fP,.04)])
    elif nom in('muro','muroe'):
        f=nom=='muro'; TA=.12; a=r(14,40) if f else r(-34,-14); q=PEGA_F if f else PEGA_E; fin=fE; s=1 if f else -1
        P.update(d=(0,0,s),TA=TA,v=r(7.5,9.0)*s,vy=r(.8,2.0),gu=r(10,18),fin='s' if f else 't',bota=r(9,20),dist=((-1.0,1.2) if f else (0.,1.4)),flop=0,muro=s,alza=r(.12,.26)*M.H,pega=r(.16,.26),giros=lambda u:(a,lado*r(0,.01),0.,0.),inc=a,golpe=((0,0,0),(0,0,0),.001),
          claves=[(0,AIRE if f else A_ESP,.8),(.08,q,1.0),(.30,q,.5),*([(.46,S_ESP,.30),(.62,S_ESP,.16)] if f else [(.5,q,.12)]),(.85,fin,.06),(1.8,fin,.04)])
    elif nom in('bomba','bombae'):
        s=1 if nom=='bomba' else -1; TA=r(.60,.72); boca=rs.rand()<.5; a=(450 if boca else 270) if s>0 else (-270 if boca else -450); a+=r(-14,14); b=lado*r(0,40); fn=fP if boca else fE; rap=1.
        P.update(d=(0,0,s),TA=TA,v=r(7.2,8.8)*s,vy=vy(TA,r(-.3,.6)),gu=r(18,30),fin='x',dist=(6.4,1.3),flop=.2,reb=r(1.6,3.0),dur=2.3,giros=lambda u:(a*u,b*u,0.,0.),golpe=((0,r(1,2),s*r(4,5)),(lado*r(0,.05),0,-.05*s),.045),
          claves=[(0,PARADO,1.),(.05,GOLPE if s>0 else G_ESP,1.3),(.18,VOLT,.8),(TA*.6,VOLT2,.45),(TA-.04,ABRE if not boca else AIRE,.35),(TA+.08,fn,.08),(TA+.4,fn,suelto),(2.4,fn,.04)])
    elif nom=='puno':
        TA=r(.38,.46); a=r(-104,-84); b=lado*r(300,400); P.update(d=(0,0,-1),TA=TA,v=r(11.5,13.2),vy=vy(TA,r(-.6,.1)),gu=r(16,28),fin='x',dist=(8.6,1.8),flop=.2,reb=r(.6,1.6),dur=2.0,giros=lambda u:(a*u**.7,b*u,0.,0.),
          golpe=((0,r(0,.6),-r(6,7.5)),(lado*r(.02,.08),.05,.06),.045),claves=[(0,PARADO,1.),(.05,G_ESP,1.4),(.16,A_ESP,.7),(TA-.03,ABRE,.3),(TA+.08,fE,.07),(TA+.4,fE,suelto),(2.1,fE,.04)])
    elif nom=='panza':
        TA=r(.32,.40); a=r(-44,-14); P.update(d=(0,0,-1),TA=TA,v=r(7.6,9.0),vy=vy(TA,r(-.5,.1)),gu=r(10,18),fin='s',dist=(5.0,1.2),flop=.3,sigue=.05,dur=1.9,giros=lambda u:(a*u,lado*10*u,0.,0.),
          golpe=((0,r(0,.4),-r(5,6)),(0,-.04,.06),.045),claves=[(0,PARADO,1.),(.05,DOBLA,1.6),(TA-.06,DOBLA,1.2),(TA+.03,DOBLA,.5),(TA+.18,fE,.09),(TA+.42,fE,suelto),(2.0,fE,.04)])
    elif nom=='resbalon':
        TA=r(.32,.40); a=r(-94,-62); P.update(d=(0,0,1),TA=TA,v=r(3.4,4.8),vy=vy(TA,r(-.1,.6)),gu=r(12,22),fin='s',dist=(2.3,.8),flop=.3,reb=r(.4,1.2),piesv=(0,r(3,5),r(5,8)),giros=lambda u:(8+(a-8)*u**.8,lado*8*u,0.,0.),golpe=((0,0,0),(0,0,0),.001),
          claves=[(0,CORRE,1.),(.07,RESB,1.5),(TA-.05,RESB,1.0),(TA+.05,S_ESP,.25),(TA+.24,fE,.05),(TA+.5,fE,suelto),(1.8,fE,.04)])
    elif nom=='tabla':
        TA=r(.50,.60); a=r(84,92); P.update(d=(0,0,1),TA=TA,v=r(.6,1.2),vy=0.,gu=r(22,34),fin='p',dist=(1.3,.7),flop=0,reb=r(.6,1.2),sigue=.05,giros=lambda u:(3+(a-3)*u**2.2,0.,0.,0.),golpe=((0,0,0),(0,0,0),.001),
          claves=[(0,TIESO,.8),(TA,TIESO,.8),(TA+.10,TIESO,.6),(TA+.24,fP,.12),(TA+.5,fP,suelto),(1.8,fP,.04)])
    elif nom=='trapo':
        TA=r(.90,.94); boca=rs.rand()<.6; a=(450 if boca else 270)+r(-16,16); y=lado*r(120,260); fn=fP if boca else fE
        P.update(d=(0,0,1),TA=TA,v=r(4.6,6.0),vy=2.7,alza=5.4,gu=r(10,18),fin='x',dist=(6.0,1.6),flop=0,reb=r(2.0,3.4),dur=2.6,arranque=1.,giros=lambda u:(a*u,0.,y*u,0.),golpe=((0,0,0),(0,0,0),.001),
          claves=[(0,TRAPO,.35),(.3,VOLT2,.16),(.6,TRAPO,.12),(TA,VOLT2,.12),(TA+.1,fn,.06),(TA+.4,fn,suelto),(2.7,fn,.04)])
    if nom=='muroe': P['claves']=[(0,A_ESP,.8),(.07,q,1.),(.17,q,1.),(.34,SENT,1.6),(.75,SENT,1.0),(1.0,SENTM,.35),(1.8,SENTM,.3)]; P['alza']=r(.24,.36)*M.H; P['pega']=r(.24,.32)
    return P
def abajo(M,d):
    m=M.m; return min(d.geom_xpos[g][1]-(m.geom_size[g][0] if m.geom_type[g]!=6 else np.abs(d.geom_xmat[g].reshape(3,3)[1])@m.geom_size[g]) for g in M.cuerpo)
def cae(M,P,dur=1.8,fps=60):
    dur=P.get('dur',dur)
    m=M.m; d=mujoco.MjData(m); K=[(a,M.pose(b),c) for a,b,c in P['claves']]; tk=[k[0] for k in K]; dv=np.array(P['d'],float); TA=P['TA']
    def Q(u):
        p,s,y,l=[x*D for x in P['giros'](u)]
        return R.from_rotvec([0,y,0]).as_matrix()@R.from_rotvec([0,0,-l]).as_matrix()@R.from_rotvec([p,0,0]).as_matrix()@R.from_rotvec([0,s,0]).as_matrix()
    d.qpos[M.qa]=K[0][1]; q0=R.from_rotvec([P.get('inc',0)*D,0,0]).as_quat(); d.qpos[3:7]=[q0[3],*q0[:3]]; d.qpos[:3]=0; mujoco.mj_forward(m,d); d.qpos[1]=-abajo(M,d)+.01+P.get('alza',0)
    d.qvel[:3]=dv*abs(P['v'])*(P.get('arranque',.45) if 'muro' not in P else 1.); d.qvel[1]=P['vy']
    m.geom_pos[M.gmuro]=[0,0,-90]; m.geom_pos[M.gmuro2]=[0,0,90]
    if 'muro' in P:   # el muro queda justo donde el juego frena al titán
        s=P['muro']; mujoco.mj_forward(m,d); gm=M.gmuro if s<0 else M.gmuro2; m.geom_pos[gm]=[0,0,s*M.margen]; d.qpos[2]=s*(M.margen-.04-max(s*d.geom_xpos[g][2]+m.geom_rbound[g]*.8 for g in M.cuerpo))
    else: m.geom_pos[M.gmuro]=[0,0,-90]; m.geom_pos[M.gmuro2]=[0,0,90]
    if nm:=P.get('w'): d.qvel[3:6]=nm
    out=[]; pe=M.bid[3]; pv=M.bid[0]; G=P['golpe']; kd=.055; L=P.get('lado',1); toc=None; cayo=False; torso={M.bid[k] for k in range(6)}; ft=[M.bid[CU.index('LeftFoot')],M.bid[CU.index('RightFoot')]]
    for i in range(int(dur*fps)+1):
        out.append((d.qpos[:3].copy(),np.array([d.xmat[b].reshape(3,3).copy() for b in M.bid]),d.qvel[:3].copy(),np.array([d.xipos[M.bid[5]],d.xipos[M.bid[3]],d.xipos[ft[0]],d.xipos[ft[1]],d.xipos[pv]])))
        while d.time<(i+1)/fps-1e-6:
            t=d.time; j=min(np.searchsorted(tk,t,side='right'),len(K)-1); a,b=K[max(j-1,0)],K[j]; u=0 if b[0]==a[0] else np.clip((t-a[0])/(b[0]-a[0]),0,1); u=u*u*(3-2*u)
            q=a[1]*(1-u)+b[1]*u; f=a[2]*(1-u)+b[2]*u
            e=q-d.qpos[M.qa]; d.qfrc_applied[:]=0; d.qfrc_applied[M.dofs]=M.fz*f*(e*9.0-kd*7*d.qvel[M.dofs]*np.sqrt(max(f,.02)))
            d.xfrc_applied[:]=0
            if t<G[2]:
                Fz=np.array(G[0])*M.M/G[2]; r=d.xmat[pe].reshape(3,3)@(np.array(G[1])*M.H); d.xfrc_applied[pe,:3]=Fz; d.xfrc_applied[pe,3:]=np.cross(r+d.xpos[pe]-d.xipos[pe],Fz)
            if 'pies' in P and t<.05:
                for b_ in ft: d.xfrc_applied[b_,:3]+=[0,M.M*P['pies']*2.2,-M.M*P['pies']*4]
            if 'piesv' in P and t<.06:
                for b_ in ft: d.xfrc_applied[b_,:3]+=np.array(P['piesv'])*M.M*2.
            if 'reb' in P and not cayo and t>TA*.8 and any(0 in(m.geom_bodyid[c.geom1],m.geom_bodyid[c.geom2]) and (m.geom_bodyid[c.geom1] in torso or m.geom_bodyid[c.geom2] in torso) for c in d.contact[:d.ncon]):
                cayo=True; d.qvel[1]=max(d.qvel[1],0)+P['reb']      # rebota una vez
            fin=TA+P.get('sigue',.12)
            if t<fin:
                k=1. if t<TA else 1-(t-TA)/(fin-TA); X=d.xmat[pe].reshape(3,3); er=R.from_matrix(Q(np.clip(t/TA,0,1))@X.T).as_rotvec(); w=d.cvel[pe,:3]
                d.xfrc_applied[pe,3:]+=k*M.M*M.H**2*(er*P['gu']-w*P['gu']*.07)
            if 'muro' in P:
                if toc is None and any(gm in(c.geom1,c.geom2) for c in d.contact[:d.ncon]): toc=t
                if toc is not None and t-toc<P['pega']:    # se queda pegado un instante
                    for b_ in M.bid: d.xfrc_applied[b_,1]+=m.body_mass[b_]*(GR*.96-d.cvel[b_,4]*14)
                    d.xfrc_applied[pv,2]+=P['muro']*M.M*14
                if P['muro']>0 and toc is not None and P['pega']<t-toc<P['pega']+.22:   # v352: rebota del muro: la cadera se va para atrás y cae de nalgas y espalda, sin hacer puente
                    d.xfrc_applied[pv,2]-=M.M*P['bota']; d.xfrc_applied[pe,2]-=M.M*P['bota']*.45
                    for b_ in ft: d.xfrc_applied[b_,2]+=M.M*1.6; d.xfrc_applied[b_,1]+=M.M*1.2
                if P['muro']<0 and .26<t<.95:   # los pies se le resbalan hacia adelante y la espalda baja pegada al muro
                    for b_ in ft: d.xfrc_applied[b_,2]+=M.M*(11. if t<.6 else 5.)
                    d.xfrc_applied[pv,2]-=M.M*5.; d.xfrc_applied[pe,2]-=M.M*4.
            mujoco.mj_step(m,d)
            if d.time<=t: return None     # se volvió inestable y se reinició
            if not np.isfinite(d.qpos).all() or abs(d.qpos[1])>16: return None
    P['toca']=toc; return out
def nota(M,P,out):
    N={n:i for i,n in enumerate(CU)}; X=np.array([o[1] for o in out]); p=np.array([o[0] for o in out]); T=np.arange(len(out))/60; dv=np.array(P['d'],float)
    G,H=a_huesos(M,out[::3]); PT=[pts(M,G[i],H[i],1) for i in range(len(H))]; t3=T[::3]; sel=M.t.sel3; h=M.H; f=P['fin']; c={}; cara=X[-1,3][1,2]; arr=X[-1,3][1,1]
    al={k:np.array([np.percentile(q[sel[k],1],60) for q in PT]) for k in('pI','pD','bI','bD','cab','tor')}; bajo=np.array([np.percentile(q[:,1],1.5) for q in PT])
    if f=='p': c['cara']=-3*max(0,.75+cara)
    elif f=='s': c['cara']=-3*max(0,.75-cara)
    elif f=='x': c['cara']=-3*max(0,.6-abs(cara))
    elif f=='t': c['cara']=-5*max(0,.62-arr)-4*max(0,al['tor'][-1]/h-.36)
    elif f=='g': c['cara']=-5*max(0,abs(arr-.30)-.25)-3*max(0,cara+.35)
    if f in'psx':
        for k in('pI','pD'): c['f'+k]=-9*max(0,np.percentile(PT[-1][sel[k],1],88)/h-.19)-9*max(0,al[k][-1]/h-.12)
        for k in('bI','bD'): c['f'+k]=-9*max(0,al[k][-1]/h-.12)
        a,b=X[-1,N['LeftUpLeg']],X[-1,N['RightUpLeg']]; a2,b2=X[-1,N['LeftArm']],X[-1,N['RightArm']]; W=np.diag([-1,1,1])
        c['dispar']=.9*min(np.linalg.norm(a-W@b@W),1.2)+.7*min(np.linalg.norm(a2-W@b2@W),1.4)
    if P['flop']:
        q=(t3>P['TA']+.03)&(t3<P['TA']+.4); v=np.maximum(al['pI'],al['pD'])[q].max()/h; c['patas']=3*min(v,P['flop'])
    # v351: piernas: nada flotando después de caer, ni abiertas ni atravesadas
    hy={k:X[:,N[k],1,:] for k in()}; ka=max(int((P['TA']+.36)*20),1); fl=np.maximum(al['pI'],al['pD'])/h
    c['flota']=-7*max(0,(fl[ka:]>.24).mean()-.06) if 'muro' not in P else 0
    P0=X[:,0]; ap=[]; fx_=[]
    for q,g in(('LeftUpLeg',1),('RightUpLeg',-1)):
        u=np.einsum('nji,njk->nik',P0,X[:,N[q]])[:,:,1]*-1; ap.append(g*u[:,0]); fx_.append(np.arctan2(u[:,2],-u[:,1]))
    ap=np.degrees(np.arcsin(np.clip(ap,-1,1))); c['split']=-.08*max(0,(ap[0]+ap[1]).max()-44)-.12*max(0,ap.max()-29)
    c['dobla']=-.05*max(0,np.degrees(np.max(fx_))-92)
    # v352: rodillas: sin latigazos y sin quedar en rana
    rd=[]
    for q in('Left','Right'):
        A_=np.einsum('nji,njk->nik',X[:,N[q+'UpLeg']],X[:,N[q+'Leg']]); rd.append(np.degrees(np.arctan2(A_[:,2,1],A_[:,1,1])))
    rd=np.array(rd); vr=np.abs(rd[:,2:]-rd[:,:-2]).max()*30; c['latig']=-.009*max(0,vr-520)
    if f in'psx': c['rana']=-.10*sum(max(0,x-24) for x in rd[:,-1])-.10*sum(max(0,x-20) for x in np.degrees(np.array(fx_))[:,-1])-.12*sum(max(0,x-18) for x in ap[:,-1])
    if f=='t': c['rana']=-.08*sum(max(0,x-34) for x in rd[:,-1])
    pv_=M.t.sel3['pel']; pv_=pv_ if pv_.sum()>5 else M.t.sel3['tor']
    if f in'psx': c['puente']=-14*max(0,np.percentile(PT[-1][pv_,1],4)/h-.05)   # nada de cadera colgando
    # v353: nada de pierna parada ni cuello doblado al quedar tirado
    if f in'psx':
        c['piealto']=-26*sum(max(0,out[-1][3][k_][1]/h-.13) for k_ in(2,3)); a_=np.einsum('nji,njk->nik',X[:,3],X[:,5]); an=np.degrees(np.arccos(np.clip((np.trace(a_,axis1=1,axis2=2)-1)/2,-1,1))); c['cuello']=-.05*max(0,an[-1]-48)
    # pies lejos de la panza, la espalda y la cara cuando ya cayó
    pf=np.array([o[3] for o in out])[max(int((P['TA']+.12)*60),1):]; dd=np.minimum(np.linalg.norm(pf[:,2]-pf[:,1],axis=1),np.linalg.norm(pf[:,3]-pf[:,1],axis=1))/h; dc=np.minimum(np.linalg.norm(pf[:,2]-pf[:,0],axis=1),np.linalg.norm(pf[:,3]-pf[:,0],axis=1))/h
    dp=np.minimum(np.linalg.norm(pf[:,2]-pf[:,4],axis=1),np.linalg.norm(pf[:,3]-pf[:,4],axis=1))/h; c['pie']=-24*max(0,.33-dp[-20:].mean())-14*max(0,.27-dd.min())-22*max(0,.31-dd[-20:].mean())-10*max(0,.27-dc.min())
    vf=np.array([np.linalg.norm(o[2]) for o in out]); c['sacude']=-.8*max(0,np.abs(np.diff(np.maximum(al['pI'],al['pD'])[ka:])).max(initial=0)/h/.05-1.6)
    s=p[-1]@dv; c['lejos']=-1.2*max(0,abs(s-P['dist'][0])-P['dist'][1])-1.5*max(0,np.linalg.norm(np.cross(p[-1]*[1,0,1],dv))-.6)
    c['hunde']=-5*max(0,-bajo.min()/h-.03); q1=min(int((P['TA']+1.10)*60),len(out)-1); c['quieto']=-3*np.linalg.norm(out[q1][2])-1.0*max(0,np.linalg.norm(out[q1-6][2])-.2)
    if 'muro' in P:
        c['toca']=-6 if P['toca'] is None or P['toca']>.2 else 0; c['resb']=-2*max(0,.35-(T[np.argmax(p[:,1]<.35*h)] if (p[:,1]<.35*h).any() else 1.2))
    return sum(c.values()),c
def busca(M,nom,n):
    L=[]; b=zlib.crc32((M.t.id+nom).encode())%100000
    for k in range(n):
        P=tipo(M,nom,np.random.RandomState(b+k)); o=cae(M,P)
        if o is not None: L.append((*nota(M,P,o),P,o))
    L.sort(key=lambda x:-x[0]); return L
def tira(M,o,ax,paso,cam=30,giro=70):
    G,H=a_huesos(M,o); c,s=np.cos(cam*D),np.sin(cam*D); cg,sg=np.cos(giro*D),np.sin(giro*D); col=np.zeros(len(M.t.B))
    for kk,v in dict(pI=1,pD=2,bI=3,bD=4,cab=5).items(): col[M.t.sel[kk]]=v
    for k,a in enumerate(ax):
        i=min(k*paso,len(o)-1); P=pts(M,G[i],H[i]); hx=P[:,2]*sg+P[:,0]*cg; fo=-P[:,2]*cg+P[:,0]*sg; y=P[:,1]*c-fo*s*1.; o_=np.argsort(P[:,1]*s+fo*c)
        a.scatter(hx[o_],y[o_],s=1.5,c=col[o_],cmap='Set1',vmin=0,vmax=8); m=H[i][2]*sg+H[i][0]*cg; a.set_xlim(m-2.4,m+2.4); a.set_ylim(-1.6,ALTO); a.set_aspect('equal'); a.set_xticks([]);a.set_yticks([]); a.set_title('%.2f'%(i/60),fontsize=6,pad=1)
A=C.A
def claves_arriba(p):   # boca arriba: mete el codo, se sienta, planta un pie, se echa adelante y arriba
    e=1+.15*p
    f=[(0,dict(tor=-90,rol=0,cur=0,cab=6,cay=0,mI=88,mD=88,eI=88,eD=88,ab=12,pie=20,alt=0,aI=A(.9,.1,0),aD=A(.9,-.2,0),fI=A(.6,.4,.3),fD=A(.6,-.5,.3))),
      (.20,dict(tor=-64,rol=10,cur=28,cab=-26,mI=88,mD=94,eI=52,eD=76,ab=12,aI=A(.7,-.5,-.5),aD=A(.4,-.3,.9),fI=A(.5,-.4,.8),fD=A(.1,-.2,1))),
      (.42,dict(tor=-26,rol=4,cur=22,cab=-14,mI=94,mD=92,eI=14,eD=38,ab=11,pie=12,aI=A(.5,-.8,-.7),aD=A(.4,-.6,.8),fI=A(.3,-1,-.3),fD=A(.1,-.5,1))),
      (.60,dict(tor=12,rol=0,cur=20,cab=-2,mI=74,mD=66,eI=-8,eD=-14,ab=10,pie=20,aI=A(.5,-.8,-.1),aD=A(.35,-.6,.9),fI=A(.2,-1,.3),fD=A(.0,-.7,.9))),
      (.78,dict(tor=34,cur=14,cab=8,mI=52,mD=44,eI=-24,eD=-30,ab=9,pie=24,aI=A(.4,-.7,.8),aD=A(.4,-.7,.8),fI=A(.1,-.6,.9),fD=A(.1,-.6,.9))),
      (.95,dict(tor=22,cur=8,cab=6,mI=30,mD=24,eI=-22,eD=-24,ab=8,pie=10,aI=A(.6,-.9,.2),aD=A(.6,-.9,.3),fI=A(.2,-.8,.6),fD=A(.2,-.8,.6))),
      (1.14,dict(tor=8,cur=0,cab=0,mI=6,mD=10,eI=-10,eD=-10,ab=7,pie=0,aI=A(.6,-1,0),aD=A(.6,-1,0),fI=A(.3,-1,.4),fD=A(.3,-1,.4)))]
    return 1.14*e,[(t*e,d) for t,d in f]
def ry(a): return R.from_rotvec([0,a,0]).as_matrix()
class Horno:
    def __init__(s,id):
        s.t=t=T(id); s.M=Mod(t); s.p={'peq':0.,'med':.25,'atl':.75,'gra':1.}[t.g]
        s.L=LV.Lev(t); s.cache={}
    def baja(s,G,h):
        t=s.t; P=pts(s.M,G,h); m=(t.sel['tor']|t.sel['pI']|t.sel['pD'])&~t.cola; return min(np.percentile(P[m,1],.6),np.percentile(P[~t.cola,1],2.0))
    def clip(s,P,o,nom='',v=0,n1=92):
        # v353: cuánto rato tirado: lo que dura todo (tirado + levantarse) es lo mismo que antes; lo que gana la levantada se le quita a estar quieto
        X=o[min(len(o)-1,int((P['TA']+1.2)*60))][1]; cara=X[3][1,2]; arr=X[3][1,1]
        cl='t' if (arr>.6 and cara>-.25) or P.get('muro')==-1 or nom=='senton' else ('p' if cara<0 else 's'); var='A' if cl=='t' else 'AB'[(v+zlib.crc32((s.t.id+nom).encode()))%2]; kk=(cl,var)
        if kk not in s.cache: s.cache[kk]=LV.hornea(s.L,'s' if cl=='t' else cl,var,.31 if cl=='t' else 0.)
        dl=s.cache[kk][0][-1]; vv=np.array([np.linalg.norm(x[2]) for x in o]); qu=next((i for i in range(min(len(o),int((P['TA']+1.22)*60))-1,0,-1) if vv[i]>.35),40)/60
        total=max({'senton':1.15,'rodillas':1.5}.get(nom,2.4 if nom in('bomba','bombae','puno','panza','trapo') else 1.85),min(qu,P['TA']+1.0)+.12+1.12*(1+.17*s.p)/1.45); fin=max(P['TA']+(.30 if nom=='senton' else .40),total-.12-dl); n1=min(len(o),int(round((fin+.12)*60))+1); n1+=(n1+1)%2
        t=s.t; M=s.M; G,H=a_huesos(M,o[:n1]); n1=len(H); ys=np.array([s.baja(G[i],H[i]) for i in range(n1)]); sube=gaussian_filter1d(maximum_filter1d(np.maximum(0,-ys-.01),5),2.); h=H[:,1]+sube
        h=h-np.maximum(0,ys[-1]+sube[-1])*C.suave(P['TA']+.15,fin+.05,np.arange(n1)/60)
        dv=np.array(P['d'],float); z=H@dv; resto=H-np.outer(z,dv); resto[:,1]=0
        # hacia dónde queda viendo al pararse
        X=o[n1-1][1]; cab=X[3][:,1]; pe=X[3][:,2]; v_=pe if cl=='t' else (cab if cl=='p' else -cab); giro=np.arctan2(v_[0],v_[2]); Rg=ry(-giro)
        T2,G2,J2,Dz,_=s.cache[kk]; m=len(T2); u=T2/T2[-1]; R0=s.L.R0[s.L.ix['Hips']]
        ql0=C.locales(t,np.einsum('ij,bjk->bik',Rg,G[-1])[None])[:,0]; q2=C.locales(t,G2); w=C.suave(0,.24*dl if cl!='t' else .20*dl,T2); ql=np.zeros((len(t.n),m,4))
        for b in range(len(t.n)):
            for i in range(m): ql[b,i]=Slerp([0,1],R.from_quat([ql0[b],q2[b,i]]))(w[i]).as_quat() if w[i]<1 else q2[b,i]
            for i in range(1,m):
                if ql[b,i]@ql[b,i-1]<0: ql[b,i]=-ql[b,i]
        hl=np.zeros(m)
        for i in range(m):
            if w[i]>=1: hl[i]=J2[i,1]; continue
            Gl,_=t.fk([R.from_quat(ql[b,i]).as_matrix() for b in range(len(t.n))],[0,0,0]); hh=h[-1]*(1-w[i])+J2[i,1]*w[i]; yy=s.baja(Gl,np.array([0,hh,0])); hl[i]=hh-yy*(1 if yy<0 else 1-w[i])
        av_=C.suave(.40,.92,u)*Dz; fin2=(1-w)[:,None]*(Rg@resto[-1])[None]+w[:,None]*(J2-R0)*[1,0,1]; fin2[:,1]=0; fin2[:,2]-=av_    # el avance lo pone el juego (dz)
        # tiempos: primer azote del cuerpo, última pierna, cuándo ya no se mueve
        sel=t.sel; at=[np.percentile(pts(M,G[i],np.array([0,h[i],0]))[sel['tor'],1],3) for i in range(n1)]; pk0=int(P['TA']*60)
        ta=next((i for i in range(max(5,pk0-6),n1) if at[i]<.05*M.H),pk0+2)/60; ta=ta if ta<P['TA']+.16 else P['TA']+.03
        al=np.array([max(np.percentile(pts(M,G[i],np.array([0,h[i],0]))[sel[k],1],70) for k in('pI','pD')) for i in range(n1)]); pk=int(ta*60); tp=next((i for i in range(pk+6,n1) if al[i]<al[-1]+.06*M.H),pk+18)/60
        vv=np.array([np.linalg.norm(x[2]) for x in o[:n1]]); quieto=0
        av=dict(ta=round(ta,3),tp=round(min(tp,P['TA']+.85,(n1-1)/60-.05),3),fin=round((n1-1)/60-.12,3),lev=round(float(dl),3),dz=round(float(Dz),3),ta0=round(P['TA'],3),giro=round(float(giro),4),pose=cl,z=[round(float(x),3) for x in z[::2]])
        return self_g(s,C.locales(t,G),h,resto),self_g(s,ql,hl,fin2),av
def self_g(s,q,h,r):
    t=s.t; mv=[b for b in range(len(t.n)) if b<14 or np.abs(np.abs((q[b]*R.from_matrix(t.Rl[b]).as_quat()).sum(1))-1).max()>1e-6]
    ix=list(range(0,q.shape[1],2)); 
    U=t.uni/t.esc
    return dict(n=len(ix),fps=30,h=[round((h[i]-t.y0)*U-t.base[1],5) for i in ix],x=[round(r[i][0]*U,5) for i in ix],z=[round(r[i][2]*U,5) for i in ix],q={t.nom.get(t.n[b],t.n[b]):np.round(q[b][ix],4).tolist() for b in mv})
TIPOS=dict(frente=3,espalda=3,lado=2,trompo=2,barrida=2,maroma=2,senton=2,rodillas=2,muro=1,muroe=1,bomba=2,bombae=2,puno=2,panza=2,resbalon=2,tabla=1,trapo=2)
def hornea(id,n,tipos=None):
    Z=Horno(id); f=''+OUT+'/%s.json'%id; os.makedirs(OUT,exist_ok=True); D_=json.load(open(f)) if os.path.exists(f) else dict(clips={},avance={})
    if not tipos or 'embiste' in tipos:
        d3,K3=C.claves_embiste(Z.p); T3,G3,H3,_,_=C.hornea(Z.t,K3,d3,{k:(60,.8) for k in C.BR},lambda x:0.); D_['clips']['embiste']=self_g(Z,C.locales(Z.t,G3),H3,np.zeros((len(T3),3)))
    res=[]
    for nom in [x for x in (tipos or TIPOS) if x in TIPOS]:
        L=busca(Z.M,nom,n); vis=[]; el=[]; med=1.6
        while len(el)<TIPOS[nom] and med>.05:
            for a in L[:max(8,n//3)]:
                q=np.concatenate([a[3][-1][1][k].ravel() for k in range(6,18)])
                if len(el)<TIPOS[nom] and all(np.linalg.norm(q-w)>med for w in vis): vis.append(q); el.append(a)
            med*=.6
        if not L: print(id,nom,'SIN CAIDA'); continue
        el.sort(key=lambda a:-a[0]); el=[a for a in el if a[0]>el[0][0]-2.2]; [D_['clips'].pop(k) for k in list(D_['clips']) if k.split('_')[0].rstrip('0123456789')==nom]   # las que no convencen no entran
        av=[]
        for v,a in enumerate(el):
            c1,c2,x=Z.clip(a[2],a[3],nom,v); D_['clips']['%s%d'%(nom,v+1)]=c1; D_['clips']['%s%d_l'%(nom,v+1)]=c2; av.append(x)
        D_['avance'][nom]=av; res.append('%s %.1f%s'%(nom,el[-1][0],''.join(x['pose'] for x in av)))
    json.dump(D_,open(f,'w')); print(id,' | '.join(res),flush=True)
if __name__=='__main__' and sys.argv[1]=='hornea':
    for i in sys.argv[3].split(','): hornea(i,int(sys.argv[2]),sys.argv[4].split(',') if len(sys.argv)>4 else None)
if __name__=='__main__' and sys.argv[1]=='ver':
    import matplotlib; matplotlib.use('Agg'); import matplotlib.pyplot as plt
    t=T(sys.argv[2]); M=Mod(t); ns=sys.argv[4].split(','); fig,ax=plt.subplots(len(ns),18,figsize=(30,1.75*len(ns)))
    for q,n in enumerate(ns):
        L=busca(M,n,int(sys.argv[3])); print(n,[round(float(l[0]),2) for l in L[:4]],{k:round(float(v),2) for k,v in L[0][1].items()},flush=True); tira(M,L[0][3],ax[q],5); ax[q][0].set_ylabel(n)
    plt.tight_layout(pad=.2); plt.savefig(sys.argv[5],dpi=62)
