import json,glob,sys,collections
A={}
for f in sorted(glob.glob(f'/tmp/{sys.argv[1]}soak?.txt')):
    for l in open(f):
        if l.startswith('JSON '):
            j=json.loads(l[5:]);a=A.setdefault(j['mode'],[0,collections.Counter()]);a[0]+=j['n'];a[1].update(j['t'])
for m,(n,t) in A.items():
    print(m,n,'accounts;', 'cleared',t.get('won',t.get('cleared')))
    for f in 'f1 f2 f3 p'.split():
        k=t.get(f+'_n',0)
        if k: print('  ',f,'runs',int(k),'clear %.0f%%'%(100*t.get(f+'_clear',0)/k),'first %.0f%%'%(100*t.get(f+'_first_clear',0)/max(1,t.get(f+'_first_n',1))),'dead/run %.2f'%(t.get(f+'_dead',0)/k),'win %.0fs'%(t.get(f+'_win_s',0)/max(1,t.get(f+'_clear',0))))
    print('   ',{k:round(v,1) for k,v in t.items() if not k[:2] in('f1','f2','f3','p_')})
