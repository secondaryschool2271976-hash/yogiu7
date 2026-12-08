#!/usr/bin/env python3
"""Verify a batch of ad_<passcode>.webp files against their own card, before they are packed.

Run this on the batch directory before pack_art.py, so the zip only ever receives a face
that has been checked against the card it claims to be.

For each file: the oracle name for the passcode, the art source's English name on that
same passcode page, a fresh download of that passcode's art resized to 200x290, and the
mean absolute difference against the file being added. A file passes only when the oracle
name matches the name the batch claims, the art page name matches the oracle, the file is
a 200x290 WEBP, and its pixels match that passcode's own art.

  python3 game/tests/verify_art.py --batch DIR [--dump ygoprodeck_all.json] [--out verify.json]

The batch.json names are what gets checked against, so a lane that mislabels a file is
caught here rather than by eye later. Art page names can carry HTML entities (an
apostrophe comes back as &#039;), so they are unescaped before comparing: a name that
merely looks different because of an entity is not a rejection.
"""
import argparse
import html as htmllib
import io
import json
import os
import re
import sys
import time
import unicodedata
import urllib.error
import urllib.request

from PIL import Image, ImageChops, ImageStat

UA = {'User-Agent': 'Mozilla/5.0 (compatible; poc-card-art/1.0)'}
SIZE = (200, 290)
AD_CARD = 'https://arab-duelists.com/cards/%s'
AD_IMG = 'https://arab-duelists.com/media/cards/%s.jpg'
DUMP = '/tmp/dl/ygoprodeck_all.json'

def load_batch(batch_dir):
    bj = os.path.join(batch_dir, 'batch.json')
    if os.path.exists(bj):
        raw = json.load(open(bj, encoding='utf-8'))
        cards = raw.get('cards', raw if isinstance(raw, list) else [])
        return [(int(c['internal_id']), str(c['passcode']), c.get('name') or '',
                 os.path.join(batch_dir, c.get('file') or ('ad_%s.webp' % str(c['passcode']).lstrip('0'))))
                for c in cards]
    return [(0, n[len('ad_'):-len('.webp')], '', os.path.join(batch_dir, n))
            for n in sorted(os.listdir(batch_dir)) if n.startswith('ad_') and n.endswith('.webp')]


BATCH_HARDCODED = [
    (3622, '9411399', 'Destiny HERO Malicious', '/tmp/batch_hero1/ad_9411399.webp'),
    (27780618, '27780618', 'Vision HERO Vyon', '/downloads/ad_27780618-22a3d7bd.webp'),
    (3683, '83965310', 'Destiny HERO Plasma', '/downloads/ad_83965310-08b24037.webp'),
    (3684, '85854214', "Hero's Rule 2", '/downloads/ad_85854214-d990bee2.webp'),
    (3685, '22093873', 'Masked HERO Divine Wind', '/downloads/ad_22093873-0fea593b.webp'),
    (3686, '10920352', 'Masked HERO Vapor', '/downloads/ad_10920352-f9926cb6.webp'),
    (3687, '54641720', 'Destiny HERO Dreadnought Master', '/downloads/ad_54641720-36536649.webp'),
    (3688, '93657021', 'Destiny HERO Dusktopia', '/downloads/ad_93657021-ce129d66.webp'),
    (3694, '36625827', 'Destiny HERO Dread Servant', '/downloads/ad_36625827-d60838a1.webp'),
    (3695, '12071500', 'Dark Calling', '/downloads/ad_12071500-9ef6d85f.webp'),
    (3696, '94820406', 'Dark Fusion', '/downloads/ad_94820406-8ceaa70d.webp'),
    (3697, '21143940', 'Mask Change', '/downloads/ad_21143940-cbaa45f2.webp'),
    (3698, '93600443', 'Mask Change II', '/downloads/ad_93600443-6b989802.webp'),
]



def norm(s):
    s = unicodedata.normalize('NFKD', str(s))
    s = ''.join(ch for ch in s if not unicodedata.combining(ch))
    s = s.lower()
    s = re.sub(r'[^a-z0-9]+', ' ', s)
    return ' '.join(s.split())


def fetch(url, tries=3, timeout=45):
    last = None
    for i in range(tries):
        try:
            req = urllib.request.Request(url, headers=UA)
            with urllib.request.urlopen(req, timeout=timeout) as r:
                return r.read()
        except urllib.error.HTTPError as exc:
            if exc.code in (400, 404):
                raise
            last = exc
        except Exception as exc:  # noqa: BLE001
            last = exc
        time.sleep(1.2 * (i + 1))
    raise last


def ad_english_name(html):
    m = re.search(r'lang="en"[^>]*>\s*<b[^>]*>(.*?)</b>', html, re.S)
    if not m:
        return ''
    return htmllib.unescape(re.sub(r'<[^>]+>', '', m.group(1))).strip()


def mad(a, b):
    diff = ImageChops.difference(a.convert('RGB'), b.convert('RGB'))
    st = ImageStat.Stat(diff)
    return sum(st.mean) / 3.0


def strip_top(src):
    """First row of the site's own footer band, or None.

    arab-duelists.com appends a footer to every card image: the site name and the passcode on a flat
    teal band. The band is the only part of the image that is strongly green over red (the card frames
    are not, and the drop shadow under the band is dark), so it is found by scanning up from the bottom
    edge and stopping at the first row that is not teal.
    """
    w, h = src.size
    px = src.load()
    top = None
    for y in range(h - 1, max(0, int(h * 0.85)), -1):
        r = g = 0
        n = 0
        for x in range(0, w, 9):
            c = px[x, y]
            r += c[0]
            g += c[1]
            n += 1
        r //= n
        g //= n
        if g - r > 50 and g > 100:
            top = y
        elif top is not None:
            break
    return top


def strip_variants(src):
    """The same card with the site's footer band cut off, in the two geometries the gate already allows.

    A face cut above the band is the same art as the banded source, and before this the gate could not
    pass one: every comparison ran against an image that still carried the band, so a strip-free face
    scored mad 39 and was rejected for being clean. Best-of comparison keeps the banded faces passing.
    """
    top = strip_top(src)
    if not top or top < src.size[1] // 2:
        return []
    cut = src.crop((0, 0, src.size[0], top))
    w, h = cut.size
    target = SIZE[0] / float(SIZE[1])
    out = [('strip-stretch', cut.resize(SIZE, Image.LANCZOS))]
    if w / float(h) > target:
        nw = int(h * target)
        box = ((w - nw) // 2, 0, (w - nw) // 2 + nw, h)
    else:
        nh = int(w / target)
        box = (0, (h - nh) // 2, w, (h - nh) // 2 + nh)
    out.append(('strip-crop', cut.crop(box).resize(SIZE, Image.LANCZOS)))
    return out


def main():
    args = argparse.ArgumentParser()
    args.add_argument('--batch', required=True)
    args.add_argument('--dump', default=DUMP)
    args.add_argument('--out', default='')
    args.add_argument('--only', default='')
    a = args.parse_args()
    oracle = {}
    if os.path.exists(a.dump):
        raw = json.load(open(a.dump, encoding='utf-8'))
        for c in raw.get('data', []):
            oracle[str(c.get('id'))] = c.get('name', '')
    batch = load_batch(a.batch)
    if a.only:
        batch = [r for r in batch if r[1] == a.only]
    out = []
    for internal_id, passcode, claimed, path in batch:
        rec = {'internal_id': internal_id, 'passcode': passcode, 'claimed_name': claimed, 'file': path}
        if not os.path.exists(path):
            rec.update(verdict='FAIL', reason='file missing')
            out.append(rec)
            print('FAIL %s %s file missing' % (internal_id, passcode))
            continue
        im = Image.open(path)
        im.load()
        rec.update(size=list(im.size), format=im.format, bytes=os.path.getsize(path))
        if im.size != SIZE or im.format != 'WEBP':
            rec.update(verdict='FAIL', reason='not 200x290 WEBP')
            out.append(rec)
            print('FAIL %s %s wrong format/size %s %s' % (internal_id, passcode, im.size, im.format))
            continue
        oname = oracle.get(str(int(passcode)), '')
        rec['oracle_name'] = oname
        if not oname:
            rec.update(verdict='FAIL', reason='passcode not in oracle')
            out.append(rec)
            print('FAIL %s %s passcode not in oracle' % (internal_id, passcode))
            continue
        if claimed and norm(oname) != norm(claimed):
            rec.update(verdict='FAIL', reason='name_differs')
            out.append(rec)
            print('FAIL %s %s oracle=[%s] claimed=[%s]' % (internal_id, passcode, oname, claimed))
            continue
        try:
            html = fetch(AD_CARD % int(passcode)).decode('utf-8', 'replace')
            adn = ad_english_name(html)
            rec['art_source_name'] = adn
            if adn and norm(adn) != norm(oname):
                rec.update(verdict='FAIL', reason='art_source_name_differs')
                out.append(rec)
                print('FAIL %s %s art=[%s] oracle=[%s]' % (internal_id, passcode, adn, oname))
                continue
            raw = fetch(AD_IMG % int(passcode))
            src = Image.open(io.BytesIO(raw))
            src.load()
            src = src.convert('RGB')
            rec['source_size'] = list(src.size)
            # Two honest ways to get from a 813x1185 source to 200x290: stretch, or crop the
            # sliver of aspect difference away first. The pack holds both, so both count as
            # the same art; what a file must not be is a different card's art, and no wrong
            # source gets anywhere near these numbers.
            variants = []
            if src.size != SIZE:
                variants.append(('stretch', src.resize(SIZE, Image.LANCZOS)))
                w, h = src.size
                target = SIZE[0] / float(SIZE[1])
                if w / float(h) > target:
                    nw = int(h * target)
                    box = ((w - nw) // 2, 0, (w - nw) // 2 + nw, h)
                else:
                    nh = int(w / target)
                    box = (0, (h - nh) // 2, w, (h - nh) // 2 + nh)
                variants.append(('crop', src.crop(box).resize(SIZE, Image.LANCZOS)))
            else:
                variants.append(('asis', src))
            # A strip-free face is the same art, so it gets the same comparison against the source with
            # the site's footer band cut off. Additive: a banded file still matches its banded variants.
            for name_v, v in strip_variants(src):
                variants.append((name_v, v))
            d = None
            geo = ''
            for name_v, v in variants:
                buf = io.BytesIO()
                v.save(buf, 'WEBP', quality=75, method=6)
                buf.seek(0)
                mine = Image.open(buf)
                mine.load()
                dv = mad(mine, im)
                if d is None or dv < d:
                    d = dv
                    geo = name_v
            rec['mad'] = round(d, 3)
            rec['geometry'] = geo
            if d > 8.0:
                rec.update(verdict='FAIL', reason='pixels_differ mad=%.2f (%s)' % (d, geo))
                out.append(rec)
                print('FAIL %s %s pixels differ mad=%.2f (%s)' % (internal_id, passcode, d, geo))
                continue
            rec.update(verdict='PASS')
            out.append(rec)
            print('PASS %s %s [%s] mad=%.2f (%s) bytes=%d art=[%s]' % (internal_id, passcode, oname, d, geo, rec['bytes'], adn or '-'))
        except urllib.error.HTTPError as exc:
            rec.update(verdict='FAIL', reason='art source HTTP %s' % exc.code)
            out.append(rec)
            print('FAIL %s %s art source HTTP %s' % (internal_id, passcode, exc.code))
        except Exception as exc:  # noqa: BLE001
            rec.update(verdict='FAIL', reason='error %s' % exc)
            out.append(rec)
            print('FAIL %s %s error %s' % (internal_id, passcode, exc))
        time.sleep(0.3)
    dest = a.out or os.path.join(a.batch, 'verify.json')
    json.dump(out, open(dest, 'w', encoding='utf-8'), ensure_ascii=False, indent=1)
    bad = [r for r in out if r['verdict'] != 'PASS']
    print('total %d pass %d fail %d' % (len(out), len(out) - len(bad), len(bad)))
    sys.exit(1 if bad else 0)


if __name__ == '__main__':
    main()
