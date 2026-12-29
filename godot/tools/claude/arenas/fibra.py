# textura de pasto fino: hojitas cortas peinadas, repetible. R = luz de la hoja, G = tono (seca/verde), B = matas grandes
import numpy as np,cv2
rng=np.random.default_rng(4); N=1024; L=np.full((N,N),110,np.uint8); T=np.full((N,N),128,np.uint8)
def tr(im,x,y,x2,y2,c,w):
    for dx in(-N,0,N):
        for dy in(-N,0,N):
            if max(x,x2)+dx<-9 or min(x,x2)+dx>N+9 or max(y,y2)+dy<-9 or min(y,y2)+dy>N+9: continue
            cv2.line(im,(int((x+dx)*16),int((y+dy)*16)),(int((x2+dx)*16),int((y2+dy)*16)),int(c),w,cv2.LINE_AA,4)
n=46000
for i in range(n):
    x,y=rng.uniform(0,N,2); a=rng.normal(0,.42); l=rng.uniform(9,30); k=i/n; c=np.clip(70+110*k+rng.normal(0,26),18,245); w=1 if rng.random()<.55 else 2
    x2,y2=x+np.sin(a)*l,y-np.cos(a)*l; tr(L,x,y,x2,y2,c,w); tr(T,x,y,x2,y2,np.clip(128+rng.normal(0,46),0,255),w)
f=np.fft.fftfreq(N)*N; r=np.hypot(*np.meshgrid(f,f)); B=np.real(np.fft.ifft2(np.fft.fft2(rng.normal(size=(N,N)))*np.exp(-(r/9.)**2))); B=(B-B.mean())/B.std(); B=np.clip(128+38*B,0,255).astype(np.uint8)
L=np.clip((L.astype(float)-L.mean())/L.std()*42+128,0,255).astype(np.uint8)
cv2.imwrite('/tmp/fibra.png',cv2.merge([B,T,L])); print(L.mean(),T.mean())
