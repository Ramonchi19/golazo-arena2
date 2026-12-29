# v380 Leyendas: 1) texturas de las piezas de Tripo con piedra cálida, asientos vino y oro viejo -> arenas/extra/leyendas/t_*.jpg
# 2) mantas_leyendas.png: un emblema por mundo (balón, luna, campana, timón, sol, mamut, murciélago, volcán) y banderin_leyendas.png
import cv2,numpy as np
h=lambda s:np.array([int(s[i:i+2],16) for i in(5,3,1)],np.float32);pi,asi,oro=map(h,('#dcc3a0','#86283a','#c0923f'))
for k,n in((6,'grada'),(7,'arcos'),(17,'arco'),(23,'torre'),(24,'templo'),(25,'pantalla')):
    b=cv2.imread(f'arenas/leyendas_{k}.png')[...,:3];q=cv2.cvtColor(b,cv2.COLOR_BGR2HSV).astype(np.float32);H,S,V=q[...,0],q[...,1]/255,q[...,2]/255
    fu=((H<16)&(S>.6)&(V>.8)).astype(np.float32) if n=='torre' else ((H>98)&(H<125)&(V>.86)&(S>.22)&(S<.75)).astype(np.float32) if n=='arco' else H*0
    az=((H>98)&(H<160)&(S>.30)).astype(np.float32)*(1-fu);am=((H>14)&(H<34)).astype(np.float32)*np.clip((S-.12)/.30,0,1)*(1-fu);bl=np.clip((V-.38)/.25,0,1)*(1-az)*(1-am)*(1-fu)
    az,am,bl=[cv2.GaussianBlur(m,(0,0),.7)[...,None] for m in(az,am,bl)];re_=np.clip(1-az-am-bl,0,1);v=V[...,None]
    o=asi*np.clip(v/.80,.6,1.12)*az+oro*np.clip(v/.88,.35,1.15)*am+pi*np.clip(v/.96,0,1.03)*bl+b*re_;cv2.imwrite(f'arenas/extra/leyendas/t_{n}.jpg',o.clip(0,255).astype(np.uint8),[1,93])
c3=lambda s:tuple(int(x) for x in h(s));VI,CR,OR=c3('#86283a'),c3('#efe0c2'),c3('#d2a044');L=440
def base(): return np.zeros((L,L),np.uint8)
C=L//2;pol=lambda m,p,v=255:cv2.fillPoly(m,[np.int32([(C+a,C-b) for a,b in p])],v,cv2.LINE_AA);cir=lambda m,x,y,r,v=255,g=-1:cv2.circle(m,(int(C+x),int(C-y)),int(r),v,g,cv2.LINE_AA);lin=lambda m,a,b,g,v=255:cv2.line(m,(int(C+a[0]),int(C-a[1])),(int(C+b[0]),int(C-b[1])),v,g,cv2.LINE_AA)
P=lambda r,a:(r*np.cos(a),r*np.sin(a))
def balon():
    m=base();cir(m,0,0,165);pol(m,[P(62,np.pi/2+i*1.2566) for i in range(5)],0)
    for i in range(5): a=np.pi/2+i*1.2566;lin(m,P(62,a),P(118,a),13,0);pol(m,[P(118,a),P(150,a-.42),P(175,a-.36),P(175,a+.36),P(150,a+.42)],0)
    return m
def luna():
    m=base();cir(m,-10,0,165);cir(m,58,28,138,0);pol(m,[P(58 if i%2==0 else 26,np.pi/2+i*np.pi/5) for i in range(10)]);t=base();cv2.warpAffine(m,np.float32([[1,0,0],[0,1,0]]),(L,L),dst=t);return t
def campana():
    m=base();x=np.linspace(-1,1,60);pol(m,[(s*w,b) for s in(1,) for w,b in((-160,-95),(-128,-60),(-108,40),(-70,118),(0,145),(70,118),(108,40),(128,-60),(160,-95))]);cir(m,0,158,24);cir(m,0,-122,34);lin(m,(-118,-42),(118,-42),13,0);return m
def timon():
    m=base()
    for i in range(8): a=i*np.pi/4;lin(m,(0,0),P(172,a),24);cir(m,*P(172,a),17)
    cir(m,0,0,112,255,34);cir(m,0,0,42);cir(m,0,0,16,0);return m
def sol():
    m=base();cir(m,0,0,88)
    for i in range(12): a=i*np.pi/6;R=178 if i%2==0 else 142;pol(m,[P(104,a-.17),P(R,a),P(104,a+.17)])
    return m
def mamut():
    m=base();pol(m,[(-92,60),(-74,130),(0,165),(74,130),(92,60),(70,-20),(40,-60),(34,-150),(-34,-150),(-40,-60),(-70,-20)]);[cv2.ellipse(m,(C+s*118,C-62),(52,70),s*14,0,360,255,-1,cv2.LINE_AA) for s in(-1,1)]
    for s in(-1,1): lin(m,(s*92,110),(s*84,10),10,0);cir(m,s*40,48,13,0);cv2.ellipse(m,(C+s*98,C+48),(70,100),0,20 if s>0 else 60,120 if s>0 else 160,255,24,cv2.LINE_AA)
    for y in(-85,-112): lin(m,(-30,y),(30,y),8,0)
    return m
def murcielago():
    m=base();w=[(0,40),(34,70),(28,30),(80,66),(180,86),(172,20),(158,-46),(124,-14),(92,-62),(58,-22),(28,-70),(0,-108)];pol(m,w+[(-a,b) for a,b in w[::-1]]);[cir(m,s*15,22,8,0) for s in(-1,1)];return m
def volcan():
    m=base();pol(m,[(-175,-140),(-62,40),(-30,24),(0,44),(30,22),(62,40),(175,-140)]);pol(m,[(-34,24),(-20,-60),(0,-20),(14,-90),(34,24)],0)
    for x,y,r in((0,96,30),(-52,86,17),(56,92,20),(-20,150,15),(30,152,12)): cir(m,x,y,r)
    return m
im=np.zeros((L,16*L*3//3,3),np.uint8);W=int(L*3/.9);T=np.zeros((L,W*8,3),np.uint8)
for i,f in enumerate((balon,luna,campana,timon,sol,mamut,murcielago,volcan)):
    a,b=((VI,OR),(CR,VI))[i%2];p=np.zeros((L,W,3),np.uint8);p[:]=a;cv2.rectangle(p,(0,0),(W,24),b,-1);cv2.rectangle(p,(0,L-26),(W,L),b,-1);m=cv2.resize(f(),(L*88//100,)*2,interpolation=cv2.INTER_AREA).astype(np.float32)[...,None]/255;y0=(L-m.shape[0])//2;x0=W//2-m.shape[1]//2;q=p[y0:y0+m.shape[0],x0:x0+m.shape[1]];q[:]=(q*(1-m)+np.array(b)*m).astype(np.uint8)
    for s in(-1,1):   # rama de laurel a cada lado
        for k in range(6):
            X=W//2+s*(290+k*62)
            for o in(-1,1): cv2.ellipse(p,(int(X),int(L/2+o*34)),(40,15),-s*o*34,0,360,b,-1,cv2.LINE_AA)
        cv2.line(p,(W//2+s*262,L//2),(W//2+s*640,L//2),b,9,cv2.LINE_AA)
    cv2.rectangle(p,(0,0),(9,L),tuple(int(v*.55) for v in a),-1);T[:,i*W:(i+1)*W]=p
cv2.imwrite('arenas/mantas_leyendas.png',cv2.resize(T,(2048,128),interpolation=cv2.INTER_AREA));cv2.imwrite('/tmp/lam/mt.png',cv2.resize(np.vstack([T[:,:W*4],T[:,W*4:]]),(2000,300),interpolation=cv2.INTER_AREA))
b=np.zeros((512,256,3),np.uint8);b[:]=VI;cv2.rectangle(b,(0,0),(255,511),OR,22);cv2.fillPoly(b,[np.int32([(128+(84 if i%2==0 else 38)*np.cos(-np.pi/2+i*np.pi/5),170+(84 if i%2==0 else 38)*np.sin(-np.pi/2+i*np.pi/5)) for i in range(10)])],OR,cv2.LINE_AA)
cv2.imwrite('arenas/banderin_leyendas.png',cv2.resize(b,(128,256),interpolation=cv2.INTER_AREA))
