import json, re, os

GAME = '/tmp/yogiu7/Yu-Gi-Oh-Power-of-Chaos-Remake-main/game'
cat = json.load(open(os.path.join(GAME, 'translations/spanish-card-catalog.json'), encoding='utf-8'))['cards']
rows = []
if isinstance(cat, dict):
    for k, v in cat.items():
        if isinstance(v, dict):
            v = dict(v)
            v.setdefault('internal_id', int(k) if str(k).isdigit() else 0)
            rows.append(v)
else:
    rows = [c for c in cat if isinstance(c, dict)]
nat = {}
for c in rows:
    i = int(c.get('internal_id') or 0)
    n = str(c.get('english_name') or '').strip()
    if 0 < i < 2500 and n:
        nat[n.lower()] = i

db = json.load(open('/tmp/allcards.json', encoding='utf-8'))['data']
by_name = {}
for c in db:
    by_name.setdefault(str(c.get('name', '')).strip().lower(), c)

REM = re.compile(r"\bdestroy\b|\bbanish(?:es|ed)?\b|\bsend(?:s|ing)?\b[^.]*\bgraveyard\b|"
                 r"\breturn(?:s|ing)?\b[^.]*\b(?:hand|deck)\b|\bshuffle(?:s|d|ing)?\b[^.]*\bdeck\b", re.I)
NEG = re.compile(r"cannot be (?:destroyed|banished|returned|shuffled)|can't be (?:destroyed|banished|returned)|"
                 r"not be destroyed|unaffected by", re.I)
TGT = re.compile(r"\btarget", re.I)


def removes(desc):
    for sent in re.split(r"(?<=[.;])\s+", desc):
        if not REM.search(sent):
            continue
        if REM.search(NEG.sub(" ", sent)):
            return True
    return False


targeting, non_targeting, unclassified, no_text = [], [], [], []
for name_l, cid in sorted(nat.items(), key=lambda kv: kv[1]):
    c = by_name.get(name_l)
    if c is None:
        continue
    desc = str(c.get('desc') or '')
    if not desc.strip():
        no_text.append(cid)
        continue
    if not removes(desc):
        continue
    if TGT.search(desc):
        targeting.append(cid)
    else:
        non_targeting.append(cid)

snippet = []
snippet.append("## Generated from the pool: native (id < 2500) cards whose printed text can remove a monster from the field,\n")
snippet.append("## split by whether that text carries a \"target\" clause. Built from translations/spanish-card-catalog.json\n")
snippet.append("## (id <-> English name) and the public card database texts; regenerate with tools/gen_horus_targets.py.\n")
snippet.append("const NATIVE_TARGET_REMOVERS: Array[int] = %s\n" % json.dumps(targeting))
snippet.append("const NATIVE_NONTARGET_REMOVERS: Array[int] = %s\n" % json.dumps(non_targeting))
open('/tmp/horus_targets.gdinc', 'w', encoding='utf-8').write("".join(snippet))
print("targeting", len(targeting), "non-targeting", len(non_targeting), "no-text", len(no_text),
      "total", len(targeting) + len(non_targeting))
print("no-text ids", no_text[:20])
