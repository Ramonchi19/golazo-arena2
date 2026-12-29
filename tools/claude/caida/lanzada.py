# v384: lance del portero con física (MuJoCo). El salto va dirigido; desde el contacto manda la física, con el balón de verdad entre las manos.
# Ejes: +x a donde se lanza (su izquierda), +z hacia la cancha. python3 lanzada.py ver|hornea ids
import sys,json,os,re,numpy as np,mujoco
src=open('fisica.py').read().split("if __name__=='__main__':")[0]
src=src.replace("hijo('Hips'); x.append('</worldbody>')","hijo('Hips'); x.append('<body name=\"bola\" pos=\"20 1 0\"><freejoint/><geom name=\"gbola\" type=\"sphere\" size=\".34\" mass=\"%f\" contype=\"1\" conaffinity=\"1\" friction=\"0.7 0.02 0.001\"/></body></worldbody>'%(.03*s.M))")
src=src.replace("+'</contact></mujoco>')","+''.join('<exclude body1=\"bola\" body2=\"%s\"/>'%q for q in('LeftHand','RightHand','LeftForeArm','RightForeArm','LeftArm','RightArm','Head','neck'))+'</contact><equality><connect name=\"eI\" body1=\"bola\" body2=\"LeftHand\" anchor=\"0 0 0\" active=\"false\" solref=\"0.015 1\"/><connect name=\"eD\" body1=\"bola\" body2=\"RightHand\" anchor=\"0 0 0\" active=\"false\" solref=\"0.015 1\"/></equality></mujoco>')")
src=src.replace("(-42,95) if L>0 else (-95,42)","(-42,160) if L>0 else (-160,42)"); exec(compile(src,'fisica_bola','exec'))
from levanta import Lev,hornea as hlev,suave
import caida as C, levanta as _LV
# v387: al pararse no queda derecho: termina en su postura (rodillas dobladas, pies abiertos, pecho al frente)
_cl0=_LV.claves
def _cl(s,modo,var):
    c,D_,dur=_cl0(s,modo,var); g=lambda t,a=.76,b=.96: float(_LV.suave(a,b,t)); al=s.Lt+s.Ls
    def m(ch,f): c[ch]=[(t,np.atleast_1d(np.array(f(t,np.array(v,float)),float))) for t,v in c[ch]]
    m('yy',lambda t,v: v-(.215*g(t,.66,.86) if v[0]>0 and t>.6 else 0)); m('tp',lambda t,v:v+40*g(t)); m('pp',lambda t,v:v+23*g(t)); m('cp',lambda t,v:v-32*g(t)); m('Jz',lambda t,v:v-.09*al*g(t))
    for q in(0,1): m('pi%d'%q,lambda t,v:v*np.array([1+1.0*g(t,.48,.66),1,1])); m('py%d'%q,lambda t,v,q=q:v+s.sg[q]*10*g(t,.48,.7)); m('pr%d'%q,lambda t,v,q=q:v+np.array([s.sg[q]*.35*g(t,.5,.8),0,0])); m('ba%d'%q,lambda t,v:v+1.0*g(t)); m('bf%d'%q,lambda t,v:v+.45*g(t)); m('bc%d'%q,lambda t,v:v+26*g(t))
    return c,D_,dur
_LV.claves=_cl
from scipy.spatial.transform import Slerp
from scipy.ndimage import gaussian_filter1d,maximum_filter1d
FPS=60
CARGA=dict(esp=(22,0,-14),cab=(-20,20,0),cI=(-62,16,0),rI=70,cD=(-30,14,0),rD=62,hI=(-10,20,0),kI=40,hD=(-14,-20,0),kD=45)
ESTIRA=dict(esp=(-36,-22,26),cab=(-6,10,10),cI=(-62,4,0),rI=88,cD=(13,24,0),rD=30,tI=30,tD=34,hI=(136,30,0),kI=10,hD=(140,30,0),kD=10)
ABRAZA=dict(esp=(24,0,0),cab=(22,8,0),cI=(-44,10,0),rI=66,cD=(-16,10,0),rD=44,tI=20,tD=24,hI=(6,78,0),kI=96,hD=(6,84,0),kD=92)
SUELTO=dict(esp=(8,10,0),cab=(4,20,0),cI=(-30,8,0),rI=50,cD=(0,8,0),rD=22,tI=36,tD=40,hI=(66,46,0),kI=36,hD=(40,60,0),kD=44)
# v385: a una mano: la mano del lado del lance recibe el golpe, se va para atrás con todo y brazo, el torso gira y la otra mano llega a asegurar
ESTIRA1=dict(esp=(-32,-26,24),cab=(-6,10,8),cI=(-60,6,0),rI=88,cD=(13,22,0),rD=30,tI=30,tD=34,hI=(128,48,0),kI=10,hD=(34,30,0),kD=48)
GOLPEADO=dict(esp=(-20,16,-6),cab=(-16,-30,0),cI=(10,10,0),rI=58,cD=(-52,16,0),rD=62,tI=30,tD=34,hI=(112,-40,0),kI=14,hD=(52,92,0),kD=22)
JUNTA=dict(esp=(2,0,0),cab=(4,0,0),cI=(-30,10,0),rI=70,cD=(-34,12,0),rD=66,tI=30,tD=34,hI=(132,50,0),kI=38,hD=(136,54,0),kD=36)
ALT={'raso':dict(TC=.24,l=90,hy=.52,y=.42),'medio':dict(TC=.27,l=68,hy=.88,y=1.35),'alto':dict(TC=.31,l=40,hy=1.42,y=2.6)}
LATIGO=dict(esp=(10,20,-30),cab=(14,-8,-10),cI=(8,16,0),rI=30,cD=(-46,18,0),rD=80,tI=34,tD=34,hI=(122,46,0),kI=30,hD=(126,50,0),kD=30)   # v387: después del golpe el cuerpo se dobla al revés, primero cabeza y hombros, luego las piernas
def params(M,alt,atrapa,rs):
    r=lambda a,b:rs.uniform(a,b); A=ALT[alt]; TC=A['TC']; F=ABRAZA if atrapa else SUELTO
    caer={'raso':.10,'medio':.22,'alto':.36}[alt]
    if atrapa=='una':
        caer={'raso':.24,'medio':.34,'alto':.46}[alt]; TJ=TC+.21
        K=[(0,CARGA,1.4),(.02,CARGA,1.4),(TC*.45,ESTIRA1,3.2),(TC*.8,ESTIRA1,3.),(TC,ESTIRA1,1.8),(TC+.03,GOLPEADO,.9),(TC+.13,GOLPEADO,1.5),(TJ,JUNTA,1.8),(TC+caer,F,.8),(TC+caer+.14,F,.35*r(.7,1.3)),(TC+caer+.3,F,.12*r(.7,1.3)),(TC+caer+.7,F,.07),(2.6,F,.07)]
        lf=r(88,98); sm=r(92,118); sp=r(52,80); yw=r(-4,12)
        def giros(t):
            u=np.clip(t/TC,0,1)**.85; v=np.clip((t-TC)/(caer+.06),0,1); v=v*v*(3-2*v); g=np.clip((t-TC)/.12,0,1); g=1-(1-g)**2; b=np.clip((t-TC-.16)/(caer),0,1); b=b*b*(3-2*b)
            return (8*(1-u),-10*u*(1-g)+(sm+(sp-sm)*b)*g,-yw*v,14+(A['l']-14)*u+(lf-A['l'])*v)
        return dict(claves=K,TC=TC,TJ=TJ,caer=caer,giros=giros,vx=r(4.2,5.0),hy=A['hy'],bv=r(44,54),atrapa=atrapa,sigue=TC+caer+.05,sube=r(2.0,3.0) if alt!='alto' else r(.6,1.4))
    K=[(0,CARGA,1.4),(.02,CARGA,1.4),(TC*.45,ESTIRA,3.2),(TC*.8,ESTIRA,3.),(TC+.02,ESTIRA,1.6),(TC+min(.09,caer*.6),LATIGO,1.2),(TC+max(.15,caer*.85),F,.9),(TC+max(.17,caer),F,.42*r(.7,1.3)),(TC+caer+.16,F,.12*r(.7,1.3)),(TC+caer+.6,F,.07),(2.4,F,.07)]
    lf=r(92,102); sp=r(30,75) if atrapa else r(25,65); yw=r(-6,16)
    def giros(t):
        u=np.clip(t/TC,0,1)**.85; v=np.clip((t-TC)/(caer+.08),0,1); v=v*v*(3-2*v)
        return (8*(1-u),6*u*(1-v)+sp*v,-yw*v,14+(A['l']-14)*u+(lf-A['l'])*v)
    return dict(claves=K,TC=TC,caer=caer,giros=giros,vx=r(4.6,5.4),hy=A['hy'],bv=r(26,40),atrapa=atrapa,sigue=TC+caer+.05)
def cae2(M,P,dur=1.35):
    m=M.m; d=mujoco.MjData(m); m.opt.timestep=.0005; K=[(a,M.pose(b),c) for a,b,c in P['claves']]; tk=[k[0] for k in K]; TC=P['TC']
    def Q(t):
        p,s,y,l=[x*D for x in P['giros'](t)]
        return (R.from_rotvec([0,y,0])*R.from_rotvec([0,0,-l])*R.from_rotvec([p,0,0])*R.from_rotvec([0,s,0])).as_matrix()
    bid={n:mujoco.mj_name2id(m,1,n) for n in('bola','LeftHand','RightHand')}; ba=m.jnt_qposadr[m.body_jntadr[bid['bola']]]; bd=m.jnt_dofadr[m.body_jntadr[bid['bola']]]
    d.qpos[M.qa]=K[0][1]; d.qpos[3:7]=(lambda q:[q[3],*q[:3]])(R.from_matrix(Q(0)).as_quat()); d.qpos[:3]=0; mujoco.mj_forward(m,d)
    cu=[g for g in M.cuerpo if mujoco.mj_id2name(m,5,g)!='gbola']
    lo=min(d.geom_xpos[g][1]-(m.geom_size[g][0] if m.geom_type[g] not in(4,6) else np.sqrt(((d.geom_xmat[g].reshape(3,3)[1]*m.geom_size[g])**2).sum()) if m.geom_type[g]==4 else np.abs(d.geom_xmat[g].reshape(3,3)[1])@m.geom_size[g]) for g in cu); d.qpos[1]=-lo+.01
    h0=d.qpos[1]; hy=P['hy']*M.H/2.6; d.qvel[0]=P['vx']; d.qvel[1]=(hy-h0)/TC+.5*GR*TC
    tr=M.bid[:4]; Ib=np.array([m.body_inertia[b].min() for b in tr]); wb=Ib/Ib.sum(); out=[]; bola=[]; lig=False; jun=False; pa={'Left':M.palma[0],'Right':M.palma[1]}
    for i in range(int(dur*FPS)+1):
        out.append((d.qpos[:3].copy(),np.array([d.xmat[b].reshape(3,3).copy() for b in M.bid]),d.qvel[:3].copy())); bola.append(d.xpos[bid['bola']].copy())
        while d.time<(i+1)/FPS-1e-6:
            t=d.time
            if t>=TC and not lig:
                lig=True; ps=[d.xpos[bid[s+'Hand']]+d.xmat[bid[s+'Hand']].reshape(3,3)@pa[s] for s in pa]; B=(ps[0]+ps[1])/2
                if P['atrapa']=='una':   # una sola mano detrás del balón: el golpe entra por ahí
                    B=ps[0]+np.array([.02,0,.42]); d.qpos[ba:ba+7]=[*B,1,0,0,0]; d.qvel[bd:bd+6]=[d.qvel[0],d.qvel[1],-P['bv'],0,0,0]; d.qvel[1]+=P['sube']
                    e=mujoco.mj_name2id(m,mujoco.mjtObj.mjOBJ_EQUALITY,'eI'); m.eq_data[e,:3]=ps[0]-B; m.eq_data[e,3:6]=pa['Left']; d.eq_active[e]=1; m.eq_active0[:]=0
                elif P['atrapa']:
                    d.qpos[ba:ba+7]=[*B,1,0,0,0]; d.qvel[bd:bd+6]=[d.qvel[0],d.qvel[1],-P['bv'],0,0,0]
                    for k,s in enumerate(pa):
                        e=mujoco.mj_name2id(m,mujoco.mjtObj.mjOBJ_EQUALITY,'eI' if s=='Left' else 'eD'); v=ps[k]-B; v=v/np.linalg.norm(v)*.40; m.eq_data[e,:3]=v; m.eq_data[e,3:6]=pa[s]; d.eq_active[e]=1
                else:
                    for s in pa: M_=.02*M.M*P['bv']; d.qvel[:]+=0
            if P['atrapa']=='una' and lig and not jun and t>=P['TJ']+.05:   # llega la otra mano
                jun=True; B=d.xpos[bid['bola']]; Rb=d.xmat[bid['bola']].reshape(3,3); p2=d.xpos[bid['RightHand']]+d.xmat[bid['RightHand']].reshape(3,3)@pa['Right']; v=p2-B; v=v/max(np.linalg.norm(v),1e-6)*.40
                e=mujoco.mj_name2id(m,mujoco.mjtObj.mjOBJ_EQUALITY,'eD'); m.eq_data[e,:3]=Rb.T@v; m.eq_data[e,3:6]=pa['Right']; d.eq_active[e]=1
            j=min(np.searchsorted(tk,t,side='right'),len(K)-1); a,b=K[max(j-1,0)],K[j]; u=0 if b[0]==a[0] else np.clip((t-a[0])/(b[0]-a[0]),0,1); u=u*u*(3-2*u)
            q=a[1]*(1-u)+b[1]*u; f=a[2]*(1-u)+b[2]*u; e=q-d.qpos[M.qa]; d.qfrc_applied[:]=0; d.qfrc_applied[M.dofs]=M.fz*f*(e*9.0-.055*7*d.qvel[M.dofs]*np.sqrt(max(f,.02))); d.xfrc_applied[:]=0
            if not P['atrapa'] and TC<=t<TC+.03:
                for s in pa: d.xfrc_applied[bid[s+'Hand'],2]-=.012*M.M*P['bv']/.03
            if t<P['sigue']+.12:
                k=1. if t<P['sigue'] else 1-(t-P['sigue'])/.12; g=60. if t<TC else (46. if P['atrapa']=='una' and t<P['TJ']+.05 else 14.)
                X=d.xmat[M.bid[3]].reshape(3,3); er=R.from_matrix(Q(t)@X.T).as_rotvec(); w=d.cvel[M.bid[3],:3]; T_=k*M.M*M.H**2*(er*g-w*g*.055)*.35
                for b_,x_ in zip(tr,wb): d.xfrc_applied[b_,3:]+=T_*x_
            if P['atrapa'] and t>(P['TJ']+.10 if P['atrapa']=='una' else TC+.05):   # los brazos lo jalan al pecho (fuerza interna: lo que jala el balón empuja al pecho)
                pe=M.bid[3]; X=d.xmat[pe].reshape(3,3); ph=d.xpos[pe]+X@M.hold; g=min((t-(P['TJ']+.10 if P['atrapa']=='una' else TC+.05))/.10,1.); F=g*.14*M.M*(300*(ph-d.xpos[bid['bola']])-26*(d.qvel[bd:bd+3]-d.cvel[pe,3:])); F*=min(1,60*M.M*.8/max(np.linalg.norm(F),1e-6)); d.xfrc_applied[bid['bola'],:3]+=F; d.xfrc_applied[pe,:3]-=F
            if t>TC+P['caer']*.7:   # el pasto lo frena
                for b_ in tr: d.xfrc_applied[b_,[0,2]]-=5.5*M.M/len(tr)*d.cvel[b_,3:][[0,2]]
            mujoco.mj_step(m,d)
            if not np.isfinite(d.qpos).all() or abs(d.qpos[1])>6 or d.time<t: return None
    return out,np.array(bola)
def prep(id):
    t=T(id); M=Mod(t); M.id=id; W=t.pts(t.G0,t.O0)-[0,t.y0,0]; M.palma=[]
    for s in('Left','Right'):
        hs=[i for i in range(len(t.n)) if t.n[i].startswith(s+'Hand')]; V=W[np.isin(t.B,hs)]-M.org[s+'Hand']; M.palma.append(np.median(V,0) if len(V)>4 else np.array([0,-.2,0]))
    pv=W[t.sel['pecho']&~t.sel['cab']]-M.org['Spine02']; M.hold=np.array([0,np.median(pv[:,1])-.02*M.H,np.percentile(pv[:,2],93)+.27])
    return t,M
# ---- levantada con el balón: del piso (como quedó) a hincarse, empujar y quedar parado viendo a la cancha ----
def baja(t,M,G,h,sinI=False):
    P=pts(M,G,h); m=t.sel['tor']|t.sel['pI']|t.sel['pD']; n=~t.sel['bI'] if sinI else np.ones(len(P),bool); return min(np.percentile(P[m,1],.6),np.percentile(P[n,1],2.))
def rumbo(M,X):   # hacia dónde apunta la cabeza en el piso, desde +z hacia +x
    v=X[:,1]; return np.degrees(np.arctan2(v[0],v[2]))
def junta(t,M,P,o,ini=.62,desde=.20):
    if P['atrapa']=='una': ini=.78
    G,H=a_huesos(M,o[0]); n1=min(len(H),int((P['TC']+ini)*FPS)); X=o[0][n1-1][1][3]; G=G[:n1]; H=H[:n1]; B=o[1][:n1]
    ys=np.array([baja(t,M,G[i],H[i]) for i in range(n1)]); H=H.copy(); H[:,1]+=gaussian_filter1d(maximum_filter1d(np.maximum(0,-ys-.01),5),2.)
    yw=rumbo(M,X); L=Lev(t); T2,G2,J2,Dz,_=hlev(L,'p','A',desde=desde); m=len(T2); u=T2/T2[-1]
    gi=yw*(1-suave(.10,.62,u)); G3=np.einsum('nij,nbjk->nbik',R.from_rotvec(np.radians(gi)[:,None]*np.array([[0,1.,0]])).as_matrix(),G2)
    w=suave(0,.36,u); q0=C.locales(t,G[-1:]); q2=C.locales(t,G3); ql=np.zeros((len(t.n),m,4))
    for b in range(len(t.n)):
        for i in range(m): ql[b,i]=Slerp([0,1],R.from_quat([q0[b,0],q2[b,i]]))(w[i]).as_quat()
        for i in range(m):
            p=q0[b,0] if i==0 else ql[b,i-1]
            if ql[b,i]@p<0: ql[b,i]=-ql[b,i]
    y2=J2[:,1]; Hl=np.zeros((m,3)); Gl=[]
    for i in range(m):
        g,_=t.fk([R.from_quat(ql[b,i]).as_matrix() for b in range(len(t.n))],[0,0,0]); hh=H[-1][1]*(1-w[i])+y2[i]*w[i]; yy=baja(t,M,g,np.array([0,hh,0]),P['atrapa']); Hl[i,1]=hh-(yy if yy<0 else yy*suave(0,.10,u[i])) if u[i]<.62 else hh-min(yy,0); Gl.append(g)
    Hl[:,1]=gaussian_filter1d(Hl[:,1],1.5,mode='nearest'); c,s_=np.cos(np.radians(gi)),np.sin(np.radians(gi)); dz=np.gradient(J2[:,2]); Hl[:,0]=H[-1][0]+np.cumsum(dz*s_)*w; Hl[:,2]=H[-1][2]+np.cumsum(dz*c)*w
    Gl=np.array(Gl); k3=t.ix['Spine02']
    # balón: de donde quedó al lugar del pecho
    Xc=lambda g:g[k3]@t.G0[k3].T
    def opecho(g,h):
        O=np.zeros(3)+h; b=k3; ch=[]
        while b>=0: ch.append(b); b=t.pa[b]
        for b in ch[::-1][1:]: O=O+g[t.pa[b]]@t.ro[b]*t.esc
        return O
    b0=Xc(G[-1]).T@(B[-1]-opecho(G[-1],H[-1])); Bl=np.array([opecho(Gl[i],Hl[i])+Xc(Gl[i])@(b0*(1-suave(0,.3,u[i]))+M.hold*suave(0,.3,u[i])) for i in range(m)]); Bl[:,1]=np.maximum(Bl[:,1],.34)
    # la mano derecha se apoya para empujar y regresa al balón
    mano=np.concatenate([1-suave(n1-9,n1-1,np.arange(n1))*1.,suave(.50,.66,u)])
    if P['atrapa']=='una': mano[:n1]*=suave(P['TJ'],P['TJ']+.09,np.arange(n1)/FPS)
    return np.concatenate([G,Gl]),np.concatenate([H,Hl]),np.concatenate([B,Bl]),mano,n1,yw
def vista(M,L,f,ncol=15,cam=30,giro=0):
    import matplotlib; matplotlib.use('Agg'); import matplotlib.pyplot as plt
    fig,ax=plt.subplots(len(L),ncol,figsize=(30,2.7*len(L)),squeeze=False); col=np.zeros(len(M.t.B3))
    for kk,v in dict(pI=1,pD=2,bI=3,bD=4,cab=5).items(): col[M.t.sel3[kk]]=v
    c,s=np.cos(cam*D),np.sin(cam*D); cg,sg=np.cos(giro*D),np.sin(giro*D)
    for r,(nom,G,H,B) in enumerate(L):
        for k,a in enumerate(ax[r]):
            i=int(round(k*(len(H)-1)/(ncol-1))); P=pts(M,G[i],H[i],1); 
            if B is not None and np.isfinite(B[i]).all() and B[i][0]<15:
                fi=np.random.RandomState(0).randn(160,3); P=np.vstack([P,B[i]+.34*fi/np.linalg.norm(fi,axis=1)[:,None]]); cc=np.append(col,np.full(160,7))
            else: cc=col
            x=P[:,0]*cg-P[:,2]*sg; z=P[:,0]*sg+P[:,2]*cg; y=P[:,1]*c-z*s; o=np.argsort(z*c+P[:,1]*s); a.scatter(x[o],y[o],s=5,c=cc[o],cmap='Set1',vmin=0,vmax=8)
            a.set_xlim(H[i][0]-2.4,H[i][0]+2.4); a.set_ylim(-.9,3.2); a.set_aspect('equal'); a.set_xticks([]); a.set_yticks([]); a.set_title('%s %.2f x%.1f m%.2f'%(nom if k==0 else '',i/60,H[i][0],P[:,1].min()),fontsize=7,pad=1)
    plt.tight_layout(pad=.2); plt.savefig(f,dpi=58); plt.close()
ATS=eval(os.environ.get('ATS','(True,False)'))
if __name__=='__main__' and sys.argv[1]=='ver':
    t,M=prep(sys.argv[2]); print(M.H,M.org['Hips'],M.palma); L=[]
    for a in ALT:
        for at in ATS:
            P=params(M,a,at,np.random.RandomState(1)); o=cae2(M,P)
            if o is None: print(a,at,'inestable'); continue
            G,H,B,mano,n1,yw=junta(t,M,P,o); i_=int(P['TC']*60); print('alcance', np.round(o[1][i_+1]-H[i_+1],2), end=' '); print(a,at,'rumbo %.0f'%yw,'dur %.2f'%(len(H)/60)); L.append((a+(' %s'%at),G,H,B if at else None))
    vista(M,L,sys.argv[3],ncol=15)

def nota2(t,M,P,o,j):
    G,H,B,mano,n1,yw=j; i=n1-1; c={}
    if P['atrapa']:
        k=t.ix['Spine02']; X=o[0][i][1][3]; c['bal']=-3*max(0,np.linalg.norm(o[1][i]-(H[i]-o[0][i][0]+o[0][i][0])-X@np.array([0,.25,.3])*M.H*.5)-.9)
    c['rum']=-.03*max(0,abs(yw-72)-22); ys=np.array([baja(t,M,G[q],H[q]) for q in range(0,len(H),4)]); c['hunde']=-6*max(0,-ys.min()-.12)
    z=H[n1-1]-H[int(P['TC']*60)]; c['lejos']=-1.5*max(0,abs(z[0]-1.3)-.6)-2*max(0,abs(z[2])-.5)
    ch=o[0][i][1][3]; c['boca']=-3*max(0,-.1-ch[1,2]*-1) if ch[1,2]>.25 else 0
    v=np.linalg.norm(np.diff(H,axis=0),axis=1)*60; c['br']=-.05*max(0,v[n1:].max()-3)
    return sum(c.values()),c
def hornea(id,n=14,nv=2):
    t,M=prep(id); out={}; inv={v:k for k,v in t.nom.items()} if t.nom else {}
    for a in ALT:
        for at in(True,False,'una'):
            if at=='una' and a=='raso': continue
            L=[]
            for k in range(n if at!='una' else n+6):
                P=params(M,a,at,np.random.RandomState(100+k)); o=cae2(M,P)
                if o is None: continue
                j=junta(t,M,P,o); L.append((nota2(t,M,P,o,j)[0],k,P,j))
            L.sort(key=lambda x:-x[0]); print(id,a,at,[round(x[0],2) for x in L[:4]],flush=True)
            for v,(nt,k,P,(G,H,B,mano,n1,yw)) in enumerate(L[:nv]):
                q=C.locales(t,G)
                for b in range(len(t.n)): q[b]=gaussian_filter1d(q[b],.7,axis=0,mode='nearest'); q[b]/=np.linalg.norm(q[b],axis=1)[:,None]
                mv=[b for b in range(len(t.n)) if b in M.ix.values() or t.n[b] in('Hips',)]
                nm=lambda b:inv.get(t.n[b],t.n[b]); un=t.uni
                out['pz_%s_%s%d'%(a,'u' if at=='una' else 'a' if at else 'd',v+1)]=dict(fps=60,n=len(H),h=[round(float((y-t.y0)/t.esc*un),5) for y in H[:,1]],x=[round(float(y/t.esc*un),5) for y in H[:,0]],z=[round(float(y/t.esc*un),5) for y in H[:,2]],q={nm(b):np.round(q[b],4).tolist() for b in mv},
                    bola=np.round(np.stack([B[:,0]-H[:,0],B[:,1],B[:,2]-H[:,2]],1) if at else np.zeros((len(H),3)),4).tolist(),mano=np.round(mano,3).tolist(),tc=P['TC'],caer=P['caer'],piso=n1/60,tj=P.get('TJ',0))
    os.makedirs('pz',exist_ok=True); json.dump(out,open('pz/%s.json'%id,'w')); print(id,'listo',len(out))
if __name__=='__main__' and sys.argv[1]=='hornea':
    for i in sys.argv[2:]: hornea(i)
