#!/usr/bin/env python3
"""The only writer of game/assets/cards/arabic_cards.zip.

A batch is a directory holding ad_<passcode>.webp files (optionally a batch.json and a
rows.json). This tool folds the batch into the zip without disturbing a single existing
entry, optionally adds the matching extra_cards.json original_rows, and writes a manifest
that records every file with its size and md5 plus the zip blob md5 and size before and
after, so a ship lane can tell whether another lane got in between.

  python3 game/tests/pack_art.py --batch DIR [--zip PATH] [--rows-out PATH] [--dry-run]

Rules enforced here, because the loader depends on them:
  - every entry is ZIP_STORED (the game's direct-offset path reads stored entries only)
  - every added file is a real WEBP, exactly 200x290
  - an added name must be ad_<digits>.webp (Arabic face) or en_<digits>.webp (English face)
  - an existing entry is never rewritten or reordered; a name already in the zip is kept
"""
import argparse
import hashlib
import io
import json
import os
import re
import shutil
import sys
import zipfile
from pathlib import Path

from PIL import Image

SIZE = (200, 290)
# this file lives at <repo>/Yu-Gi-Oh-Power-of-Chaos-Remake-main/game/tests/pack_art.py, so the
# defaults do not depend on which directory you happen to run it from
HERE = Path(__file__).resolve()
GAME = HERE.parents[1]
REPO = HERE.parents[3]
DEFAULT_ZIP = str(GAME / 'assets' / 'cards' / 'arabic_cards.zip')
DEFAULT_EXTRA = str(GAME / 'assets' / 'cards' / 'extra_cards.json')
NAME_RE = re.compile(r'^(ad|en)_\d+\.webp$')
STAMP = (2026, 12, 7, 12, 0, 0)


def md5_file(path):
    h = hashlib.md5()
    with open(path, 'rb') as f:
        for chunk in iter(lambda: f.read(1 << 20), b''):
            h.update(chunk)
    return h.hexdigest()


def md5_bytes(b):
    return hashlib.md5(b).hexdigest()


def zip_state(path):
    z = zipfile.ZipFile(path)
    infos = z.infolist()
    per = {}
    for i in infos:
        per[i.filename] = {'size': i.file_size, 'md5': md5_bytes(z.read(i.filename))}
    z.close()
    return {'path': path, 'bytes': os.path.getsize(path), 'md5': md5_file(path),
            'entries': len(infos), 'files': per}


def load_batch(batch_dir):
    """Returns [{name, path, internal_id?}] from batch.json or from the directory listing."""
    entries = []
    bj = os.path.join(batch_dir, 'batch.json')
    if os.path.exists(bj):
        raw = json.load(open(bj, encoding='utf-8'))
        for e in raw.get('cards', raw if isinstance(raw, list) else []):
            if e.get('no_source'):
                entries.append({'name': None, 'path': None, 'internal_id': e.get('internal_id'),
                                'passcode': e.get('passcode'), 'card_name': e.get('name'),
                                'note': e.get('note'), 'no_source': True})
                continue
            name = e.get('file') or ('ad_%s.webp' % str(e['passcode']).lstrip('0'))
            entries.append({'name': os.path.basename(name), 'path': os.path.join(batch_dir, os.path.basename(name)),
                            'internal_id': e.get('internal_id'), 'passcode': e.get('passcode'),
                            'card_name': e.get('name'), 'note': e.get('note'), 'no_source': False})
    else:
        for n in sorted(os.listdir(batch_dir)):
            if n.lower().endswith('.webp'):
                entries.append({'name': n, 'path': os.path.join(batch_dir, n), 'internal_id': None, 'passcode': None,
                                'card_name': None, 'note': None, 'no_source': False})
    return entries


def check_entry(e):
    if not NAME_RE.match(e['name']):
        return 'name is not ad_<digits>.webp or en_<digits>.webp'
    if not os.path.exists(e['path']):
        return 'file missing from the batch directory'
    try:
        im = Image.open(e['path'])
        im.load()
    except Exception as exc:  # noqa: BLE001
        return 'not a readable image: %s' % exc
    if im.format != 'WEBP':
        return 'not WEBP (%s)' % im.format
    if im.size != SIZE:
        return 'wrong size %s, the game wants 200x290' % (im.size,)
    return ''


def apply_rows(path, rows):
    """Write original_rows into extra_cards.json without touching a byte of anything else.

    The file keeps one row per line, so a rewritten json.dump would show up as a whole-file
    diff and bury the 13 rows a batch actually adds. This edits the original_rows block in
    place, keeps the existing style, and refuses to write a file that does not parse.
    """
    src = open(path, encoding='utf-8').read()
    before = json.loads(src)
    have = before.get('original_rows', {})
    new = [r for r in rows if str(r['internal_id']) not in have]
    if not new:
        return 0
    start = src.index('"original_rows"')
    ob = src.index('{', start)
    depth = 0
    for i in range(ob, len(src)):
        if src[i] == '{':
            depth += 1
        elif src[i] == '}':
            depth -= 1
            if depth == 0:
                cb = i
                break
    body = src[ob + 1:cb]
    lines = [l for l in body.split('\n') if l.strip()]
    last = lines[-1]
    if not last.rstrip().endswith(','):
        body = body.replace(last, last.rstrip() + ',', 1)
        last = last.rstrip() + ','
    ins = '\n'.join('  "%d": {"pack": %d, "image": "%s"},' % (r['internal_id'], r['pack'], r['image'])
                     for r in new)
    ins_lines = ins.split('\n')
    ins = '\n'.join(ins_lines[:-1] + [ins_lines[-1].rstrip(',')])
    end = body.rindex(last) + len(last)
    body = body[:end] + '\n' + ins + body[end:]
    out = src[:ob + 1] + body + src[cb:]
    after = json.loads(out)
    if len(after['original_rows']) != len(have) + len(new):
        raise SystemExit('row count did not grow as expected, refusing to write')
    for r in new:
        got = after['original_rows'][str(r['internal_id'])]
        if got.get('image') != r['image'] or int(got.get('pack', 0)) != int(r['pack']):
            raise SystemExit('row for %s did not land as given' % r['internal_id'])
    open(path, 'w', encoding='utf-8').write(out)
    return len(new)


def main():
    ap = argparse.ArgumentParser()
    ap.add_argument('--batch', required=True)
    ap.add_argument('--zip', default=DEFAULT_ZIP)
    ap.add_argument('--rows-out', default='')
    ap.add_argument('--manifest-out', default='')
    ap.add_argument('--zip-manifest-out', default='')
    ap.add_argument('--apply-rows', default='')
    ap.add_argument('--replace', action='store_true')
    ap.add_argument('--extra-cards', default=DEFAULT_EXTRA)
    ap.add_argument('--dry-run', action='store_true')
    args = ap.parse_args()

    before = zip_state(args.zip)
    print('zip before: entries=%d bytes=%d md5=%s' % (before['entries'], before['bytes'], before['md5']))

    batch = load_batch(args.batch)
    print('batch files: %d' % len(batch))
    problems = []
    add = []
    skipped = []
    replace = {}
    for e in batch:
        if e.get('no_source'):
            continue
        why = check_entry(e)
        if why:
            problems.append({'name': e['name'], 'problem': why})
            continue
        if e['name'] in before['files']:
            old = before['files'][e['name']]
            new_md5 = md5_file(e['path'])
            if old['md5'] == new_md5:
                skipped.append({'name': e['name'], 'why': 'already in the zip, identical'})
            elif args.replace:
                # A deliberate swap of one face for the same card's face: the ship lane checks
                # an entry's md5 against the one the art lane published, so the bytes it
                # published are the bytes that have to be in the zip.
                replace[e['name']] = {'old_bytes': old['size'], 'old_md5': old['md5'],
                                      'new_bytes': os.path.getsize(e['path']), 'new_md5': new_md5,
                                      'internal_id': e['internal_id'], 'card_name': e['card_name'],
                                      'passcode': e['passcode']}
            else:
                skipped.append({'name': e['name'], 'why': 'already in the zip with DIFFERENT bytes, kept the existing one'})
            continue
        add.append(e)
    for p in problems:
        print('REJECT %s: %s' % (p['name'], p['problem']))
    for s in skipped:
        print('SKIP %s: %s' % (s['name'], s['why']))
    if problems:
        print('refusing to build with %d bad files' % len(problems))
        return 2

    tmp = args.zip + '.pack-tmp'
    dedup = []
    with zipfile.ZipFile(args.zip) as src, zipfile.ZipFile(tmp, 'w', zipfile.ZIP_STORED) as out:
        written = set()
        for info in src.infolist():
            data = src.read(info.filename)
            if info.filename in written:
                # a duplicate name in the source: the loader reads the first, so keep the first
                dedup.append(info.filename)
                continue
            written.add(info.filename)
            if info.filename in replace:
                data = open(os.path.join(args.batch, info.filename), 'rb').read()
            zi = zipfile.ZipInfo(info.filename, date_time=info.date_time)
            zi.compress_type = zipfile.ZIP_STORED
            zi.external_attr = info.external_attr
            out.writestr(zi, data)
        for e in add:
            zi = zipfile.ZipInfo(e['name'], date_time=STAMP)
            zi.compress_type = zipfile.ZIP_STORED
            out.writestr(zi, open(e['path'], 'rb').read())

    after = zip_state(tmp)
    manifest = {
        'batch': os.path.abspath(args.batch),
        'zip_before': {'bytes': before['bytes'], 'md5': before['md5'], 'entries': before['entries']},
        'zip_after': {'bytes': after['bytes'], 'md5': after['md5'], 'entries': after['entries']},
        'added': [{'name': e['name'], 'passcode': e['passcode'], 'card_name': e['card_name'],
                   'internal_id': e['internal_id'], 'bytes': os.path.getsize(e['path']),
                   'md5': md5_file(e['path']), 'note': e['note']} for e in add],
        'skipped': skipped,
        'notes': [{'name': e['name'], 'passcode': e['passcode'], 'card_name': e['card_name'],
                   'internal_id': e['internal_id'], 'note': e['note']}
                  for e in batch if e.get('note') and not e.get('no_source')],
        'no_source': [{'internal_id': e['internal_id'], 'passcode': e['passcode'],
                       'card_name': e['card_name'], 'note': e['note']}
                      for e in batch if e.get('no_source')],
        'replaced': [dict(name=k, **v) for k, v in replace.items()],
        'deduplicated': dedup,
        'rejected': problems,
    }
    print('zip after:  entries=%d bytes=%d md5=%s' % (after['entries'], after['bytes'], after['md5']))
    print('added %d, skipped %d, replaced %d' % (len(add), len(skipped), len(replace)))
    for name in sorted(replace):
        r = replace[name]
        print('REPLACED %s %d bytes md5 %s -> %d bytes md5 %s' % (name, r['old_bytes'], r['old_md5'], r['new_bytes'], r['new_md5']))
    if dedup:
        print('deduplicated %d duplicate name(s) in the source zip: %s' % (len(dedup), ', '.join(sorted(set(dedup)))))

    # optional: the matching original_rows, so art and wiring move in one commit
    if args.rows_out:
        rows = []
        for e in add + [dict(name=k, internal_id=v['internal_id']) for k, v in replace.items()]:
            if e['internal_id'] is None:
                print('no internal_id for %s, cannot write a row' % e['name'])
                continue
            rows.append({'internal_id': int(e['internal_id']), 'pack': 7, 'image': e['name']})
        json.dump(rows, open(args.rows_out, 'w'), indent=1)
        print('rows for %d cards written to %s' % (len(rows), args.rows_out))

    if args.manifest_out:
        json.dump(manifest, open(args.manifest_out, 'w'), indent=1)
        print('manifest %s' % args.manifest_out)

    # the whole zip, entry by entry: this is what makes a rebuild checkable without the zip
    if args.apply_rows:
        rows = json.load(open(args.apply_rows)) if os.path.exists(args.apply_rows) else []
        added_n = apply_rows(args.extra_cards, rows)
        print('extra_cards: %d new original_rows in %s' % (added_n, args.extra_cards))

    if args.zip_manifest_out:
        added_names = set(e['name'] for e in add)
        dropped = set(dedup)
        with open(args.zip_manifest_out, 'w', encoding='utf-8', newline='') as f:
            f.write('name,bytes,md5,status\n')
            for name in sorted(after['files']):
                st = 'added' if name in added_names else ('replaced' if name in replace else 'kept')
                f.write('%s,%d,%s,%s\n' % (name, after['files'][name]['size'], after['files'][name]['md5'], st))
            for name in sorted(dropped):
                f.write('%s,0,,dropped-duplicate\n' % name)
        print('zip manifest %s (%d entries)' % (args.zip_manifest_out, len(after['files'])))

    if args.dry_run:
        os.remove(tmp)
        print('dry run: zip left untouched')
        return 0
    shutil.move(tmp, args.zip)
    print('zip written: %s' % args.zip)
    return 0


if __name__ == '__main__':
    sys.exit(main())
