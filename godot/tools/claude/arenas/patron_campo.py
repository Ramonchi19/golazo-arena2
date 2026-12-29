# dibujo podado de Entrenamiento: 48 px por metro, centro (1728,1152), x = hacia las porterías
import numpy as np,cv2
W,H=3456,2304; K=48; im=np.full((H,W),128,np.uint8); S=4
P=lambda x,z:(int((1728+x*K)*16),int((1152+z*K)*16))
def pol(pts,v): cv2.fillPoly(im,[np.array([P(*p) for p in pts],np.int32)],v,cv2.LINE_AA,4)
def disco(x,z,r,v): cv2.circle(im,P(x,z),int(r*K*16),v,-1,cv2.LINE_AA,4)
for i in range(-10,10):   # franjas de corte de 4 m
    pol([(i*4,-24),(i*4+4,-24),(i*4+4,24),(i*4,24)],112 if i%2 else 146)
# marco claro/oscuro que sigue la orilla
def marco(d,w,v):
    m=np.zeros_like(im); 
    for dd,vv in((d,255),(d+w,0)):
        r=max(.5,7-dd); hx,hz=32-dd,16-dd; pts=[]
        for cx,cz,a0 in((hx-r,hz-r,0),(-(hx-r),hz-r,90),(-(hx-r),-(hz-r),180),(hx-r,-(hz-r),270)):
            for a in range(0,91,5): t=np.radians(a0+a); pts.append((cx+r*np.cos(t),cz+r*np.sin(t)))
        cv2.fillPoly(m,[np.array([P(*p) for p in pts],np.int32)],vv,cv2.LINE_AA,4)
    k=m.astype(float)/255; return np.clip(im*(1-k)+v*k,0,255).astype(np.uint8)
im=marco(1.5,1.1,78)
# estrella-engrane al centro: rombo grande con filo
pol([(8.0,0),(0,9.0),(-8.0,0),(0,-9.0)],70); pol([(7.1,0),(0,8.0),(-7.1,0),(0,-8.0)],168)
def balon(x,z,R):
    disco(x,z,R+.55,58); disco(x,z,R,200)
    def pent(cx,cz,r,a): return [(cx+r*np.cos(a+i*2*np.pi/5),cz+r*np.sin(a+i*2*np.pi/5)) for i in range(5)]
    m0=im.copy(); sg=1 if x>0 else -1; a0=0 if sg>0 else np.pi
    pol(pent(x,z,R*.36,a0),58)
    for i in range(5):
        a=a0+i*2*np.pi/5; cv2.line(im,P(x+R*.34*np.cos(a),z+R*.34*np.sin(a)),P(x+R*.72*np.cos(a),z+R*.72*np.sin(a)),58,int(.24*K),cv2.LINE_AA,4)
        b=a; q=[(x+R*.70*np.cos(b),z+R*.70*np.sin(b)),(x+R*.90*np.cos(b-.30),z+R*.90*np.sin(b-.30)),(x+R*1.02*np.cos(b-.24),z+R*1.02*np.sin(b-.24)),(x+R*1.02*np.cos(b+.24),z+R*1.02*np.sin(b+.24)),(x+R*.90*np.cos(b+.30),z+R*.90*np.sin(b+.30))]; pol(q,58)
        for s in(-1,1): c=a+s*np.pi/5; cv2.line(im,P(x+R*.90*np.cos(a+s*.30),z+R*.90*np.sin(a+s*.30)),P(x+R*.74*np.cos(c),z+R*.74*np.sin(c)),58,int(.18*K),cv2.LINE_AA,4)
balon(14.6,0,5.0); balon(-14.6,0,5.0)
for sx in(-1,1):
    for sz in(-1,1):
        for i in range(3):   # flechas hacia la portería
            x=sx*(5.2+i*2.5); z=sz*9.6; v=(54,200,54)[i]
            pol([(x,z-1.9),(x+sx*1.1,z-1.9),(x+sx*2.5,z),(x+sx*1.1,z+1.9),(x,z+1.9),(x+sx*1.4,z)],v)
        for i in range(2):   # bloques inclinados junto a las áreas
            x=sx*(15.4+i*4.6); z=sz*9.9; pol([(x-1.9+sx*.5,z-1.35),(x+1.9+sx*.5,z-1.35),(x+1.9-sx*.5,z+1.35),(x-1.9-sx*.5,z+1.35)] if sz>0 else [(x-1.9-sx*.5,z-1.35),(x+1.9-sx*.5,z-1.35),(x+1.9+sx*.5,z+1.35),(x-1.9+sx*.5,z+1.35)],(200,58)[i])
im=cv2.GaussianBlur(im,(0,0),1.2)
cv2.imwrite('/home/claude/ramonchi19/golazo-arena2/godot/arenas/patron_club.png',im); cv2.imwrite('/tmp/ref/pcl.png',cv2.resize(im,(1152,768),interpolation=cv2.INTER_AREA))
# letrero luminoso (textura que corre)
from PIL import Image,ImageDraw,ImageFont
I=Image.new('L',(2048,128),0); D=ImageDraw.Draw(I); F=ImageFont.truetype('/home/claude/ramonchi19/golazo-arena2/godot/ui/LilitaOne.ttf',92); x=20
for t in('TITAN CRASHERS','GOLAZO','ENTRENAMIENTO'):
    D.text((x,62),t,font=F,fill=255,anchor='lm'); x+=D.textlength(t,font=F)+60
    D.polygon([(x,30),(x+34,64),(x,98),(x+16,64)],fill=255); D.polygon([(x+36,30),(x+70,64),(x+36,98),(x+52,64)],fill=255); x+=120
print(x); I=I.crop((0,0,int(x),128)).resize((2048,128)); I.save('/home/claude/ramonchi19/golazo-arena2/godot/arenas/letrero_club.png')
