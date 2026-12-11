import json,glob,os,re,subprocess,time,sys
H='/tmp/atk/Yu-Gi-Oh-Power-of-Chaos-Remake-main/game'
D=H+'/tests/duel_harness'
RES='/tmp/sweep/results.jsonl'
budget=float(sys.argv[1]) if len(sys.argv)>1 else 95.0
done=set()
if os.path.exists(RES):
    for line in open(RES):
        try: done.add(json.loads(line)['key'])
        except Exception: pass
cells=[]
for f in sorted(glob.glob(D+'/*.json')):
    try: d=json.load(open(f))
    except Exception: continue
    for i,sc in enumerate(d.get('scenarios',[]) or []):
        if (sc.get('act') or {}).get('kind')=='joey_battle':
            cells.append((os.path.basename(f),i,sc))
# PLAIN CELLS FIRST: those whose act carries no ui_target/probe are the ones that decide the stall question.
cells.sort(key=lambda t: (bool((t[2].get('act') or {}).get('ui_target') or (t[2].get('act') or {}).get('probe')), t[0], t[1]))
t0=time.time(); ran=0
for fn,i,sc in cells:
    key='%s#%d'%(fn,i)
    if key in done: continue
    if time.time()-t0>budget: break
    sc2=json.loads(json.dumps(sc))
    sc2['act']['frames']=12
    json.dump({"scenarios":[sc2]},open('/tmp/atk/Yu-Gi-Oh-Power-of-Chaos-Remake-main/game/tests/duel_harness/zz_sweep_cell.json','w'))
    log='/tmp/sweep/last.log'
    with open(log,'w') as lf:
        subprocess.run(['timeout','95','xvfb-run','-a','-s','-screen 0 800x600x24',
            '/tmp/godot/Godot_v4.7.2-stable_linux.x86_64','--path','.','res://tests/duel_harness/duel_harness.tscn',
            '--','--data=/tmp/data','--scenarios=res://tests/duel_harness/../duel_harness/zz_sweep_cell.json','--game=joey'],
            cwd=H,stdout=lf,stderr=subprocess.STDOUT)
    txt=open(log).read()
    steps=[int(m,16) for m in re.findall(r'JB f\d+ rr=\d+ turn=0x[0-9a-f]+ step=0x([0-9a-f]+)',txt)]
    jpb=[int(m) for m in re.findall(r'JPB f\d+ turn=0x[0-9a-f]+ step=(\d+)',txt)]
    mx=max(steps+jpb) if (steps or jpb) else None
    rec={"key":key,"file":fn,"idx":i,"name":str(sc.get('name',''))[:90],"max_step":(mx & 0xff) if mx is not None else None,
         "n_state_lines":len(steps)+len(jpb),
         "advanced": (mx is not None and (mx & 0xff)>=2),
         "expect_keys":sorted((sc.get('expect') or {}).keys())}
    open(RES,'a').write(json.dumps(rec)+"\n")
    ran+=1
print('ran',ran,'of',len(cells),'total; done so far',len(done)+ran)
