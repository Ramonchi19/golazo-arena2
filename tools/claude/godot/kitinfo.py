#!/usr/bin/env python3
"""Máscara de uniforme de cada titán (copia de buildKitInfo de index.html).
Rojo = azul de la camiseta/short, verde = blanco. Caja del torso y rodilla medidas con los vértices en reposo.
uso: kitinfo.py modelos_dir salida_dir"""
import sys, os, io, json, struct, numpy as np
from PIL import Image
sys.path.insert(0, os.path.dirname(__file__))
def load(p):
    b=open(p,'rb').read();jl=struct.unpack('<I',b[12:16])[0];j=json.loads(b[20:20+jl]);bl=struct.unpack('<I',b[20+jl:24+jl])[0];return j,b[28+jl:28+jl+bl]
CT={5126:'f',5123:'H',5125:'I',5121:'B'};N={'SCALAR':1,'VEC2':2,'VEC3':3,'VEC4':4,'MAT4':16}
def acc(j,bin,i):
    a=j['accessors'][i];bv=j['bufferViews'][a['bufferView']];o=bv.get('byteOffset',0)+a.get('byteOffset',0);n=N[a['type']]
    st=bv.get('byteStride');dt=np.dtype('<'+CT[a['componentType']])
    if st and st!=dt.itemsize*n:
        raw=np.frombuffer(bin,dtype=np.uint8,count=st*a['count'],offset=o).reshape(a['count'],st)
        return raw[:,:dt.itemsize*n].copy().view(dt).reshape(a['count'],n)
    return np.frombuffer(bin,dtype=dt,count=a['count']*n,offset=o).reshape(a['count'],n)
src,dst=sys.argv[1],sys.argv[2];os.makedirs(dst,exist_ok=True);info={}
for f in sorted(os.listdir(src)):
    if not f.endswith('.glb'):continue
    cid=f[:-4];j,bin=load(os.path.join(src,f))
    imgs=j.get('images',[])
    if not imgs:continue
    bv=j['bufferViews'][imgs[0]['bufferView']];o=bv.get('byteOffset',0)
    im=Image.open(io.BytesIO(bin[o:o+bv['byteLength']])).convert('RGB').resize((512,512),Image.BILINEAR)
    px=np.asarray(im).astype(np.float32)/255;r,g,b=px[...,0],px[...,1],px[...,2]
    mx=px.max(-1);mn=px.min(-1);s=np.where(mx>0,(mx-mn)/np.maximum(mx,1e-9),0);d=np.maximum(mx-mn,1e-9)
    h=np.where(mx==r,((g-b)/d)%6,np.where(mx==g,(b-r)/d+2,(r-g)/d+4))/6;h=np.where(mx==mn,0,h);h=np.where(h<0,h+1,h)
    blue=(h>.55)&(h<.7)&(s>.45)&(mx>.2);white=(s<.16)&(mx>.78)
    ref=float((.299*r+.587*g+.114*b)[blue].mean()) if blue.any() else .35
    m=np.zeros((512,512,3),np.uint8);m[...,0]=blue*255;m[...,1]=white*255
    Image.fromarray(m).save(os.path.join(dst,cid+'_mask.png'))
    P=[];U=[]
    for me in j['meshes']:
        for pr in me['primitives']:
            if 'TEXCOORD_0' not in pr['attributes']:continue
            P.append(acc(j,bin,pr['attributes']['POSITION']));U.append(acc(j,bin,pr['attributes']['TEXCOORD_0']))
    P=np.concatenate(P).astype(np.float64);U=np.concatenate(U).astype(np.float64)
    H=P[:,1].max()
    xx=np.clip(np.floor(U[:,0]*512),0,511).astype(int);yy=np.clip(np.floor(U[:,1]*512),0,511).astype(int)
    mk=(blue|white)[yy,xx]
    sel=mk&(P[:,1]>H*.36)&(P[:,1]<H*.8);ys=np.sort(P[sel,1]);xs=np.sort(P[sel,0])
    low=P[mk&(P[:,1]<H*.5),1]
    q=lambda a,f:float(a[int(f*(len(a)-1))]) if len(a) else 0.0
    bz=q(ys,.03);L2=np.sort(low[low<bz]);knee=None;gap=0
    for i in range(1,len(L2)):
        gg=L2[i]-L2[i-1]
        if gg>gap and L2[i-1]>bz*.15 and L2[i]<bz*.97:gap=gg;knee=(L2[i]+L2[i-1])/2
    if gap<bz*.03:knee=bz*.55
    info[cid]={'box':[q(xs,.02),q(xs,.98),bz,q(ys,.985)],'ref':ref,'knee':float(knee)}
    print(cid,info[cid])
json.dump(info,open(os.path.join(dst,'kitinfo.json'),'w'),indent=0)
