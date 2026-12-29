# Mansión: patron_mansion_menta.png = el MISMO dibujo de patron_mansion.png (canal R, sin cambios)
# + canal G: dónde el pasto se aclara a menta (hacia porterías y orillas; el centro queda azul verdoso)
import numpy as np,cv2
a=cv2.imread('arenas/patron_mansion.png');H,W=a.shape[:2];K=48;Y,X=np.mgrid[0:H,0:W].astype(np.float32);x=(X-W/2)/K;z=(Y-H/2)/K
rg=np.random.default_rng(12);r=lambda s,q:(lambda a:a/a.std())(cv2.resize(cv2.GaussianBlur(rg.normal(0,1,(H//s,W//s)).astype(np.float32),(0,0),q),(W,H),interpolation=cv2.INTER_CUBIC))
d=np.clip((np.abs(x)-8.)/15.,0,1.1)**1.2*.95+np.maximum((np.abs(z)-8.)/9.,0)**1.4*.45
q=np.clip(.16+.62*np.clip(d,0,1.05)+r(24,10)*.03+r(8,5)*.015,0,1);cv2.imwrite('arenas/patron_mansion_menta.png',np.dstack([a[...,0]*0,(q*255).astype(np.uint8),a[...,2]]))
