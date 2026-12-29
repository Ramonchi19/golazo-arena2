# Desierto (v372): arena_fina.png (grano), piedra.png (sillares de la grada de Tripo, vista de arriba) y patron_templo.png (dibujo de la cancha)
import numpy as np,cv2
N=1024;rg=np.random.default_rng(3)
def per(s,sd):
    z=np.random.default_rng(sd).normal(0,1,(N,N));f=np.fft.fft2(z);q=np.fft.fftfreq(N)*N;a,b=np.meshgrid(q,q);z=np.fft.ifft2(f*np.exp(-(a*a+b*b)/(2*s**2))).real;return z/z.std()
R=per(150,1)*24+per(60,2)*13+per(14,3)*6;y=np.arange(N)[:,None]/N;x=np.arange(N)[None]/N
R+=7*np.sin(2*np.pi*(y*22+.35*per(4,4)*.4+.3*np.sin(2*np.pi*x*2)))   # rastrillado muy suave
cv2.imwrite('arenas/arena_fina.png',np.dstack([128+per(4,5)*34,128+per(90,6)*22,128+R]).clip(0,255).astype(np.uint8))
A=cv2.imread('/tmp/ref/hor_ad3d4e7e_arriba.png');k=2048/550;B=[]
for y0,y1 in((209,294),(301,385),(62,132),(134,202)):
    t=cv2.resize(A[int(y0*k):int(y1*k),int(16*k):int(538*k)],(512,128),interpolation=cv2.INTER_AREA);B.append(np.hstack([t,t[:,::-1]]))
o=np.vstack(B);mg=(o[...,0].astype(int)>o[...,1].astype(int)-14).astype(np.uint8);o=cv2.inpaint(o,cv2.dilate(mg,np.ones((7,7),np.uint8)),5,cv2.INPAINT_TELEA);cv2.imwrite('arenas/piedra.png',o)   # sin el fondo rosa de la foto
W,H=3456,2304;K=48;Y,X=np.mgrid[0:H,0:W].astype(np.float32);x=(X-1728)/K;z=(Y-1152)/K;g=np.full((H,W),152,np.float32)
P=lambda a,b:(int((1728+a*K)*16),int((1152+b*K)*16));capa=lambda:np.zeros((H,W),np.uint8)
fr=np.floor((np.abs(x)+2.5)/5.0).astype(int)%2;az=np.abs(z);g+=np.where(fr==1,-34,16)*(az<9.0)
# cenefa por los costados: franja lisa con pirámides escalonadas
ban=(az>=9.0);g[ban]=128;g[(az>=9.0)&(az<9.35)]=70;g[(az>=9.75)&(az<9.95)]=70;g[(az>=13.25)&(az<13.45)]=70
u=(np.abs(x)+1.6)%3.2-1.6;h=(az-10.25)/2.7;esc=np.floor(np.clip(h,0,.999)*4)/4;g[(h>=0)&(h<1)&(np.abs(u)<1.45*(1-esc))]=52;g[(h>=.05)&(h<.40)&(np.abs(u)<.34)]=150
def pol(m,q,v=255): cv2.fillPoly(m,[np.array([P(*p) for p in q],np.int32)],v,cv2.LINE_AA,4)
def eli(m,cx,cz,a,b,v=255,ang=0):
    t=np.linspace(0,2*np.pi,60);c,s=np.cos(ang),np.sin(ang);pol(m,[(cx+a*np.cos(q)*c-b*np.sin(q)*s,cz+a*np.cos(q)*s+b*np.sin(q)*c) for q in t],v)
for sx in(-1,1):   # sol relleno con rayos disparejos y una pirámide escalonada delante (la punta mira a la portería)
    m=capa();cx=sx*12.6;F=lambda q:[(cx+sx*a,b) for a,b in q]
    for i in range(2,11):
        t=np.pi*(i-6)/7.2;r=4.9 if i%2==0 else 4.15;c,s=np.cos(t),np.sin(t);e=.40
        pol(m,F([(c*2.75-s*e,s*2.75+c*e),(c*r-s*.10,s*r+c*.10),(c*r+s*.10,s*r-c*.10),(c*2.75+s*e,s*2.75-c*e)]))
    eli(m,cx,0,2.35,2.35)
    n=5
    for i in range(n):   # hueco alrededor de la pirámide y luego la pirámide
        x0=-4.6+i*.92;w=4.6-i*.92;pol(m,F([(x0-.35,-w-.35),(x0+.92+.35,-w-.35),(x0+.92+.35,w+.35),(x0-.35,w+.35)]),0)
    for i in range(n):
        x0=-4.6+i*.92;w=4.6-i*.92;pol(m,F([(x0,-w),(x0+.80,-w),(x0+.80,w),(x0,w)]))
    pol(m,F([(-4.7,-.42),(-2.9,-.42),(-2.9,.42),(-4.7,.42)]),0);g-=84*(m/255.)
g=np.clip(cv2.GaussianBlur(g,(0,0),1.3),0,255).astype(np.uint8);cv2.imwrite('arenas/patron_templo.png',g);cv2.imwrite('/tmp/lam/tem.png',cv2.resize(g,(1024,683),interpolation=cv2.INTER_AREA))
