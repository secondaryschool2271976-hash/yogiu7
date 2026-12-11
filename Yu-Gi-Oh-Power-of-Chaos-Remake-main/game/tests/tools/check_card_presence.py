#!/usr/bin/env python3
"""Six-representation presence test for the card-pool census.

WHY THIS EXISTS. A search for a card's decimal id misses every id written as a hex literal, sitting in a match arm,
listed in a hex array, or reachable only through the card's passcode - and it reports an amount, an address or a
mask that happens to equal the id as if the card were named. Three "no code" lines in this project came from that
mistake. And "absent" was asserted more than once by grepping a working name rather than reading the mechanism, so
this tool never says absent: it says which representations found the id, and UNSEARCHABLE when none did.

THE SIX REPRESENTATIONS, per id (a hit only counts when the line's own context is a card id):

  1 decimal   (?<![\\w.])<id>(?![\\w])            compared/matched/listed against an id-ish name
  2 hex       any 0x<hex> form of the id, split three ways:
    2a arm        the line is nothing but literals and commas ending in ':' and the enclosing `match` subject is id-ish
    2b membership the literal sits in a [...] on a line assigned to an id-ish name, or in an id-ish membership test
    2c comparison the literal is compared against an id-ish name
  3 passcode  the 8-digit `password` from the card data (skipped when it is ffffffff - the mask matches that string)
  4 UNSEARCHABLE  no card-id literal site at all: the id only ever arrives in a variable

Every hit whose context is NOT a card id is kept and printed as a false positive with the reason, because
`CustomDuelOps.damage(duel, opp, 700)` is not card 700 and `+ 0xe68 + (p << 6)` is not card 3688.

TWO COLUMNS BECAUSE NAMING IS NOT IMPLEMENTING.
  own     the id appears on a line with at most 4 ids: its own arm, its own comparison, its own small list
  grouped the id appears ONLY in shared arms/arrays with more than 4 ids: it is a member of a class, not a clause

USAGE
  python3 check_card_presence.py --root <repo>/game --census tests/duel_harness/presence_125_rescan.tsv \\
      --cards assets/cards/extra_cards.json [--tsv out.tsv] [--ids 421,1249] [--verbose]
"""
import argparse
import json
import os
import re
import sys

HEX_RE = re.compile(r'0x([0-9a-fA-F_]+)')
DEC_RE = re.compile(r'(?<![\w.])(\d+)(?![\w.])')
MATCH_RE = re.compile(r'^(\s*)match\s+(.+?)\s*:\s*$')
ASSIGN_RE = re.compile(r'^\s*(?:const|var|static\s+var)\s+([A-Za-z_][A-Za-z0-9_]*)\s*(?::[^=]+)?:?=\s*\[')
LIT_ONLY_ARM_RE = re.compile(r'^[0-9a-fA-Fx_,\s]+:')   # literals and commas, then ':'; the body may follow on the same line
TOKEN_RE = re.compile(r'[A-Za-z_][A-Za-z0-9_]*')

# An id-ish NAME: the thing a card id is compared against or listed in. Deliberately a closed list of suffixes
# rather than "contains id", because 'void', 'width' and 'hidden' would all match a substring test.
ID_NAME_RE = re.compile(
    r'(^|_)(cid|id|ids|card|cardid|card_id|internal_id|zone_id|raw_id|effect_card_id|own_id|other_id|'
    r'defending_id|gid|u2|passcode|code|src_id|target_id|thief_id|stolen_id|victim|src)($|_)', re.I)
# A const/var that holds a table of ids, whatever the elements are written as.
ID_TABLE_RE = re.compile(r'(IDS|REMOVERS|TARGETS|TARGET|HERO|POOL|TABLE|BY_ID|CARDS|LIST)$', re.I)


def strip_comments(src):
    """GDScript: '#' starts a comment. Strings are kept so a '#' inside one does not truncate the line."""
    out = []
    for line in src.split('\n'):
        res = []
        quote = None
        i = 0
        while i < len(line):
            ch = line[i]
            if quote:
                res.append(ch)
                if ch == quote and (i == 0 or line[i - 1] != '\\'):
                    quote = None
            else:
                if ch in ('"', "'"):
                    quote = ch
                    res.append(ch)
                elif ch == '#':
                    break
                else:
                    res.append(ch)
            i += 1
        out.append(''.join(res))
    return out


def names_on(line):
    return TOKEN_RE.findall(line)


CMP_RE = re.compile(r'==|!=|\bin\b|not in')


def near_idish(line, pos, window=60):
    """Is there an id-ish name within `window` characters of pos? A line that merely MENTIONS an id somewhere is not
    a card-id site for every number on it: `f544a00(p, id) * 300 + 700` computes damage, it does not name card 700."""
    for m in TOKEN_RE.finditer(line):
        if ID_NAME_RE.search(m.group(0)) and abs(m.start() - pos) <= window:
            return True
    return False


OPCODE_CALL_RE = re.compile(r'\b(?:issue|_frontier)\(')
OPCODE_KEY_RE = re.compile(r'^\s*0x[0-9a-fA-F]+\s*:\s*\[\s*"f[0-9a-f]+"')


def opcode_context(rel, raw, pos):
    """Is the literal at pos an ENGINE OPCODE rather than a card id? The command table keys (duel_cmds.gd
    `0x62: ["f548fd0", []]`) and the first argument of issue(...) are opcodes, and card id 98 collides with the
    opcode 0x62 exactly. A census that counted those would name 98 cards that are not."""
    if rel.endswith('duel_cmds.gd') and OPCODE_KEY_RE.match(raw):
        return True
    for m in OPCODE_CALL_RE.finditer(raw):
        if m.start() < pos and ',' not in raw[m.end():pos]:
            return True
    return False


def line_is_id_context(line, assign_name=None, match_subject=None):
    """(is_card_id_site, reason). The reason is kept for the false-positive column."""
    for tok in names_on(line):
        if ID_NAME_RE.search(tok):
            return True, 'id-ish name %r on the line' % tok
    if assign_name and ID_TABLE_RE.search(assign_name):
        return True, 'array assigned to id table %r' % assign_name
    if match_subject:
        for tok in names_on(match_subject):
            if ID_NAME_RE.search(tok):
                return True, 'match subject %r' % match_subject.strip()
    return False, 'no id-ish name, no id table, no id-ish match subject'


FUNC_RE = re.compile(r'^\s*(?:static\s+)?func\s+([A-Za-z_][A-Za-z0-9_]*)\s*\(([^)]*)\)')


def _param_names(sig):
    out = []
    for part in sig.split(','):
        part = part.strip()
        if not part:
            continue
        part = part.split('=')[0].strip()
        name = part.split(':')[0].strip()
        out.append(name)
    return out


def _callee_at(line, pos):
    """(callee name, argument index) for the innermost call whose parentheses contain pos, else (None, None)."""
    depth = 0
    i = pos - 1
    while i >= 0:
        ch = line[i]
        if ch == ')':
            depth += 1
        elif ch == '(':
            if depth == 0:
                j = i - 1
                while j >= 0 and (line[j].isalnum() or line[j] == '_'):
                    j -= 1
                name = line[j + 1:i]
                args = line[i + 1:pos]
                idx = 0
                d2 = 0
                for c in args:
                    if c in '([{':
                        d2 += 1
                    elif c in ')]}':
                        d2 -= 1
                    elif c == ',' and d2 == 0:
                        idx += 1
                return (name, idx) if name else (None, None)
            depth -= 1
        i -= 1
    return (None, None)


def scan(root):
    """One pass over production source. Returns {'hex': {value: [hit]}, 'dec': {...}, 'pass': {...}}."""
    hits = {'hex': {}, 'dec': {}, 'pass': {}}
    funcs = {}
    # PASS 0: every function signature in the tree, so an argument hit can be resolved against a callee defined in
    # another file (3311's only site is find_pile_index_by_id(duel, p, LOC_HAND, 3311) in custom_duel_ops.gd).
    for dirpath, dirnames, filenames in os.walk(root):
        dirnames[:] = sorted(d for d in dirnames if d not in ('tests', 'tools', '.godot', '.git'))
        for fn in sorted(filenames):
            if not fn.endswith('.gd'):
                continue
            try:
                for line in open(os.path.join(dirpath, fn), encoding='utf-8', errors='replace'):
                    fm = FUNC_RE.match(line)
                    if fm and fm.group(1) not in funcs:
                        funcs[fm.group(1)] = _param_names(fm.group(2))
            except OSError:
                continue
    files = 0
    lines = 0
    for dirpath, dirnames, filenames in os.walk(root):
        dirnames[:] = sorted(d for d in dirnames if d not in ('tests', 'tools', '.godot', '.git'))
        for fn in sorted(filenames):
            if not fn.endswith('.gd'):
                continue
            path = os.path.join(dirpath, fn)
            rel = os.path.relpath(path, os.path.dirname(root.rstrip('/')))
            files += 1
            try:
                src = open(path, encoding='utf-8', errors='replace').read()
            except OSError:
                continue
            match_stack = []      # (indent, subject)
            assign_name = None
            for lineno, raw in enumerate(strip_comments(src), 1):
                lines += 1
                if not raw.strip():
                    continue
                indent = len(raw) - len(raw.lstrip())
                fm = FUNC_RE.match(raw)
                if fm:
                    funcs[fm.group(1)] = _param_names(fm.group(2))
                mm = MATCH_RE.match(raw)
                if mm:
                    while match_stack and match_stack[-1][0] >= len(mm.group(1)):
                        match_stack.pop()
                    match_stack.append((len(mm.group(1)), mm.group(2)))
                am = ASSIGN_RE.match(raw)
                if am:
                    assign_name = am.group(1)
                subject = None
                for ind, subj in reversed(match_stack):
                    if ind < indent:
                        subject = subj
                        break
                is_arm = bool(LIT_ONLY_ARM_RE.match(raw.strip())) and subject is not None
                ok, reason = line_is_id_context(raw, assign_name if '[' in raw else None, subject if is_arm else None)
                if is_arm and ok:
                    kind = 'arm'
                elif '[' in raw and ok:
                    kind = 'membership'
                elif ok:
                    kind = 'comparison'
                else:
                    kind = 'not-an-id-site'
                n_lits = len(HEX_RE.findall(raw)) + len(DEC_RE.findall(raw))
                # A match arm's LABELS are the literals before its colon. A literal after it is the arm's body -
                # `0x482: return 700` returns 700, it does not name card 700 - so only labels count as id hits.
                label_end = raw.find(':') if is_arm else -1
                rec = {'file': rel, 'line': lineno, 'text': raw.strip()[:200], 'kind': kind,
                       'reason': reason, 'lits': n_lits}
                for m in HEX_RE.finditer(raw):
                    v = int(m.group(1).replace('_', ''), 16)
                    r2 = dict(rec)
                    if is_arm and m.start() > label_end:
                        r2['kind'] = 'not-an-id-site'
                        r2['reason'] = 'arm body value, not a label'
                    elif is_arm and rel.endswith('duel_cmds.gd') and OPCODE_KEY_RE.match(raw.strip()):
                        r2['kind'] = 'not-an-id-site'
                        r2['reason'] = 'engine opcode, not a card id'
                    elif is_arm and rel.endswith('duel_cmds.gd') and OPCODE_KEY_RE.match(raw.strip()):
                        r2['kind'] = 'not-an-id-site'
                        r2['reason'] = 'engine opcode, not a card id'
                    elif opcode_context(rel, raw, m.start()) and r2['kind'] != 'arm':
                        r2['kind'] = 'not-an-id-site'
                        r2['reason'] = 'engine opcode, not a card id'
                    elif r2['kind'] == 'comparison' and not (CMP_RE.search(raw) and near_idish(raw, m.start())):
                        r2['kind'] = 'not-an-id-site'
                        r2['reason'] = 'arithmetic or other use, no comparison with an id-ish name nearby'
                    # ARGUMENT POSITION: the literal is inside a call's parentheses. The engine passes card ids to
                    # obfuscated helpers (f543a30(p, 0x461) asks whether p controls 1121), so an argument hit is a
                    # CANDIDATE, not proof: it needs the callee read. Kept separate rather than counted as absent.
                    if r2['kind'] == 'not-an-id-site' and raw[:m.start()].count('(') > raw[:m.start()].count(')'):
                        r2['kind'] = 'argument'
                        r2['reason'] = 'argument position, callee not read'
                        r2['call'] = _callee_at(raw, m.start())
                    hits['hex'].setdefault(v, []).append(r2)
                for m in DEC_RE.finditer(raw):
                    v = int(m.group(1))
                    r2 = dict(rec)
                    if is_arm and m.start() > label_end:
                        r2['kind'] = 'not-an-id-site'
                        r2['reason'] = 'arm body value, not a label'
                    elif is_arm and rel.endswith('duel_cmds.gd') and OPCODE_KEY_RE.match(raw.strip()):
                        r2['kind'] = 'not-an-id-site'
                        r2['reason'] = 'engine opcode, not a card id'
                    elif is_arm and rel.endswith('duel_cmds.gd') and OPCODE_KEY_RE.match(raw.strip()):
                        r2['kind'] = 'not-an-id-site'
                        r2['reason'] = 'engine opcode, not a card id'
                    elif opcode_context(rel, raw, m.start()) and r2['kind'] != 'arm':
                        r2['kind'] = 'not-an-id-site'
                        r2['reason'] = 'engine opcode, not a card id'
                    elif r2['kind'] == 'comparison' and not (CMP_RE.search(raw) and near_idish(raw, m.start())):
                        r2['kind'] = 'not-an-id-site'
                        r2['reason'] = 'arithmetic or other use, no comparison with an id-ish name nearby'
                    if r2['kind'] == 'not-an-id-site' and raw[:m.start()].count('(') > raw[:m.start()].count(')'):
                        r2['kind'] = 'argument'
                        r2['reason'] = 'argument position, callee not read'
                        r2['call'] = _callee_at(raw, m.start())
                    hits['dec'].setdefault(v, []).append(r2)
                    if len(m.group(1)) >= 6:
                        hits['pass'].setdefault(m.group(1).lstrip('0'), []).append(r2)
    # ARGUMENT RESOLUTION: an argument hit is proof only when the callee's own parameter name is a card id.
    # f543130(p, card_id, pos) and f543a30(p, card_id) are declared that way in this tree, so
    # `f543130(p, 0x4e4, 1) * 500` names 1252 and is not an amount.
    for table in ('hex', 'dec'):
        for value, recs in hits[table].items():
            for rec in recs:
                if rec['kind'] != 'argument':
                    continue
                callee, idx = rec.get('call') or (None, None)
                params = funcs.get(callee or '')
                if params and idx is not None and idx < len(params) and ID_NAME_RE.search(params[idx]):
                    rec['kind'] = 'argument-card_id'
                    rec['reason'] = 'argument %d of %s() is declared %r' % (idx, callee, params[idx])
    return hits, files, lines


OPCODE_TABLE_RE = re.compile(r'^\s*0x([0-9a-fA-F]+)\s*:\s*\[\s*"f[0-9a-f]+"', re.M)


def opcode_set(root):
    """Every command number the engine dispatches on, read from its own command table. A card id that equals one of
    these numbers is a number that appears in production source for two unrelated reasons."""
    path = os.path.join(root, 'core', 'duel_cmds.gd')
    if not os.path.exists(path):
        for dirpath, _dn, fns in os.walk(root):
            if 'duel_cmds.gd' in fns:
                path = os.path.join(dirpath, 'duel_cmds.gd')
                break
    if not os.path.exists(path):
        return set()
    return {int(v, 16) for v in OPCODE_TABLE_RE.findall(open(path, encoding='utf-8', errors='replace').read())}


IDPOS_KINDS = ('arm', 'comparison', 'membership', 'argument-card_id')


def strict_bucket(found, opcodes, cid):
    """Split one id's hits into the two things the census was conflating."""
    idpos, opc = [], []
    for rep, recs in found.items():
        for rec in recs:
            if rec.get('reason') == 'engine opcode, not a card id':
                opc.append((rep, rec))
            elif rec['kind'] in IDPOS_KINDS:
                idpos.append((rep, rec))
    return idpos, opc, (cid in opcodes)


def main():
    ap = argparse.ArgumentParser()
    ap.add_argument('--root', required=True, help='the game/ directory to scan')
    ap.add_argument('--census', required=True, help='TSV with id/name columns')
    ap.add_argument('--cards', help='extra_cards.json, for passcodes')
    ap.add_argument('--tsv', help='write the per-id table here')
    ap.add_argument('--ids', help='comma-separated ids to print in detail')
    ap.add_argument('--verbose', action='store_true')
    ap.add_argument('--strict', action='store_true', help='split every id into a card-id-position hit and an engine-opcode coincidence')
    a = ap.parse_args()

    census = []
    with open(a.census, encoding='utf-8') as fh:
        header = fh.readline().rstrip('\n').split('\t')
        for row in fh:
            parts = row.rstrip('\n').split('\t')
            if not parts or not parts[0].strip():
                continue
            census.append({'id': int(parts[0]), 'name': parts[1] if len(parts) > 1 else '',
                           'tsv_pass': parts[2] if len(parts) > 2 else ''})

    passcodes = {}
    if a.cards and os.path.exists(a.cards):
        data = json.load(open(a.cards, encoding='utf-8'))
        rows = data['cards'] if isinstance(data, dict) else data
        for r in rows:
            pw = str(r.get('password', '')).strip().lower()
            if pw and pw != 'ffffffff':
                passcodes[int(r['internal_id'])] = pw.lstrip('0') or '0'

    hits, files, lines = scan(a.root)
    print('# scanned %d .gd files, %d lines under %s' % (files, lines, a.root))

    out = []
    for row in census:
        cid = row['id']
        found = {}
        false_pos = 0
        for rep, table, key in (('decimal', 'dec', cid), ('hex', 'hex', cid)):
            for rec in hits[table].get(key, []):
                if rec['kind'] == 'not-an-id-site':
                    false_pos += 1
                    continue
                found.setdefault(rep + ':' + rec['kind'], []).append(rec)
        pw = passcodes.get(cid) or (row['tsv_pass'].lstrip('0') if row['tsv_pass'] not in ('', '-', 'ffffffff') else '')
        if pw:
            for rec in hits['pass'].get(pw, []):
                if rec['kind'] != 'not-an-id-site':
                    found.setdefault('passcode', []).append(rec)
        reps = sorted(found)
        # PRESENTATION ORDER: a match arm is the strongest card-id evidence, then a comparison, then a list, then a
        # proven card_id argument. An unproven argument hit is never shown as a cell's first site - it is the noise
        # column (700 as damage, 0xe68 as an address offset), not evidence.
        RANK = {'arm': 0, 'comparison': 1, 'membership': 2, 'argument-card_id': 3, 'argument': 9}
        own = None
        grouped_only = True
        for rep in sorted(reps, key=lambda r: RANK.get(r.split(':')[-1], 8)):
            for rec in found[rep]:
                if rec['kind'] == 'argument':
                    continue
                if rec['lits'] <= 4:
                    grouped_only = False
                    if own is None:
                        own = (rep, rec)
        arg_only = bool(reps) and all(r.endswith(':argument') for r in reps)
        if not reps:
            cat = 'UNSEARCHABLE'
        elif arg_only:
            cat = 'ARGUMENT-ONLY'
        elif grouped_only:
            cat = 'GROUPED'
        else:
            cat = 'OWN'
        first = ''
        if own:
            first = '%s:%d %s' % (own[1]['file'], own[1]['line'], own[1]['text'][:90])
        elif reps:
            rec = found[reps[0]][0]
            first = '%s:%d %s' % (rec['file'], rec['line'], rec['text'][:90])
        out.append({'id': cid, 'name': row['name'], 'cat': cat, 'reps': '|'.join(reps),
                    'first': first, 'false_pos': false_pos, 'found': found})
        if a.verbose or (a.ids and str(cid) in a.ids.split(',')):
            print('\n== %d %s :: %s' % (cid, row['name'], cat))
            for rep in reps:
                for rec in found[rep][:6]:
                    print('   %-18s %s:%d  %s' % (rep, rec['file'], rec['line'], rec['text'][:150]))

    counts = {}
    for r in out:
        counts[r['cat']] = counts.get(r['cat'], 0) + 1
    print('\n# categories: ' + ', '.join('%s=%d' % kv for kv in sorted(counts.items())))
    for cat in ('UNSEARCHABLE', 'ARGUMENT-ONLY', 'GROUPED', 'OWN'):
        ids = [r['id'] for r in out if r['cat'] == cat]
        print('# %s (%d): %s' % (cat, len(ids), ' '.join(str(i) for i in ids)))


    opcodes = opcode_set(a.root)
    if a.strict:
        rows, n_idpos = [], 0
        for r in out:
            idpos, opc, collides = strict_bucket(r['found'], opcodes, r['id'])
            verdict = 'ID-POSITION' if idpos else ('OPCODE-COINCIDENCE' if opc else 'NO-LITERAL')
            if idpos:
                n_idpos += 1
            rows.append((r['id'], r['name'], r['cat'], verdict, len(idpos), len(opc), collides, idpos, opc))
        coin = [x for x in rows if x[3] == 'OPCODE-COINCIDENCE']
        print('# STRICT: %d of %d census ids have a literal in a card-id position; %d have only an opcode coincidence'
              % (n_idpos, len(rows), len(coin)))
        print('# ids whose NUMBER is also an engine command number: %d'
              % len([x for x in rows if x[6]]))
        if coin:
            print('# OPCODE-COINCIDENCE (%d): %s' % (len(coin), ' '.join(str(x[0]) for x in coin)))
            for x in coin:
                print('#   %d %s :: %s' % (x[0], x[1], x[7] or 'no id-position hit'))
        if a.tsv:
            with open(a.tsv + '.strict', 'w', encoding='utf-8') as fh:
                fh.write('id\tname\tcategory\tverdict\tid_position_hits\topcode_hits\tnumber_is_an_opcode\n')
                for x in rows:
                    fh.write('%d\t%s\t%s\t%s\t%d\t%d\t%s\n' % (x[0], x[1], x[2], x[3], x[4], x[5], x[6]))
            print('# wrote %s.strict' % a.tsv)

    if a.tsv:
        with open(a.tsv, 'w', encoding='utf-8') as fh:
            fh.write('id\tname\tcategory\trepresentations\tfirst_own_site\tfalse_positive_hits\n')
            for r in out:
                fh.write('%d\t%s\t%s\t%s\t%s\t%d\n' % (r['id'], r['name'], r['cat'], r['reps'], r['first'], r['false_pos']))
        print('# wrote %s' % a.tsv)
    return 0


if __name__ == '__main__':
    sys.exit(main())
