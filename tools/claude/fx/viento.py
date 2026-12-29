import numpy as np
from PIL import Image
from scipy.ndimage import map_coordinates
W,H=512,512
def rn(u,v,nx,ny,s):
    g=np.random.default_rng(s).random((ny,nx)).astype('f4'); return map_coordinates(g,[(v%1)*ny,(u%1)*nx],order=3,mode='grid-wrap')
def fb(u,v,nx,ny,s,o): return sum(rn(u,v,nx*2**k,ny*2**k,s+k)*.55**k for k in range(o))/sum(.55**k for k in range(o))
y,x=np.mgrid[0:H,0:W]/512.
w=fb(x,y,4,4,1,3)-.5
R=fb(x+w*.10,y+w*.10,3,22,10,4); G=fb(x,y,6,6,30,5); B=fb(x+w*.1,y+w*.06,5,48,50,3)
n=lambda a:np.clip((a-np.percentile(a,2))/(np.percentile(a,98)-np.percentile(a,2)),0,1)
Image.fromarray((np.dstack([n(R),n(G),n(B)])*255).astype('uint8')).save('/home/claude/ramonchi19/golazo-arena2/godot/vfx/viento.png')
