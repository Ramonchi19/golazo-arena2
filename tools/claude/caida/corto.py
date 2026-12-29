# v388: lance corto (cae de cadera, sin vuelo) y lance desde el piso (se empuja con las manos y sale bajito). Misma física que lanzada.py.  python3 corto.py ver id f | hornea carpeta ids
import sys; ARG=sys.argv[:]; sys.argv=['x','nada']
import lanzada as Z
from lanzada import *
import cerca
CB=dict(esp=(26,6,-8),cab=(-24,10,0),cI=(-66,16,0),rI=84,cD=(-40,16,0),rD=74,hI=(20,44,0),kI=62,hD=(16,50,0),kD=62)
EB=dict(esp=(-16,-14,18),cab=(-8,10,10),cI=(-58,8,0),rI=84,cD=(-4,22,0),rD=40,tI=24,tD=30,hI=(126,40,0),kI=12,hD=(118,52,0),kD=16)
LB=dict(esp=(8,16,-24),cab=(8,-6,-6),cI=(-40,14,0),rI=74,cD=(-34,16,0),rD=66,tI=24,tD=26,hI=(112,40,0),kI=36,hD=(108,46,0),kD=38)
AL={'corto':{'raso':(.23,94,.42,2.7,.10),'medio':(.24,46,.78,2.9,.20),'alto':(.27,28,1.18,2.7,.32)},'piso':{'raso':(.20,94,.40,3.3,.09),'medio':(.24,64,.74,3.6,.18),'alto':(.29,42,1.16,3.4,.30)}}
def pr(M,fam,alt,at,rs):
    r=lambda a,b:rs.uniform(a,b); TC,l1,hy,vx,caer=AL[fam][alt]; F=ABRAZA if at else SUELTO; C0=CARGA if fam=='corto' else CB; l0,p0=(12,8) if fam=='corto' else (44,34); lf=r(93,104) if alt!='alto' else r(90,102); sp=r(30,72); yw=r(-6,14)
    EB_=dict(EB,**({'raso':dict(esp=(-6,-8,-16),hI=(112,40,0),hD=(112,62,0)),'medio':dict(hI=(98,50,0),hD=(84,78,0))}.get(alt,{}) if fam=='corto' or alt=='raso' else {}))
    K=[(0,C0,1.4),(.02,C0,1.4),(TC*.5,EB_,3.),(TC*.85,EB_,2.8),(TC+.02,EB_,1.5),(TC+min(.09,caer*.6),LATIGO,1.2),(TC+max(.15,caer*.85),F,.9),(TC+max(.17,caer),F,.42*r(.7,1.3)),(TC+caer+.16,F,.12*r(.7,1.3)),(TC+caer+.6,F,.07),(2.4,F,.08)]
    def giros(t):
        u=np.clip(t/TC,0,1)**.9; v=np.clip((t-TC)/(caer+.10),0,1); v=v*v*(3-2*v); return (p0*(1-u),6*u*(1-v)+sp*v,-yw*v,l0+(l1-l0)*u+(lf-l1)*v)
    return dict(claves=K,TC=TC,caer=caer,giros=giros,vx=vx*r(.92,1.08),hy=hy,bv=r(24,34),atrapa=at,sigue=TC+caer+.05)
FAM=[(f,a,b) for f in('corto','piso') for a in('raso','medio','alto') for b in(True,False)]
def nota3(t,M,P,o,j,fam):
    G,H,B,mano,n1,yw=j; ys=np.array([baja(t,M,G[q],H[q]) for q in range(0,len(H),4)]); z=H[n1-1]-H[int(P['TC']*60)]; v=np.linalg.norm(np.diff(H,axis=0),axis=1)*60
    bh=np.linalg.norm(B[n1-1]-H[n1-1]) if P['atrapa'] else 0
    alto_=0
    for q in range(int((P['TC']+P['caer']+.16)*60),n1): alto_=max(alto_,o[1][q][1] if P['atrapa'] else 0)
    pecho=np.mean([(pts(M,G[q],H[q],1)[M.t.sel3['cab']][:,1]).mean() for q in range(n1-8,n1,3)])
    return -2.*max(0,alto_-.65)-2.*max(0,pecho-.85)-.03*max(0,abs(yw-60)-30)-6*max(0,-ys.min()-.12)-1.5*max(0,abs(z[0]-.6)-.5)-2*max(0,abs(z[2])-.4)-.05*max(0,v[n1:].max()-3)-1.5*max(0,bh-1.5)
def lote(id,fam,a,at,n,tM):
    t,M=tM; L=[]
    for k in range(n):
        P=pr(M,fam,a,at,np.random.RandomState(500+k)); o=cae2(M,P)
        if o is None: continue
        j=junta(t,M,P,o,ini=.40+P['caer'],desde=.24); L.append((nota3(t,M,P,o,j,fam),k,P,j))
    L.sort(key=lambda x:-x[0]); print(id,fam,a,at,[round(float(x[0]),2) for x in L[:3]],'dur %.2f'%(len(L[0][3][1])/60),flush=True); return L
if __name__=='__main__' and ARG[1]=='ver':
    tM=prep(ARG[2]); V=[]
    for f,a,b in FAM: x=lote(ARG[2],f,a,b,5,tM)[0][3]; V.append((f+a+str(int(b)),x[0],x[1],x[2] if b else None))
    vista(tM[1],V,ARG[3],ncol=14,cam=14)
if __name__=='__main__' and ARG[1]=='hornea':
    for id in ARG[3].split(','):
        tM=prep(id); f_=ARG[2]+'/%s.json'%id; D_=json.load(open(f_))
        for f,a,b in FAM:
            nt,k,P,(G,H,B,mano,n1,yw)=lote(id,f,a,b,14,tM)[0]; nm='pz_%s_%s_%s1'%(f,a,'a' if b else 'd'); cerca.guarda(D_,nm,tM[0],tM[1],G,H,B,P['TC'],P['caer'],n1/60,b); D_[nm]['mano']=np.round(mano,3).tolist()
        json.dump(D_,open(f_,'w')); print(id,'corto',len(D_))
