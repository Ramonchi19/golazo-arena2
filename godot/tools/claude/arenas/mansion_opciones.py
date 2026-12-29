# calibra el césped de la Mansión: renderiza, mide centro y orilla y corrige los colores hasta llegar al tono medido en las referencias
import sys,re,subprocess,json,numpy as np,cv2
nom,ce,ob=sys.argv[1:4];lin=lambda c:np.where(np.array(c)<=.04045,np.array(c)/12.92,((np.array(c)+.055)/1.055)**2.4);srg=lambda c:np.where(c<=.0031308,c*12.92,1.055*np.clip(c,0,None)**(1/2.4)-.055)
h=lambda s:lin([int(s[i:i+2],16)/255 for i in(1,3,5)]);x=lambda c:'#%02x%02x%02x'%tuple(int(round(v*255)) for v in np.clip(srg(np.clip(c,0,1)),0,1))
A=h(ce)*.8;S=h(ob)*.8;src=open('/tmp/arena_v.gd').read();i=src.index('const MANSION_N');p=src.index('\t"pasto": {',i);e=src.index('\n',p)
for it in range(int(sys.argv[4]) if len(sys.argv)>4 else 3):
    n='\t"pasto": {"fino": true, "fibra": "res://arenas/pasto_matas.png", "pasto_a": "%s", "pasto_b": "%s", "fibra_k": 0.46, "fibra_m": 4.0, "tono_k": 0.45, "capa2": 0.15, "linea_p": 2.0, "emb_p": 0.55, "filo_k": 0.0, "c_line": "#f2f2f8", "amb": "#dce4f4", "amb_k": 0.42, "sol": "#f4f6ff", "sol_k": 0.60, "emblema": "res://arenas/patron_mansion_menta.png", "seco_k": 0.90, "nieve_col": "%s", "borde_k": 0.10, "esquina_k": 0.10, "centro_k": 0.0, "lava_k": 0.22, "lava_col": "#d860ff", "brillo_col": "#d0f0e8", "brillo_k": 0.03, "poda_k": 0.0, "grava_k": 0.0, "pozo_k": 0.0, "orilla_l": 0.62, "lineas": "res://arenas/pueblo_1.png", "grosor": Vector2(0.0009, 0.0014)}}'%(x(A),x(A*.46),x(S))
    open('scripts/arena.gd','w').write(src[:p]+n+src[e:]);subprocess.run(['bash','/tmp/bo.sh',nom,'10,25,25,11,0,-1;14,2.6,3,30,.8,-3','mansion'],stdout=subprocess.DEVNULL)
    I=cv2.imread(f'/tmp/ref/{nom}_l0.png');m=lambda y0,y1,x0,x1:np.median(I[y0:y1,x0:x1].reshape(-1,3),0)[::-1]/255
    c,o=m(540,600,1060,1160),m(395,440,1320,1400);print(it,x(A),x(S),'mide',x(lin(c)),x(lin(o)),flush=True)
    A=A*np.clip(h(ce)/np.maximum(lin(c),.01),.6,1.6);S=S*np.clip(h(ob)/np.maximum(lin(o),.01),.6,1.6)
