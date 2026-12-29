# Pueblo (v376): patron_plaza.png = franjas de dos verdes, un estandarte relleno con campana en cada mitad y papel picado por los costados
import numpy as np,cv2
W,H=3456,2304;K=48;Y,X=np.mgrid[0:H,0:W].astype(np.float32);x=(X-1728)/K;g=np.full((H,W),150,np.float32)
g+=np.where(np.floor((np.abs(x)+2.5)/5.0).astype(int)%2==1,-58,44)
P=lambda a,b:(int((1728+a*K)*16),int((1152+b*K)*16));capa=lambda:np.zeros((H,W),np.uint8)
def pol(m,q,v=255): cv2.fillPoly(m,[np.array([P(*p) for p in q],np.int32)],v,cv2.LINE_AA,4)
def cir(m,a,b,r,v=255): cv2.circle(m,P(a,b),int(r*K*16),v,-1,cv2.LINE_AA,4)
for sx in(-1,1):   # estandarte: el palo del lado del centro, las puntas hacia la portería; la campana mira a la portería
    m=capa();cx=sx*12.6;F=lambda q:[(cx+sx*a,b) for a,b in q]
    pol(m,F([(-4.6,-3.9),(-4.1,-3.9),(-4.1,3.9),(-4.6,3.9)]));[cir(m,cx-sx*4.35,s*4.15,.48) for s in(-1,1)]
    pol(m,F([(-3.8,-3.1),(3.0,-3.1),(5.2,-3.1),(3.4,0),(5.2,3.1),(-3.8,3.1)]))
    q=[];  # campana hueca (se ve el pasto claro)
    for t in np.linspace(0,1,40): q.append((1.55-t*3.35,.50+1.35*t**2.4+.30*np.sin(np.pi*min(1,t*1.5))))
    B=[(1.75,.28)]+q+[(-2.05,2.05),(-2.35,2.05)];pol(m,F(B+[(a,-b) for a,b in B[::-1]]),0);cir(m,cx+sx*2.0,0,.42,0);cir(m,cx-sx*2.75,0,.50,0);pol(m,F([(-1.45,-1.85),(-1.25,-1.80),(-1.25,1.80),(-1.45,1.85)]));g-=62*(m/255.)
m=capa()   # papel picado
for s in(-1,1):
    zc=s*11.0;pol(m,[(-26,zc-.12-s*1.0),(26,zc-.12-s*1.0),(26,zc+.12-s*1.0),(-26,zc+.12-s*1.0)])
    for i in range(13):
        a=-24+i*4.0;z=lambda b:zc-s*1.0+s*b;pol(m,[(a-1.45,z(.1)),(a+1.45,z(.1)),(a+1.45,z(2.1)),(a+.97,z(2.65)),(a+.48,z(2.1)),(a,z(2.65)),(a-.48,z(2.1)),(a-.97,z(2.65)),(a-1.45,z(2.1))])
        if i%2: cir(m,a,z(1.2),.50,0);[cir(m,a+q,z(1.2),.17,0) for q in(-.95,.95)]
        else: pol(m,[(a,z(.55)),(a+.62,z(1.2)),(a,z(1.85)),(a-.62,z(1.2))],0);[cir(m,a+q,z(.62),.15,0) for q in(-.95,.95)]
g-=46*(m/255.)
g=np.clip(cv2.GaussianBlur(g,(0,0),1.2),0,255).astype(np.uint8);cv2.imwrite('arenas/patron_plaza.png',g);cv2.imwrite('/tmp/lam/pla.png',cv2.resize(g,(1024,683),interpolation=cv2.INTER_AREA))
