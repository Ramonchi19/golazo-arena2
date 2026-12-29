# 1) capas.png: capas arena/café sacadas del acantilado de Tripo de la Playa (tools/_hornea.gd -> /tmp/ref/hor_fb5738d9_frente.png), repetibles a lo largo
# 2) pasto_matas.png: césped de matitas tupidas, repetible (R luz, G tono, B manchas grandes)
import numpy as np,cv2
F=cv2.imread('/tmp/ref/hor_fb5738d9_frente.png').astype(np.float32); k=2.56
def tira(x0,x1,y0,y1): return cv2.resize(F[int(y0*k):int(y1*k),int(x0*k):int(x1*k)],(int((x1-x0)*2),256),interpolation=cv2.INTER_AREA)
T=[tira(286,528,566,684),tira(332,560,402,524),tira(286,528,566,684)[:,::-1],tira(332,560,402,524)[:,::-1]]
f=70; out=T[0]
for t in T[1:]:
    w=np.linspace(0,1,f)[None,:,None]; out=np.hstack([out[:,:-f],out[:,-f:]*(1-w)+t[:,:f]*w,t[:,f:]])
w=np.linspace(0,1,f)[None,:,None]; out[:,:f]=out[:,-f:]*(1-w)+out[:,:f]*w; out=out[:,:-f]
mag=(out[...,0]>200)&(out[...,1]<90); print('magenta',mag.sum(),out.shape)
cv2.imwrite('arenas/capas.png',cv2.resize(out,(1024,256),interpolation=cv2.INTER_AREA).clip(0,255).astype(np.uint8))
N=1024;S=2;M=N*S;m=4.0;P=M/m;rg=np.random.default_rng(8)
R=np.full((M,M),84,np.uint8);G=np.full((M,M),128,np.uint8)
n=3300; g=int(np.sqrt(n)); C=[((i+rg.uniform(-.1,1.1))/g*M,(j+rg.uniform(-.1,1.1))/g*M) for j in range(g) for i in range(g)]; C=[(cx,cy+oy,int(rg.integers(1<<30)) if oy==-M else 0) for cx,cy in C for oy in(-M,)]; C=sorted([(cx,cy+q*M,sd) for cx,cy,sd in C for q in(0,1,2)],key=lambda c:c[1])   # copias arriba y abajo en orden, para que no haya costura
for cx,cy,sd in C:
    if not -90<cy<M+90: continue
    rg=np.random.default_rng(sd)
    b=rg.uniform(-22,22);t=int(np.clip(128+rg.normal(0,26),40,215));L0=rg.uniform(.085,.135)*P;h=int(rg.integers(9,14));A=np.linspace(-1.15,1.15,h)+rg.normal(0,.12,h);ord_=np.argsort(-abs(A))
    for a in A[ord_]:
        L=L0*(1.05-.25*abs(a))*rg.uniform(.8,1.15);dx,dy=np.sin(a),-np.cos(a);wd=.0125*P
        for u0,u1,v in((0,.45,96),(.4,.8,150),(.75,1.0,196)):
            p=[];ww=(1-u1*.75)*wd
            x0,y0=cx+dx*L*u0,cy+dy*L*u0;x1,y1=cx+dx*L*u1,cy+dy*L*u1+.12*L*u1*u1*abs(a)
            c=int(np.clip(v+b+rg.normal(0,9),0,255))
            for ox in(-M,0,M):
                for oy in(0,):
                    if -60<x0+ox<M+60 and -60<y0+oy<M+60:
                        q=(int((x0+ox)*8),int((y0+oy)*8)),(int((x1+ox)*8),int((y1+oy)*8));th=max(1,int(round(2*ww)))
                        cv2.line(R,q[0],q[1],c,th,cv2.LINE_AA,3);cv2.line(G,q[0],q[1],t,th,cv2.LINE_AA,3)
R=cv2.resize(R,(N,N),interpolation=cv2.INTER_AREA).astype(np.float32);G=cv2.resize(G,(N,N),interpolation=cv2.INTER_AREA).astype(np.float32)
def per(sig,sd):
    z=np.random.default_rng(sd).normal(0,1,(N,N));f=np.fft.fft2(z);q=np.fft.fftfreq(N)*N;qx,qy=np.meshgrid(q,q);z=np.fft.ifft2(f*np.exp(-(qx**2+qy**2)/(2*sig**2))).real;return z/z.std()
R=(R-R.mean())/R.std()*40+128+per(26,1)*9
cv2.imwrite('arenas/pasto_matas.png',np.dstack([(128+per(5,2)*34),(G-G.mean())+128,R]).clip(0,255).astype(np.uint8))
s=cv2.resize(R.clip(0,255).astype(np.uint8),(130,130),interpolation=cv2.INTER_AREA);print('contraste a la distancia del juego',s.std())
