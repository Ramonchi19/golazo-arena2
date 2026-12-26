import numpy as np
from PIL import Image
P=340;D='/home/claude/ramonchi19/golazo-arena2/godot/vfx/'
for s,o in ((1,'fuego_a'),(2,'fuego_b')):
    H=np.zeros((2048,2048,4),'f4'); mx=0
    for f in range(36):
        a=np.fromfile(f's{s}/{f:03d}.raw','f4').reshape(P,P,4)
        y=(f//6)*341;x=(f%6)*341; H[y:y+P,x:x+P]=a
    # color premultiplicado, comprimido: se guarda c/(1+c*.5) en gamma
    c=H[...,:3]; c=np.clip(c/1.6,0,1)**(1/2.2)
    Image.fromarray((np.dstack([c,np.clip(H[...,3],0,1)])*255+.5).astype('uint8'),'RGBA').save(f'{D}{o}.png')
