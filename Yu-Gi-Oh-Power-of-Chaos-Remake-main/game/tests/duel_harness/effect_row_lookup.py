# Answers ONE question: which card reaches a given native handler address, read out of the
# effect-row table in the data image. It does NOT answer whether that handler is correct, and
# it does not decide whether a card's clause is gated - reachability only, never correctness.
#!/usr/bin/env python3
"""Which card reaches a native handler? Read the effect table out of the data image.

The port loads <data>/common/duel/yugi_image.bin verbatim into DuelMem at BASE
(duel.gd create() -> duel_mem.gd load_image()), so reading the file at
EFFECT_TABLE - BASE is the same bytes the emulated memory holds.

Constants copied from game/duel/core/duel_prims.gd and duel_mem.gd, printed on
every run so a drift shows up as a wrong row count rather than a wrong answer.

  usage: effect_row_lookup.py <image.bin> [handler_address_hex ...]
         effect_row_lookup.py /tmp/data/common/duel/yugi_image.bin 0x562400
"""
import struct, sys, json, os

BASE = 0x59a000          # duel_mem.gd: const BASE
TABLE = 0x5aaa38         # duel_prims.gd: const EFFECT_TABLE
ROWS = 0x1AE             # duel_prims.gd: const EFFECT_ROWS
ROW_SIZE = 24
COL_KEY, COL_RES, COL_TGT, COL_COND, COL_SEL1, COL_SEL2 = 0x0, 0x4, 0x8, 0xC, 0x10, 0x14


def load(path):
    with open(path, 'rb') as f:
        return f.read()


def table(img):
    off = TABLE - BASE
    end = off + ROWS * ROW_SIZE
    if off < 0 or end > len(img):
        sys.exit("image too short for the table: need %d bytes, have %d" % (end, len(img)))
    rows = []
    for i in range(ROWS):
        o = off + i * ROW_SIZE
        rows.append({
            'row': i,
            'key': struct.unpack_from('<H', img, o + COL_KEY)[0],
            'res': struct.unpack_from('<I', img, o + COL_RES)[0],
            'tgt': struct.unpack_from('<I', img, o + COL_TGT)[0],
            'cond': struct.unpack_from('<I', img, o + COL_COND)[0],
            'sel1': struct.unpack_from('<I', img, o + COL_SEL1)[0],
            'sel2': struct.unpack_from('<I', img, o + COL_SEL2)[0],
        })
    return rows


## WHICH DATA DIR, AND WHY THIS IS NOT A DEFAULT (measured 2026-12-19). The old line was
## os.environ.get('DATA_DIR', '/tmp/data'), and on a box whose pack sits at /tmp/data/data every
## unset-variable run printed "<no card row>" for a card that exists - a tool reporting ABSENCE
## because it looked in the wrong place. That is the defect class this tool exists to answer, so the
## resolution is explicit: DATA_DIR wins when set, otherwise the image path names its own data dir
## (the image is always <data>/common/duel/yugi_image.bin), and if neither has the card table the
## run FAILS LOUDLY instead of printing names it could not look up.
def find_data_dir(image_path):
    tried = []
    env = os.environ.get('DATA_DIR')
    if env:
        # AN EXPLICIT DATA_DIR IS HONOURED OR REFUSED, never silently overridden: a run that names a
        # pack and gets names out of a DIFFERENT pack is worse than one that stops.
        if not os.path.exists(os.path.join(env, 'common/db/cards.json')):
            sys.stderr.write("!! DATA_DIR=%s has no common/db/cards.json - refusing to fall back to another pack. An unresolved name is NOT a missing card.\n" % env)
            sys.exit(2)
        tried.append(env)
    img = os.path.abspath(image_path)
    tried.append(os.path.dirname(os.path.dirname(os.path.dirname(img))))
    tried.append('/tmp/data')
    tried.append('/tmp/data/data')
    for d in tried:
        if d and os.path.exists(os.path.join(d, 'common/db/cards.json')):
            return d
    sys.stderr.write("!! CARD TABLE NOT FOUND: looked for common/db/cards.json under %s. Names cannot be resolved, and an unresolved name is NOT a missing card - set DATA_DIR to the pack's root.\n" % ", ".join(tried))
    sys.exit(2)


def cards_index(data_dir, tree):
    """effect id -> card names. Base rows by internal_id; extra rows by effect_alias."""
    by_id = {}
    pack = os.path.join(data_dir, 'common/db/cards.json')
    if os.path.exists(pack):
        for r in json.load(open(pack, encoding='utf-8')):
            iid = int(r['internal_id'])
            names = r.get('names') or {}
            by_id[iid] = names.get('eng') if isinstance(names, dict) else str(names)
    aliases = {}
    extra = os.path.join(tree, 'game/assets/cards/extra_cards.json')
    if os.path.exists(extra):
        rows = json.load(open(extra, encoding='utf-8'))
        rows = rows if isinstance(rows, list) else (rows.get('cards') or [])
        for r in rows:
            a = int(r.get('effect_alias', 0) or 0)
            if a > 0:
                aliases.setdefault(a, []).append(int(r['internal_id']))
    return by_id, aliases


def main():
    if len(sys.argv) < 2:
        sys.exit(__doc__)
    img = load(sys.argv[1])
    print("image %s  %d bytes" % (sys.argv[1], len(img)))
    print("table 0x%x - BASE 0x%x = offset %d, %d rows x %d bytes, md5 %s"
          % (TABLE, BASE, TABLE - BASE, ROWS, ROW_SIZE,
             __import__('hashlib').md5(img).hexdigest()))
    rows = table(img)
    nonzero = [r for r in rows if r['key']]
    with_res = [r for r in rows if r['res']]
    print("ROW COUNT FIRST: %d of %d rows carry a key, %d carry a resolution handler, %d distinct keys"
          % (len(nonzero), ROWS, len(with_res), len({r['key'] for r in rows})))
    if not sys.argv[2:]:
        return
    data_dir = find_data_dir(sys.argv[1])
    tree = os.environ.get('TREE', '.')
    by_id, aliases = cards_index(data_dir, tree)
    for arg in sys.argv[2:]:
        want = int(arg, 16) if arg.lower().startswith('0x') else int(arg)
        hits = [r for r in rows if want in (r['res'], r['tgt'], r['cond'], r['sel1'], r['sel2'])]
        print("\n0x%x appears in %d row(s)" % (want, len(hits)))
        for r in hits:
            col = [c for c in ('res', 'tgt', 'cond', 'sel1', 'sel2') if r[c] == want][0]
            names = [by_id.get(r['key'], '<no card row>')]
            for cid in aliases.get(r['key'], []):
                names.append('%s (alias)' % by_id.get(cid, cid))
            print("  row %d  column +0x%x  effect id %d  ->  %s"
                  % (r['row'], {'res': 4, 'tgt': 8, 'cond': 12, 'sel1': 16, 'sel2': 20}[col],
                     r['key'], ', '.join(names)))


if __name__ == '__main__':
    main()
