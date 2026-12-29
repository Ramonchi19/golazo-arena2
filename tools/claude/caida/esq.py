import json,os,numpy as np
from scipy.spatial.transform import Rotation as R
def q2r(q): q=np.asarray(q); return R.from_quat(np.concatenate([q[...,1:],q[...,:1]],-1))
class T:
    def __init__(s,id,d='/home/claude/caida/in'):
        j=json.load(open(f'{d}/{id}.json')); s.id=id; s.g=os.environ.get('GRUPO',{'gigante':'gra'}.get(id,j['grupo'])); s.esc=j['esc']; s.y0=j['y0']
        # esqueletos distintos: raíz extra, huesos sueltos, centímetros y espalda nombrada al revés
        Hh=j['huesos']; s.base=np.zeros(3); s.uni=1.; s.nom={}
        ih=[h[0] for h in Hh].index('Hips')
        if Hh[ih][1]>=0: s.base=np.array(Hh[Hh[ih][1]][3]); Hh[ih][3]=[a+b for a,b in zip(Hh[ih][3],s.base)]; Hh[ih][1]=-1
        quita=[k for k,h in enumerate(Hh) if h[1]<0 and k!=ih]
        if quita:
            rem={k:q for q,k in enumerate([k for k in range(len(Hh)) if k not in quita])}; assert not any(h[1] in quita for h in Hh)
            j['pb']=[b if b not in quita else ih for b in j['pb']]; j['pb']=[rem[b] for b in j['pb']]
            j['clips']={}; Hh=[[h[0],rem[h[1]] if h[1]>=0 else -1,*h[2:]] for k,h in enumerate(Hh) if k not in quita]
        if Hh[[h[0] for h in Hh].index('Hips')][3][1]>10:
            s.uni=100.
            for h in Hh: h[3]=[v/100 for v in h[3]]
            j['pts']=[[v/100 for v in p] for p in j['pts']]
        ns=[h[0] for h in Hh]
        if 'Spine02' in ns and Hh[ns.index('Spine02')][1]==ns.index('Hips'):
            for h in Hh:
                if h[0] in('Spine','Spine02'): h[0]={'Spine':'Spine02','Spine02':'Spine'}[h[0]]
            s.nom={'Spine':'Spine02','Spine02':'Spine'}
        j['huesos']=Hh
        s.n=[h[0] for h in j['huesos']]; s.ix={n:i for i,n in enumerate(s.n)}
        for a,b in [('Spine01','Spine1'),('Spine02','Spine2'),('neck','Neck')]:
            if a not in s.ix and b in s.ix: s.ix[a]=s.ix[b]
        s.pa=[h[1] for h in j['huesos']]; s.rq=np.array([h[2] for h in j['huesos']]); s.ro=np.array([h[3] for h in j['huesos']]); s.sc=np.array([h[4] for h in j['huesos']])
        s.P=np.array(j['pts']); s.B=np.array(j['pb']); s.clips=j['clips']
        s.Rl=[q2r(q).as_matrix() for q in s.rq]
        s.G0,s.O0=s.fk(s.Rl,s.ro[0])
        s.hr=s.ro[0].copy()
        s.sel={k:np.isin(s.B,[i for i in range(len(s.n)) if s.raiz(i,v)]) for k,v in dict(pI=['LeftUpLeg'],pD=['RightUpLeg'],bI=['LeftArm'],bD=['RightArm'],cab=['neck','Neck','Head']).items()}
        s.sel['tor']=~(s.sel['pI']|s.sel['pD']|s.sel['bI']|s.sel['bD']|s.sel['cab'])
        s.sel['pel']=np.isin(s.B,[0,s.ix['Spine']]); s.sel['pecho']=s.sel['tor']&~s.sel['pel']|s.sel['cab']
    def raiz(s,i,v):
        while i>=0:
            if s.n[i] in v: return True
            i=s.pa[i]
        return False
    def fk(s,Rl,hp):
        G=[None]*len(s.n); O=[None]*len(s.n)
        for i,p in enumerate(s.pa):
            if p<0: G[i]=Rl[i]; O[i]=np.asarray(hp,float)
            else: G[i]=G[p]@Rl[i]; O[i]=O[p]+G[p]@s.ro[i]
        return np.array(G),np.array(O)
    def pts(s,G,O): return (np.einsum('nij,nj->ni',G[s.B],s.P)+O[s.B])*s.esc+[0,s.y0,0]
