# mantas.png (6 mantas de 4 m x .85 m que se repiten) y banderin.png del Pueblo (v378): campana y papel picado
import numpy as np,cv2
K=170;W,H=24*K,int(.85*K);im=np.zeros((H,W,3),np.uint8);h=lambda s:tuple(int(s[i:i+2],16) for i in(5,3,1))
C=[('#1f9c92','#f6ead2'),('#e8762c','#ffe3a0'),('#c23c78','#ffd9e2'),('#e9b53a','#8a3a22'),('#2f6fb4','#f6ead2'),('#b8402a','#ffe3a0')]
def campana(im,cx,cy,R,c):
    q=[(R*(.26+.10*np.sin(t*3)+.62*t**3),cy-R*.75+t*R*1.35) for t in np.linspace(0,1,30)];cv2.fillPoly(im,[np.int32([(cx-a,b) for a,b in q]+[(cx+a,b) for a,b in q[::-1]])],c,cv2.LINE_AA);cv2.circle(im,(int(cx),int(cy-R*.82)),int(R*.2),c,-1,cv2.LINE_AA);cv2.circle(im,(int(cx),int(cy+R*.78)),int(R*.22),c,-1,cv2.LINE_AA)
for i,(a,b) in enumerate(C):
    x0=i*4*K;p=im[:,x0:x0+4*K];p[:]=h(a);a2,b2=h(a),h(b);cv2.rectangle(p,(0,0),(4*K-1,9),b2,-1);cv2.rectangle(p,(0,H-10),(4*K-1,H),b2,-1);cv2.rectangle(p,(0,0),(5,H),tuple(int(v*.6) for v in a2),-1)
    if i%2==0:
        campana(p,2*K,H/2,48,b2)
        for s in(-1,1):
            for j in range(3): c=np.array([2*K+s*(120+j*78),H/2]);cv2.fillPoly(p,[np.int32([c+(0,-32),c+(26,0),c+(0,32),c+(-26,0)])],b2,cv2.LINE_AA);cv2.circle(p,tuple(int(v) for v in c),9,a2,-1,cv2.LINE_AA)
    else:
        for j in range(6):
            x=int((j+.5)*4*K/6);cv2.rectangle(p,(x-44,24),(x+44,88),b2,-1);[cv2.fillPoly(p,[np.int32([(x-44+q*29.4,87),(x-44+(q+1)*29.4,87),(x-44+(q+.5)*29.4,114)])],b2,cv2.LINE_AA) for q in range(3)];cv2.circle(p,(x,56),15,a2,-1,cv2.LINE_AA);[cv2.circle(p,(x+s*30,y),5,a2,-1,cv2.LINE_AA) for s in(-1,1) for y in(38,74)]
sh=(.80+.20*np.sin(np.linspace(.15,1,H)*np.pi*.55+.7))[:,None,None]+.05*np.sin(np.arange(W)/K*2*np.pi*1.5)[None,:,None];im=(im*sh).clip(0,255).astype(np.uint8);cv2.imwrite('arenas/mantas.png',cv2.resize(im,(2048,128),interpolation=cv2.INTER_AREA))
b=np.zeros((512,256,3),np.uint8);b[:]=h('#1f9c92');cv2.rectangle(b,(0,0),(255,511),h('#f0c850'),22);campana(b,128,205,84,h('#f6ead2'));b=(b*(.90+.12*np.sin(np.arange(256)/256*9))[None,:,None]).clip(0,255).astype(np.uint8);cv2.imwrite('arenas/banderin.png',cv2.resize(b,(128,256),interpolation=cv2.INTER_AREA));cv2.imwrite('/tmp/lam/ma.png',np.vstack([im[:,:im.shape[1]//2],im[:,im.shape[1]//2:]]))
