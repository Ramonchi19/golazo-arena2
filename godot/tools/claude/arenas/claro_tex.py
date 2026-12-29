# Bosque (v374): tronco.png (tablas de la grada de Tripo, vista de arriba) y patron_claro.png (dibujo del césped: luna rellena, ramas y hojas)
import numpy as np,cv2
rg=np.random.default_rng(8);A=cv2.imread('/tmp/ref/hor_89f8991a_arriba.png');k=2048/700;B=[]
for y0,y1 in((120,214),(258,350),(392,486),(530,624)):
    t=cv2.resize(A[int(y0*k):int(y1*k),int(62*k):int(655*k)],(512,128),interpolation=cv2.INTER_AREA);B.append(np.hstack([t,t[:,::-1]]))
o=np.vstack(B);i=o.astype(int);mg=(i[...,0]>i[...,1]+20).astype(np.uint8);o=cv2.inpaint(o,cv2.dilate(mg,np.ones((7,7),np.uint8)),5,cv2.INPAINT_TELEA);cv2.imwrite('arenas/tronco.png',o)
W,H=3456,2304;K=48;Y,X=np.mgrid[0:H,0:W].astype(np.float32);x=(X-1728)/K;z=(Y-1152)/K;g=np.full((H,W),150,np.float32)
P=lambda a,b:(int((1728+a*K)*16),int((1152+b*K)*16));capa=lambda:np.zeros((H,W),np.uint8)
g+=np.where(np.floor((np.abs(x)+2.5)/5.0).astype(int)%2==1,-18,10)
def pol(m,q,v=255): cv2.fillPoly(m,[np.array([P(*p) for p in q],np.int32)],v,cv2.LINE_AA,4)
def hoja(m,a,b,t,r,f=.34):   # hoja con punta, rellena, con su nervio
    D=np.array([np.cos(t),np.sin(t)]);N=np.array([-D[1],D[0]]);o=np.array([a,b]);U=np.linspace(0,1,18)
    pol(m,[o+D*r*u+N*r*f*np.sin(np.pi*u**.8)*(1-.25*u) for u in U]+[o+D*r*u-N*r*f*np.sin(np.pi*u**.8)*(1-.25*u) for u in U[::-1]]);cv2.line(m,P(*(o+D*r*.12)),P(*(o+D*r*.8)),0,int(.10*K),cv2.LINE_AA,4)
m=capa()   # rama con hojas ondulando por cada costado
for s in(-1,1):
    cur=lambda u:s*(11.3+1.05*np.sin(u*.42+(0 if s>0 else 2.2)));U=np.linspace(-28.5,28.5,240)
    for i in range(239): cv2.line(m,P(U[i],cur(U[i])),P(U[i+1],cur(U[i+1])),255,int((.34-.10*abs(U[i])/29)*K),cv2.LINE_AA,4)
    for j,u in enumerate(np.arange(-27.5,28,1.75)):
        t=np.arctan2(cur(u+.1)-cur(u-.1),.2);hoja(m,u,cur(u),t+(.95 if j%2 else -.95),1.75+.3*np.sin(j*2.3))
g-=54*(m/255.)
for sx in(-1,1):   # luna creciente rellena con tres estrellas chicas
    m=capa();cx=sx*12.2;cv2.circle(m,P(cx,0),int(4.5*K*16),255,-1,cv2.LINE_AA,4);cv2.circle(m,P(cx+sx*2.1,-.9),int(3.75*K*16),0,-1,cv2.LINE_AA,4)
    for a,b,r in((2.3,-1.5,1.15),(3.5,1.0,.7),(.9,.9,.6)):
        pol(m,[(cx+sx*a+(r if i%2==0 else r*.45)*np.cos(i*np.pi/5+(0 if sx>0 else np.pi)),b+(r if i%2==0 else r*.45)*np.sin(i*np.pi/5+(0 if sx>0 else np.pi))) for i in range(10)])
    g-=80*(m/255.)
m=capa()
for a,b,t in((5.6,6.4,.6),(20.5,6.2,2.2),(26.5,3.6,1.1),(6.2,-6.6,4.0),(19.6,-6.4,5.4),(26.0,-4.6,3.0)):
    for sg in(-1,1): [hoja(m,sg*a,sg*b,t+(0 if sg>0 else np.pi)+d,r) for d,r in((0,1.7),(1.0,1.25),(-1.0,1.25))]
g-=46*(m/255.);n=cv2.resize(cv2.GaussianBlur(rg.normal(0,1,(H//16,W//16)).astype(np.float32),(0,0),5),(W,H),interpolation=cv2.INTER_CUBIC);g+=n/n.std()*4
g=np.clip(cv2.GaussianBlur(g,(0,0),1.2),0,255).astype(np.uint8);cv2.imwrite('arenas/patron_claro.png',g);cv2.imwrite('/tmp/lam/cla.png',np.vstack([cv2.cvtColor(cv2.resize(g,(1024,683),interpolation=cv2.INTER_AREA),cv2.COLOR_GRAY2BGR),o]))
