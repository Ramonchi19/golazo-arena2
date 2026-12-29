# mide los codos: cuánto se salen del eje en que dobla de verdad el codo (sus animaciones originales) y si doblan al revés
import sys,json
from movs import *
def eje_codo(t):
    r=[]
    for s in('Left','Right'):
        a,b=t.ix[s+'Arm'],t.ix[s+'ForeArm']; al=[]
        for fr in t.clips.values():
            for h,row in fr: al.append(R.from_matrix(t.G0[a]@q2r(row[b]).as_matrix()@t.Rl[b].T@t.G0[a].T).as_rotvec())
        al=np.array(al) if al else np.zeros((0,3)); al=al[np.linalg.norm(al,axis=1)>.5] if len(al) else al; r.append((n1((al/np.linalg.norm(al,axis=1)[:,None]).mean(0)) if len(al) else None,al))
    return r
if __name__=='__main__':
    for id in sys.argv[1].split(','):
        t=T(id); E=eje_codo(t); s=Lev(t); print(id,'eje real',[None if e[0] is None else np.round(e[0],2) for e in E],'el que uso',np.round(s.ec,2),'dispersion orig',[round(float(np.degrees(np.arccos(np.clip((a/np.linalg.norm(a,axis=1)[:,None])@e,-1,1))).mean())) if len(a) else None for e,a in E])
        for m in('arranca','frena','vuelta','corte'):
            dur,G,J,_,(X,Z,yw)=hornea_m(s,m); o=[]
            for q,l in enumerate(('Left','Right')):
                a,b=t.ix[l+'Arm'],t.ix[l+'ForeArm']; n=0; tot=0; ch=t.ix['Spine02']
                for i in range(len(G)):
                    U=G[i][a]@t.G0[a].T; F=G[i][b]@t.G0[b].T; u=U@n1(s.da[q]); f=F@n1(s.df[q]); C=G[i][ch]@t.G0[ch].T; fl=np.degrees(np.arccos(np.clip(u@f,-1,1)))
                    if fl<15: continue
                    d=f-u*(u@f); tot+=1; n+= (d@C[:,2]<0)      # el antebrazo debe doblar hacia el frente del pecho
                o.append('%d%%'%(100*n/max(tot,1)))
            print('  ',m,'codo doblado hacia atrás izq/der',o)
