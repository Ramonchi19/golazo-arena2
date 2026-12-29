# Volcán: patron_volcan_seco.png = el MISMO dibujo de patron_volcan.png (canal R, sin cambios: el usuario pidió que se quede)
# + canal G: pasto que se tuesta poco a poco hacia orillas y porterías
import numpy as np,cv2
a=cv2.imread('arenas/patron_volcan.png');H,W=a.shape[:2];K=48;Y,X=np.mgrid[0:H,0:W].astype(np.float32);x=(X-W/2)/K;z=(Y-H/2)/K
rg=np.random.default_rng(11);r=lambda s,q:(lambda a:a/a.std())(cv2.resize(cv2.GaussianBlur(rg.normal(0,1,(H//s,W//s)).astype(np.float32),(0,0),q),(W,H),interpolation=cv2.INTER_CUBIC))
d=np.maximum((np.abs(x)-11.)/21.,0)**1.5*.85+np.maximum((np.abs(z)-7.)/10.,0)**1.6*.75
q=np.clip(.16+.62*np.clip(d,0,1.05)+r(24,10)*.035+r(8,5)*.018,0,1)
cv2.imwrite('arenas/patron_volcan_seco.png',np.dstack([a[...,0]*0,(q*255).astype(np.uint8),a[...,2]]))
print(np.percentile(a[...,2],[1,25,50,75,99]))
