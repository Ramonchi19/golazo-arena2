# Leyendas: patron_campeones.png. Canal R = franjas, estrella rellena con corona de laurel en cada mitad y guirnalda de laurel con estrellas por los costados
import numpy as np,cv2
W,H=3456,2304;K=48;Y,X=np.mgrid[0:H,0:W].astype(np.float32);x=(X-1728)/K;g=np.full((H,W),150,np.float32)
g+=np.where(np.floor((np.abs(x)+2.5)/5.0).astype(int)%2==1,-24,16)
P=lambda a,b:(int((1728+a*K)*16),int((1152+b*K)*16));m=np.zeros((H,W),np.uint8);M2=m.copy()
def pol(m,q,v=255): cv2.fillPoly(m,[np.array([P(*p) for p in q],np.int32)],v,cv2.LINE_AA,4)
def estrella(m,cx,cz,R,giro,red=.10):   # puntas redondeadas
    V=[(R*(1 if i%2==0 else .46)*np.cos(giro+i*np.pi/5),R*(1 if i%2==0 else .46)*np.sin(giro+i*np.pi/5)) for i in range(10)];q=[]
    for i in range(10):
        p=np.array(V[i]);a=np.array(V[i-1]);b=np.array(V[(i+1)%10]);r=R*(red*1.7 if i%2==0 else red*.6);u=p+(a-p)/np.linalg.norm(a-p)*r;w=p+(b-p)/np.linalg.norm(b-p)*r;q+=[(1-t)**2*u+2*t*(1-t)*p+t*t*w for t in np.linspace(0,1,8)]
    pol(m,[(cx+a,cz+b) for a,b in q])
def hoja(m,cx,cz,an,L,A):
    t=np.linspace(0,np.pi,24);u=np.stack([L*(1-np.cos(t))/2,A*np.sin(t)*(1-.25*np.cos(t))],1);q=np.vstack([u,u[::-1]*[1,-1]]);c,s=np.cos(an),np.sin(an);pol(m,[(cx+a*c-b*s,cz+a*s+b*c) for a,b in q])
def tallo(m,q,gr):
    q=np.array(q);T=np.gradient(q,axis=0);N=np.stack([-T[:,1],T[:,0]],1)/np.linalg.norm(T,axis=1)[:,None];pol(m,np.vstack([q+N*gr,(q-N*gr)[::-1]]))
for sx in(-1,1):
    cx=sx*12.4;estrella(m,cx,0,3.35,0 if sx>0 else np.pi)
    for s in(-1,1):   # dos ramas de laurel abiertas hacia la portería
        A=np.linspace(np.pi,np.pi-2.35,60);R=5.0;tallo(m,[(cx+sx*R*np.cos(a),s*R*np.sin(a)) for a in A],.11)
        for k in range(11):
            a=np.pi-.14-k*.205;px,pz=cx+sx*R*np.cos(a),s*R*np.sin(a);d=np.arctan2(-s*np.cos(a)*1.0,sx*np.sin(a))
            for o in(-1,1): hoja(m,px,pz,d+o*.50,1.62-.045*k,.27)
g-=84*(m/255.)
for s in(-1,1):   # guirnalda de los costados, en espejo desde la media cancha
    U=np.linspace(0,25.6,500);f=lambda u:s*(11.5+.75*np.cos(u*2*np.pi/8.6))
    for sx in(-1,1):
        tallo(M2,[(sx*u,f(u)) for u in U if u>1.6],.12)
        for k in range(27):
            u=1.9+k*.86
            if abs((u-4.3)%8.6)<.0: continue
            if min(abs(u-c) for c in(8.6,17.2))<1.75: continue
            dy=(f(u+.05)-f(u-.05))/.1;d=np.arctan2(dy,1.0)
            for o in(-1,1): a=d+o*.50;hoja(M2,sx*u,f(u),a if sx>0 else np.pi-a,1.38,.24)
        for c in(8.6,17.2): cv2.circle(M2,(int(1728+sx*c*K),int(1152+f(c)*K)),int(1.5*K),0,-1,cv2.LINE_AA);estrella(M2,sx*c,f(c),1.3,0 if sx>0 else np.pi)
    estrella(M2,0,f(0),1.3,-np.pi/2*s)
g-=66*(M2/255.);g=np.clip(cv2.GaussianBlur(g,(0,0),1.2),0,255);cv2.imwrite('arenas/patron_campeones.png',np.dstack([g*0,g*0,g]).astype(np.uint8))
