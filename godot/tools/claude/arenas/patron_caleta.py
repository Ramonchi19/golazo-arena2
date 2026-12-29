# dibujo podado de la Playa (v366): 48 px por metro, centro (1728,1152), x = hacia las porterías
# franjas anchas de corte, dos cuerdas de barco onduladas por los costados, palmas sueltas y un timón de líneas finas en cada mitad
import numpy as np,cv2
W,H=3456,2304;K=48;Y,X=np.mgrid[0:H,0:W].astype(np.float32);x=(X-1728)/K;z=(Y-1152)/K
im=np.full((H,W),142,np.float32)
def paso(d,w=.05): return np.clip(d/(2*w)+.5,0,1)
def P(a,b): return (int((1728+a*K)*16),int((1152+b*K)*16))
capa=lambda:np.zeros((H,W),np.uint8)
def suma(m,k): 
    global im; im=im+k*(m.astype(np.float32)/255)
# franjas de corte a lo ancho: 5 m, las de media cancha parejas a los dos lados
fr=np.floor((np.abs(x)+2.5)/5.0).astype(int)%2; im+=np.where(fr==1,-20,11)
# cuerdas: banda ondulada con filos y trenza inclinada
for s in(-1,1):
    c=s*(11.1+1.05*np.sin(x*.235+(.6 if s>0 else 2.4))+.28*np.sin(x*.52+1.0)); dc=s*(1.05*.235*np.cos(x*.235+(.6 if s>0 else 2.4))+.28*.52*np.cos(x*.52+1.0)); d=(z-c)/np.sqrt(1+dc*dc); an=1.0
    dentro=paso(an-np.abs(d)); fin=paso(31.0-np.abs(x)); u=x/2.5+.30*np.sin(d/an*1.35)+d*.24   # trenza en S
    t=np.abs((u%1.0)-.5)*2; hebra=paso((t-.80)*1.25,.05)
    im+=fin*dentro*(-60+38*hebra)
cu=np.zeros((H,W),np.float32)
for s in(-1,1):
    c=s*(11.1+1.05*np.sin(x*.235+(.6 if s>0 else 2.4))+.28*np.sin(x*.52+1.0)); cu=np.maximum(cu,paso(1.45-np.abs(z-c),.06)*paso(31.2-np.abs(x)))
libre=((1-cu)*255).astype(np.uint8)   # las palmas quedan debajo de la cuerda
def palma(a,b,g,L,k):   # rama con hojitas a los dos lados y nervio claro
    m=capa();n=capa();g=np.radians(g);D=np.array([np.cos(g),np.sin(g)]);N=np.array([-D[1],D[0]]);o=np.array([a,b])
    q=lambda t:o+D*L*(t-.5)+N*L*.16*np.sin(t*np.pi)
    for i in range(6):
        t=.12+i*.145;p=q(t);l=L*.46*np.sin(np.pi*(.16+.80*t))**.8
        for s in(-1,1):
            e=D*.62+N*s*.80;e/=np.linalg.norm(e);nn=np.array([-e[1],e[0]]);w=L*.066
            pts=[p+e*l*u+nn*w*np.sin(np.pi*min(1,u*.9+.1)) for u in np.linspace(0,1,8)]+[p+e*l*u-nn*w*np.sin(np.pi*min(1,u*.9+.1)) for u in np.linspace(1,0,8)]
            cv2.fillPoly(m,[np.array([P(*r) for r in pts],np.int32)],255,cv2.LINE_AA,4)
    pts=np.array([P(*q(t)) for t in np.linspace(0,1.02,16)],np.int32);cv2.polylines(m,[pts],False,255,int(.17*K),cv2.LINE_AA,4);cv2.polylines(n,[pts],False,255,int(.07*K),cv2.LINE_AA,4)
    m=cv2.min(m,libre);n=cv2.min(n,libre);suma(m,k);suma(n,-k*.35)
for a,b,g,L in((7.4,7.9,28,3.3),(18.6,8.2,-24,3.1),(26.0,6.6,62,2.9),(8.2,-7.6,-34,3.1),(19.6,-8.0,20,3.3),(26.6,-6.2,-58,2.8),(1.0,14.2,8,2.7),(14.0,14.3,-10,2.6),(23.5,-14.1,12,2.6)):
    palma(a,b,g,L*1.12,-52);palma(-a,-b,g,L*1.12,-52)
# timón relleno: solo pasto más oscuro, sin contornos
for sx in(-1,1):
    cx=sx*12.0;E=1.1;f=capa()
    C=lambda r,v:cv2.circle(f,P(cx,0),int(r*E*K*16),v,-1,cv2.LINE_AA,4)
    C(3.75,255);C(2.80,0)
    for i in range(8):
        a=np.pi/8+i*np.pi/4;D=np.array([np.cos(a),np.sin(a)]);N=np.array([-D[1],D[0]]);q=lambda r,w:P(*(np.array([cx,0])+(D*r+N*w)*E))
        cv2.fillPoly(f,[np.array([q(.6,.27),q(3.0,.22),q(3.0,-.22),q(.6,-.27)],np.int32)],255,cv2.LINE_AA,4)
        cv2.fillPoly(f,[np.array([q(r,w) for r,w in((3.5,.19),(4.0,.17),(4.25,.30),(4.6,.36),(4.95,.28),(5.12,0),(4.95,-.28),(4.6,-.36),(4.25,-.30),(4.0,-.17),(3.5,-.19))],np.int32)],255,cv2.LINE_AA,4)
    C(1.15,255);C(.42,0)
    suma(f,-78)
rg=np.random.default_rng(4);g=cv2.resize(cv2.GaussianBlur(rg.normal(0,1,(H//16,W//16)).astype(np.float32),(0,0),5),(W,H),interpolation=cv2.INTER_CUBIC);im+=g/g.std()*4
im=np.clip(cv2.GaussianBlur(im,(0,0),1.0),0,255).astype(np.uint8)
cv2.imwrite('arenas/patron_caleta.png',im);cv2.imwrite('/tmp/ref/pcal.png',cv2.resize(im,(1152,768),interpolation=cv2.INTER_AREA))
