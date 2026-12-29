# Entrenamiento: patron_colinas.png (dibujo del césped): franjas, lomas, hojas y un balón relleno en cada mitad
import numpy as np,cv2
rg=np.random.default_rng(5)
# ---- césped: 48 px por metro, centro (1728,1152)
W,H=3456,2304;K=48;Y,X=np.mgrid[0:H,0:W].astype(np.float32);x=(X-1728)/K;z=(Y-1152)/K;g=np.full((H,W),150,np.float32)
P=lambda a,b:(int((1728+a*K)*16),int((1152+b*K)*16));paso=lambda d,w=.05:np.clip(d/(2*w)+.5,0,1)
fr=np.floor((np.abs(x)+2.5)/5.0).astype(int)%2;g+=np.where(fr==1,-18,10)
lom=np.zeros((H,W),np.float32)   # colinas: lomitas seguidas por los costados
for s in(-1,1):
    c0=s*z;u=np.abs(x)+(1.7 if s>0 else 4.1);f=np.maximum(np.maximum(9.1+2.6*((u%9.6-4.8)/4.8)**2,10.0+2.4*(((u+5.2)%9.6-4.8)/4.8)**2),0) if 0 else np.minimum(9.4+2.7*((u%9.6-4.8)/4.8)**2,10.3+2.7*(((u+4.8)%9.6-4.8)/4.8)**2)
    lom=np.maximum(lom,paso(c0-f)*paso(13.0+.25*np.sin(x*.8)-c0)*paso(31.2-np.abs(x)))
g-=50*lom;libre=((1-np.clip(cv2.GaussianBlur(lom,(0,0),9)*3,0,1))*255).astype(np.uint8)
def capa(): return np.zeros((H,W),np.uint8)
def trebol(a,b,t,r,k):   # ramita de tres hojas anchas, rellena
    m=capa()
    for da,L in((0,2.5),(1.05,1.75),(-1.05,1.75)):
        an=t+da;D=np.array([np.cos(an),np.sin(an)]);N=np.array([-D[1],D[0]]);o=np.array([a,b])-np.array([np.cos(t),np.sin(t)])*.5
        q=[o+D*r*(.18+L*u*.62)+N*r*L*.17*sg*np.sin(np.pi*u)**.8 for sg,R in((1,np.linspace(0,1,14)),(-1,np.linspace(1,0,14))) for u in R];cv2.fillPoly(m,[np.array([P(*v) for v in q],np.int32)],255,cv2.LINE_AA,4)
    e=np.array([np.cos(t),np.sin(t)]);cv2.line(m,P(*(np.array([a,b])+e*.2)),P(*(np.array([a,b])-e*r*1.35)),255,int(.15*K),cv2.LINE_AA,4)
    return k*(cv2.min(m,libre)/255.)
for a,b,t,r in((6.6,7.0,.3,1.05),(19.4,7.2,1.2,1.0),(26.4,5.6,.7,.95),(7.4,-6.9,2.0,1.0),(18.6,-7.3,.1,1.1),(26.8,-5.2,1.6,.95),(1.2,14.4,.8,.9),(13.6,14.5,2.4,.9),(23.8,-14.4,.5,.9)):
    g+=trebol(a,b,t,r*1.35,-58)+trebol(-a,-b,t+np.pi,r*1.35,-58)
for sx in(-1,1):   # balón relleno: disco oscuro, parches más oscuros, costuras sin cortar
    cx=sx*12.0;R=4.6;m=capa();o=capa();a0=0 if sx>0 else np.pi;p=lambda r,a:P(cx+r*np.cos(a),r*np.sin(a))
    cv2.circle(m,P(cx,0),int(R*K*16),255,-1,cv2.LINE_AA,4)
    pen=lambda r,g:[p(r,a0+g+i*2*np.pi/5) for i in range(5)]
    for i in range(5):
        a=a0+i*2*np.pi/5;cv2.line(m,p(1.6,a),p(3.1,a),0,int(.26*K),cv2.LINE_AA,4)
        for s in(-1,1): cv2.line(m,p(3.1,a),p(3.85,a+s*np.pi/5),0,int(.26*K),cv2.LINE_AA,4)
        cv2.line(m,p(3.85,a+np.pi/5),p(R+.1,a+np.pi/5),0,int(.26*K),cv2.LINE_AA,4)
        q=np.array([p(3.05,a),p(3.75,a-.34),p(R,a-.27),p(R+.02,a),p(R,a+.27),p(3.75,a+.34)],np.int32);cv2.fillPoly(o,[q],255,cv2.LINE_AA,4)
    cv2.fillPoly(o,[np.array(pen(1.75,0),np.int32)],255,cv2.LINE_AA,4);o=cv2.min(o,np.where(cv2.circle(capa(),P(cx,0),int(R*K*16),255,-1,cv2.LINE_AA,4)>0,255,0).astype(np.uint8));m=cv2.max(m,o)
    g-=46*(m/255.)+48*(o/255.)
n=cv2.resize(cv2.GaussianBlur(rg.normal(0,1,(H//16,W//16)).astype(np.float32),(0,0),5),(W,H),interpolation=cv2.INTER_CUBIC);g+=n/n.std()*4
g=np.clip(cv2.GaussianBlur(g,(0,0),1.2),0,255).astype(np.uint8);cv2.imwrite('arenas/patron_colinas.png',g)
cv2.imwrite('/tmp/lam/col.png',cv2.resize(g,(1024,683),interpolation=cv2.INTER_AREA))
