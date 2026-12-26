import numpy as np
from PIL import Image
from scipy.ndimage import map_coordinates, gaussian_filter
rng=np.random.default_rng(11); S=1024
def ruido(q,n,sem,wrapx=False):
    r=np.random.default_rng(sem).random((n+2,n+2)).astype('f4')
    if wrapx: r[:,n]=r[:,0]; r[:,n+1]=r[:,1]
    return map_coordinates(r,[q[1]%1*n,q[0]%1*n],order=1,mode='wrap') if False else map_coordinates(r,[(q[1]%1)*n,(q[0]%1)*n],order=3)
def fbm(u,v,n,sem,oct=5,w=False): return sum(ruido((u,v),n*2**o,sem+o,w)*.5**o for o in range(oct))/sum(.5**o for o in range(oct))
y,x=np.mgrid[0:S,0:S].astype('f4')/S*2-1; r=np.hypot(x,y); a=np.arctan2(y,x)/(2*np.pi)+.5
out=[]
for sem in (3,57):
    wx=fbm(x*.5+.5,y*.5+.5,5,sem)-.5; wy=fbm(x*.5+.5,y*.5+.5,5,sem+20)-.5
    X=x+wx*.34; Y=y+wy*.34; R=np.hypot(X,Y); A=np.arctan2(Y,X)/(2*np.pi)+.5
    ang=fbm(A,np.full_like(A,.3),7,sem+40,3,True)            # largos distintos por lado
    ray=fbm(A,np.clip(R*.35,0,.99),26,sem+60,4,True)          # hebras que salen del centro
    borde=.50+.62*(ang-.28)
    d=(borde-R)*2.1+(ray-.5)*1.5*np.clip(R*1.6,0,1)+(fbm(x*.5+.5,y*.5+.5,24,sem+80,4)-.5)*.9
    d+=np.clip((.56-r)*3.2,0,1.3)*(.75+.5*ray)+np.clip(ray-.56,0,1)*np.clip(1.25-R*1.1,0,1)*2.6
    d=np.clip(d,0,1.2)/1.2*np.clip((1-r)*7,0,1); out.append(d)
br=np.abs(fbm(x*.5+.5,y*.5+.5,14,200,4)-.5)*2; br=np.clip(1-br*5,0,1)**1.5*np.clip(1.15-r*1.7,0,1)
G=fbm(x*.5+.5,y*.5+.5,30,300,3)
im=np.dstack([out[0],br,out[1],G]); Image.fromarray((np.clip(im,0,1)*255).astype('uint8'),'RGBA').save('/home/claude/ramonchi19/golazo-arena2/godot/vfx/quemado.png')
g=np.array([.30,.42,.10]); v=[]
for d in out:
    al=np.clip(d*2.2,0,1)[...,None]*.9; v.append(np.clip(g*(1-al)+np.array([.03,.022,.015])*al,0,1)**(1/2.2))
Image.fromarray((np.hstack(v)*255).astype('uint8')).resize((1200,600)).save('/tmp/pw/q.jpg')
