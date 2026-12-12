import json, os, re, glob, collections
ROOT='/downloads/yogiu7/Yu-Gi-Oh-Power-of-Chaos-Remake-main/game'
import sys
BASE=sys.argv[1] if len(sys.argv)>1 else '/downloads/data_common_db_cards.json'
base=json.load(open(BASE))
extra=json.load(open(os.path.join(ROOT,'assets/cards/extra_cards.json')))['cards']
def desc(c,l='eng'): return ((c.get('descriptions') or {}).get(l,'') or '')
def ab(c):
    r=c.get('abilities') or []
    return [str(x).lower() for x in r] if isinstance(r,list) else []
def is_flip(c):
    if str(c.get('category',''))!='monster': return False
    if 'flip' in ab(c): return True
    for l in ('eng','spa','ara'):
        raw=desc(c,l).strip()
        if not raw: continue
        if raw.upper().startswith(('FLIP','VOLTEO')) or raw.startswith(('انقلاب','قلب')): return True
    return False
pool=[];seen=set()
for c in base+extra:
    if c['internal_id'] in seen: continue
    seen.add(c['internal_id']); pool.append(c)
flips=[c for c in pool if is_flip(c)]
byid={c['internal_id']:c for c in flips}

# ---- arms ----
gdfiles=[]
for d,_,fs in os.walk(os.path.join(ROOT,'duel')):
    for f in fs:
        if f.endswith('.gd'): gdfiles.append(os.path.join(d,f))
funcs=[]
for path in sorted(gdfiles):
    lines=open(path,encoding='utf-8',errors='replace').read().split('\n')
    cur='<module>';start=0;buf=[]
    for i,l in enumerate(lines):
        m=re.match(r'^(?:static\s+)?func\s+([A-Za-z0-9_]+)',l)
        if m:
            funcs.append((path,cur,start,buf)); cur=m.group(1);start=i;buf=[]
        else: buf.append((i,l))
    funcs.append((path,cur,start,buf))
FLIPRE=re.compile(r'flip_summon|"flipped"|native_flip|\bflip\b',re.I)
def forms(cid):
    out={str(cid)}
    h=hex(cid); out.add(h)
    return out
arms=collections.defaultdict(list)
for path,fname,start,body in funcs:
    text='\n'.join(l for _,l in body)
    flipfn=bool(FLIPRE.search(text)) or 'flip' in fname.lower()
    rel=os.path.relpath(path,ROOT)
    for cid in byid:
        if re.search(r'(?<![\d])%d(?![\d])'%cid,fname) and 'flip' in fname.lower():
            arms[cid].append(dict(file=rel,line=start+1,fn=fname,flip=True,txt='function name'))
            continue
        for f in forms(cid):
            pat=re.compile(r'(?<![\w.])%s(?![\w.])'%re.escape(f))
            hit=None
            for i,l in body:
                if not pat.search(l): continue
                if re.search(r'(?:cid|card|id|iid|raw)\s*==\s*%s\b'%re.escape(f),l) or \
                   re.search(r'%s\s*==\s*(?:cid|card|id|iid)\b'%re.escape(f),l) or \
                   re.match(r'^\s*%s\s*:\s*(?:#.*)?$'%re.escape(f),l) or \
                   re.search(r'\b(?:cid|ids|list|FLIP_EFFECT_IDS|NATIVE_OVERRIDES)\s*(?:in|:|=)\s*\[[^\]]*%s'%re.escape(f),l):
                    hit=(i,l); break
            if hit:
                i,l=hit
                arms[cid].append(dict(file=rel,line=start+1+i,fn=fname,flip=flipfn,txt=l.strip()[:170]))
                break
# ---- cells ----
cellfiles=sorted(glob.glob(os.path.join(ROOT,'tests/duel_harness/*.json')))
FLIPK={'native_flip','native_flip_summon','direct_flip_body','joey_flip'}
cells=collections.defaultdict(list); fg=collections.defaultdict(list); setonly=collections.defaultdict(list)
for cf in cellfiles:
    try: d=json.load(open(cf,encoding='utf-8'))
    except Exception: continue
    scs=d.get('scenarios') if isinstance(d,dict) else None
    if scs is None: scs=[d] if isinstance(d,dict) else []
    for idx,sc in enumerate(scs):
        if not isinstance(sc,dict): continue
        act=sc.get('act') or {}; kind=str(act.get('kind',''))
        act_card=act.get('card') if isinstance(act.get('card'),int) else act.get('id')
        name=str(sc.get('name','')); expect=sc.get('expect') or {}
        ek=list(expect.keys())
        effect=any(re.search(r'(hand\.has|grave\.has|hand\.count|grave\.count|lp|decktop|deck\.count|banish|removed|atk|def|events\.|zflag|counter|field\.any)',k) for k in ek)
        if not effect:
            for k in ek:
                if re.match(r'p[01]\.field\.\d+$',k):
                    v=expect[k]
                    if v in (0,False): effect=True
                    elif isinstance(v,int) and v!=act_card and v not in (37,): effect=True
        # which cards are flipped by this act
        flipped=set()
        field=sc.get('field') or []
        def zone_card(p,z):
            try:
                e=field[p][z]
                return e.get('card') if isinstance(e,dict) else None
            except Exception: return None
        if kind in FLIPK:
            if act_card: flipped.add(act_card)
            p=act.get('p'); z=act.get('z')
            if isinstance(p,int) and isinstance(z,int):
                c=zone_card(p,z)
                if c: flipped.add(c)
            if not flipped:
                for side in field:
                    if isinstance(side,list):
                        for e in side:
                            if isinstance(e,dict) and int(e.get('c',0))&2: flipped.add(e['card'])
        if kind=='ai_battle':
            for side in field:
                if isinstance(side,list):
                    for e in side:
                        if isinstance(e,dict) and int(e.get('c',0))&2: flipped.add(e['card'])
        if kind=='card_action' and act_card:
            for side in field:
                if isinstance(side,list):
                    for e in side:
                        if isinstance(e,dict) and e.get('card')==act_card and int(e.get('c',0))&2: flipped.add(act_card)
        def refs(cid):
            keys=[]
            for si,side in enumerate(field):
                if isinstance(side,list):
                    for zi,e in enumerate(side):
                        if isinstance(e,dict) and e.get('card')==cid:
                            keys += ['p%d.field.%d'%(si,zi),'p%d.hand.has:%d'%(si,cid),'p%d.grave.has:%d'%(si,cid),'p%d.up.%d'%(si,zi)]
            return any(k in ek for k in keys)
        for cid in byid:
            if cid in flipped:
                own_effect = effect and (act_card==cid or kind!='ai_battle' or refs(cid))
                cls='flip+effect' if own_effect else 'flip-event-only'
                cells[cid].append(dict(file=os.path.basename(cf),idx=idx,name=name[:110],kind=kind,cls=cls,expect=ek[:8]))
            elif 'FLIP' in name.upper() and re.search(r'(?<![\d])%d(?![\d])'%cid,name) and kind not in FLIPK and kind!='card_action':
                fg[cid].append(dict(file=os.path.basename(cf),idx=idx,name=name[:110],kind=kind))
            if kind in ('set','setact','set_monster','summon','native_set','set_position') and act_card==cid:
                setonly[cid].append(dict(file=os.path.basename(cf),idx=idx,name=name[:110],kind=kind))
rows=[]
for cid,c in sorted(byid.items()):
    a=arms.get(cid,[]); fa=[x for x in a if x['flip']]
    cl=cells.get(cid,[])
    best=next((x for x in cl if x['cls']=='flip+effect'), None) or (cl[0] if cl else None)
    rows.append(dict(id=cid,name=c['names']['eng'],flip_arm=fa[:2],other_arm=a[:1],ncell=len(cl),
        neff=sum(1 for x in cl if x['cls']=='flip+effect'),best=best,fg=fg.get(cid,[])[:2],setonly=setonly.get(cid,[])[:2],
        cells=cl))
json.dump(rows,open('/downloads/census/census3.json','w'),ensure_ascii=False,indent=1)
print('id | name | flip-arm | cells | effect-cells | best cell | false-green(set named flip)')
for r in rows:
    fa=r['flip_arm'][0] if r['flip_arm'] else None
    print('%d|%s|%s|%d|%d|%s|%s'%(r['id'],r['name'],
      (fa['file']+':'+str(fa['line'])+' '+fa['fn']) if fa else ('other-clause '+r['other_arm'][0]['file']+':'+str(r['other_arm'][0]['line']) if r['other_arm'] else 'NONE'),
      r['ncell'],r['neff'],
      (r['best']['file']+'#'+str(r['best']['idx'])+' '+r['best']['kind']+' '+r['best']['cls']) if r['best'] else 'NO CELL',
      (r['fg'][0]['file']+' '+r['fg'][0]['kind']) if r['fg'] else ''))
