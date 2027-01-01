# quemón de rayo en el pasto: 4 dibujos de raíces (2x2). R = tizne suave, G = vena encendida
import numpy as np, cv2, math, random
N=512; out=np.zeros((N*2,N*2,3),np.uint8)
def rama(C,V,x,y,a,w,l,rng,prof):
    while l>0 and w>.7:
        s=rng.uniform(7,15); a+=rng.gauss(0,.30); nx=x+math.cos(a)*s; ny=y+math.sin(a)*s
        cv2.line(C,(int(x),int(y)),(int(nx),int(ny)),1.0,max(1,int(w*1.15)),cv2.LINE_AA); cv2.line(V,(int(x),int(y)),(int(nx),int(ny)),1.0,max(1,int(w*.55)),cv2.LINE_AA)
        x,y=nx,ny; l-=s; w*=.972
        if rng.random()<.26 and prof<4: rama(C,V,x,y,a+rng.choice([-1,1])*rng.uniform(.4,1.0),w*.68,l*rng.uniform(.35,.75),rng,prof+1)
for q in range(4):
    rng=random.Random(40+q*7); C=np.zeros((N,N),np.float32); V=C.copy()
    for i in range(9):   # más largas hacia adelante (arriba) y a los lados: barrido del tiro
        a=-math.pi/2+(i-4)*.52+rng.uniform(-.2,.2); k=.55+.45*abs(math.cos((a+math.pi/2)/2)); rama(C,V,N/2,N/2,a,rng.uniform(3.4,5.4),rng.uniform(150,225)*k,rng,0)
    yy,xx=np.mgrid[:N,:N]; r=np.hypot(xx-N/2,yy-N/2)/(N/2); borde=np.clip((1-r)/.14,0,1)
    ru=cv2.resize(np.random.RandomState(q).rand(40,40).astype(np.float32),(N,N),interpolation=cv2.INTER_CUBIC)
    R2=np.random.RandomState(q+20); fino=cv2.resize(R2.rand(150,150).astype(np.float32),(N,N),interpolation=cv2.INTER_CUBIC)
    suave=cv2.GaussianBlur(C,(0,0),20); ex=np.abs(xx-N/2)/(N*.20); ey=np.abs(yy-N/2)/(N*.47)   # franja a lo largo del tiro
    franja=np.clip(1-np.sqrt(ex**2+ey**2),0,1)**.8*(.35+ru*.9)
    t=np.clip((franja*.75+suave*1.5*(.4+ru*.8))*(.55+.75*fino)+cv2.GaussianBlur(C,(0,0),1.6)*.38,0,1)*borde
    v=np.clip(V+cv2.GaussianBlur(V,(0,0),4)*.55,0,1)*borde
    Y,X=(q//2)*N,(q%2)*N; out[Y:Y+N,X:X+N,2]=(t*255).astype(np.uint8); out[Y:Y+N,X:X+N,1]=(v*255).astype(np.uint8)
cv2.imwrite('vfx/raices_rayo.png',out)
