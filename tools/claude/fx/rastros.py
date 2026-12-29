import numpy as np
from PIL import Image
from scipy.ndimage import map_coordinates, gaussian_filter, distance_transform_edt
D='/home/claude/ramonchi19/golazo-arena2/godot/vfx/'
W,H=1024,256
def rn(u,v,nx,ny,s):   # ruido que empalma en x
    g=np.random.default_rng(s).random((ny+3,nx)).astype('f4'); g=np.hstack([g,g[:,:3]]); return map_coordinates(np.hstack([g[:,-4:-3],g]),[v*ny+.5,(u%1)*nx+1],order=3)
def fb(u,v,nx,ny,s,o=4): return sum(rn(u,v,nx*2**k,ny*2**k,s+k)*.55**k for k in range(o))/sum(.55**k for k in range(o))
y,x=np.mgrid[0:H,0:W].astype('f4'); u=x/W; v=(y+.5)/H; c=np.abs(v-.5)*2
# R: quemado con hebras que se van hacia atrás; G: relieve de la tierra; B: máscara de la zanja; A: brasa
us=u+c*.10
hebra=fb(us,v,14,6,10,4); largo=fb(u,np.full_like(v,.4),18,1,30,3)
R=np.clip((.50+.75*(largo-.3)-c)*2.2+(hebra-.5)*1.9*np.clip(c*1.7,0,1)+(fb(u,v,60,16,50,3)-.5)*.8,0,1)*np.clip((1-c)*6,0,1)
grumo=fb(u,v,34,9,70,4); fino=fb(u,v,120,32,90,2)
alt=grumo*.75+fino*.25; ribe=np.exp(-((c-.60)/.15)**2); hoyo=np.clip(1-c/.5,0,1)
hz=alt*(.6+.9*ribe)+ribe*.8-hoyo*.55
gy,gx=np.gradient(gaussian_filter(hz,1.1,mode=('nearest','wrap'))); G=np.clip(.5+(-gx*1.0-gy*1.4)*5+(alt-.5)*.8-hoyo*.20+ribe*.02,0,1)
B=np.clip((.72+.60*(fb(u,v,26,3,120,3)-.5)+.95*(grumo-.5)-c)*5,0,1)
A=np.clip(1-np.abs(fb(u,v,40,10,150,4)-.5)*7,0,1)*np.clip(1-c*1.7,0,1)
Image.fromarray((np.clip(np.dstack([R,G,B,A]),0,1)*255).astype('uint8'),'RGBA').save(D+'rastro.png')
# marca del rayo: ramas que se parten (figura de Lichtenberg)
S=1024
def ramas(s):
    r=np.random.default_rng(s); m=np.full((S,S),0,'f4'); L=[(S/2,S/2,2*np.pi*(k+r.uniform(-.3,.3))/9,r.uniform(.7,1.15)*S*.43,5.2) for k in range(9)]
    while L:
        px,py,a,l,w=L.pop(); n=int(l/3)
        for i in range(n):
            a+=r.normal(0,.17); px+=np.cos(a)*3; py+=np.sin(a)*3; k=1-i/n*.75; q=w*k
            if not(8<px<S-8 and 8<py<S-8): break
            x0,x1,y0,y1=int(px-q-2),int(px+q+3),int(py-q-2),int(py+q+3); yy,xx=np.mgrid[max(y0,0):y1,max(x0,0):x1]
            b=np.clip(q-np.hypot(xx-px,yy-py)+.5,0,1); t=m[max(y0,0):y1,max(x0,0):x1]; np.maximum(t,b[:t.shape[0],:t.shape[1]],out=t)
            if w>1.1 and r.random()<.075: L.append((px,py,a+r.choice([-1,1])*r.uniform(.45,1.0),(l-i*3)*r.uniform(.45,.8),w*k*.62))
    return m
yy,xx=np.mgrid[0:S,0:S]/S*2-1; rr=np.hypot(xx,yy); out=[]
import importlib
def f2(n,s,o=4): return fb(xx*.5+.5,yy*.5+.5,n,n,s,o)
for s in (4,9):
    m=ramas(s); hal=gaussian_filter(m,6)*1.5+gaussian_filter(m,20)*1.1; n=f2(26,200+s)
    d=np.clip(np.maximum(m,np.clip(hal*(.15+1.5*n)-.16,0,1)*.62)+np.clip(.15-rr,0,1)*6*(.4+n),0,1)*np.clip((1-rr)*8,0,1); out+=[d,np.clip(m+gaussian_filter(m,2.5)*.6,0,1)]
Image.fromarray((np.dstack([out[0],out[1],out[2],f2(30,300,3)])*255).astype('uint8'),'RGBA').save(D+'marca_rayo.png')
g=np.array([.30,.42,.10])
t=np.array([.30,.19,.10]); a=B[...,None]; col=g*(1-a)+t*(G[...,None]*1.7)*a; e=np.clip(R*2.2,0,1)[...,None]*.92; q=g*(1-e)+np.array([.03,.022,.015])*e
e2=np.clip(out[0]*2,0,1)[...,None]*.9; q2=g*(1-e2)+np.array([.03,.022,.015])*e2
im=lambda z:(np.clip(z,0,1)**(1/2.2)*255).astype('uint8')
Image.fromarray(np.vstack([im(col),im(q),im(q2)[::1,::1][:1024:2,::1]])).save('/tmp/pw/ras.png')
