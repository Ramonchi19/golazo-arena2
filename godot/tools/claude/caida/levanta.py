# v353: levantarse con esfuerzo. Manos, rodillas y pies quedan clavados en el piso; la cadera sube empujada desde ahí (cinemática inversa).
# Ejes: +z a donde va a quedar viendo, +x su izquierda, +y arriba. Metros. J = punto medio entre las dos articulaciones de la cadera.
import numpy as np
from scipy.interpolate import PchipInterpolator
from scipy.ndimage import gaussian_filter1d, maximum_filter1d
from scipy.spatial.transform import Rotation as R
from esq import *
D=np.pi/180
def rx(a): return R.from_rotvec([a*D,0,0]).as_matrix()
def ry(a): return R.from_rotvec([0,a*D,0]).as_matrix()
def rz(a): return R.from_rotvec([0,0,a*D]).as_matrix()
def eje(e,a): return R.from_rotvec(np.asarray(e)*a*D).as_matrix()
def n1(v): return v/max(np.linalg.norm(v),1e-9)
def perp(v,d): return n1(v-d*(v@d))
def suave(a,b,x): u=np.clip((x-a)/(b-a),0,1); return u*u*(3-2*u)
def eje_rodilla(t):
    """eje en que dobla de verdad la rodilla: el de sus animaciones originales; si no tiene, perpendicular al muslo"""
    r=[]
    for s in('Left','Right'):
        a,b=t.ix[s+'UpLeg'],t.ix[s+'Leg']; al=[]
        for fr in t.clips.values():
            for h,row in fr: al.append(R.from_matrix(t.G0[a]@q2r(row[b]).as_matrix()@t.Rl[b].T@t.G0[a].T).as_rotvec())
        al=np.array(al) if al else np.zeros((0,3)); al=al[np.linalg.norm(al,axis=1)>.6] if len(al) else al
        d=n1(t.O0[b]-t.O0[a]); e=n1(np.cross(d,[0,0,-1.])); e=e if e[0]>0 else -e
        if len(al): m=n1((al/np.linalg.norm(al,axis=1)[:,None]).mean(0)); e=m if m[0]>.9 else e
        r.append(e)
    return r
TOPE={'peq':118,'med':112,'atl':104,'gra':98}
DUR={'peq':.98,'med':1.2,'atl':1.32,'gra':1.42}
class Lev:
    def __init__(s,t):
        s.t=t; ix=t.ix; s.R0=t.O0*t.esc+[0,t.y0,0]; s.ix=ix; g=lambda n:s.R0[ix[n]]; s.sg=(1,-1)
        s.leg=[(ix[q+'UpLeg'],ix[q+'Leg'],ix[q+'Foot']) for q in('Left','Right')]; s.arm=[(ix[q+'Arm'],ix[q+'ForeArm'],ix[q+'Hand']) for q in('Left','Right')]
        s.er=eje_rodilla(t); s.dm=[s.R0[b]-s.R0[a] for a,b,c in s.leg]; s.de=[s.R0[c]-s.R0[b] for a,b,c in s.leg]
        s.da=[s.R0[b]-s.R0[a] for a,b,c in s.arm]; s.df=[s.R0[c]-s.R0[b] for a,b,c in s.arm]; s.ec=[n1(np.cross(d,[0,0,1.])) for d in s.da]
        s.Jr=(s.R0[s.leg[0][0]]+s.R0[s.leg[1][0]])/2; s.oj=s.Jr-s.R0[ix['Hips']]; s.w=(s.R0[s.leg[0][0]][0]-s.R0[s.leg[1][0]][0])/2
        s.Lt=np.mean([np.linalg.norm(x) for x in s.dm]); s.Ls=np.mean([np.linalg.norm(x) for x in s.de]); s.ha=(s.R0[s.leg[0][2]][1]+s.R0[s.leg[1][2]][1])/2
        s.zp=(s.R0[s.leg[0][2]][2]+s.R0[s.leg[1][2]][2])/2; s.Tt=(g('LeftArm')[1]+g('RightArm')[1])/2-s.Jr[1]; s.sh=(g('LeftArm')[0]-g('RightArm')[0])/2; s.La=np.linalg.norm(s.da[0])+np.linalg.norm(s.df[0])
        W=t.pts(t.G0,t.O0); s.H=np.ptp(W[:,1]); s.sp=[ix['Spine'],ix['Spine01'],ix['Spine02']]; s.nk=ix['neck'] if 'neck' in ix else ix['Neck']; s.hd=ix['Head']
        s.Pm=t.P[::3]; s.Bm=t.B[::3]; col=getattr(t,'cola',np.zeros(len(t.B),bool))[::3]; sel={k:v[::3] for k,v in t.sel.items()}
        s.tronco=(sel['tor']|sel['cab'])&~col; s.muslo=np.isin(s.Bm,[l[0] for l in s.leg]); s.espi=np.isin(s.Bm,[l[1] for l in s.leg])
        s.pie=[(t.P[(t.B==c)|np.isin(t.B,[i for i in range(len(t.n)) if t.pa[i]==c])],t.B[(t.B==c)|np.isin(t.B,[i for i in range(len(t.n)) if t.pa[i]==c])]) for a,b,c in s.leg]
        s.vp=[(W-s.R0[c])[np.isin(t.B,[c]+[i for i in range(len(t.n)) if t.pa[i]==c])] for a,b,c in s.leg]; s.vh=[(W-s.R0[c])[np.isin(t.B,[c]+[i for i in range(len(t.n)) if t.pa[i]==c])] for a,b,c in s.arm]
        r=[]      # grueso de la rodilla
        for q,(a,b,c) in enumerate(s.leg):
            m=np.isin(t.B,[a,b]); V=W[m]-s.R0[b]; V=V[abs(V[:,1])<.05*s.H]; r.append(np.percentile(np.abs(V[:,2]),80) if len(V)>4 else .05*s.H)
        s.kr=np.clip(np.mean(r),.03*s.H,.09*s.H)
        rm=lambda fi,q:s.dm[q]+eje(s.er[q],fi)@s.de[q]; s.tab=[(np.arange(2,TOPE[t.g]+1,1.),np.array([np.linalg.norm(rm(f,q)) for f in np.arange(2,TOPE[t.g]+1,1.)])) for q in(0,1)]
        s.tabc=[(np.arange(3,146,1.),np.array([np.linalg.norm(s.da[q]+eje(s.ec[q],f)@s.df[q]) for f in np.arange(3,146,1.)])) for q in(0,1)]
        s.dmin=max(x[1][-1] for x in s.tab)
        # v358: hacia dónde apunta la punta del pie en reposo (varios modelos la traen abierta): se descuenta para que el pie vaya derecho
        s.yr=[0.,0.]
        for q,(a,b,c) in enumerate(s.leg):
            v=s.vp[q]; m=v[:,1]<np.percentile(v[:,1],45); xz=v[m][:,[0,2]]; ej=np.linalg.eigh(np.cov((xz-xz.mean(0)).T))[1][:,1]; ej=ej*np.sign(ej[1]); s.yr[q]=float(np.clip(np.degrees(np.arctan2(ej[0],ej[1])),-35,35))
    def altopie(s,q,X): v=s.vp[q]@X.T; return -np.percentile(v[:,1],2) if len(v)>4 else s.ha*.6
    def altomano(s,q,X): v=s.vh[q]@X.T; return -np.percentile(v[:,1],6) if len(v)>4 else .03*s.H
    def dos(s,A,T,d1,d2,e,tab,polo):
        """dos huesos: devuelve rotaciones (mundo) de cada uno"""
        v=T-A; L=np.linalg.norm(v); d=v/max(L,1e-6); fi=float(np.interp(-L,-tab[1],tab[0])); a=d1+eje(e,fi)@d2; ah=n1(a); lado=-n1(np.cross(e,ah)); lado=perp(lado,ah); p=perp(polo,d)
        X=np.stack([d,p,np.cross(d,p)],1)@np.stack([ah,lado,np.cross(ah,lado)],1).T; return X,X@eje(e,fi),fi
    def brazo(s,q,h,M):
        """h=(balanceo adelante+, abrir, doblar codo) en grados; M = marco del cuerpo (columnas x izq, y arriba, z frente)"""
        sw,ab,fl=np.radians(h); sg=s.sg[q]; u=M@np.array([sg*np.sin(ab),-np.cos(ab)*np.cos(sw),np.cos(ab)*np.sin(sw)]); p=perp(M@np.array([-sg*.30,.05,1.]),u); f=np.cos(fl)*u+np.sin(fl)*p; hj=np.cross(u,p)
        def mapa(d,e,d2,e2): e=perp(e,n1(d)); d=n1(d); return np.stack([d2,e2,np.cross(d2,e2)],1)@np.stack([d,e,np.cross(d,e)],1).T
        return mapa(s.da[q],s.ec[q],u,hj),mapa(s.df[q],s.ec[q],f,hj)
    def arma(s,k):
        t=s.t; X={}; O=[None]*len(t.n); G=[None]*len(t.n); pel=ry(k['yp'])@rx(k['pp'])@rz(k['rp']); pec=ry(k['yt'])@rx(k['tp'])@rz(k['rt'])
        from scipy.spatial.transform import Slerp
        sl=Slerp([0,1],R.from_matrix([pel,pec])); X[0]=pel; 
        for i,b in enumerate(s.sp): X[b]=sl((i+1)/3).as_matrix()
        X[s.nk]=X[s.sp[2]]@ry(k['cy']*.4)@rx(k['cp']*.4); X[s.hd]=X[s.sp[2]]@ry(k['cy'])@rx(k['cp'])
        ih=s.ix['Hips']; hip=k['J']-pel@s.oj; hijos={}
        def fk():
            for b,p in enumerate(t.pa):
                if p<0: O[b]=hip; G[b]=X[0]@t.G0[b]; continue
                O[b]=O[p]+G[p]@t.ro[b]*t.esc; G[b]=X[b]@t.G0[b] if b in X else G[p]@t.Rl[b]
        fk(); rod=[None,None]; fis=[]
        for q,(a,b,c) in enumerate(s.leg):
            Xp=ry(k['py'][q])@rx(k['pc'][q])@(ry(-k['yr'][q]) if 'yr' in k else np.eye(3)); X[a],X[b],fi=s.dos(O[a],k['pie'][q],s.dm[q],s.de[q],s.er[q],s.tab[q],k['pr'][q]); rod[q]=O[a]+X[a]@s.dm[q]; fis.append(fi)
            f=k['pw'][q]; X[c]=R.from_matrix([Xp,X[b]]) ; X[c]=Slerp([0,1],X[c])(1-f).as_matrix()
        for q,(a,b,c) in enumerate(s.arm):
            if 'hom' in k:     # v357: hombro y luego codo (el codo solo dobla hacia el frente)
                X[a],X[b]=s.brazo(q,k['hom'][q],k['mb']); X[c]=X[b]; continue
            W=k['mano'][q]; w=k['mw'][q]; kw=k['mk'][q]
            # suelto: cuelga del pecho según ángulos
            ch=X[s.sp[2]]; dl=ch@n1(np.array([s.sg[q]*k['ba'][q],-1.,k['bf'][q]])); Lc=np.interp(k['bc'][q],*s.tabc[q]); suelto=O[a]+dl*Lc
            rq=rod[q]+np.array([0,s.kr*1.1,0])+n1(O[s.leg[q][0]]-rod[q])*s.Lt*.12     # mano en la rodilla
            obj=suelto*(1-w-kw)+W*w+rq*kw; po=k['cd'][q]
            X[a],X[b],_=s.dos(O[a],obj,s.da[q],s.df[q],s.ec[q],s.tabc[q],po)
            fh=n1(s.df[q]); pn=np.array([-s.sg[q]*abs(fh[1]),-abs(fh[0]),0]); pn=perp(pn,fh); B0=np.stack([fh,pn,np.cross(fh,pn)],1); f=n1(k['md'][q]); dn=perp(np.array([0,-1.,0]),f); Xh=np.stack([f,dn,np.cross(f,dn)],1)@B0.T
            X[c]=Slerp([0,1],R.from_matrix([X[b],Xh]))(np.clip(w+kw*.6,0,1)).as_matrix()
        fk(); return np.array(G),np.array(O),rod,fis
    def malla(s,G,O): return np.einsum('nij,nj->ni',G[s.Bm],s.Pm)*s.t.esc+O[s.Bm]
def claves(s,modo,var):
    """canales -> [(t 0..1, valor)]. Escribe la historia de cada levantada."""
    g=s.t.g; pes=g in('gra','atl'); Lt,Ls,w,H,T=s.Lt,s.Ls,s.w,s.H,s.Tt; ay=s.altopie(0,rx(165)); ax=w*1.05; al=Lt+Ls; V=lambda *a:np.array(a,float)
    c={k:[] for k in 'pp tp rp rt yp yt cp cy Jx Jz piso yy pi0 pi1 pc0 pc1 py0 py1 pr0 pr1 ma0 ma1 mw0 mw1 mk0 mk1 md0 md1 cd0 cd1 bf0 bf1 ba0 ba1 bc0 bc1'.split()}
    def P(ch,*kv):
        for a,b in kv: c[ch].append((a,np.atleast_1d(np.array(b,float))))
    zp=s.zp-s.Jr[2]           # tobillo respecto a la cadera, parado
    paso=max(.60*Lt,.0)
    if modo=='p' and var=='B' and not pes:      # ligero: lagartija y brinco a cuclillas
        F=.10*Lt; D_=F-zp; hz=T*.80
        P('tp',(0,90),(.12,90),(.24,78),(.29,82),(.42,58),(.50,66),(.60,58),(.68,46),(.80,18),(.90,6),(1,0)); P('pp',(0,90),(.24,90),(.36,84),(.44,96),(.58,52),(.68,34),(.80,10),(1,0))
        P('cp',(0,0),(.2,-14),(.42,-26),(.55,4),(.70,-14),(.85,6),(.93,-3),(1,0)); P('cy',(0,40),(.16,0),(.84,0),(.89,9),(.95,-7),(1,0))
        P('piso',(0,1),(.28,1),(.36,0),(1,0)); P('Jz',(0,0),(.36,0),(.46,-.10*Lt),(.60,-.42*Lt),(.70,-.22*Lt),(.82,D_*.8),(.92,D_),(1,D_))
        P('yy',(0,.35),(.36,.45*Lt/s.Jr[1]),(.46,.62),(.60,.50),(.66,.50),(.80,.86),(.90,.985),(.95,.97),(1,.983))
        for q in(0,1):
            z=q*.012; sx=s.sg[q]
            P('pi%d'%q,(0,V(sx*ax,ay,-al*.97)),(.42+z,V(sx*ax,ay,-al*.95)),(.50+z,V(sx*ax*1.1,s.ha+.10*H,-.5*al)),(.58+z,V(sx*ax*1.15,s.ha,F)),(1,V(sx*ax*1.0,s.ha,F))); P('pc%d'%q,(0,165),(.30,165),(.38,100),(.46,70),(.57,12),(.62,0),(1,0)); P('py%d'%q,(0,0),(.5,0),(.6,sx*14),(1,sx*6)); P('pr%d'%q,(0,V(sx*.3,-.4,1)),(.4,V(sx*.3,-.2,1)),(.6,V(sx*.45,.3,1)),(1,V(sx*.12,0,1)))
            P('ma%d'%q,(0,V(sx*(s.sh+.03*H),0,hz)),(1,V(sx*(s.sh+.03*H),0,hz))); P('mw%d'%q,(0,0),(.05,0),(.15,1),(.56+z*2,1),(.66+z*2,0),(1,0)); P('mk%d'%q,(0,0),(1,0)); P('md%d'%q,(0,V(-sx*.35,0,1)),(1,V(-sx*.35,0,1))); P('cd%d'%q,(0,V(sx*.8,.6,-.4)),(.5,V(sx*.8,.4,-.6)),(.7,V(sx*.5,0,-1)),(1,V(sx*.4,0,-1)))
            P('bf%d'%q,(0,.3),(.6,.6),(.74,-.25),(.86,.25),(1,.05)); P('ba%d'%q,(0,.5),(.7,.6),(1,.35)); P('bc%d'%q,(0,60),(.7,40),(1,24))
        for ch in('rp','rt','yp','yt','Jx'): P(ch,(0,0),(1,0))
        return c,D_,DUR[g]*.86
    if modo=='s' and var=='B' and not pes:      # ligero: se mece hacia atrás y sale rodando a cuclillas
        F=max(s.dmin*1.03,.75*Lt); D_=F-zp
        P('tp',(0,-90),(.10,-90),(.22,-80),(.42,-8),(.54,40),(.62,48),(.76,22),(.88,5),(1,0)); P('pp',(0,-90),(.10,-96),(.22,-112),(.40,-30),(.54,20),(.62,28),(.76,10),(1,0))
        P('cp',(0,0),(.10,26),(.36,30),(.5,2),(.64,-16),(.84,5),(.92,-3),(1,0)); P('cy',(0,30),(.12,0),(.82,0),(.88,9),(.94,-7),(1,0))
        P('piso',(0,1),(.44,1),(.50,0),(1,0)); P('Jz',(0,0),(.22,-.05*Lt),(.40,0),(.52,F-.55*Lt),(.62,F-.35*Lt),(.78,D_-.05*Lt),(.9,D_),(1,D_)); P('yy',(0,.3),(.44,.30),(.54,.44),(.62,.48),(.78,.86),(.89,.985),(.95,.97),(1,.983))
        for q in(0,1):
            z=q*.012; sx=s.sg[q]
            P('pi%d'%q,(0,V(sx*ax,s.ha*.7,al*.97)),(.10,V(sx*ax,.10*H,al*.85)),(.22+z,V(sx*ax,.34*H,.62*al)),(.36+z,V(sx*ax,s.ha+.05*H,F*1.02)),(.42+z,V(sx*ax*1.1,s.ha,F)),(1,V(sx*ax,s.ha,F))); P('pc%d'%q,(0,-75),(.2,-60),(.42,0),(1,0)); P('py%d'%q,(0,sx*20),(.5,sx*14),(1,sx*6)); P('pr%d'%q,(0,V(sx*.25,1,.2)),(.3,V(sx*.4,1,.1)),(.6,V(sx*.45,.4,1)),(1,V(sx*.12,0,1)))
            P('ma%d'%q,(0,V(sx*(s.sh+.12*H),0,-.25*T)),(1,V(sx*(s.sh+.10*H),0,-.20*T))); P('mw%d'%q,(0,0),(.12,0),(.24,1),(.42+z,1),(.52+z,0),(1,0)); P('mk%d'%q,(0,0),(1,0)); P('md%d'%q,(0,V(sx*1,0,-.4)),(1,V(sx*1,0,-.4))); P('cd%d'%q,(0,V(sx*.6,.3,-1)),(1,V(sx*.4,0,-1)))
            P('bf%d'%q,(0,.2),(.2,.7),(.56,1.5),(.74,.1),(.88,.2),(1,.05)); P('ba%d'%q,(0,.7),(.7,.5),(1,.35)); P('bc%d'%q,(0,40),(.6,24),(1,24))
        for ch in('rp','rt','yp','yt','Jx'): P(ch,(0,0),(1,0))
        return c,D_,DUR[g]*.90
    # --- hasta quedar hincado: rodilla derecha en el piso, pie izquierdo plantado
    if modo=='p':
        zh=-.50*Lt; F=zh+paso; hz=T*.80; Kz=zh-.10*Lt; h0=.68
        P('tp',(0,90),(.10,90),(.19,80),(.24,85),(.38,60),(.46,70),(.53,77),(.59,75),(h0,60)); P('pp',(0,90),(.24,90),(.36,86),(.46,80),(.59,78),(h0,52)); P('cp',(0,0),(.14,-12),(.24,4),(.38,-22),(.48,10),(.56,26),(.61,16),(h0,-14)); P('cy',(0,45),(.13,0),(h0,0))
        P('rt',(0,0),(.36,0),(.42,-5),(.50,5),(.58,0),(h0,-5)); P('rp',(0,0),(.36,0),(.40,-7),(.47,6),(.56,0),(.63,-8),(h0,-3)); P('Jz',(0,0),(.27,0),(.46,zh),(.60,zh-.03*Lt),(h0,zh)); P('piso',(0,1),(.29,1),(.36,0),(1,0)); P('hinca',(0,0)) if 0 else None
        P('yy',(0,.3),(.29,.30),(.44,-1),(h0,-1))
        P('pi0',(0,V(ax,ay,-al*.97)),(.27,V(ax,ay,-al*.96)),(.35,V(ax*1.25,ay*1.2,Kz-Ls*1.06)),(.42,V(ax*1.1,ay,Kz-Ls*.98)),(.49,V(ax*1.1,ay,Kz-Ls*.98)),(.56,V(ax*1.3,ay+.03*H,Kz-Ls*.70)),(.62,V(ax*1.4,s.ha+.05*H,.35*Kz+.65*(F-Ls*.45))),(h0,V(ax*1.1,s.ha,F)))
        P('pc0',(0,165),(.49,165),(.56,120),(.62,45),(h0-.01,0)); P('pr0',(0,V(.3,-.5,1)),(.40,V(.25,-.6,1)),(.49,V(.2,-.6,1)),(h0,V(.25,.25,1)))
        P('pi1',(0,V(-ax,ay,-al*.97)),(.33,V(-ax,ay,-al*.95)),(.42,V(-ax*1.25,ay*1.2,Kz-Ls*1.08)),(.50,V(-ax*1.1,ay,Kz-Ls*.98)),(h0,V(-ax*1.1,ay,Kz-Ls*.98))); P('pc1',(0,165),(h0,165)); P('pr1',(0,V(-.3,-.5,1)),(.45,V(-.25,-.6,1)),(h0,V(-.12,-.6,1)))
        for q in(0,1):
            sx=s.sg[q]; m=V(sx*(s.sh+.03*H),0,hz); P('ma%d'%q,(0,m),(h0,m)); P('md%d'%q,(0,V(-sx*.35,0,1)),(h0,V(-sx*.35,0,1))); P('cd%d'%q,(0,V(sx*.8,.7,-.3)),(.4,V(sx*.9,.3,-.5)),(h0,V(sx*.7,0,-1)))
        P('mw0',(0,0),(.04,0),(.13,1),(.60,1),(h0,.0)); P('mk0',(0,0),(.60,0),(h0+.03,1)); P('mw1',(0,0),(.06,0),(.15,1),(h0,1)); P('mk1',(0,0),(h0,0))
    else:
        F=max(s.dmin*1.04,1.12*Lt); zh=F-paso; Kz=zh-.10*Lt; h0=.68
        P('tp',(0,-90),(.05,-90),(.13,-68),(.17,-72),(.30,-14),(.36,4),(.43,12),(.47,6),(.55,44),(.62,50),(h0,52)); P('pp',(0,-90),(.13,-86),(.30,-34),(.38,-20),(.46,-14),(.55,22),(.62,34),(h0,36)); P('cp',(0,0),(.05,24),(.16,34),(.30,10),(.38,20),(.44,22),(.50,-6),(h0,-14)); P('cy',(0,30),(.06,6),(.36,0),(.40,8),(.45,-8),(.50,0),(h0,0))
        P('rt',(0,0),(.12,10),(.22,14),(.36,0),(.50,-9),(.60,-8),(h0,-4)); P('rp',(0,0),(.40,0),(.52,-10),(.60,-6),(h0,-3)); P('yt',(0,0),(.12,-12),(.24,-16),(.36,0),(.52,-14),(h0,0)); P('Jz',(0,0),(.45,0),(.50,.06*Lt),(.60,zh-.05*Lt),(h0,zh)); P('piso',(0,1),(.47,1),(.55,0),(1,0)); P('yy',(0,.3),(.46,.28),(.60,-1),(h0,-1))
        P('pi0',(0,V(ax,s.ha*.7,al*.97)),(.12,V(ax,s.ha*.75,al*.96)),(.26,V(ax*1.15,s.ha+.05*H,.5*(al+F))),(.38,V(ax*1.15,s.ha,F)),(h0,V(ax*1.1,s.ha,F))); P('pc0',(0,-75),(.12,-66),(.26,-25),(.38,0),(h0,0)); P('pr0',(0,V(.3,1,.2)),(.36,V(.3,1,.3)),(h0,V(.22,.25,1)))
        P('pi1',(0,V(-ax,s.ha*.7,al*.97)),(.20,V(-ax,s.ha*.7,al*.94)),(.38,V(-ax-.25*Lt,s.ha*.8,.95*F)),(.48,V(-ax-.55*Lt,ay,.35*Lt+.2*zh)),(.56,V(-ax-.35*Lt,ay,Kz-Ls*.80)),(.63,V(-ax*1.1,ay,Kz-Ls*.98)),(h0,V(-ax*1.1,ay,Kz-Ls*.98))); P('pc1',(0,-75),(.20,-62),(.38,10),(.49,100),(.60,160),(h0,165)); P('pr1',(0,V(-.3,1,.2)),(.34,V(-.8,.8,.4)),(.46,V(-1,.1,.8)),(.58,V(-.4,-.4,1)),(h0,V(-.12,-.6,1)))
        a0=V(s.sh+.08*H,0,-.34*T); a1=V(-(s.sh+.10*H),0,-.26*T); a2=V(-(s.sh+.12*H),0,.30*F)
        P('ma0',(0,a0),(h0,a0)); P('mw0',(0,0),(.05,0),(.13,1),(.31,1),(.40,0),(h0,0)); P('mk0',(0,0),(.33,0),(.43,1),(h0,1)); P('ma1',(0,a1),(.40,a1),(.48,a2),(h0,a2)); P('mw1',(0,0),(.04,0),(.12,1),(.40,1),(.44,.85),(.48,1),(h0,1)); P('mk1',(0,0),(h0,0))
        for q in(0,1): sx=s.sg[q]; P('md%d'%q,(0,V(sx,0,-.5)),(.36,V(sx,0,-.3)),(.5,V(sx*.8,0,.6)),(h0,V(sx*.5,0,1))); P('cd%d'%q,(0,V(sx*.7,.2,-1)),(h0,V(sx*.6,.1,-1)))
    # --- del hincado a parado
    D_=F-zp; doble=var=='B' and pes; a=h0+(.10 if doble else 0); L=lambda x:a+(1-a)*x; m2=1. if pes else .55
    if doble: P('tp',(h0+.045,46),(h0+.08,58)); P('yy',(h0+.045,-1.2),(h0+.08,-1)); P('cp',(h0+.045,-18),(h0+.08,10)); P('Jz',(h0+.045,zh+.10*Lt),(h0+.08,zh))
    P('tp',(L(.12),56),(L(.26),52),(L(.50),38),(L(.72),14),(L(.86),-2),(1,0)); P('pp',(L(.12),38),(L(.30),32),(L(.55),18),(L(.78),3),(1,0)); P('cp',(L(.14),6),(L(.40),-18),(L(.70),6),(L(.88),-3),(1,0)); P('cy',(L(.62),0),(L(.72),10),(L(.82),-9),(L(.92),3),(1,0)); P('rt',(L(.35),5),(L(.62),-3),(1,0)); P('rp',(L(.40),4),(L(.65),-3),(1,0))
    P('Jz',(L(.12),zh+.06*Lt),(L(.34),zh+.55*paso),(L(.56),D_-.04*Lt),(L(.74),D_+.03*Lt),(L(.9),D_),(1,D_)); P('yy',(L(.13),-1),(L(.30),.70 if not pes else .66),(L(.56),.88),(L(.78),.985),(L(.88),.962),(1,.983))
    P('pi0',(1,V(ax*1.0,s.ha,F))); P('pc0',(1,0)); P('pr0',(L(.4),V(.2,.15,1)),(1,V(.12,0,1)))
    zt=Kz-Ls*.72
    P('pi1',(L(.05),V(-ax*1.1,ay,Kz-Ls*.98)),(L(.20),V(-ax*1.1,s.ha+.10*H,zt)),(L(.38),V(-ax*1.1,s.ha+.12*H,zt)),(L(.52),V(-ax*1.2,s.ha+.09*H,(zt+F)/2)),(L(.66),V(-ax*1.05,s.ha,F)),(1,V(-ax*1.0,s.ha,F))); P('pc1',(L(.05),165),(L(.18),85),(L(.38),62),(L(.52),40),(L(.64),0),(1,0)); P('pr1',(L(.15),V(-.12,-.4,1)),(L(.4),V(-.12,0,1)),(1,V(-.12,0,1)))
    P('mk0',(L(.52),1),(L(.68),0),(1,0)); P('mw0',(1,0)); P('ma0',(1,c['ma0'][-1][1])); P('ma1',(1,c['ma1'][-1][1]))
    if pes: P('mw1',(L(-.12),1),(L(.04),0),(1,0)); P('mk1',(L(-.12),0),(L(.08),1),(L(.46),1),(L(.62),0),(1,0))
    else: P('mw1',(L(.02),1),(L(.16),0),(1,0)); P('mk1',(1,0))
    for q in(0,1):
        sx=s.sg[q]; P('md%d'%q,(1,V(-sx*.2,-.4,1))); P('cd%d'%q,(L(.3),V(sx*.9,.2,-.6)),(1,V(sx*.4,0,-1))); P('py%d'%q,(0,sx*8),(1,sx*6))
        P('bf%d'%q,(0,.2),(L(.2),.5 if q else .2),(L(.45),-.5 if q else .2),(L(.75),.28),(1,.05)); P('ba%d'%q,(0,.5),(L(.6),.6),(1,.35)); P('bc%d'%q,(0,50),(L(.5),45),(1,24))
    P('Jx',(0,0),(h0,-.02*H*0),(L(.35),.35*w),(L(.62),.15*w),(1,0))
    for ch in('yp','yt','rp','rt'):
        if not c[ch] or c[ch][-1][0]<1: P(ch,(1,0))
        if c[ch][0][0]>0: P(ch,(0,0))
    return c,D_,DUR[g]*(1.12 if doble else 1.)*(1.06 if modo=='s' else 1.)
def ev(c,ch,u):
    K=sorted(c[ch],key=lambda x:x[0]); o=[K[0]]
    for k in K[1:]:
        if k[0]>o[-1][0]+1e-6: o.append(k)
    T=np.array([k[0] for k in o]); V=np.array([k[1] for k in o]); return np.repeat(V[:1],len(u),0) if len(o)==1 else PchipInterpolator(T,V,axis=0)(np.clip(u,T[0],T[-1]))
def hornea(s,modo,var='A',desde=0.,fps=60):
    """-> T, G (n,huesos,3,3), Hips (n,3) en metros respecto a su lugar de reposo x,z y altura absoluta, D (cuánto avanza el titán), info"""
    c,Dz,dur=claves(s,modo,var); n=int(round(dur*(1-desde)*fps))+1; u=np.linspace(desde,1,n); uk=np.interp(u,[0,.57,1],[0,.68,1]) if not(var=='B' and s.t.g in('peq','med')) else np.interp(u,[0,.56,1],[0,.62,1]); uk=gaussian_filter1d(uk,3.,mode='nearest'); uk[0]=u[0] if desde else 0.; uk[-1]=1.   # el empujón final con más tiempo
    C={k:ev(c,k,uk) for k in c}; sc={k:C[k][:,0] for k in C if C[k].shape[1]==1}
    z0=C['Jz'][0,0]*0; Gs=[];Js=[];info=[]; H=s.H
    def k_(i,y,pin=None):
        f=lambda ch:sc[ch][i]; J=np.array([f('Jx'),y,f('Jz')]); d=dict(J=J,**{q:f(q) for q in('pp','tp','rp','rt','yp','yt','cp','cy')}); d['pc']=[f('pc0'),f('pc1')]; d['py']=[f('py0'),f('py1')]; d['pr']=[C['pr0'][i],C['pr1'][i]]; d['pw']=[1.,1.]
        pie=[]
        for q in(0,1):
            p=C['pi%d'%q][i].copy(); base=s.altopie(q,ry(d['py'][q])@rx(d['pc'][q])); ref=s.ha if abs(d['pc'][q])<40 else p[1]; p[1]=max(p[1],base) if abs(d['pc'][q])>25 else base+(p[1]-s.ha if p[1]>s.ha else 0); pie.append(p)
        d['pie']=pie; m=[]
        for q in(0,1):
            a=C['ma%d'%q][i].copy(); fh=n1(s.df[q]); a[1]=.035*H; m.append(a)
        d['mano']=m; d['mw']=[f('mw0'),f('mw1')]; d['mk']=[f('mk0'),f('mk1')]; d['md']=[C['md0'][i],C['md1'][i]]; d['cd']=[C['cd0'][i],C['cd1'][i]]; d['bf']=[f('bf0'),f('bf1')]; d['ba']=[f('ba0'),f('ba1')]; d['bc']=[f('bc0'),f('bc1')]; return d
    # altura de la cadera: tirada en el piso | hincado (muslo sobre la rodilla) | fracción de la altura de pie
    yk=s.kr+s.Lt*.985; yy=np.zeros(n)
    yv=np.array([(k[0],) for k in c['yy']])
    c2={'y':[(k[0],np.array([yk*(1+(-k[1][0]-1)) if k[1][0]<0 else k[1][0]*s.Jr[1]])) for k in c['yy']]}; yy=ev(c2,'y',uk)[:,0]; ys=[]
    for i in range(n):
        y=yy[i]; f=sc['piso'][i]
        for _ in range(3 if f>0 else 1):
            d=k_(i,y); G,O,rod,fi=s.arma(d); P=s.malla(G,O); bajo=np.percentile(P[s.tronco|s.muslo,1],.7)
            if f>0: y=y-bajo*f if f>.999 else y-bajo*f
        ys.append(y+max(0,-np.percentile(s.malla(*s.arma(k_(i,y))[:2])[s.tronco|s.muslo|s.espi,1],1.)-.012*H)*(1 if f<=0 else 0))
    ys=np.array(ys); ys=gaussian_filter1d(ys,1.6)
    tp0=sc['tp'].copy()
    # las manos apoyadas deben alcanzar: si no llegan, el pecho se agacha
    for i in range(n):
        for _ in range(8):
            d=k_(i,ys[i]); G,O,rod,fi=s.arma(d); falta=max([(np.linalg.norm(d['mano'][q]-O[s.arm[q][0]])-s.La*.985)*(d['mw'][q]>.6) for q in(0,1)])
            if falta<=.004 or sc['piso'][i]>.5 and modo!='p': break
            tope=96 if modo=='p' else max(tp0[i],56)
            if sc['tp'][i]>=tope: break      # brazos cortos: no clava la cabeza, la mano se queda cerca
            sc['tp'][i]=min(sc['tp'][i]+4,tope)
    sc['tp'][:]=gaussian_filter1d(sc['tp'],2.)
    for i in range(n):
        d=k_(i,ys[i]); G,O,rod,fi=s.arma(d); Gs.append(G); Js.append(O[0]); info.append((fi,rod,[O[l[2]] for l in s.leg],[O[a[2]] for a in s.arm]))
    Gs=np.array(Gs); t=s.t; L=np.array([Gs[:,b] if p<0 else np.einsum('nji,njk->nik',Gs[:,p],Gs[:,b]) for b,p in enumerate(t.pa)])
    for b in range(len(t.n)):
        q=R.from_matrix(L[b]).as_quat()
        for i in range(1,len(q)):
            if q[i]@q[i-1]<0: q[i]=-q[i]
        q=gaussian_filter1d(q,2.2 if b in[x for l in s.leg for x in l] else 1.6,axis=0,mode='nearest'); L[b]=R.from_quat(q/np.linalg.norm(q,axis=1)[:,None]).as_matrix()
    for b,p in enumerate(t.pa): Gs[:,b]=L[b] if p<0 else np.einsum('nij,njk->nik',Gs[:,p],L[b])
    Js=np.array(Js); Js[:,0]-=s.R0[0][0]*0; return u*dur-desde*dur,np.array(Gs),Js,Dz,info
def dibuja(ids,modo,var,f,ncol=16):
    import matplotlib; matplotlib.use('Agg'); import matplotlib.pyplot as plt
    fig,ax=plt.subplots(len(ids),ncol,figsize=(32,2.3*len(ids)),squeeze=False)
    for r,i in enumerate(ids):
        t=T(i); s=Lev(t); TT,G,J,Dz,info=hornea(s,modo,var); col=np.zeros(len(s.Bm))
        for kk,v in dict(pI=1,pD=2,bI=3,bD=4,cab=5).items(): col[t.sel[kk][::3]]=v
        for k,a in enumerate(ax[r]):
            q=int(k*(len(TT)-1)/(ncol-1)); O=[None]*len(t.n)
            for b,p in enumerate(t.pa): O[b]=J[q] if p<0 else O[p]+G[q][p]@t.ro[b]*t.esc
            P=s.malla(G[q],np.array(O)); h=P[:,2]*np.cos(.45)-P[:,0]*np.sin(.45); pr=P[:,0]*np.cos(.45)+P[:,2]*np.sin(.45); y=P[:,1]*.93-pr*.3; o=np.argsort(pr); a.scatter(h[o],y[o],s=3,c=col[o],cmap='Set1',vmin=0,vmax=8); a.set_xlim(-2,2); a.set_ylim(-.9,2.9); a.set_aspect('equal'); a.set_xticks([]); a.set_yticks([]); a.set_title('%.2f r%.0f/%.0f'%(TT[q],*info[q][0]),fontsize=7,pad=1)
        print(i,'dur %.2f avanza %.2f'%(TT[-1],Dz))
    plt.tight_layout(pad=.2); plt.savefig(f,dpi=56); plt.close()
if __name__=='__main__':
    import sys; dibuja(sys.argv[1].split(','),sys.argv[2],sys.argv[3],sys.argv[4])
