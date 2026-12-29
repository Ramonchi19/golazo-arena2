# Tundra: patron_fortaleza.png. Canal R = dibujo del césped (franjas, mamut relleno, trenza nórdica); canal G = nieve de las orillas
import numpy as np,cv2
from scipy.interpolate import splprep,splev
W,H=3456,2304;K=48;Y,X=np.mgrid[0:H,0:W].astype(np.float32);x=(X-1728)/K;z=(Y-1152)/K;g=np.full((H,W),150,np.float32)
g+=np.where(np.floor((np.abs(x)+2.5)/5.0).astype(int)%2==1,-24,16)
capa=lambda:np.zeros((H,W),np.uint8);P=lambda a,b:(int((1728+a*K)*16),int((1152+b*K)*16))
def pol(m,q,v): cv2.fillPoly(m,[np.array([P(*p) for p in q],np.int32)],v,cv2.LINE_AA,4)
def curva(q,cer=True,n=220):
    q=np.array(q,float);q=np.vstack([q,q[:1]]) if cer else q;t,_=splprep(q.T,s=0,per=cer);return np.array(splev(np.linspace(0,1,n),t)).T
esp=lambda q:q+[(-a,b) for a,b in q[::-1] if abs(a)>1e-6]
for sx in(-1,1):   # cabeza de mamut de frente (a = a lo ancho, b = hacia arriba); arriba mira a la portería
    m=capa();cx=sx*12.4;F=lambda q:[(cx+sx*b*1.16,a*1.16) for a,b in q]
    pol(m,F(curva(esp([(0,4.7),(.75,4.35),(1.35,3.5),(2.15,2.9),(2.45,1.7),(2.2,.5),(1.55,-.6),(.95,-1.5)]))),255)            # cráneo con copete
    for s in(-1,1):
        pol(m,F([(s*a,b) for a,b in curva([(2.0,2.3),(3.2,2.55),(4.05,1.7),(3.85,.45),(3.0,-.25),(2.2,.35)])]),255)             # oreja
        pol(m,F([(s*a,b) for a,b in curva([(1.98,2.25),(2.32,1.4),(2.12,.35),(1.98,.35),(2.12,1.4),(1.84,2.25)])]),0)              # separación de la oreja
    pol(m,F(curva([(-.98,-.6),(-.86,-2.2),(-.66,-3.7),(-.1,-4.75),(.85,-4.95),(1.35,-4.35),(1.0,-3.95),(.55,-4.2),(.5,-3.4),(.82,-2.0),(.98,-.6),(0,-.1)])),255)   # trompa
    for s in(-1,1):   # colmillo claro con su hueco oscuro alrededor
        L=curva([(1.15,-.75),(1.75,-2.1),(2.75,-3.0),(3.95,-2.85),(4.55,-1.75),(4.45,-.75)],False,80);T=np.gradient(L,axis=0);N=np.stack([-T[:,1],T[:,0]],1)/np.linalg.norm(T,axis=1)[:,None]
        for gr,v in((.36,0),(0,255)):
            w=(np.linspace(1,0,80)**.6*.40+gr)[:,None];q=np.vstack([L+N*w,(L-N*w)[::-1]]);pol(m,F([(s*a,b) for a,b in q]),v)
        pol(m,F([(s*(1.05+.30*np.cos(t)),1.35+.22*np.sin(t)) for t in np.linspace(0,6.28,24)]),0)                                  # ojo
        pol(m,F([(s*.35,2.05),(s*1.75,2.55),(s*1.72,2.25),(s*.42,1.78)]),0)                                                      # ceja
    for k in range(4): b=-1.35-k*.68;h=.74-k*.05;pol(m,F([(-h,b),(h,b),(h*.98,b-.13),(-h*.98,b-.13)]),0)                          # anillos de la trompa
    g-=78*(m/255.)
m=capa()   # trenza nórdica por los costados: dos cintas que pasan una sobre otra
for s in(-1,1):
    zc=s*11.4;pa=3.6;U=np.linspace(-26.1,26.1,1600);y=[lambda u,f=f:zc+1.0*np.sin(2*np.pi*u/pa*.5+f) for f in(0,np.pi)]
    def cinta(f,u0,u1,gr,v):
        u=U[(U>=u0)&(U<=u1)];q=np.stack([u,y[f](u)],1);T=np.gradient(q,axis=0);N=np.stack([-T[:,1],T[:,0]],1)/np.linalg.norm(T,axis=1)[:,None];pol(m,np.vstack([q+N*gr,(q-N*gr)[::-1]]),v)
    cinta(0,-26.1,26.1,.27,255);cinta(1,-26.1,26.1,.27,255)
    for k in range(-7,8):
        c=k*pa;f=k%2
        if abs(c)<25.6: cinta(f,c-.95,c+.95,.44,0);cinta(f,c-1.0,c+1.0,.27,255)
        d=c+pa/2
        if abs(d)<25.6: pol(m,[(d-.34,zc),(d,zc-.34),(d+.34,zc),(d,zc+.34)],255)
g-=52*(m/255.)
rg=np.random.default_rng(6);r=lambda s,q:(lambda a:a/a.std())(cv2.resize(cv2.GaussianBlur(rg.normal(0,1,(H//s,W//s)).astype(np.float32),(0,0),q),(W,H),interpolation=cv2.INTER_CUBIC))
dx=np.maximum(np.abs(x)-25.,0);dz=np.maximum(np.abs(z)-9.,0);bo=7.-np.hypot(dx,dz);n=.75+r(16,9)*.75+r(8,5)*.28;nie=np.clip((n-bo)*.55+.5,0,1);a=np.clip((np.abs(x)-24.5)/4,0,1);b=np.clip((8.2-np.abs(z))/3.4,0,1);q=a*a*(3-2*a)*b*b*(3-2*b);nie*=1-.85*q   # bordo de nieve irregular, sin tapar la portería
g=np.clip(cv2.GaussianBlur(g,(0,0),1.2),0,255);o=np.dstack([g*0,nie*255,g]).astype(np.uint8);cv2.imwrite('arenas/patron_fortaleza.png',o);cv2.imwrite('/tmp/lam/fo.png',cv2.resize(np.clip(g+nie*140,0,255).astype(np.uint8),(1200,800),interpolation=cv2.INTER_AREA))

# v379: nieve_piso.png y hielo_piso.png (512, se repiten)
import numpy as np,cv2
rg=np.random.default_rng(4);N=512
def ruido(n):
    a=np.tile(rg.random((n,n)).astype(np.float32),(3,3));return cv2.resize(a,(N*3,N*3),interpolation=cv2.INTER_CUBIC)[N:2*N,N:2*N]
h=lambda s:np.array([int(s[i:i+2],16) for i in(5,3,1)],float)
v=np.clip((.5*ruido(4)+.32*ruido(9)+.18*ruido(24)-.3)/.4,0,1)[...,None];cv2.imwrite('arenas/nieve_piso.png',(h('#c2d8f2')*(1-v)+h('#f4f9ff')*v).astype(np.uint8))
v=np.clip((.6*ruido(3)+.4*ruido(7)-.25)/.5,0,1)[...,None];im=h('#2f7cc0')*(1-v)+h('#79c0ea')*v
pts=np.concatenate([(rg.random((11,2))*N)+[dx*N,dy*N] for dx in(-1,0,1) for dy in(-1,0,1)]);yy,xx=np.mgrid[0:N,0:N];wx=xx+14*(ruido(12)-.5);wy=yy+14*(ruido(12)-.5)
d=np.sort(np.stack([np.hypot(wx-a,wy-b) for a,b in pts]),0);e=d[1]-d[0];k=np.clip(1-e/3.2,0,1)[...,None];k2=np.clip(1-e/26,0,1)[...,None]*.28
im=im*(1-k2)+h('#a8dcf6')*k2;im=im*(1-k*.85)+h('#eefaff')*k*.85;cv2.imwrite('arenas/hielo_piso.png',im.clip(0,255).astype(np.uint8))
