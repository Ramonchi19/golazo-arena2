# honguitos del público sin manchas: rojo -> café, amarillo -> miel (decisión del 28 dic 2026: que no recuerden a nadie)
# necesita los originales en /tmp/hongoR_ok.jpg y /tmp/hongoA_ok.jpg
import os,json,numpy as np,cv2
# color por bioma (gorro R, gorro A) en BGR: contrasta con la grada de cada arena, sin rojo y sin manchas
PAL={'campo':((74,96,240),(30,190,245)),        # verde -> coral y amarillo
 'desierto':((176,166,16),(26,206,250)),         # piedra naranja -> turquesa y amarillo sol
 'playa':((206,160,22),(30,200,250)),           # selva oscura -> azul laguna y amarillo, mas el rosa hibisco (EXTRA)
 'volcan':((28,96,232),(24,190,245)),            # grada morada oscura -> naranja y amarillo
 'mansion':((40,206,150),(30,132,240)),          # morado azul -> lima y calabaza
 'tundra':((34,112,240),(44,38,206)),            # hielo azul -> mandarina y rojo cereza (el miel se perdía con las playeras amarillas)
 'bosque':((24,112,246),(60,214,250)),          # verde noche -> naranja y limon (el salmon parecia cabeza)
 'pueblo':((206,140,40),(30,184,240)),           # tejas -> azul cielo y mostaza
 'leyendas':((74,96,240),(30,190,245))}          # piedra cálida, vino y agua turquesa -> coral y amarillo
EXTRA={'playa_rosa':(118,74,252)}   # tercer gorro (hongoR) en arenas/gente/
COPIA={'bosque':16,'desierto':45,'leyendas':29,'mansion':30,'playa':33,'pueblo':17,'tundra':47,'volcan':34}
from scipy import ndimage as nd
m=json.load(open('arenas/gente/gente.json'))
def zona(nom,I,corte):
    s=[x for x in m['species'] if x['name']==nom][0];b=open('arenas/gente/%s.vat'%nom,'rb').read();o=s['off'];nv=s['nv'];g=lambda i,j,d:np.frombuffer(b[o[i]:o[j]],d)
    P=g(2,3,np.float32).reshape(-1,3);uv=g(3,4,np.float32).reshape(-1,2);ix=g(4,5,np.int32).reshape(-1,3);H,W=I.shape[:2];M=np.zeros((H,W),np.uint8);y=P[:,1];c=y.min()+(y.max()-y.min())*corte
    for t in ix:
        if y[t].mean()>c: cv2.fillConvexPoly(M,(uv[t]*[W,H]).astype(np.int32),255)
    return cv2.dilate(M,np.ones((5,5),np.uint8))>0
def hsv(I): q=cv2.cvtColor(np.clip(I,0,255).astype(np.uint8),cv2.COLOR_BGR2HSV).astype(int);return q[...,0],q[...,1],q[...,2]
def cierra(m,n):   # cerrar huecos sin perder la orilla de la imagen
    q=np.pad(m,n+2,mode='edge');return nd.binary_closing(q,iterations=n)[n+2:-n-2,n+2:-n-2]
def pinta(I,mk,col,l):
    a=cv2.GaussianBlur(mk.astype(np.float32),(0,0),1.0)[...,None];return I*(1-a)+np.array(col,np.float32)*l[...,None]*a
def rojo():
    I=cv2.imread('/tmp/hongoR_ok.jpg').astype(np.float32);M=zona('hongoR',I,.60);h,s,v=hsv(I);rojo=((h<9)|(h>168))&(s>120)&(v>80);bl=M&(((s<150)&(v>150))|(s<70)&(v>120));piel=M&(h>8)&(h<22)&(s>60)&(s<175)&(v>170)
    bl=bl&~piel;gorro=rojo|bl;ce=cierra(gorro,4)&(M|rojo)&~piel;k=I.shape[0]//512;nuc=nd.binary_opening(bl&M,iterations=3*k);ce|=nd.binary_dilation(nuc,iterations=17*k)&M&(v>150);ce=cierra(ce,2*k)&~((v<110)&~rojo);l=np.where(rojo,v/235.,.98);return I,ce,cv2.GaussianBlur(l.astype(np.float32),(0,0),3)
def amarillo():
    I=cv2.imread('/tmp/hongoA_ok.jpg').astype(np.float32);M=zona('hongoA',I,.62);h,s,v=hsv(I);am=(h>21)&(h<34)&(s>150)&(v>120);na=M&(h>8)&(h<=22)&(s>185)&(v>170);ce=cierra(am|na,4)&(am|na|M)&((h>8)&(s>140));l=np.where(am,v/245.,.97);return I,ce,cv2.GaussianBlur(l.astype(np.float32),(0,0),3)
for i,(I,ce,l) in enumerate((rojo(),amarillo())):
    for a,c in PAL.items():
        o=np.clip(pinta(I,ce,c[i],l),0,255).astype(np.uint8)
        if a=='campo': cv2.imwrite('arenas/gente/hongo%s.jpg'%'RA'[i],o,[1,95])
        else:
            f='arenas/%s_%d.png'%(a,COPIA[a]+(1-i));cv2.imwrite(f,cv2.resize(o,cv2.imread(f).shape[1::-1],interpolation=cv2.INTER_AREA))
I,ce,l=rojo()
for a,c in EXTRA.items(): cv2.imwrite('arenas/gente/hongo_%s.jpg'%a,np.clip(pinta(I,ce,c,l),0,255).astype(np.uint8),[1,95])
