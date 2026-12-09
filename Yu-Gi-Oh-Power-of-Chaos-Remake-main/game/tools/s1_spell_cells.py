#!/usr/bin/env python3
"""Write duel_harness cells for an original-game Spell card, from the card's own printed text.

Usage
  python3 tools/s1_spell_cells.py --data /tmp/data --out tests/duel_harness/s1_eq_x.json \
      --kind equip --ids 300,310
  python3 tools/s1_spell_cells.py --data /tmp/data --out tests/duel_harness/s1_field_x.json \
      --kind field --ids 329,331
  python3 tools/s1_spell_cells.py --data /tmp/data --out tests/duel_harness/s1_n_x.json \
      --kind normal --ids 337 --expect p0.lp=8200

What it writes, and why each shape
  equip  : set from hand -> next_turn n:2 -> activate on zone 5 with pick_loc 0 / pick_i 0.
           That is the only route measured to link a native equip (ST_EQ eq0=1) and to apply the
           printed bonus inside the act. hand_activate leaves the designate window open instead.
           Asserts pN.atk.Z, pN.def.Z and pN.field.5 (the equip's zone).
  field  : hand_activate, then asserts pN.atk.Z, pN.def.Z and pN.field.10.
  normal : hand_activate, asserts whatever --expect names (KEY=VAL pairs, comma separated).

Every file gets one must-fail control (expect_fail: true) built from the first cell with the
un-boosted number, so a green file is falsifiable. Run the file, then run it once with the control
cell's expect swapped back to the real number: it must go red.

Reads the card rows from <data>/common/db/cards.json (the pack's own table, not a copy) and the
subtype from <data>/common/bin/card_prop.bin, the same reader autoload/card_db.gd uses.
"""
import argparse, json, os, re, struct, sys

RACE = {'warrior':15,'fiend':3,'beast':11,'insect':10,'plant':13,'dragon':1,'winged beast':16,
        'thunder':19,'rock':6,'aqua':14,'sea serpent':5,'fish':8,'zombie':2,'beast-warrior':12,
        'machine':7,'fairy':17,'spellcaster':18,'pyro':4,'dinosaur':9,'reptile':20}
SUBTYPE = {1:'counter',2:'field',3:'equip',4:'continuous',5:'quickplay',6:'ritual'}

def load(data):
    cards = {c['internal_id']: c for c in json.load(open(os.path.join(data, 'common/db/cards.json')))}
    prop = open(os.path.join(data, 'common/bin/card_prop.bin'), 'rb').read()
    for c in cards.values():
        i = c.get('index', 0)
        w = struct.unpack('<I', prop[i*4:i*4+4])[0] if i > 0 and (i+1)*4 <= len(prop) else 0
        c['sub'] = SUBTYPE.get((w >> 17) & 7, 'normal')
    return cards

def pick(cards, race=None, attr=None, min_def=800, max_atk=1800):
    best = None
    for c in cards.values():
        if c.get('monster_kind') != 'normal' or c.get('defense', 0) < min_def or c.get('atk', 0) > max_atk:
            continue
        if race and c.get('type_id') != RACE.get(race):
            continue
        if attr and str(c.get('attribute', '')).lower() != attr:
            continue
        if best is None or c['internal_id'] < best['internal_id']:
            best = c
    return best

def deltas(text):
    """(atk_delta, def_delta, restriction) from the printed English text, or None."""
    both = re.search(r'increases its ATK and DEF by (\d+)', text)
    atk = re.search(r'increases its ATK by (\d+)', text)
    ddef = re.search(r'decreases its DEF by (\d+)', text)
    adef = re.search(r'increases its DEF by (\d+)', text)
    m = re.search(r'A[n]? ([A-Za-z\- ]+?)-Type monster equipped', text) or re.search(r'A[n]? ([A-Z]+) monster equipped', text)
    r = m.group(1) if m else None
    if both:
        return int(both.group(1)), int(both.group(1)), r
    if atk or adef or ddef:
        return (int(atk.group(1)) if atk else 0,
                (int(adef.group(1)) if adef else 0) - (int(ddef.group(1)) if ddef else 0), r)
    return None

def cell(cid, name, hand, field, act, expect, note):
    return {"name": name, "note": note, "hand": [hand, []], "field": [field, []], "first": 0,
            "act": act, "expect": expect}

def build(kind, cid, card, cards):
    text = card['descriptions']['eng']
    if kind == 'equip':
        d = deltas(text)
        if not d:
            return None, 'printed text names no flat stat clause: %r' % text[:80]
        da, dd, r = d
        m = pick(cards, race=(r.lower() if r and r.lower() in RACE else None),
                 attr=(r.lower() if r and r.lower() in ('dark','light','water','fire','wind','earth') else None))
        if m is None:
            return None, 'no normal monster of the restriction %r' % r
        act = {"kind": "st_native", "p": 0, "card": cid,
               "steps": [{"op": "set", "card": cid}, {"op": "next_turn", "n": 2},
                         {"op": "activate", "z": 5, "pick_loc": 0, "pick_i": 0, "frames": 220}]}
        exp = {"p0.atk.0": m['atk'] + da, "p0.def.0": m['defense'] + dd, "p0.field.5": cid}
        name = "S1 EQ %d %s on %d (%d/%d) -> %d/%d" % (cid, card['names']['eng'], m['internal_id'],
                m['atk'], m['defense'], m['atk'] + da, m['defense'] + dd)
        c = cell(cid, name, [cid], [{"card": m['internal_id'], "zone": 0, "c": 0}], act, exp,
                 "Printed text: " + text[:130])
        c['_base'] = {"p0.atk.0": m['atk']}
        return c, None
    if kind == 'field':
        m = re.search(r'Increases the ATK and DEF of all ([A-Za-z,\- ]+?)(?:-Type)? monsters by (\d+)', text)
        if m:
            races = [x.strip().lower().replace(' and ', '') for x in m.group(1).replace(' and ', ',').split(',')]
            n = int(m.group(2))
            mon = next((pick(cards, race=r) for r in races if r in RACE and pick(cards, race=r)), None)
            if mon:
                exp = {"p0.atk.0": mon['atk'] + n, "p0.def.0": mon['defense'] + n, "p0.field.10": cid}
                act = {"kind": "st_native", "p": 0, "card": cid,
                       "steps": [{"op": "hand_activate", "card": cid, "frames": 200, "dlg_ans": 1}]}
                name = "S1 FIELD %d %s on %d (%d/%d) -> %d/%d" % (cid, card['names']['eng'], mon['internal_id'],
                        mon['atk'], mon['defense'], mon['atk'] + n, mon['defense'] + n)
                c = cell(cid, name, [cid], [{"card": mon['internal_id'], "zone": 0, "c": 0}], act, exp,
                         "Printed text: " + text[:120])
                c['_base'] = {"p0.atk.0": mon['atk']}
                return c, None
        m = re.search(r'Increases the ATK of all ([A-Z]+) monsters by (\d+) points and decreases their DEF by (\d+)', text)
        if m:
            mon = pick(cards, attr=m.group(1).lower())
            if mon:
                da, dd = int(m.group(2)), -int(m.group(3))
                exp = {"p0.atk.0": mon['atk'] + da, "p0.def.0": mon['defense'] + dd, "p0.field.10": cid}
                act = {"kind": "st_native", "p": 0, "card": cid,
                       "steps": [{"op": "hand_activate", "card": cid, "frames": 200, "dlg_ans": 1}]}
                name = "S1 FIELD %d %s on %d (%d/%d) -> %d/%d" % (cid, card['names']['eng'], mon['internal_id'],
                        mon['atk'], mon['defense'], mon['atk'] + da, mon['defense'] + dd)
                c = cell(cid, name, [cid], [{"card": mon['internal_id'], "zone": 0, "c": 0}], act, exp,
                         "Printed text: " + text[:120])
                c['_base'] = {"p0.atk.0": mon['atk']}
                return c, None
        return None, 'field clause not parsed: %r' % text[:80]
    return None, 'normal cells need an explicit --expect'

def main():
    ap = argparse.ArgumentParser(description=__doc__, formatter_class=argparse.RawDescriptionHelpFormatter)
    ap.add_argument('--data', required=True, help='folder holding common/bin/card_id.bin (the unpacked pack)')
    ap.add_argument('--out', required=True, help='cell file to write, e.g. tests/duel_harness/s1_eq_x.json')
    ap.add_argument('--kind', required=True, choices=['equip', 'field', 'normal'])
    ap.add_argument('--ids', required=True, help='comma separated internal ids')
    ap.add_argument('--expect', default='', help='for --kind normal: KEY=VAL[,KEY=VAL]')
    ap.add_argument('--monster', type=int, default=0, help='for --kind normal: p0 monster id (default 40)')
    a = ap.parse_args()
    cards = load(a.data)
    out, skipped = [], []
    for cid in [int(x) for x in a.ids.replace(' ', '').split(',') if x]:
        card = cards.get(cid)
        if not card:
            skipped.append((cid, 'not in the pack card table')); continue
        if a.kind == 'normal':
            exp = {}
            for kv in [p for p in a.expect.split(',') if p]:
                k, v = kv.split('=')
                exp[k] = int(v) if re.fullmatch(r'-?\d+', v) else v
            if not exp:
                skipped.append((cid, 'normal needs --expect')); continue
            act = {"kind": "st_native", "p": 0, "card": cid,
                   "steps": [{"op": "hand_activate", "card": cid, "frames": 220, "dlg_ans": 1}]}
            c = cell(cid, "S1 N %d %s: %s" % (cid, card['names']['eng'], json.dumps(exp)),
                     [cid], [{"card": a.monster or 40, "zone": 0, "c": 0}], act, exp,
                     "Printed text: " + card['descriptions']['eng'][:130])
            c['field'].append([{"card": 26, "zone": 0, "c": 0}])
        else:
            c, why = build(a.kind, cid, card, cards)
            if c is None:
                skipped.append((cid, why)); continue
        out.append(c)
    if out:
        ctl = json.loads(json.dumps(out[0]))
        k = list(ctl['expect'])[0]
        base = ctl.pop('_base', {}).get(k, 8000 if 'lp' in k else 0)
        ctl['name'] = "S1 CONTROL (must fail) " + ctl['name']
        ctl['expect'] = {k: base}
        ctl['expect_fail'] = True
        out.append(ctl)
    for c in out:
        c.pop('_base', None)   # bookkeeping only: an unknown scenario key is a harness guard
    os.makedirs(os.path.dirname(os.path.abspath(a.out)), exist_ok=True)
    json.dump({"scenarios": out}, open(a.out, 'w'), indent=1)
    for c in out:
        print('  ', c['name'][:90], '|', json.dumps(c['expect']))
    for cid, why in skipped:
        print('  SKIPPED %d: %s' % (cid, why))
    print('%d cell(s) + control written to %s' % (len(out) - 1 if out else 0, a.out))

if __name__ == '__main__':
    main()
