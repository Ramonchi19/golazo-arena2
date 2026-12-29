# v348: caídas por partes. Cada titán con su propia malla: el piso toca pecho, cadera, rodillas y manos de verdad.
# uso: python3 caida.py [ids...]  -> out/<id>.json (clips: caida, levanta, embiste) a 60 cuadros por segundo
import sys,json,os,numpy as np
from scipy.interpolate import PchipInterpolator
from scipy.spatial.transform import Rotation as R
from esq import *
from levanta import eje_rodilla,eje
FPS=60; D=np.pi/180
def rx(a): c,s=np.cos(a),np.sin(a); return np.array([[1,0,0],[0,c,-s],[0,s,c]])
def ry(a): c,s=np.cos(a),np.sin(a); return np.array([[c,0,s],[0,1,0],[-s,0,c]])
def rz(a): c,s=np.cos(a),np.sin(a); return np.array([[c,-s,0],[s,c,0],[0,0,1]])
ROD={'peq':88,'med':84,'atl':78,'gra':72}
def suavecap(x,m,lo=6.):   # tope suave arriba y nunca al revés
    x=lo+np.logaddexp(0,(x-lo)/4)*4; return m-np.logaddexp(0,(m-x)/6)*6
def arco(a,b):
    a=a/np.linalg.norm(a); b=b/np.linalg.norm(b); v=np.cross(a,b); n=np.linalg.norm(v); c=a@b
    if n<1e-8: return np.eye(3) if c>0 else rx(np.pi)
    return R.from_rotvec(v/n*np.arctan2(n,c)).as_matrix()
# canales: tor pitch del torso (0 de pie, 90 boca abajo) | rol giro sobre el eje largo | cur curva de la espalda | cab cabeza (+ mira arriba) | cay cabeza de lado
# mI/mD muslo (0 abajo, + al frente, - atrás) | eI/eD espinilla | ab apertura | pie punta estirada | alt cadera extra sobre el piso
# brazos: aI/aD dirección del brazo y fI/fD antebrazo en ejes del pecho (afuera, hacia la cabeza, al frente)
ORD=['tor','rol','cur','cab','cay','mI','mD','eI','eD','ab','pie','alt']
BR=['aI','aD','fI','fD']
def clave(t,**k): return (t,k)
def curva(K,dur,lag):
    T=np.arange(0,int(round(dur*FPS))+1)/FPS; S=T.size*4; ts=np.linspace(0,dur,S); dt=ts[1]
    out={}
    for c in ORD+BR:
        kt=[k[0] for k in K if c in k[1]]; kv=np.array([k[1][c] for k in K if c in k[1]],float)
        if len(kt)==1: v=np.repeat(kv[:1],S,0)
        else: v=PchipInterpolator(kt,kv,axis=0)(np.clip(ts,kt[0],kt[-1]))
        w=lag.get(c)
        if w:   # resorte: la parte llega tarde y se pasa tantito
            om,z=w; x=v[0].copy(); vel=np.zeros_like(x); r=[]
            for q in v:
                vel=vel+(om*om*(q-x)-2*z*om*vel)*dt; x=x+vel*dt; r.append(x.copy())
            v=np.array(r)
        out[c]=v[np.clip(np.round(T/dt).astype(int),0,S-1)]
    return T,out
class Pose:
    def __init__(s,t):
        s.t=t; O=t.O0; ix=t.ix; s.ix=ix; g=lambda a,b:O[ix[b]]-O[ix[a]]
        s.hu=[]; s.er=eje_rodilla(t)
        for L in ('Left','Right'):
            s.hu.append(dict(m=ix[L+'UpLeg'],e=ix[L+'Leg'],p=ix[L+'Foot'],a=ix[L+'Arm'],f=ix[L+'ForeArm'],h=ix[L+'Hand'],
              dm=g(L+'UpLeg',L+'Leg'),de=g(L+'Leg',L+'Foot'),da=g(L+'Arm',L+'ForeArm'),df=g(L+'ForeArm',L+'Hand'),s=1 if L=='Left' else -1))
        s.sp=[ix['Spine'],ix['Spine01'],ix['Spine02']]; s.nk=ix['neck'] if 'neck' in ix else ix['Neck']; s.hd=ix['Head']
        s.dn=np.array([0,-1.,0])
        s.Am=[arco(h['dm'],s.dn) for h in s.hu]; s.Ae=[arco(h['de'],s.dn) for h in s.hu]
        s.mul=np.linalg.norm(s.hu[0]['dm'])*t.esc
    def arma(s,c,i,tor,sube=(0,0),subepie=(0,0)):
        """Rotaciones globales por hueso -> G,O con la cadera en el origen"""
        t=s.t; GG={}
        th=tor*D; rol=c['rol'][i]*D; cu=c['cur'][i]*D
        base=lambda a:rx(a)@ry(rol)
        GG[0]=base(th-cu*.6)@t.G0[0]
        for k,b in enumerate(s.sp): GG[b]=base(th-cu*.6+cu*(k+1)/3*1.2)@t.G0[b]
        ch=base(th+cu*.6); ca=c['cab'][i]*D; cy=c['cay'][i]*D
        GG[s.nk]=ch@rx(-ca*.4)@ry(cy*.35)@t.G0[s.nk]; GG[s.hd]=ch@rx(-ca)@ry(cy)@t.G0[s.hd]
        for j,(h,l) in enumerate(zip(s.hu,'ID')):
            ab=c['ab'][i]*D*h['s']
            fl=suavecap(c['m'+l][i]-c['e'+l][i]-subepie[j],ROD[t.g])*D      # v352: la rodilla es bisagra: solo dobla en su eje y con tope
            Xm=rz(ab)@rx(-c['m'+l][i]*D)@s.Am[j]; Xe=Xm@eje(s.er[j],fl/D)
            GG[h['m']]=Xm@t.G0[h['m']]; GG[h['e']]=Xe@t.G0[h['e']]
            GG[h['p']]=Xe@rx(c['pie'][i]*D)@t.G0[h['p']]
            for k,b,d0 in (('a',h['a'],h['da']),('f',h['f'],h['df'])):
                v=c[k+l][i]*np.array([h['s'],1,1]); v=v/np.linalg.norm(v); v=ch@v; v=v+np.array([0,sube[j]*(1 if k=='a' else 1.15),0]); 
                GG[b]=arco(ch@d0,v)@ch@t.G0[b]
        G=[None]*len(t.n); O=[None]*len(t.n)
        for b,p in enumerate(t.pa):
            if p<0: G[b]=GG[0]; O[b]=np.zeros(3); continue
            O[b]=O[p]+G[p]@t.ro[b]; G[b]=GG[b] if b in GG else G[p]@t.Rl[b]
        return np.array(G),np.array(O)
    def baja(s,G,O,*sel):
        """punto más bajo (m) de esas partes con la cadera en 0"""
        t=s.t; m=np.zeros(len(t.B),bool)
        for x in sel: m|=t.sel[x]
        y=np.einsum('nj,nj->n',G[t.B[m],1],t.P[m])+O[t.B[m],1]
        return np.partition(y,3)[3]*t.esc     # ignora un par de vértices sueltos
def hornea(t,K,dur,lag,suelo,h0=None,vuelo=None,ancla=True):
    """suelo(T)->0..1 cuánto manda el piso. vuelo: tiempo de aterrizaje"""
    s=Pose(t); T,c=curva(K,dur,lag); n=T.size; Rl=[];H=[];Z=[]; pie0=t.hr[1]*t.esc
    ds=np.zeros(2); dp=np.zeros(2); torp=None
    for i in range(n):
        tor=c['tor'][i]; k=suelo(T[i])
        G,O=s.arma(c,i,tor,ds,dp)
        piso=-s.baja(G,O,'pel','pI','pD')            # cadera necesaria para que nada de abajo se hunda
        alt=c['alt'][i]*s.mul
        if vuelo and T[i]<vuelo:
            u=T[i]/vuelo; hy=(1-u)*pie0+u*H_at + .34*pie0*4*u*(1-u)*(1-.3*u)
        else: hy=piso+alt
        if vuelo and T[i]>=vuelo or k>.5 and not vuelo:
            # el pecho/cabeza baja (o sube) hasta tocar: se acomoda la inclinación del torso
            if k>.99:
                lo,hi=tor-45,tor+60
                f=lambda a:(lambda g:hy+s.baja(g[0],g[1],'pecho'))(s.arma(c,i,a,ds,dp))
                if f(tor)<0 or c['tor'][i]>80:
                    xs=np.linspace(lo,hi,22); ys=np.array([f(x) for x in xs]); ok=np.where((ys[:-1]>=0)&(ys[1:]<0))[0]
                    if len(ok):
                        a,b=xs[ok[0]],xs[ok[0]+1]
                        for _ in range(12):
                            m=(a+b)/2
                            if f(m)>=0: a=m
                            else: b=m
                        tor=a
                torp=tor if torp is None else torp+(tor-torp)*.55
                tor=torp
        G,O=s.arma(c,i,tor,ds,dp); 
        hy=max(hy,-s.baja(G,O,'tor','cab','pI','pD')) if not(vuelo and T[i]<vuelo*.6) else hy
        # manos que se meten al piso: suben lo justo
        nds=np.zeros(2)
        for j,l in enumerate(('bI','bD')):
            f=lambda k_:hy+s.baja(*s.arma(c,i,tor,(k_ if j==0 else 0,k_ if j==1 else 0),dp),l)
            if f(0)<0:
                a,b=0.,2.5
                for _ in range(9):
                    m=(a+b)/2
                    if f(m)<0: a=m
                    else: b=m
                nds[j]=b
        ds=ds+(nds-ds)*(.6 if i else 1); G,O=s.arma(c,i,tor,ds,dp)
        ct=O[s.sp[2]]*t.esc
        H.append(hy); Z.append(ct[2]); Rl.append(G); c['tor'][i]=tor
    return T,np.array(Rl),np.array(H),np.array(Z),c
def locales(t,G):
    q=[]
    for i,p in enumerate(t.pa):
        L=G[:,i] if p<0 else np.einsum('nji,njk->nik',G[:,p],G[:,i])
        x=R.from_matrix(L).as_quat(); 
        for k in range(1,len(x)):
            if x[k]@x[k-1]<0: x[k]=-x[k]
        q.append(x)
    return np.array(q)   # hueso, cuadro, xyzw
def suave(a,b,x): u=np.clip((x-a)/(b-a),0,1); return u*u*(3-2*u)
A=lambda *v:np.array(v,float)
TV=.24   # aterrizaje
def claves_caida(p):
    """p: 0 ligero .. 1 pesado"""
    L=p<.5
    if L: return 1.25,[
      clave(0,tor=12,rol=0,cur=-18,cab=25,cay=0,mI=22,mD=-28,eI=-5,eD=-62,ab=5,pie=10,alt=0,aI=A(.7,-.6,-.4),aD=A(.7,-.6,-.4),fI=A(.5,-.4,.6),fD=A(.5,-.4,.6)),
      clave(.06,tor=30,cur=-34,cab=38,rol=6,mI=-12,mD=-45,eI=-55,eD=-95,aI=A(.7,.1,-.8),aD=A(.8,.3,-.6),fI=A(.6,.3,-.6),fD=A(.5,.6,-.5)),
      clave(.15,tor=72,cur=-22,cab=30,rol=12,mI=-62,mD=-84,eI=-120,eD=-150,ab=9,pie=35,aI=A(.8,.7,0),aD=A(.7,.8,.1),fI=A(.4,.9,.2),fD=A(.3,1,.2)),
      clave(TV,tor=102,cur=-12,cab=10,cay=12,rol=9,mI=-92,mD=-116,eI=-166,eD=-196,ab=11,pie=45,alt=.55,aI=A(.6,.9,.1),aD=A(.7,.7,.1),fI=A(.3,1,.1),fD=A(.5,.9,.1)),
      clave(.33,cur=8,cab=-4,cay=40,rol=4,mI=-62,mD=-92,eI=-140,eD=-184,alt=.62),
      clave(.47,cur=26,cab=0,cay=55,rol=-3,mI=20,mD=0,eI=-66,eD=-92,ab=13,pie=50,alt=0,aI=A(.8,.65,.1),aD=A(.95,.3,.1),fI=A(.4,.9,.1),fD=A(.6,.8,.1)),
      clave(.62,cur=32,mI=34,mD=20,eI=-56,eD=-70,cay=58),
      clave(.76,cur=30,mI=30,mD=17,eI=-60,eD=-74,rol=-4,ab=14),
      clave(.90,cur=8,mI=-44,mD=-60,eI=-110,eD=-138,rol=-2,ab=17,cay=60),
      clave(1.0,cur=0,mI=-84,mD=-88,eI=-102,eD=-122,ab=19,pie=62,rol=0),
      clave(1.1,mI=-88,mD=-89,eI=-89,eD=-92,ab=20,pie=66,aI=A(.85,.55,.05),aD=A(1,.1,.05),fI=A(.4,.9,.05),fD=A(.5,.85,.05)),
      clave(1.25,tor=92,cur=-2,cay=62,mI=-88,mD=-88,eI=-89,eD=-89)]
    return 1.25,[   # pesado: vuela estirado, mete hombro y brazo, se desploma más plano
      clave(0,tor=14,rol=0,cur=-12,cab=18,cay=0,mI=18,mD=-24,eI=-8,eD=-50,ab=6,pie=10,alt=0,aI=A(.8,-.6,-.2),aD=A(.8,-.6,-.2),fI=A(.5,-.5,.6),fD=A(.5,-.5,.6)),
      clave(.07,tor=34,cur=-26,cab=30,rol=14,mI=-14,mD=-38,eI=-42,eD=-78,aI=A(.8,.3,-.6),aD=A(.8,.2,-.5),fI=A(.6,.6,-.5),fD=A(.5,.6,-.5)),
      clave(.16,tor=70,cur=-14,cab=22,rol=26,mI=-58,mD=-74,eI=-86,eD=-122,ab=12,pie=35,aI=A(.6,.9,.1),aD=A(.9,.5,-.4),fI=A(.3,1,.2),fD=A(.6,.8,-.3)),
      clave(TV,tor=94,cur=-6,cab=8,cay=15,rol=24,mI=-76,mD=-96,eI=-104,eD=-146,ab=15,pie=45,alt=.22,aI=A(.5,1,.1),aD=A(.9,.6,-.5),fI=A(.3,1,.1),fD=A(.5,.9,-.4)),
      clave(.36,cur=5,cay=34,rol=14,mI=-66,mD=-78,eI=-112,eD=-150,alt=.12),
      clave(.50,cur=9,cay=46,rol=5,mI=-62,mD=-70,eI=-106,eD=-138,alt=.03,ab=17,aI=A(.6,.95,.1),aD=A(.95,.55,-.1),fI=A(.3,1,.1),fD=A(.5,.9,0)),
      clave(.62,cur=6,rol=1,mI=-74,mD=-78,eI=-100,eD=-128,alt=0),
      clave(.76,cur=1,rol=-2,mI=-88,mD=-87,eI=-91,eD=-108,ab=19,pie=62),
      clave(.88,rol=0,eI=-95,eD=-91,cay=54),
      clave(1.0,eI=-89,eD=-94,ab=20,pie=66,aI=A(.75,.8,.05),aD=A(1,.25,.05),fI=A(.3,1,.05),fD=A(.5,.85,.05)),
      clave(1.25,tor=92,cur=-2,cay=56,mI=-88,mD=-88,eI=-89,eD=-89)]
def lag(p): 
    w=lambda a,b:(a*(1-.25*p),b)
    d={k:w(46,.72) for k in ('eI','eD')}; d.update({k:w(38,.62) for k in BR}); d.update({k:w(52,.8) for k in ('mI','mD')}); d['cab']=w(40,.55); d['cay']=w(30,.8); d['pie']=w(40,.7); d['rol']=w(46,.7)
    return d
def claves_levanta(p):
    e=1+.18*p
    f=[ (0,dict(tor=92,rol=0,cur=-2,cab=0,cay=60 if p<.5 else 55,mI=-88,mD=-88,eI=-89,eD=-89,ab=20,pie=66,alt=0,
          aI=A(.85,.55,.05) if p<.5 else A(.75,.8,.05),aD=A(1,.1,.05) if p<.5 else A(1,.25,.05),fI=A(.4,.9,.05),fD=A(.5,.85,.05))),
      (.14,dict(tor=90,cab=8,cay=20,aI=A(.75,.05,.35),aD=A(.75,.0,.35),fI=A(.1,.3,1),fD=A(.1,.3,1))),   # mete las manos
      (.32,dict(tor=68,cur=-16,cab=2,cay=0,mI=-62,mD=-50,eI=-88,eD=-90,ab=11,pie=50,aI=A(.45,-.15,1),aD=A(.45,-.15,1),fI=A(.1,-.2,1),fD=A(.1,-.2,1))),
      (.52,dict(tor=62,cur=14,cab=4,mI=-10,mD=2,eI=-84,eD=-84,ab=9,pie=34,aI=A(.3,-.3,1),aD=A(.35,-.3,1),fI=A(.1,-.3,1),fD=A(.1,-.3,1))),   # rodillas
      (.70,dict(tor=38,cur=14,cab=8,mI=-4,mD=60,eI=-76,eD=-8,ab=8,pie=20,aI=A(.35,-.7,.8),aD=A(.35,-.6,.8),fI=A(.1,-.7,.8),fD=A(-.1,-.7,.8))),
      (.90,dict(tor=30,cur=8,cab=10,mI=16,mD=42,eI=-42,eD=-18,ab=8,pie=0,aI=A(.6,-.9,.2),aD=A(.6,-.9,.3),fI=A(.2,-.8,.6),fD=A(.2,-.8,.6))),
      (1.10,dict(tor=8,cur=0,cab=0,mI=6,mD=10,eI=-10,eD=-10,ab=7,aI=A(.6,-1,0),aD=A(.6,-1,0),fI=A(.3,-1,.4),fD=A(.3,-1,.4)))]
    return 1.10*e,[(t*e,d) for t,d in f]
def claves_embiste(p):
    # el que pega: se lanza de hombro, atraviesa el golpe y frena con la pierna de adelante
    return .80,[
      clave(0,tor=26,rol=0,cur=8,cab=8,cay=0,mI=48,mD=-34,eI=-28,eD=-86,ab=6,pie=8,alt=0,aI=A(.6,-.8,.1),aD=A(.6,-.8,.1),fI=A(.2,-.2,1),fD=A(.2,-.2,1)),
      clave(.07,tor=52,rol=34,cur=12,cab=26,cay=-16,mI=52,mD=-66,eI=-18,eD=-96,aI=A(.45,-.7,.6),aD=A(.8,-.3,-.7),fI=A(-.6,-.1,.9),fD=A(.4,-.6,-.5)),
      clave(.20,tor=62,rol=44,cur=14,cab=32,cay=-22,mI=38,mD=-78,eI=-34,eD=-88,aI=A(.45,-.6,.7),fI=A(-.7,.1,.8)),
      clave(.34,tor=56,rol=26,cur=16,cab=22,cay=-10,mI=-6,mD=26,eI=-62,eD=-44,aI=A(.7,-.4,.4),aD=A(.7,-.6,.3),fI=A(.1,-.3,1),fD=A(.2,-.3,1)),
      clave(.48,tor=40,rol=6,cur=12,cab=14,cay=0,mI=-24,mD=54,eI=-74,eD=8,aI=A(.8,-.4,-.4),aD=A(.8,-.5,.3)),
      clave(.62,tor=20,rol=0,cur=6,cab=6,mI=0,mD=34,eI=-34,eD=-20,aI=A(.7,-.8,0),aD=A(.7,-.8,0),fI=A(.3,-.8,.6),fD=A(.3,-.8,.6)),
      clave(.80,tor=8,cur=0,cab=0,mI=6,mD=12,eI=-10,eD=-10)]
def piso_en_cero(t,Rl,H):   # nada bajo el piso (solo sube)
    return H
H_at=1.0
def haz(id):
    global H_at
    t=T(id); p={'peq':0.,'med':.25,'atl':.75,'gra':1.}[t.g]; S=Pose(t); r={}
    dur,K=claves_caida(p)
    # altura de la cadera al aterrizar
    _,c=curva(K,dur,lag(p)); i=int(round(TV*FPS)); G,O=S.arma(c,i,c['tor'][i]); H_at=-S.baja(G,O,'pel','pI','pD')+c['alt'][i]*S.mul
    T1,G1,H1,Z1,_=hornea(t,K,dur,lag(p),lambda x:1.,vuelo=TV)
    z=np.where(T1<TV,0,np.interp(TV,T1,Z1)-Z1); z=z*suave(TV,TV+.05,T1)      # el pecho queda clavado donde raspa
    r['caida']=(T1,G1,H1,z)
    dl,K2=claves_levanta(p); K2[0][1]['tor']=92
    T2,G2,H2,Z2,_=hornea(t,K2,dl,{},lambda x:1. if x<.16 else 0.)
    r['levanta']=(T2,G2,H2,z[-1]*(1-suave(.3,.75*dl/.98,T2)))
    d3,K3=claves_embiste(p); T3,G3,H3,Z3,_=hornea(t,K3,d3,{k:(60,.8) for k in BR},lambda x:0.)
    r['embiste']=(T3,G3,H3,T3*0)
    out={}
    for n,(TT,G,H,z) in r.items():
        q=locales(t,G); hc=(H-t.y0)/t.esc
        mv=[b for b in range(len(t.n)) if np.abs(q[b]-R.from_matrix(t.Rl[b]).as_quat()).max()>1e-4 and np.abs(q[b]+R.from_matrix(t.Rl[b]).as_quat()).max()>1e-4 or b<14]
        out[n]=dict(n=len(TT),h=[round(x,5) for x in hc],z=[round(x/t.esc,5) for x in z],q={t.n[b]:np.round(q[b],4).tolist() for b in mv})
    os.makedirs('out',exist_ok=True); json.dump(out,open(f'out/{id}.json','w')); return t,r
def dibuja(id,cl,cuadros,f):
    import matplotlib; matplotlib.use('Agg'); import matplotlib.pyplot as plt
    t,r=haz(id); TT,G,H,z=r[cl]; nx=8; ny=int(np.ceil(cuadros/nx)); fig,ax=plt.subplots(ny,nx,figsize=(26,ny*2.5))
    for k,a in enumerate(ax.flat):
        i=min(int(k*(len(TT)-1)/(cuadros-1)),len(TT)-1); O=[None]*len(t.n)
        for b,pa in enumerate(t.pa): O[b]=np.array([0,H[i]-t.y0,z[i]])/t.esc if pa<0 else O[pa]+G[i][pa]@t.ro[b]
        P=t.pts(G[i],np.array(O)); col=np.zeros(len(P)); 
        for kk,v in dict(pI=1,pD=2,bI=3,bD=4,cab=5).items(): col[t.sel[kk]]=v
        o=np.argsort(-P[:,0]); a.scatter(P[o,2],P[o,1],s=2,c=col[o],cmap='Set1',vmin=0,vmax=8); a.set_xlim(-2.4,2.4); a.set_ylim(-.3,3); a.set_aspect('equal'); a.axhline(0,lw=.6); a.set_title(f'{TT[i]:.2f}',fontsize=8); a.set_xticks([]); a.set_yticks([])
    plt.tight_layout(); plt.savefig(f,dpi=58); print(id,cl,'min y',)
if __name__=='__main__':
    if sys.argv[1]=='ver': dibuja(sys.argv[2],sys.argv[3],int(sys.argv[4]),sys.argv[5])
    else:
        ids=sys.argv[1:] if sys.argv[1]!='todos' else sorted(x[:-5] for x in os.listdir('in'))
        for i in ids: haz(i); print(i,flush=True)
