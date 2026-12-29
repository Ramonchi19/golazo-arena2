# v386: se avienta de frente sobre un balón suelto y lo cubre con el cuerpo (misma física que lanzada.py). python3 tapa.py ver id f | hornea carpeta ids
import sys; ARG=sys.argv[:]; sys.argv=['x','nada']
import lanzada as Z
from lanzada import *
AG=dict(esp=(30,0,0),cab=(-24,0,0),cI=(-66,14,0),rI=72,cD=(-40,14,0),rD=74,hI=(20,40,0),kI=40,hD=(20,40,0),kD=40)
EST=dict(esp=(-4,0,0),cab=(-26,0,0),cI=(4,10,0),rI=34,cD=(-22,12,0),rD=58,tI=36,tD=36,hI=(118,46,0),kI=16,hD=(118,46,0),kD=16)
CUB=dict(esp=(30,0,0),cab=(24,0,0),cI=(-52,16,0),rI=78,cD=(-34,14,0),rD=60,tI=26,tD=26,hI=(6,80,0),kI=98,hD=(6,84,0),kD=94)
def pt(M,rs):
    r=lambda a,b:rs.uniform(a,b); TC=.27; caer=.12; sp=r(-22,22)
    K=[(0,AG,1.4),(.02,AG,1.4),(TC*.5,EST,3.),(TC*.85,EST,2.6),(TC+.03,EST,1.2),(TC+.13,CUB,1.0),(TC+caer+.12,CUB,.45*r(.7,1.3)),(TC+caer+.35,CUB,.14),(2.6,CUB,.08)]
    def giros(t):
        u=np.clip(t/TC,0,1)**.9; v=np.clip((t-TC)/.2,0,1); v=v*v*(3-2*v); return (34+(88-34)*u+8*v,sp*v,0,0)
    return dict(claves=K,TC=TC,caer=caer,giros=giros,vx=0,vz=r(4.6,5.6),hy=.62,bv=0,atrapa=True,sigue=TC+.16)
src2=open('lanzada.py').read(); i=src2.index('def cae2'); j=src2.index('def prep('); exec(src2[i:j].replace("d.qvel[0]=P['vx'];","d.qvel[0]=P['vx']; d.qvel[2]=P.get('vz',0);").replace("[d.qvel[0],d.qvel[1],-P['bv'],0,0,0]","[d.qvel[0],d.qvel[1],d.qvel[2]*.6,0,0,0]"))
def lote(id,n):
    t,M=prep(id); L=[]
    for k in range(n):
        P=pt(M,np.random.RandomState(300+k)); o=cae2(M,P)
        if o is None: continue
        j=junta(t,M,P,o,ini=.52); G,H,B,mano,n1,yw=j; ys=np.array([baja(t,M,G[q],H[q]) for q in range(0,len(H),4)])
        dz=H[n1-1]-H[int(P['TC']*60)]; bh=np.linalg.norm(B[n1-1]-H[n1-1]); L.append((-.03*abs(yw)-6*max(0,-ys.min()-.1)-2*abs(dz[0])-1.2*max(0,abs(dz[2]-1.)-.5)-1.5*max(0,bh-1.5),k,P,j))
    L.sort(key=lambda x:-x[0]); print(id,[(round(float(x[0]),2),round(float(x[3][5]))) for x in L[:4]],flush=True); return t,M,L
if __name__=='__main__' and ARG[1]=='ver':
    t,M,L=lote(ARG[2],8); vista(M,[('tapa',*[l[3][0],l[3][1],l[3][2]]) for l in L[:2]],ARG[3],giro=60)
if __name__=='__main__' and ARG[1]=='hornea':
    for id in ARG[3].split(','):
        t,M,L=lote(id,16); f=ARG[2]+'/%s.json'%id; D_=json.load(open(f))
        for v,(nt,k,P,(G,H,B,mano,n1,yw)) in enumerate(L[:2]):
            q=C.locales(t,G)
            for b in range(len(t.n)): q[b]=gaussian_filter1d(q[b],.7,axis=0,mode='nearest'); q[b]/=np.linalg.norm(q[b],axis=1)[:,None]
            un=t.uni; mv=[b for b in range(len(t.n)) if b in M.ix.values()]
            D_['pz_tapa_a%d'%(v+1)]=dict(fps=60,n=len(H),h=[round(float((y-t.y0)/t.esc*un),5) for y in H[:,1]],x=[round(float(y/t.esc*un),5) for y in H[:,0]],z=[round(float(y/t.esc*un),5) for y in H[:,2]],q={t.nom.get(t.n[b],t.n[b]):np.round(q[b],4).tolist() for b in mv},
                bola=np.round(np.stack([B[:,0]-H[:,0],B[:,1],B[:,2]-H[:,2]],1),4).tolist(),mano=np.round(mano,3).tolist(),tc=P['TC'],caer=P['caer'],piso=n1/60,tj=0)
        json.dump(D_,open(f,'w'))
