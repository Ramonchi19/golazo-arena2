# portero con vida: se vence antes del tiro, contrapié y reacción al gol. Mismo motor que cerca.py (pies planeados; torso, brazos y cabeza con MuJoCo)
# más manos que buscan un punto (pasto, cabeza).  python3 vida.py ver id f | hornea carpeta ids
import sys; ARG=sys.argv[:]; sys.argv=['x','nada']
S=open('/home/claude/caida/cerca.py').read().split("TODAS=")[0].replace("import sys; ARG=sys.argv[:]; sys.argv=['x','nada']","")
S=S.replace("            mujoco.mj_step(m,d)\n","            for f_ in P.get('man',[]): f_(tt,m,d,bid,M,L)\n            mujoco.mj_step(m,d)\n")
exec(S); S2=open('/home/claude/caida/cerca.py').read(); exec(S2[S2.index("def guarda("):S2.index("if __name__=='__main__' and ARG[1]=='hornea'")])
GU=dict(esp=(24,0,0),cab=(-30,0,0),hI=(20,44,-20),kI=50,hD=(20,44,-20),kD=50)
def jala(s,t0,t1,obj,k=900.):
    """la mano s busca obj(tt,...) entre t0 y t1"""
    def f(tt,m,d,bid,M,L):
        w=np.clip((tt-t0)/.14,0,1)*np.clip((t1-tt)/.16,0,1)
        if w<=0: return
        b=bid[s+'Hand']; p=obj(tt,m,d,bid,M,L); v=np.zeros(6); mujoco.mj_objectVelocity(m,d,mujoco.mjtObj.mjOBJ_BODY,b,v,0); F=w*.012*M.M*(k*(p-d.xpos[b])-2*k**.5*.9*v[3:]); n=np.linalg.norm(F); mx=9*M.M
        d.xfrc_applied[b,:3]+=F*min(1,mx/max(n,1e-6))
    return f
def suelo(tt,m,d,bid,M,L):
    # el pasto empuja manos y antebrazos: nunca lo atraviesan
    for q,s in enumerate(('Left','Right')):
        b=bid[s+'Hand']; X=d.xmat[b].reshape(3,3); hm=L.altomano(q,X)+.02; y=d.xpos[b][1]-hm
        if y<.10: v=np.zeros(6); mujoco.mj_objectVelocity(m,d,mujoco.mjtObj.mjOBJ_BODY,b,v,0); d.xfrc_applied[b,1]+=min(40*M.M,max(0,.014*M.M*(4200*max(0,.10-y)*(1 if y<0 else .35)-75*min(0,v[4]))))
def plan(M,L,fam,alt,at):
    al=L.Lt+L.Ls; ax=L.w*2.; hi=(L.kr+L.Lt*.985)/L.Jr[1]; V=lambda *a:np.array(a,float); y0=.765; z0=-.055*L.H; c={}; man=[]; bz=-L.Ls*.92
    if fam=='listo':
        # ve que le van a tirar: carga, brinquito, cae abierto y bajo de frente al balón y se queda en las puntas, rebotando, con las manos listas. De 1.40 a 2.30 s se repite
        T_=2.36; PJ=json.load(open('/home/claude/caida/listo_poses.json')); PO,PC=PJ['listo'],PJ['cerr']; q0=ax*1.12; S=.17*al; w_=2*np.pi/.45; ts=np.arange(.50,T_+.001,.045); g2=lambda p,e,h,cy=0,ey=0:dict(p,esp=(p['esp'][0]+e,ey,0),cab=(p['cab'][0]-e*.6,cy,0),hI=[p['hI'][0]+h]+p['hI'][1:],kI=p['kI']+h,hD=[p['hD'][0]+h]+p['hD'][1:],kD=p['kD']+h)
        sw=lambda t_:np.sin(w_*.5*(t_-.5))
        c['x']=[(0,0),(.40,0)]+[(a,.055*al*sw(a)) for a in ts]; c['y']=[(0,y0),(.11,.675),(.23,.800),(.36,.572)]+[(a,.622+.028*np.cos(w_*(a-.5))) for a in ts]; c['z']=[(0,z0),(.36,.05*al),(T_,.05*al)]
        c['pp']=[(0,23),(.11,31),(.23,20),(.36,34)]+[(a,29-2.5*np.cos(w_*(a-.5))) for a in ts]; c['rp']=[(0,0),(.40,0)]+[(a,-3.6*sw(a)) for a in ts]; c['yp']=[(0,0),(.40,0)]+[(a,-3.0*sw(a-.05)) for a in ts]
        for q,g in((0,1),(1,-1)):
            X=g*(q0+S); P_=[(0,V(g*q0,0,0)),(.15,V(g*q0,0,0)),(.24,V(g*(q0+.5*S),.075*al,.02*al)),(.335,V(X,0,.03*al)),(.50,V(X,0,.03*al))]; C_=[(0,0),(.11,4),(.17,26),(.27,8),(.335,14),(.40,2),(.50,12)]
            for n_ in range(4):   # pasitos en su lugar: un pie y luego el otro
                b0=.50+.45*n_+.0
                if (n_%2)==q: P_+=[(b0+.02,V(X,0,.03*al)),(b0+.10,V(X,.030*al,.03*al)),(b0+.19,V(X,0,.03*al))]
                C_+=[(b0+.10,20 if (n_%2)==q else 12),(b0+.225,5),(b0+.44,12)]
            P_+=[(T_,V(X,0,.03*al))]; c['pi%d'%q]=P_; c['pc%d'%q]=C_+[(T_,12)]
        K=[(0,g2(PC,0,0),1.),(.11,g2(PC,7,-16),1.4),(.23,g2(PC,-6,4),1.6),(.37,g2(PO,8,-8),1.9),(.50,g2(PO,-3,5),1.4)]
        for n_ in range(4): sg=1 if n_%2==0 else -1; b0=.50+.45*n_; K+=[(b0+.225,g2(PO,4,-6,3*sg,3*sg),1.2),(b0+.45,g2(PO,-3,6,0,0),1.2)]
        K+=[(T_+.2,g2(PO,-3,6),1.2)]
    elif fam=='vence':
        # con todo el cuerpo: carga en la pierna contraria, paso abierto y bajo, cae con peso, rebota agachado tapando arco y regresa empujándose
        T_=2.05; PJ=json.load(open('/home/claude/caida/vence_poses.json')); PO,P2=PJ['vence'],PJ['vence2']; q0=ax*1.12; S=.52*al
        c['x']=[(0,0),(.12,-.09*al),(.24,.10*al),(.38,.40*al),(.54,.345*al),(.80,.375*al),(1.04,.345*al),(1.26,.37*al),(1.44,.22*al),(1.62,.03*al),(1.80,-.02*al),(T_,0)]
        c['y']=[(0,y0),(.12,.69),(.24,.715),(.39,.565),(.54,.635),(.70,.590),(.86,.630),(1.04,.588),(1.18,.622),(1.30,.590),(1.48,.70),(1.62,.735),(1.76,.715),(T_,y0)]
        c['z']=[(0,z0),(.38,.03*al),(1.28,.03*al),(1.65,z0),(T_,z0)]; c['pp']=[(0,23),(.12,28),(.38,28),(.56,24),(1.26,27),(1.55,20),(T_,23)]
        c['rp']=[(0,0),(.12,4),(.26,-4),(.40,-12),(.56,-7),(.80,-10),(1.04,-7),(1.26,-9),(1.5,3),(1.7,0),(T_,0)]; c['yp']=[(0,0),(.12,6),(.38,-18),(.56,-13),(1.26,-15),(1.55,3),(T_,0)]
        L1=q0+S; c['pi0']=[(0,V(q0,0,0)),(.12,V(q0,0,0)),(.23,V(q0+.5*S,.085*al,.05*al)),(.34,V(L1,0,.10*al)),(1.32,V(L1,0,.10*al)),(1.45,V(q0+.45*S,.075*al,.04*al)),(1.58,V(q0,0,0)),(T_,V(q0,0,0))]; c['pc0']=[(0,0),(.12,12),(.24,-6),(.36,0),(1.24,0),(1.34,14),(1.5,2),(1.58,0),(T_,0)]
        c['pi1']=[(0,V(-q0,0,0)),(T_,V(-q0,0,0))]; c['pc1']=[(0,0),(.12,0),(.30,20),(.42,30),(.56,24),(.8,28),(1.04,24),(1.26,28),(1.5,6),(1.62,0),(T_,0)]
        m2=lambda e,g,h=0:dict(PO,esp=(PO['esp'][0]+e,PO['esp'][1],PO['esp'][2]),cab=(PO['cab'][0]-e*.5,PO['cab'][1]+g,PO['cab'][2]),kI=PO['kI']+h,hI=[PO['hI'][0]+h*.5]+PO['hI'][1:],hD=[PO['hD'][0]-h*.8]+PO['hD'][1:],kD=PO['kD']+h)
        K=[(0,dict(P2,esp=(24,0,0),cab=(-30,0,0)),1.),(.12,dict(P2,esp=(30,5,3),cab=(-30,-4,0),kI=P2['kI']+22,kD=P2['kD']+16),1.4),(.26,P2,1.5),(.42,m2(-3,0,-6),1.7),(.58,m2(3,0,8),1.2),(.78,m2(-1,3,-4),1.1),(.98,m2(4,-1,8),1.1),(1.18,m2(0,2,-3),1.1),(1.32,m2(5,0,6),1.2),(1.58,P2,1.2),(T_,P2,1.)]
    elif fam=='contra':
        # empuja, paso largo al lado equivocado, la mano frena en el pasto, voltea a ver el balón, AGUANTA, y se levanta empujándose
        T_=2.70; F=.36*al; PO=json.load(open('/home/claude/caida/contra_poses.json')); G0=dict(esp=(24,0,0),cab=(-30,0,0),hI=(-20,32,-58),kI=36,hD=(-20,32,-58),kD=36)
        c['x']=[(0,0),(.07,-.04*al),(.17,.10*al),(.30,.40*al),(.44,.60*al),(.60,.555*al),(.80,.53*al),(1.15,.535*al),(1.42,.56*al),(1.62,.47*al),(1.85,.33*al),(2.10,F),(T_,F)]
        c['y']=[(0,y0),(.08,.70),(.20,.71),(.32,.665),(.45,.585),(.60,.625),(.80,.610),(1.15,.622),(1.40,.578),(1.62,.70),(1.85,.835),(2.10,.805),(2.45,.765),(T_,y0)]
        c['z']=[(0,z0),(.40,.02*al),(1.4,.02*al),(1.9,z0),(T_,z0)]
        c['pp']=[(0,23),(.09,29),(.30,22),(.46,32),(.62,26),(1.15,27),(1.42,33),(1.80,12),(2.10,15),(2.45,22),(T_,23)]; c['rp']=[(0,0),(.09,1.5),(.30,-12),(.47,-23),(.62,-18),(1.15,-19),(1.42,-23),(1.66,-10),(1.90,4),(2.15,0),(T_,0)]
        c['yp']=[(0,0),(.09,-4),(.26,14),(.42,6),(.62,-10),(1.15,-9),(1.42,-4),(1.9,3),(2.2,0),(T_,0)]
        L1=ax+.58*al; c['pi0']=[(0,V(ax,0,0)),(.10,V(ax,0,0)),(.20,V(ax+.34*al,.10*al,.04*al)),(.30,V(L1,0,.06*al)),(1.78,V(L1,0,.06*al)),(1.92,V(ax+.47*al,.075*al,.03*al)),(2.06,V(F+ax,0,0)),(T_,V(F+ax,0,0))]; c['pc0']=[(0,0),(.10,14),(.22,-8),(.31,-6),(.38,0),(1.70,0),(1.80,16),(1.98,4),(2.06,0),(T_,0)]
        c['pi1']=[(0,V(-ax,0,0)),(.32,V(-ax,0,0)),(.41,V(-ax+.13*al,.035*al,0)),(.50,V(-ax+.24*al,0,0)),(1.52,V(-ax+.24*al,0,0)),(1.66,V(-ax+.29*al,.07*al,0)),(1.80,V(F-ax,0,0)),(T_,V(F-ax,0,0))]; c['pc1']=[(0,0),(.12,6),(.30,24),(.46,34),(.62,28),(1.2,28),(1.44,34),(1.66,24),(1.80,0),(T_,0)]
        A=dict(G0,esp=(30,-2,1),hI=(-34,20,-50),kI=62,hD=(-34,20,-50),kD=62); la,pl,mi,ar=PO['lanza'],PO['planta'],PO['mira'],PO['arriba']
        mi2=dict(mi,cab=(mi['cab'][0]+5,mi['cab'][1]*.90,mi['cab'][2]),esp=(mi['esp'][0]+5,mi['esp'][1],mi['esp'][2])); em=dict(mi,esp=(20,-6,-12),cab=(6,-20,4)); ne=lambda g:dict(ar,cab=(ar['cab'][0]+4,g,0))
        K=[(0,G0,1.),(.08,A,1.6),(.28,la,1.9),(.45,pl,1.9),(.62,dict(mi,cab=(mi['cab'][0],mi['cab'][1]*1.1,mi['cab'][2])),2.0),(.85,mi,1.4),(1.18,mi2,1.2),(1.42,em,1.6),(1.82,ne(-6),1.5),(2.02,ne(12),1.2),(2.24,ne(-10),1.2),(2.5,dict(G0,cab=(-18,0,0)),1.2),(T_,G0,1.)]
        yh=L.altomano(0,rx(20))+.06; man=[jala('Left',.36,1.60,lambda tt,*a:np.array([.555*al+1.30,yh,.70]),700.)]
    elif fam=='cabeza':
        # se le caen los hombros, abre los brazos, se agarra la cabeza viendo al cielo, aguanta y se dobla negando
        T_=3.2; PO=json.load(open('/home/claude/caida/gol_poses.json')); G0=dict(esp=(24,0,0),cab=(-30,0,0),hI=(-20,32,-58),kI=36,hD=(-20,32,-58),kD=36)
        c['x']=[(0,0),(.16,-.02*al),(.45,.03*al),(.80,.055*al),(1.25,.05*al),(1.70,-.03*al),(2.3,-.045*al),(T_,-.03*al)]
        c['y']=[(0,y0),(.14,.705),(.38,.825),(.62,.90),(.78,.872),(1.0,.880),(1.25,.890),(1.72,.765),(1.98,.805),(2.45,.792),(2.9,.785),(T_,.765)]
        c['z']=[(0,z0),(.40,-.03*al),(.70,-.07*al),(1.25,-.07*al),(1.65,-.04*al),(T_,-.045*al)]
        c['pp']=[(0,23),(.14,30),(.40,8),(.68,0),(.85,4),(1.25,2),(1.74,22),(2.0,15),(2.5,17),(T_,22)]; c['rp']=[(0,0),(.40,2),(.8,-4),(1.25,-3),(1.7,4),(2.4,5),(T_,3)]; c['yp']=[(0,0),(.40,-5),(.8,4),(1.25,3),(1.7,-5),(2.4,-4),(T_,-2)]
        for q,g in((0,1),(1,-1)): c['pi%d'%q]=[(0,V(g*ax*1.05,0,0)),(T_,V(g*ax*1.05,0,0))]
        c['pc0']=[(0,0),(1.4,0),(1.7,10),(2.4,12),(T_,8)]; c['pc1']=[(0,0),(.5,4),(.8,14),(1.25,12),(1.6,0),(T_,0)]
        ab,ca,do=PO['abre'],PO['cabeza'],PO['dobla']; cu=dict(json.load(open('/home/claude/caida/contra_poses.json'))['arriba'],esp=(18,0,0),cab=(16,0,0)); H_=lambda p,x_,y_,e_=0:dict(p,cab=(p['cab'][0]+x_,y_,0),esp=(p['esp'][0]+e_,0,0))
        A=dict(G0,esp=(32,0,0),cab=(-14,0,0),hI=(-30,20,-50),hD=(-30,20,-50))
        K=[(0,G0,1.),(.14,A,1.4),(.40,ab,2.0),(.66,H_(ca,-12,0,-6),2.0),(.90,ca,1.5),(1.25,H_(ca,-4,4),1.3),(1.56,H_(do,-10,4,-10),1.4),(1.98,dict(cu,esp=(25,0,0),cab=(22,0,0)),1.1),(2.18,H_(cu,2,20),1.0),(2.42,H_(cu,3,-22),1.1),(2.66,H_(cu,3,17),1.1),(2.90,H_(cu,2,-4),1.1),(T_,dict(G0,cab=(-16,0,0)),1.1)]
        def ob(g):
            def f(tt,m,d,bid,M_,L_): b=mujoco.mj_name2id(m,1,'Head'); X=d.xmat[b].reshape(3,3); return d.xpos[b]+X@np.array([g*.50,.42,.0])
            return f
        man=[jala('Left',.46,1.66,ob(1),500.),jala('Right',.52,1.74,ob(-1),500.)]
    elif fam=='enojo':
        T_=3.6; c['x']=[(0,0),(.4,.02*al),(1.4,.05*al),(2.2,0),(T_,0)]; c['y']=[(0,y0),(.18,.78),(.46,hi*1.05),(.58,hi*.97),(.9,hi*.93),(1.35,hi*.94),(1.75,hi*1.02),(2.9,hi*1.0),(3.2,hi*.95),(T_,hi*.95)]; c['z']=[(0,z0),(.46,0),(T_,0)]
        c['pp']=[(0,23),(.46,14),(.80,40),(1.35,42),(1.75,4),(2.7,6),(3.1,16),(T_,18)]; c['rp']=[(0,0),(.8,-8),(1.35,-8),(1.8,0),(T_,0)]; c['yp']=[(0,0),(.8,-6),(1.7,0),(2.0,7),(2.3,-7),(2.6,6),(3.,0),(T_,0)]
        c['pi0']=[(0,V(ax,0,0)),(.10,V(ax,0,0)),(.26,V(ax*.95,.07*al,bz*.6)),(.44,V(ax*.95,0,bz)),(T_,V(ax*.95,0,bz))]; c['pc0']=[(0,0),(.10,20),(.28,95),(.46,160),(T_,160)]
        c['pi1']=[(0,V(-ax,0,0)),(.18,V(-ax,0,0)),(.34,V(-ax*.95,.07*al,bz*.6)),(.52,V(-ax*.95,0,bz)),(T_,V(-ax*.95,0,bz))]; c['pc1']=[(0,0),(.18,20),(.36,95),(.54,160),(T_,160)]
        S1=dict(esp=(30,0,-6),cab=(14,0,0),hI=(-3,29,-45),kI=50,hD=(1,48,-37),kD=24); A1=dict(esp=(-8,0,0),cab=(-24,0,0),hI=(70,30,-70),kI=30,hD=(70,30,-70),kD=30); A2=dict(esp=(10,0,0),cab=(-6,0,0),hI=(4,38,-50),kI=36,hD=(4,38,-50),kD=36); F1=dict(esp=(22,0,0),cab=(26,0,0),hI=(2,50,-23),kI=8,hD=(2,50,-23),kD=8)
        K=[(0,GU,1.),(.30,dict(GU,esp=(12,0,0)),1.2),(.75,S1,1.5),(1.35,S1,1.2),(1.68,A1,2.0)]
        for i_ in range(4): K+=[(1.80+i_*.26,A2,2.6),(1.93+i_*.26,A1,2.6)]
        K+=[(3.1,F1,1.1),(T_,F1,1.)]
        pu=lambda g:(lambda tt,m,d,bid,M_,L_: d.xpos[mujoco.mj_name2id(m,1,'Spine02')]+np.array([g*.78,.22+.36*np.sin(2*np.pi*3.7*(tt-1.62)),.80]))
        man=[jala('Left',1.48,2.95,pu(1),1500.),jala('Right',1.48,2.95,pu(-1),1500.)]
    return dict(TC=9.,T=T_,K=K,c={q:cv(v) for q,v in c.items()},man=man+[suelo])
FAM=['listo','contra','cabeza']
if __name__=='__main__' and ARG[1]=='ver':
    tM=prep(ARG[2]); LL=[]
    for f in (ARG[4].split(',') if len(ARG)>4 else FAM):
        t,M,G,H,B,P,fa=sim(ARG[2],f,'medio',0,tM); ys=[baja(t,M,G[q],H[q]) for q in range(0,len(H),3)]; print(f,'pie falta %.2f'%fa,'hunde %.2f'%min(ys)); LL.append((f,G,H,None)); np.savez('/tmp/'+f+'.npz',G=G,H=H)
    vista(M,LL,ARG[3],ncol=15,cam=14); vista(M,LL,ARG[3].replace('.png','_l.png'),ncol=15,cam=14,giro=60)
if __name__=='__main__' and ARG[1]=='hornea':
    for id in ARG[3].split(','):
        tM=prep(id); f_=ARG[2]+'/%s.json'%id; D_=json.load(open(f_))
        for f in FAM:
            t,M,G,H,B,P,fa=sim(id,f,'medio',0,tM)
            guarda(D_,'gv_'+f,t,M,G,H,B,0.,0.,0.,0); D_['gv_'+f].update(bola=[],mano=[]); print(id,f,len(H))
        json.dump(D_,open(f_,'w'))
