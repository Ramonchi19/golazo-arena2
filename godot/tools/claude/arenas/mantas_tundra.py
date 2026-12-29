# mantas_tundra.png (6 mantas de 4 m x .9 m) y banderin_tundra.png (v379): rojo y crema con escudos, hachas, trenza y colmillos
import numpy as np,cv2
K=170;W,H=24*K,int(.85*K);im=np.zeros((H,W,3),np.uint8);h=lambda s:tuple(int(s[i:i+2],16) for i in(5,3,1))
R,CR,AZ,OR=h('#b0302a'),h('#f2e4c8'),h('#24406e'),h('#e2a23c')
def escudo(p,x,y,r,a,b):
    cv2.circle(p,(x,y),r,b,-1,cv2.LINE_AA)
    for k in range(4): cv2.ellipse(p,(x,y),(r-7,r-7),0,k*90,k*90+45,a,-1,cv2.LINE_AA)
    cv2.circle(p,(x,y),r//3,b,-1,cv2.LINE_AA);cv2.circle(p,(x,y),r//5,a,-1,cv2.LINE_AA)
def hacha(p,x,y,s,c):
    f=lambda q:np.int32([(x+s*a,y+b) for a,b in q]);cv2.line(p,(x-s*52,y+40),(x+s*44,y-34),c,9,cv2.LINE_AA);cv2.fillPoly(p,[f([(22,-32),(40,-50),(66,-48),(78,-20),(70,10),(50,2),(42,-14)])],c,cv2.LINE_AA)
def trenza(p,c,f):
    x=np.arange(0,4*K+1,4)
    for s,o in((1,0),(-1,0)): y=H/2+s*30*np.sin(x/K*2*np.pi*.75);cv2.polylines(p,[np.int32(np.stack([x,y],1))],False,c,15,cv2.LINE_AA)
    for k in range(7):
        cx=int(k*K*2/3);s=1 if k%2 else -1;xx=np.arange(cx-34,cx+35,3);y=H/2+s*30*np.sin(xx/K*2*np.pi*.75);q=np.int32(np.stack([xx,y],1));cv2.polylines(p,[q],False,f,29,cv2.LINE_AA);cv2.polylines(p,[q],False,c,15,cv2.LINE_AA)
def colmillos(p,x,c):
    for s in(-1,1):
        t=np.linspace(0,1,30);q=np.stack([x+s*(16+66*np.sin(t*2.55)),H/2+34-100*t**1.5+18*np.sin(t*3.1)],1);w=(1-t)**.6*12+1.5;[cv2.circle(p,(int(a),int(b)),int(r),c,-1,cv2.LINE_AA) for (a,b),r in zip(q,w)]
for i,(a,b) in enumerate(((R,CR),(CR,R),(AZ,CR),(R,OR),(CR,AZ),(R,CR))):
    p=im[:,i*4*K:(i+1)*4*K];p[:]=a;cv2.rectangle(p,(0,0),(4*K,9),b,-1);cv2.rectangle(p,(0,H-10),(4*K,H),b,-1);c=2*K
    if i%3==0: escudo(p,c,H//2,54,a,b);hacha(p,c-170,H//2,-1,b);hacha(p,c+170,H//2,1,b)
    elif i%3==1: trenza(p,b,a)
    else: colmillos(p,c,b);[escudo(p,c+s*190,H//2,44,a,b) for s in(-1,1)]
    cv2.rectangle(p,(0,0),(5,H),tuple(int(v*.6) for v in a),-1)
sh=(.84+.16*np.sin(np.linspace(.6,2.4,H)))[:,None,None]+.05*np.sin(np.arange(W)/K*2*np.pi*1.5)[None,:,None];im=(im*sh).clip(0,255).astype(np.uint8);cv2.imwrite('arenas/mantas_tundra.png',cv2.resize(im,(2048,128),interpolation=cv2.INTER_AREA))
b=np.zeros((512,256,3),np.uint8);b[:]=R;cv2.rectangle(b,(0,0),(255,511),OR,22);escudo(b,128,130,72,R,CR)
for s in(-1,1):
    t=np.linspace(0,1,30);[cv2.circle(b,(int(128+s*(16+66*np.sin(u*2.55))),int(338-118*u**1.5+20*np.sin(u*3.1))),int((1-u)**.6*13+2),CR,-1,cv2.LINE_AA) for u in t]
cv2.imwrite('arenas/banderin_tundra.png',cv2.resize(b,(128,256),interpolation=cv2.INTER_AREA));cv2.imwrite('/tmp/lam/mt.png',np.vstack([im[:,:W//2],im[:,W//2:]]))
