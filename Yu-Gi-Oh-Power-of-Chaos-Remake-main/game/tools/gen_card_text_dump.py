#!/usr/bin/env python3
"""Dump every card the engine can see to a TSV: id, name_eng, frame_type, text_eng, and two computed flags.

Usage: gen_card_text_dump.py <data_dir> <extra_cards.json> <out.tsv>

<data_dir> is the game data dir (the one holding common/db/cards.json). The base pool and the custom
rows are separate files and the flags are computed here rather than in a cell, so the next lane can
count with grep instead of writing another script.

has_specific_destiny_hero : the TEXT names a specific Destiny HERO monster, i.e. contains "Destiny HERO - "
has_generic_destiny_hero  : the TEXT says "Destiny HERO" without naming a card (no " - " right after it)

A 0 in either flag means no mention OR no English text for that row; check text_eng emptiness before
treating it as a negative.
"""
import json, sys, csv

def rows(path):
    d = json.load(open(path))
    return d.get('cards') if isinstance(d, dict) else d

def main():
    data_dir, extra_path, out = sys.argv[1], sys.argv[2], sys.argv[3]
    base = rows(data_dir + "/common/db/cards.json")
    extra = rows(extra_path)
    seen = {}
    for r in base + extra:
        seen[r['internal_id']] = r
    with open(out, 'w', newline='') as f:
        w = csv.writer(f, delimiter='\t')
        w.writerow(['id', 'name_eng', 'frame_type', 'has_specific_destiny_hero', 'has_generic_destiny_hero', 'text_eng'])
        w.writerow(['#', 'a 0 in either flag means no mention OR no English text for that row;', 'check', 'text_eng', 'emptiness', 'before treating it as a negative'])
        for i in sorted(seen):
            r = seen[i]
            t = str((r.get('descriptions') or {}).get('eng', '')).replace('\r\n', ' ').replace('\n', ' ').replace('\t', ' ')
            n = str((r.get('names') or {}).get('eng', ''))
            specific = 'Destiny HERO - ' in t
            generic = ('Destiny HERO' in t) and not specific
            w.writerow([i, n, r.get('frame_type', ''), int(specific), int(generic), t])
    print('rows', len(seen), 'base', len(base), 'extra', len(extra))

main()
