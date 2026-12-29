import subprocess,os,re,json,sys
k=int(sys.argv[1]); ids=sorted(x[:-5] for x in os.listdir('in')); ids.remove('gigante'); ids=ids[k::2]+(['gigante'] if k==0 else [])
env=dict(os.environ,OUT='out5',OPENBLAS_NUM_THREADS='1'); log=open('g%d.log'%k,'a')
for i in ids:
    r=subprocess.run(['python3','tipos.py','hornea','120' if i=='gigante' else '50',i],env=env,capture_output=True,text=True); l=[x for x in r.stdout.split('\n') if ' | ' in x]
    if not l: log.write('FALLO %s %s\n'%(i,r.stderr[-300:])); log.flush(); continue
    log.write(l[-1]+'\n'); log.flush(); W=[]
    for x in l[-1][len(i)+1:].split(' | '):
        n,v=x.split()[:2]; v=float(re.match(r'-?[\d.]+',v)[0]); lim={'senton':-3.5,'muroe':-4.2,'tabla':-20,'puno':-4.4}.get(n,-1.9)
        if v<lim: W.append(n)
    if W and i!='gigante':
        r=subprocess.run(['python3','tipos.py','hornea','150',i,','.join(W)],env=env,capture_output=True,text=True); log.write('  2a '+(r.stdout.strip().split('\n') or [''])[-1]+'\n'); log.flush()
    d=json.load(open('out5/%s.json'%i))
    if 'tabla' in d['avance'] and any('tabla -%d'%q in l[-1] for q in range(2,9)) and re.search(r'tabla -(\d\d)',l[-1]):
        d['avance'].pop('tabla'); [d['clips'].pop(c) for c in list(d['clips']) if c.startswith('tabla')]; json.dump(d,open('out5/%s.json'%i,'w'))
log.write('FIN\n'); log.close()
