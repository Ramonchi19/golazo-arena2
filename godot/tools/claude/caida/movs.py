# v356: movimientos que unen quieto <-> carrera: arranca, frena, vuelta (180), corte (90). Diseño propio: se planean las pisadas en el pasto y el cuerpo sale de ahí.
# Marco: mundo con +z = hacia donde iba, +x su izquierda. Al final se pasa al marco del titán (que avanza y gira igual que en el juego).
import json,os,sys,numpy as np
from levanta import *
import caida as C
FPS=120
GR={'peq':dict(arranca=.40,frena=.40,vuelta=.40,corte=.28,A=34.,k=1.0),'med':dict(arranca=.48,frena=.48,vuelta=.48,corte=.32,A=27.,k=1.0),'atl':dict(arranca=.52,frena=.52,vuelta=.52,corte=.34,A=24.,k=.95),'gra':dict(arranca=.64,frena=.62,vuelta=.62,corte=.40,A=18.,k=.85)}
V0=6.8
def curva(K,u):
    K=sorted(K,key=lambda k:k[0]); T=np.array([k[0] for k in K]); V=np.array([np.atleast_1d(np.array(k[1],float)) for k in K]); o=PchipInterpolator(T,V,axis=0)(np.clip(u,T[0],T[-1])); return o[:,0] if o.shape[1]==1 else o
# --- lo mismo que hace la simulación (sim.gd) ---
def raiz(tipo,g,dur,n):
    """posición (x,z), yaw del titán por cuadro"""
    t=np.linspace(0,dur,n); u=t/dur; fino=2000; tf=np.linspace(0,dur,fino); uf=tf/dur; dt=tf[1]
    if tipo=='arranca':
        v=np.zeros(fino); A=GR[g]['A']
        for i in range(1,fino): v[i]=min(V0,v[i-1]+A*(1-.6*v[i-1]/V0)*dt)
        vx=v*0; vz=v; yaw=v*0
    elif tipo=='frena': vz=V0*(1-uf)**1.6; vx=vz*0; yaw=vz*0
    elif tipo=='vuelta':
        a=V0*np.clip(1-uf/.42,0,1)**1.3; b=.9*V0*suave(.40,1.,uf); yaw=np.pi*suave(.06,.66,uf); vz=a-b; vx=vz*0
    else:
        h=np.pi/2*suave(.05,.80,uf); s=V0*(1-.42*np.sin(np.pi*np.clip(uf/.9,0,1))**1.2); vz=s*np.cos(h); vx=s*np.sin(h); yaw=h
    x=np.concatenate([[0],np.cumsum((vx[1:]+vx[:-1])/2*dt)]); z=np.concatenate([[0],np.cumsum((vz[1:]+vz[:-1])/2*dt)])
    f=lambda q:np.interp(t,tf,q); return u,f(x),f(z),f(yaw)
def pies(cont,u,alto,ha):
    """cont: lista de apoyos [(u0,u1,x,z,yaw,pitch al caer, pitch al despegar)] -> pos, yaw, pitch y si está apoyado"""
    n=len(u); P=np.zeros((n,3)); Y=np.zeros(n); X=np.zeros(n); ap=np.zeros(n)
    for i,q in enumerate(u):
        k=[c for c in cont if c[0]-1e-9<=q<=c[1]+1e-9]
        if k:
            c=k[0]; w=(q-c[0])/max(c[1]-c[0],1e-6); L=min(.35,.05/max(c[1]-c[0],1e-6)+.12); pl=c[5]*(1-suave(0,L,w)) if c[0]>0 else c[5]*(1-suave(0,.3,w)); of=c[6]*suave(.55,1,w)
            P[i]=[c[2],ha,c[3]]; X[i]=pl+of; Y[i]=c[4]; ap[i]=1
        else:
            a=[c for c in cont if c[1]<q][-1] if any(c[1]<q for c in cont) else None; b=[c for c in cont if c[0]>q][0] if any(c[0]>q for c in cont) else None
            if a is None: a=(b[0]-.3,b[0]-.3,b[2],b[3]-.9,b[4],0,40)
            if b is None: b=(a[1]+.3,a[1]+.3,a[2],a[3]+.9,a[4],-10,0)
            w=(q-a[1])/(b[0]-a[1]); e=w*w*(3-2*w); e=.35*w+.65*e
            P[i]=[a[2]+(b[2]-a[2])*e,ha+alto*np.sin(np.pi*w**.85),a[3]+(b[3]-a[3])*e]; Y[i]=a[4]+(b[4]-a[4])*suave(0,.9,w); X[i]=a[6]*(1-suave(0,.6,w))+b[5]*suave(.5,1,w)
    return P,Y,X,ap
# v358: arranque y media vuelta con brinco. id -> qué tan alto (× pierna) y cuánto se estira/abre
SALTA={'leon':dict(arranca=(.13,58),vuelta=(.11,1.)),'turbo':dict(arranca=(.20,78),vuelta=(.17,1.)),'yeti':dict(arranca=(.17,46),vuelta=(.14,1.2))}
def brinco(s,tipo,c,pI,pD,Z,al,w,u,rz_):
    h,x=SALTA[s.t.id][tipo]; H1=h*al/s.Jr[1]
    if tipo=='arranca':      # se encoge, se avienta estirado y cae sobre la de adelante
        pD[0]=(0,.26,-w*1.1,-.12*al,-10,0,64); pI[0]=(0,.08,w,.10*al,6,0,25); pI[1]=(.50,.74,w*.9,Z(.50)+.36*al,4,6,58); pI[2]=(1.14,1.3,w*.8,Z(1)+.62*al,2,0,30); pD[1]=(.86,1.12,-w*.85,Z(.86)+.38*al,-3,6,58)
        c['y']=[(0,.985),(.12,.78),(.24,.90),(.38,.95+H1),(.52,.90),(.62,.83),(.78,.93),(.90,.86),(1,.90)]; c['tp']=[(0,4),(.12,34),(.26,x*.9),(.40,x),(.62,x*.92),(1,x*.86)]; c['pp']=[(0,2),(.12,26),(.28,x*.62),(.45,x*.60),(1,x*.54)]; c['cp']=[(0,0),(.10,10),(.28,-x*.72),(1,-x*.76)]
        c['jz']=[(0,0),(.12,-.04*al),(.36,.20*al),(.7,.10*al),(1,.04*al)]
        c['bf0']=[(0,.05),(.12,1.0),(.34,-1.9),(.50,-1.6),(.72,1.6),(.98,-1.4),(1,-1.4)]; c['bf1']=[(0,.05),(.12,1.0),(.34,2.2),(.50,2.0),(.72,-1.7),(.98,1.6),(1,1.6)]; c['bc0']=[(0,24),(.13,80),(.36,26),(.7,80),(1,60)]; c['bc1']=[(0,24),(.13,80),(.36,36),(.7,50),(1,80)]
    else:                    # planta, se endereza de golpe, brinca girando y cae ya volteado
        zp=max(rz_); pD[0]=(.07,.38,-w*.9,Z(.07)+.55*al,58,-16,44); pI[1]=(.60,.88,w*.6,zp-.22*al,176,6,56); pD[1]=(.99,1.2,-w*.7,Z(.99)-.40*al,180,6,30); pI[2]=(1.3,1.5,-w*.7,Z(1)-.9*al,180,0,0); pI[1]=(.60,.88,w*.6*x,zp-.22*al,176,6,56)
        c['y']=[(0,.92),(.14,.86),(.26,.76),(.36,.90),(.49,.965+H1),(.60,.91),(.70,.80),(.86,.92),(1,.90)]; c['tp']=[(0,30),(.12,6),(.26,20),(.38,2),(.50,4),(.66,34),(.84,46),(1,42)]; c['pp']=[(0,14),(.12,-6),(.26,14),(.40,0),(.52,4),(.70,24),(1,22)]; c['cp']=[(0,-18),(.14,4),(.3,-14),(.5,-4),(.7,-28),(1,-30)]
        c['jz']=[(0,0),(.14,-.14*al),(.34,-.12*al),(.60,-.06*al),(1,-.03*al)]; c['yp']=[(0,0),(.12,-10),(.28,-24),(.44,-16),(.58,6),(.72,0),(1,0)]; c['yt']=[(0,-4),(.10,18),(.26,34),(.42,30),(.58,-6),(.8,-14),(1,-10)]; c['rt']=[(0,0),(.22,-14),(.40,-8),(.55,4),(.8,3),(1,0)]
        c['ba0']=[(0,.4),(.20,1.6),(.46,2.5*x),(.66,1.2),(1,.5)]; c['ba1']=[(0,.4),(.20,1.9),(.46,2.6*x),(.66,1.3),(1,.5)]; c['bf0']=[(0,.8),(.2,-.6),(.44,.2),(.70,-1.3),(1,1.3)]; c['bf1']=[(0,-.8),(.2,.7),(.44,.3),(.70,1.5),(1,-1.3)]; c['bc0']=[(0,80),(.28,40),(.48,30),(.72,70),(1,80)]; c['bc1']=[(0,80),(.28,34),(.48,30),(.72,80),(1,60)]
# v360: flacos altos (Volt). No se encogen nunca: cadera alta, espalda recta, zancada larguísima
LARGOS=('turbo',)
def largo(s,tipo,c,pI,pD,Z,XX,al,w,rz_):
    J1=s.Jr[1]; up=lambda k,p=.42:[(u,1-(1-v)*p) for u,v in k]
    if tipo=='arranca':      # se deja caer recto hacia adelante y la pierna sale lejos
        pD[0]=(0,.30,-w*1.0,-.06*al,-3,0,60); pD[1]=(.84,1.12,-w*.9,Z(.84)+.44*al,-3,8,58); pI[0]=(0,.06,w,.04*al,3,0,20); pI[1]=(.46,.72,w*.9,Z(.46)+.50*al,3,10,58); pI[2]=(1.12,1.3,w*.9,Z(1)+.70*al,2,0,30)
        c['y']=[(0,.985),(.10,.975),(.24,.985),(.36,1.0+.11*al/J1),(.48,.985),(.60,.945),(.76,1.0+.05*al/J1),(.88,.95),(1,.96)]
        c['tp']=[(0,2),(.10,12),(.24,34),(.40,46),(.62,50),(1,48)]; c['pp']=[(0,0),(.10,8),(.24,22),(.42,28),(1,26)]; c['cp']=[(0,0),(.10,-6),(.26,-26),(.45,-36),(1,-38)]; c['jz']=[(0,0),(.10,.06*al),(.28,.16*al),(.6,.08*al),(1,.02*al)]
        c['bf0']=[(0,.05),(.14,-.7),(.36,-2.0),(.52,-1.7),(.74,1.7),(1,-1.5)]; c['bf1']=[(0,.05),(.14,.8),(.36,2.1),(.52,1.9),(.74,-1.8),(1,1.7)]; c['ba0']=[(0,.35),(.3,.7),(1,.6)]; c['ba1']=[(0,.35),(.3,.7),(1,.6)]; c['bc0']=[(0,24),(.2,30),(.4,22),(.72,58),(1,40)]; c['bc1']=[(0,24),(.2,40),(.4,48),(.72,30),(1,60)]
    elif tipo=='vuelta':     # planta la pierna estirada, gira alto con los brazos abiertos y se va
        zp=max(rz_); pD[0]=(.06,.36,-w*.9,Z(.06)+.64*al,50,-20,40); pI[1]=(.56,.86,w*.8,zp-.26*al,176,6,56); pD[1]=(.98,1.2,-w*.8,Z(.98)-.46*al,180,8,30); pI[2]=(1.3,1.5,-w*.7,Z(1)-.9*al,180,0,0)
        c['y']=[(0,.95),(.12,.93),(.24,.915),(.34,.965),(.46,1.0+.12*al/J1),(.56,.97),(.68,.92),(.84,.98),(1,.96)]; c['tp']=[(0,44),(.10,10),(.22,-6),(.36,-2),(.50,4),(.66,28),(.84,44),(1,46)]; c['pp']=[(0,24),(.10,-4),(.22,-12),(.38,-4),(.52,2),(.70,18),(1,24)]; c['cp']=[(0,-34),(.12,0),(.3,2),(.5,-2),(.7,-24),(1,-36)]
        c['jz']=[(0,0),(.12,-.12*al),(.30,-.16*al),(.55,-.08*al),(1,-.02*al)]; c['yp']=[(0,0),(.10,-8),(.24,-20),(.40,-12),(.54,6),(.7,0),(1,0)]; c['yt']=[(0,-4),(.10,18),(.24,32),(.40,28),(.56,-6),(.8,-14),(1,-10)]; c['rt']=[(0,0),(.20,-10),(.38,-6),(.55,3),(1,0)]
        c['ba0']=[(0,.5),(.20,1.7),(.44,2.6),(.66,1.2),(1,.6)]; c['ba1']=[(0,.5),(.20,2.0),(.44,2.7),(.66,1.3),(1,.6)]; c['bf0']=[(0,1.2),(.2,-.6),(.44,.2),(.70,-1.4),(1,1.6)]; c['bf1']=[(0,-1.2),(.2,.7),(.44,.3),(.70,1.6),(1,-1.6)]; c['bc0']=[(0,50),(.28,24),(.48,18),(.72,50),(1,54)]; c['bc1']=[(0,50),(.28,20),(.48,18),(.72,56),(1,40)]
    elif tipo=='frena':
        c['y']=up(c['y'],.40); c['tp']=[(0,44),(.10,2),(.26,-16),(.44,-8),(.62,16),(.80,4),(1,0)]; c['pp']=[(0,24),(.10,-10),(.28,-20),(.50,-6),(.66,8),(1,0)]; c['cp']=[(0,-34),(.12,6),(.32,14),(.64,-8),(1,0)]
    else:
        c['y']=up(c['y'],.40); c['tp']=[(0,44),(.18,20),(.50,34),(1,46)]; c['pp']=[(0,24),(.2,8),(.55,20),(1,24)]; c['cp']=[(0,-34),(.2,-14),(.55,-26),(1,-36)]
def plan(s,tipo):
    g=s.t.g; dur=GR[g][tipo]; n=2*int(round(dur*FPS/2))+1; u,rx_,rz_,yaw=raiz(tipo,g,dur,n); al=s.Lt+s.Ls; w=s.w*1.0; k=GR[g]['k']; pes={'peq':0,'med':.35,'atl':.6,'gra':1.}[g]
    Z=lambda q:float(np.interp(q,u,rz_)); XX=lambda q:float(np.interp(q,u,rx_)); c={}
    L=lambda q:np.interp(q,u,yaw)
    if tipo=='arranca':    # se agacha, empuja con la de atrás y da pasos cortos que se van abriendo
        pI=[(0,.10,w,.10*al,6,0,25),(.36,.64,w*.9,Z(.36)+.24*al,4,8,55),(1.02,1.2,w*.8,Z(1)+.42*al,2,0,30)]
        pD=[(0,.34,-w*1.1,-.12*al,-10,0,58),(.68,.97,-w*.85,Z(.68)+.32*al,-3,4,58)]
        c=dict(tp=[(0,4),(.12,36),(.30,56),(.60,52),(1,40)],pp=[(0,2),(.12,24),(.30,32),(.60,28),(1,20)],cp=[(0,0),(.10,8),(.30,-38),(.60,-36),(1,-28)],y=[(0,.985),(.13,.80-.02*pes),(.34,.86),(.50,.82),(.70,.89),(.84,.86),(1,.92)],
          jz=[(0,0),(.12,.05*al),(.35,.14*al),(.7,.10*al),(1,.05*al)],jx=[(0,0),(.18,-.10*w),(.5,.35*w),(.82,-.35*w),(1,0)],yp=[(0,0),(.2,-12),(.5,14),(.82,-12),(1,4)],yt=[(0,0),(.12,10),(.34,-20),(.64,20),(.94,-16),(1,-12)],rp=[(0,0),(.5,5),(.82,-5),(1,0)],rt=[(0,0),(1,0)],cy=[(0,0),(.34,16),(.64,-16),(1,9)],
          bf0=[(0,.05),(.12,.8),(.32,-1.7),(.64,1.5),(.96,-1.3),(1,-1.2)],bf1=[(0,.05),(.12,-.8),(.32,1.7),(.64,-1.6),(.96,1.4),(1,1.3)],ba0=[(0,.35),(.3,.7),(1,.4)],ba1=[(0,.35),(.3,.7),(1,.4)],bc0=[(0,24),(.14,70),(1,92)],bc1=[(0,24),(.14,70),(1,92)]); alto=.24*al
    elif tipo=='frena':    # clava el talón, se echa para atrás, segundo paso y el cuerpo se mece antes de quedar parado
        zf=Z(1); pI=[(.05,.50,w*1.35,Z(.05)+.56*al,14,-26,30),(.76,1.2,w*1.0,zf-.04*al,6,-6,0)]; pD=[(-.4,-.02,-w,-.45*al,-4,0,58),(.27,1.2,-w*1.45,zf+.12*al,-16,-20,0)]
        c=dict(tp=[(0,28),(.12,-4),(.30,-20),(.46,-6),(.64,26),(.80,8),(.92,-4),(1,0)],pp=[(0,14),(.12,-14),(.30,-26),(.50,-6),(.66,14),(.84,3),(1,0)],cp=[(0,-10),(.14,14),(.32,18),(.64,-14),(.82,6),(1,0)],y=[(0,.92),(.14,.86),(.34,.76+.03*pes),(.52,.79),(.72,.90),(.88,.975),(1,.983)],
          jz=[(0,0),(.14,-.10*al),(.34,-.16*al),(.62,.06*al),(.84,.02*al),(1,0)],jx=[(0,0),(.2,.25*w),(.42,-.3*w),(.8,0),(1,0)],yp=[(0,6),(.16,-12),(.40,14),(.8,0),(1,0)],yt=[(0,-6),(.16,8),(.40,-8),(.8,0),(1,0)],rp=[(0,0),(.3,-4),(.6,3),(1,0)],rt=[(0,0),(.25,6),(.5,-6),(.8,2),(1,0)],cy=[(0,0),(1,0)],
          bf0=[(0,-.9),(.16,.5),(.34,.9),(.60,-.4),(.82,.3),(1,.05)],bf1=[(0,.9),(.16,.6),(.34,.8),(.60,-.5),(.82,.25),(1,.05)],ba0=[(0,.4),(.18,1.5),(.40,1.7),(.64,1.0),(1,.35)],ba1=[(0,.4),(.18,1.4),(.40,1.8),(.64,1.1),(1,.35)],bc0=[(0,85),(.2,42),(.6,45),(1,24)],bc1=[(0,85),(.2,38),(.6,48),(1,24)]); alto=.20*al
    elif tipo=='vuelta':    # a la izquierda: planta la derecha por delante, baja la cadera, gira y sale empujando
        zp=max(rz_); pD=[(.07,.60,-w*.9,Z(.07)+.55*al,62,-14,50),(.88,1.2,-.05*al,zp-1.25*al if g!='gra' else zp-1.15*al,182,0,40)]; pD[1]=(.88,1.2,w*.7,Z(.88)-.34*al,182,6,40)
        pI=[(-.4,-.03,w,-.45*al,4,0,58),(.34,.80,w*.5,zp-.30*al,150,4,56),(1.1,1.4,-w*.7,Z(1)-.6*al,180,0,0)]
        c=dict(tp=[(0,30),(.14,18),(.34,44),(.56,58),(.80,52),(1,40)],pp=[(0,14),(.14,4),(.34,24),(.60,32),(.8,28),(1,20)],cp=[(0,-18),(.2,-6),(.45,-30),(.7,-36),(1,-28)],y=[(0,.92),(.16,.83),(.36,.68+.05*pes),(.52,.72+.03*pes),(.72,.85),(1,.92)],
          jz=[(0,0),(.16,-.10*al),(.36,-.20*al),(.60,-.18*al),(1,-.05*al)],jx=[(0,0),(.3,.15*w),(.6,.1*w),(1,0)],yp=[(0,0),(.12,8),(.30,16),(.6,8),(1,0)],yt=[(0,-6),(.10,20),(.30,34),(.56,16),(.8,-16),(1,-12)],rp=[(0,0),(.25,-8),(.5,-4),(1,0)],rt=[(0,0),(.25,-16),(.45,-10),(.8,4),(1,0)],cy=[(0,0),(.08,34),(.28,46),(.55,12),(1,6)],
          bf0=[(0,.8),(.2,-.6),(.42,-1.0),(.70,1.5),(1,-1.2)],bf1=[(0,-.8),(.2,.7),(.42,1.2),(.70,-1.6),(1,1.3)],ba0=[(0,.4),(.22,1.6),(.45,1.2),(.7,.6),(1,.4)],ba1=[(0,.4),(.22,1.8),(.45,1.6),(.7,.7),(1,.4)],bc0=[(0,85),(.3,40),(.65,70),(1,92)],bc1=[(0,85),(.3,34),(.65,70),(1,92)]); alto=.20*al
    else:                   # corte a la izquierda: pie de afuera bien abierto, se ladea hacia adentro y sale
        pD=[(.10,.68,-w-.26*al,Z(.10)+.36*al,34,-6,54),(1.15,1.4,XX(1)+.5*al,Z(1)-w,90,0,0)]
        pI=[(-.4,-.02,w,-.45*al,4,0,58),(.60,1.2,XX(.60)+.42*al,Z(.60)+w*.7,84,6,45)]
        c=dict(tp=[(0,30),(.22,26),(.55,46),(1,40)],pp=[(0,14),(.3,14),(.6,26),(1,20)],cp=[(0,-18),(.5,-28),(1,-28)],y=[(0,.92),(.32,.75+.04*pes),(.56,.79),(.8,.87),(1,.92)],
          jz=[(0,0),(1,0)],jx=[(0,0),(.32,.16*al),(.6,.12*al),(1,0)],yp=[(0,0),(.3,12),(.6,6),(1,0)],yt=[(0,-4),(.12,16),(.36,24),(.65,-4),(1,-12)],rp=[(0,0),(.34,-16),(.6,-10),(1,0)],rt=[(0,0),(.18,8),(.36,-22),(.62,-14),(1,0)],cy=[(0,0),(.08,26),(.30,34),(.6,8),(1,6)],
          bf0=[(0,.8),(.34,-.7),(.7,.9),(1,1.2)],bf1=[(0,-.8),(.34,.6),(.7,-1.2),(1,-1.2)],ba0=[(0,.4),(.34,1.0),(1,.4)],ba1=[(0,.4),(.30,1.9),(.6,1.3),(1,.4)],bc0=[(0,85),(.4,60),(1,92)],bc1=[(0,85),(.34,30),(1,92)]); alto=.18*al
    if s.t.id in LARGOS: largo(s,tipo,c,pI,pD,Z,XX,al,w,rz_); alto=(.34 if tipo=='arranca' else .30)*al
    elif tipo in SALTA.get(s.t.id,{}): brinco(s,tipo,c,pI,pD,Z,al,w,u,rz_); alto=(.30 if tipo=='arranca' else .32)*al
    return u,rx_,rz_,yaw,dur,[pies(pI,u,alto,s.ha),pies(pD,u,alto,s.ha)],{q:curva(v,u) for q,v in c.items()}
def hornea_m(s,tipo):
    u,X,Z,yaw,dur,F,c=plan(s,tipo); n=len(u); Gs=[];Js=[]; H=s.H; al=s.Lt+s.Ls; ap=[f[3] for f in F]; J=np.zeros((n,3))
    for i in range(n): h=yaw[i]; J[i]=[X[i]+c['jx'][i],c['y'][i]*s.Jr[1],Z[i]+c['jz'][i]]
    # la cadera baja si la pierna apoyada no alcanza
    piso=lambda q,i:s.altopie(q,ry(F[q][1][i])@rx(F[q][2][i])@ry(-s.yr[q]))
    P=[F[q][0].copy() for q in(0,1)]
    for q in(0,1):
        for i in range(n): P[q][i,1]=piso(q,i)+(P[q][i,1]-s.ha)
    baj=np.zeros(n)
    for i in range(n):
        Rp=ry(np.degrees(yaw[i])+c['yp'][i])
        for q in(0,1):
            hip=J[i]+Rp@[s.sg[q]*s.w,0,0]; d=P[q][i]-hip; hz=np.hypot(d[0],d[2]); mx=.985*al
            if ap[q][i]>.5 and np.linalg.norm(d)>mx and hz<mx: baj[i]=max(baj[i],-d[1]-np.sqrt(mx*mx-hz*hz))
    from scipy.ndimage import maximum_filter1d
    J[:,1]-=np.minimum(gaussian_filter1d(maximum_filter1d(baj,5),2.8,mode='nearest'),.22*al)
    for i in range(n):
        Yb=np.degrees(yaw[i]); Rp=ry(Yb+c['yp'][i]); fw=Rp[:,2]; k=dict(J=J[i],yp=Yb+c['yp'][i],pp=c['pp'][i],rp=c['rp'][i],yt=Yb+c['yt'][i],tp=c['tp'][i],rt=c['rt'][i],cy=c['cy'][i],cp=c['cp'][i])
        k['pie']=[P[0][i],P[1][i]]; k['pc']=[F[0][2][i],F[1][2][i]]; k['py']=[F[0][1][i],F[1][1][i]]; k['pw']=[.9,.9]; k['yr']=s.yr
        k['pr']=[n1(fw+ry(k['py'][q])[:,2]*.8+Rp[:,0]*s.sg[q]*.03) for q in(0,1)]
        k['mano']=[J[i],J[i]]; k['mw']=[0,0]; k['mk']=[0,0]; k['md']=[fw,fw]; Rt=ry(k['yt'])@rx(k['tp']); k['cd']=[Rt@n1(np.array([s.sg[q]*.55,-.25,-1.])) for q in(0,1)]
        k['mb']=ry(k['yt'])@rz(k['rt'])@rx(k['tp']*.45); k['hom']=[(np.clip(c['bf%d'%q][i]*40,-72,80),c['ba%d'%q][i]*30,c['bc%d'%q][i]) for q in(0,1)]
        k['bf']=[c['bf0'][i],c['bf1'][i]]; k['ba']=[c['ba0'][i],c['ba1'][i]]; k['bc']=[c['bc0'][i],c['bc1'][i]]
        G,O,_,_=s.arma(k); Gs.append(G); Js.append(O[0])
    Gs=np.array(Gs); Js=np.array(Js); W=(Gs.copy(),Js.copy(),P,ap)
    for i in range(n):    # al marco del titán
        Rb=ry(-np.degrees(yaw[i])); Gs[i]=Rb@Gs[i]; r0=np.array([X[i],0,Z[i]]); Js[i]=Rb@(Js[i]-r0)
    t=s.t; L=np.array([Gs[:,b] if p<0 else np.einsum('nji,njk->nik',Gs[:,p],Gs[:,b]) for b,p in enumerate(t.pa)])
    for b in range(len(t.n)):
        q=R.from_matrix(L[b]).as_quat()
        for i in range(1,len(q)):
            if q[i]@q[i-1]<0: q[i]=-q[i]
        q=gaussian_filter1d(q,1.6,axis=0,mode='nearest'); L[b]=R.from_quat(q/np.linalg.norm(q,axis=1)[:,None]).as_matrix()
    for b,p in enumerate(t.pa): Gs[:,b]=L[b] if p<0 else np.einsum('nij,njk->nik',Gs[:,p],L[b])
    return dur,Gs,Js,W,(X,Z,yaw)
def dibuja_m(ids,tipos,f,ncol=14):
    import matplotlib; matplotlib.use('Agg'); import matplotlib.pyplot as plt
    F=[(i,m) for m in tipos for i in ids]; fig,ax=plt.subplots(len(F),ncol,figsize=(30,2.35*len(F)),squeeze=False)
    for r,(i,m) in enumerate(F):
        t=T(i); s=Lev(t); dur,_,_,(G,J,P,ap),(X,Z,yaw)=hornea_m(s,m); col=np.zeros(len(s.Bm)); n=len(J)
        for kk,v in dict(pI=1,pD=2,bI=3,bD=4,cab=5).items(): col[t.sel[kk][::3]]=v
        for k,a in enumerate(ax[r]):
            q=int(round(k*(n-1)/(ncol-1))); O=[None]*len(t.n)
            for b,p in enumerate(t.pa): O[b]=J[q] if p<0 else O[p]+G[q][p]@t.ro[b]*t.esc
            Pt=s.malla(G[q],np.array(O)); ca=.6; h=Pt[:,2]*np.cos(ca)-Pt[:,0]*np.sin(ca); pr=Pt[:,0]*np.cos(ca)+Pt[:,2]*np.sin(ca); y=Pt[:,1]*.93-pr*.3; o=np.argsort(pr); a.scatter(h[o],y[o],s=3,c=col[o],cmap='Set1',vmin=0,vmax=8)
            hh=Z[q]*np.cos(ca)-X[q]*np.sin(ca); a.axhline(0,lw=.4); a.set_xlim(hh-1.9,hh+1.9); a.set_ylim(-1.2,2.7); a.set_aspect('equal'); a.set_xticks([]); a.set_yticks([]); a.set_title('%s %s %.2f'%(i,m,q/FPS),fontsize=7,pad=1)
        # patinaje: cuánto se mueve el pie apoyado
        print(i,m,'%.2fs'%dur)
    plt.tight_layout(pad=.2); plt.savefig(f,dpi=54); plt.close()
if __name__=='__main__' and sys.argv[1]=='ver': dibuja_m(sys.argv[2].split(','),sys.argv[3].split(','),sys.argv[4])

if __name__=='__main__' and sys.argv[1]=='hornea':
    from tipos import self_g
    class H_: pass
    out=sys.argv[2]; os.makedirs(out,exist_ok=True)
    for id in sys.argv[3].split(','):
        s=H_(); s.t=t=T(id); L=Lev(t); R0=L.R0[L.ix['Hips']]; D_={}
        for m in GR['med']:
            if m in('A','k'): continue
            dur,G,J,_,_=hornea_m(L,m); q=C.locales(t,G); q=np.array(q); c=self_g(s,q,J[:,1],J-R0); c['fps']=60; D_[m]=c
        json.dump(D_,open(out+'/%s.json'%id,'w'))
    print('ok',sys.argv[3])
