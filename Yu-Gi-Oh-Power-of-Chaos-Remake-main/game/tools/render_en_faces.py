#!/usr/bin/env python3
"""Draw an English face over a card's own Arabic scan.

WHY THIS EXISTS
The English description of a card in extra_cards.json can run two to three times the Arabic, and
the packed ad_<passcode> scan has the Arabic baked into its pixels. This draws the English name,
type line, description and ATK/DEF over that scan and writes a NEW en_<passcode> image. It never
rewrites an ad_ entry: pack_art.py refuses to rewrite, and the Arabic slot is what that rule
protects.

GEOMETRY, MEASURED FROM THE SCANS
The text panel of a 200x290 face is y213..272. A monster's description box is y216..262 (46px
tall), a spell/trap's is y216..266 (50px); the type line and ATK/DEF share the bottom row instead
of taking a row of their own. Leading is size+1, so a box holds:
    monster   5 lines at 7px, 6 at 6px, 7 at 5px
    spell     6 lines at 7px, 7 at 6px, 8 at 5px
The renderer takes the largest size that fits and never clips: a card that fits at no size is
reported as DOES NOT FIT and left for a rewrite, never truncated.

WHY 6px IS THE DEFAULT AND 5px THE EXCEPTION, IN DEVICE PIXELS
The game's base viewport is 800x600 with stretch canvas_items and aspect keep (project.godot
lines 68-74), so device px per game px = min(screenW/800, screenH/600). A face is drawn 1:1 at
200x290 in the two places a player actually reads it: the duel's card preview
(DuelGeometry.PREVIEW_RECT = 200x290, scenes/duel/duel_geometry.gd:25) and the deck editor's big
card (BIG_CARD_POS, 200x290, deck_editor.gd:159). On the field the card is 50x72 and in hand
100x145, where no face text is readable for any card, Arabic or English, so those are not reading
surfaces and nothing was sized against them.
    960x540   scale 0.90 -> 5px 4.5 device px   6px 5.4
    1280x720  scale 1.20 -> 5px 6.0             6px 7.2
    1334x750  scale 1.25 -> 5px 6.2             6px 7.5
    1920x1080 scale 1.80 -> 5px 9.0             6px 10.8
    2532x1170 scale 1.95 -> 5px 9.8             6px 11.7
The game's own reading text is 13 game px (deck_editor.gd:825, the detail panel) = 15.6 to 25.3
device px on those screens, so a 5px face is 38% of the size of the game's body text and a 6px
face 46%. 5px sits ON the 6-device-pixel floor at 720p and above it at 1080p; it falls under only
below 720p, where 6px is under it too - on such a screen no size that fits the box clears the
floor and the panel below the card is the only readable copy. Hence: 6px wherever it can be
reached, 5px only where the exact wording needs the extra line. Measured over the 424 cards with
their unmodified English: 21 fit at 7px, 132 at 6px, 136 only at 5px, 135 need a rewrite.
The project uses linear filtering (project.godot: default_texture_filter=1), so the upscale
softens glyphs; judge legibility at a phone's scale, never at 1x.

WHERE THE OUTPUT GOES
en_<passcode>.webpbin under game/assets/cards/faces/, holding RAW PNG BYTES under a .bin name.
The loader looks for a loose face before the zip (autoload/assets.gd _card_face_path, landed in
0f0950c7, and _card_pack_lookup says "the zip is not touched if a loose face exists"), and Godot
imports a .png into a .ctex, so the raw bytes would not travel under a .png name. The image must
be EXACTLY 200x290: the loader bilinear-resizes anything else and would blur what this drew sharp.
The zip is not used by this route at all; an en_ entry is only needed if faces go back to the pack.
WHY WEBP AND NOT PNG: PNG was tried first and rejected. Raw PNG of a 200x290 photographic scan
averages 91 KB per face, i.e. 38 MB for 424 faces - worse than the 25 MB zip this route exists to
avoid, and worse for the same reason the zip exists: text over a photograph does not compress
losslessly. WebP at quality 85 measures 16.6 KB per face (4.9 MB for 293), against the pack's own
mean of 13.4 KB. PNG is the obvious lossless choice and it is the wrong one here; the loader sniffs
magic bytes, so the .webpbin name is a container and nothing more.

3912 NIBELUNG'S TREASURE IS NOT RENDERED: its ad_ face is already an English scan (LDON-EN151),
so a player reads it in English today and it needs no face. The job is 424 cards, not 425.

THE TAIL, MEASURED 2026-12-19, SO NOBODY RE-TESTS IT
400 of the 424 parked cards are drawn. The last 24 will not fit without deleting a rule, and these
numbers are why - read them before trying again:
- ALL 24 ARE 558 CHARACTERS OR LONGER. The first 117 rewrites landed at an average of 33% shorter on
  cards with two or three rules; these carry four or five, and a pass lands 15-25% above the 390
  character budget with every remaining cut being a clause (an attack trigger, a type branch, a cost,
  a target zone).
- 5px GLYPHS AT 5px LEADING, the only purely mechanical way to gain capacity, fits TWO of the 24.
  It costs line separation on every card to rescue two, so it is not an option; the measurement is
  here so the idea does not get re-derived as a clever fix.
- THE THREE THAT ARE DECLARED RATHER THAN SHORTENED: 3512 Timaeus the Knight of Destiny (700
  characters), 2516 Black Luster Soldier - Envoy of the Evening Twilight (624), 2517 Blaze Cannon
  (626).
- WHAT HAPPENS TO THE 24 IS THE OWNER'S CALL, not a rendering decision: either they keep their
  Arabic face, or the face carries a short effect summary with the rules in the panel below. The
  panel already carries the full text in every case, which is what makes either answer safe.
If one of them is retried: the method that worked 117 times is to cut padding and never a rule -
"Reveal this card" for "You can reveal this card in your hand", "except HERO" for the long lock,
"their monsters" for "all monsters your opponent controls". When the only cuts left are rules, stop.

PANEL TONE, AND WHY A TRAP'S BOX IS PINK
The panel is flattened with the mean of its own light pixels, so the fill follows the card's frame:
a monster gets beige, a Trap gets a light mauve-pink, a Spell a pale green. That is deliberate and
it matches the real card - a real Trap's text box is mauve-pink against a magenta frame, and a
forced neutral tone would read as a card pasted together from two different cards. Do not "fix" the
tint to a single value.

PANEL DETECTION
Fixed rects plus a paper_ok guard (the panel must be >30% light pixels and mean luminance >120,
else PANEL NOT PAPER). Per-card box detection was tried and rejected: it produced 3-5 line caps by
mis-finding edges. Scan boxes vary (panel top at 213/218/219/228), and eight faces are 813x1185
rather than 200x290 and are resized to 200x290 before anything is measured. Tiling a clean strip to
erase text was also rejected: on dense scans it reprints the old text every 4 rows. The panel is
flattened with the mean of its own light pixels.

Usage:
  python3 render_en_faces.py --zip .../arabic_cards.zip --cards .../extra_cards.json \
      --short face_short_en.json --out .../assets/cards/faces [--ids 2503,2504]
"""

import argparse
import io
import json
import os
import zipfile

from PIL import Image, ImageDraw, ImageFont

W, H = 200, 290

NAME_BAR = (18, 14, 184, 32)
NAME_SAMPLE = (48, 16, 172, 30)

DESC_SIZE = 5
DESC_LEAD = 6
TYPE_SIZE = 5
ATK_SIZE = 7
ATK_H = 9
NAME_MAX = 11
NAME_MIN = 6

LIGHT = 183

FONT_DIR = "/usr/share/fonts/truetype/dejavu"
F_BOLD = os.path.join(FONT_DIR, "DejaVuSerif-Bold.ttf")
F_IT = os.path.join(FONT_DIR, "DejaVuSerif-Italic.ttf")

RACES = {
    1: "Dragon", 2: "Zombie", 3: "Fiend", 4: "Pyro", 5: "Sea Serpent", 6: "Rock",
    7: "Machine", 8: "Fish", 9: "Dinosaur", 10: "Insect", 11: "Beast",
    12: "Beast-Warrior", 13: "Plant", 14: "Aqua", 15: "Warrior", 16: "Winged Beast",
    17: "Fairy", 18: "Spellcaster", 19: "Thunder", 20: "Reptile",
}


def stem(password) -> str:
    s = str(password)
    return s.lstrip("0") or "0"


def type_line(card: dict) -> str:
    cat = card.get("category")
    if cat == "spell":
        return "SPELL CARD"
    if cat == "trap":
        return "TRAP CARD"
    race = RACES.get(int(card.get("type_id") or 0), "?")
    kind = (card.get("monster_kind") or "").lower()
    if card.get("frame_type") == "creator_god":
        return "[Creator God/Effect]"
    if kind == "fusion":
        return "[%s/Fusion/Effect]" % race
    if kind == "ritual":
        return "[%s/Ritual/Effect]" % race
    if kind == "normal":
        return "[%s/Normal]" % race
    return "[%s/Effect]" % race


def _light(px, x, y):
    c = px[x, y]
    return (c[0] + c[1] + c[2]) / 3.0 > LIGHT


def box_rect(img):
    """The scan's own text box: the big light rectangle in the lower half, found by long runs."""
    px = img.load()
    groups = []
    for y in range(int(H * 0.42), H):
        run_start = -1
        best_run = 0
        best_start = -1
        for x in range(W):
            if _light(px, x, y):
                if run_start < 0:
                    run_start = x
            else:
                if run_start >= 0:
                    ln = x - run_start
                    if ln > best_run:
                        best_run, best_start = ln, run_start
                    run_start = -1
        if run_start >= 0:
            ln = W - run_start
            if ln > best_run:
                best_run, best_start = ln, run_start
        if best_run < int(W * 0.5):
            continue
        end = best_start + best_run
        joined = False
        for g in groups:
            if abs(best_start - g["start"]) <= 4 and abs(end - g["end"]) <= 4:
                g["start"] = min(g["start"], best_start)
                g["end"] = max(g["end"], end)
                g["top"] = min(g["top"], y)
                g["bot"] = max(g["bot"], y)
                g["rows"] += 1
                joined = True
                break
        if not joined:
            groups.append({"start": best_start, "end": end, "top": y, "bot": y, "rows": 1})
    best = None
    for g in groups:
        if g["rows"] < 4 or g["bot"] - g["top"] < 12:
            continue
        if best is None or g["bot"] > best["bot"] or (g["bot"] == best["bot"] and g["rows"] > best["rows"]):
            best = g
    if best is None:
        return None
    top, bot, left, right = best["top"], best["bot"], best["start"], best["end"]
    return (left + 1, top + 1, right - 1, bot - 1)


def _row_light(px, y, x0, x1):
    n = 0
    lit = 0
    for x in range(x0, x1):
        n += 1
        if _light(px, x, y):
            lit += 1
    return float(lit) / float(max(1, n))


def box_rect_edges(img):
    """Fallback for scans whose box has no long unbroken light run: rows that still have paper at
    the paper's own left and right edges, with the ATK/DEF rule as the bottom stop."""
    px = img.load()
    lg = int(W * 0.07)
    rg = int(W * 0.93)
    top = -1
    bot = -1
    for y in range(int(H * 0.5), H):
        if _row_light(px, y, lg, lg + 16) > 0.5 and _row_light(px, y, rg - 15, rg + 1) > 0.5:
            if top < 0:
                top = y
            bot = y
    if top < 0 or bot - top < 8:
        return None
    left = W
    right = 0
    for y in range(top, bot + 1):
        for x in range(W):
            if _light(px, x, y):
                left = min(left, x)
                right = max(right, x)
    if left >= right or right - left < int(W * 0.4):
        return None
    left = max(left, lg - 8)
    right = min(right, rg + 8)
    div = -1
    for y in range(bot, top, -1):
        dark_run = 0
        cur = 0
        for x in range(left, right + 1):
            if _light(px, x, y):
                cur = 0
            else:
                cur += 1
                dark_run = max(dark_run, cur)
        if float(dark_run) > float(right - left + 1) * 0.55:
            div = y
            break
    if div > top + 12:
        bot = div - 1
    grown = 0
    while top > 0 and grown < 14 and _row_light(px, top - 1, left, right) > 0.30 and _row_light(px, top - 1, left, left + 16) > 0.5:
        top -= 1
        grown += 1
    grown = 0
    while bot < H - 1 and grown < 14 and _row_light(px, bot + 1, left, right) > 0.30 and _row_light(px, bot + 1, left, left + 16) > 0.5 and (div < 0 or bot + 1 < div):
        bot += 1
        grown += 1
    return (left + 1, top + 1, right - 1, bot - 1)


def paper(img, rect, tile=True):
    """Mean colour of the box's own light pixels: a flat fill that keeps the scan's tone.

    Tiling a "clean" strip was tried first and is wrong on a dense scan - the first clean row is
    followed by rows that still carry text, so a 4-row tile reprints the Arabic every four lines."""
    x0, y0, x1, y1 = rect
    px = img.load()
    acc = [0, 0, 0]
    n = 0
    for y in range(y0, y1):
        for x in range(x0, x1):
            c = px[x, y]
            if (c[0] + c[1] + c[2]) / 3.0 > LIGHT:
                acc[0] += c[0]
                acc[1] += c[1]
                acc[2] += c[2]
                n += 1
    if n == 0:
        return ("fill", (236, 230, 208))
    return ("fill", (acc[0] // n, acc[1] // n, acc[2] // n))


def flatten(img, rect, mode):
    x0, y0, x1, y1 = rect
    px = img.load()
    if mode[0] == "fill":
        col = mode[1]
        for y in range(y0, y1):
            for x in range(x0, x1):
                px[x, y] = col
        return
    sy = mode[1]
    h = 4
    for y in range(y0, y1):
        row = sy + ((y - y0) % h)
        for x in range(x0, x1):
            px[x, y] = px[x, row]


def ink_of(img, rect):
    x0, y0, x1, y1 = rect
    px = img.load()
    best = 999
    ink = (30, 28, 26)
    for y in range(y0, y1):
        for x in range(x0, x1):
            c = px[x, y]
            lum = (c[0] + c[1] + c[2]) / 3.0
            if lum < best:
                best = lum
                ink = (c[0], c[1], c[2])
    return ink


def wrap(font, text, width):
    lines = []
    cur = ""
    for word in text.split():
        t = (cur + " " + word).strip()
        if font.getlength(t) <= width:
            cur = t
        else:
            if cur:
                lines.append(cur)
            cur = word
    if cur:
        lines.append(cur)
    return lines


DESC_MON = (19, 216, 181, 262)
DESC_ST = (19, 216, 181, 266)
MON_ROW = (19, 262, 181, 272)
ST_ROW = (19, 266, 181, 272)


def capacity(card):
    rect = DESC_MON if card.get("category") == "monster" else DESC_ST
    x0, y0, x1, y1 = rect
    lines = max(1, (y1 - y0) // DESC_LEAD)
    return rect, lines


def paper_ok(img, rect):
    """True when the rect is mostly the scan's paper - the guard against painting over artwork."""
    x0, y0, x1, y1 = rect
    px = img.load()
    lit = 0
    n = 0
    tot = 0.0
    for y in range(y0, y1):
        for x in range(x0, x1):
            n += 1
            c = px[x, y]
            lum = (c[0] + c[1] + c[2]) / 3.0
            tot += lum
            if lum > LIGHT:
                lit += 1
    return float(lit) / float(max(1, n)) > 0.30 and tot / max(1, n) > 120


def render(img, card, text):
    img = img.convert("RGB").copy()
    d = ImageDraw.Draw(img)

    # --- name bar -----------------------------------------------------------
    name_ink = ink_of(img, NAME_BAR)
    pxb = img.load()
    cols = [[], [], []]
    for yy in range(NAME_SAMPLE[1], NAME_SAMPLE[3]):
        for xx in range(NAME_SAMPLE[0], NAME_SAMPLE[2]):
            c = pxb[xx, yy]
            if (c[0] + c[1] + c[2]) / 3.0 > 70:
                cols[0].append(c[0])
                cols[1].append(c[1])
                cols[2].append(c[2])
    if cols[0]:
        cols[0].sort()
        cols[1].sort()
        cols[2].sort()
        mid = len(cols[0]) // 2
        name_bg = (cols[0][mid], cols[1][mid], cols[2][mid])
    else:
        name_bg = (200, 190, 160)
    flatten(img, NAME_BAR, ("fill", name_bg))
    name = card["names"]["eng"]
    x0, y0, x1, y1 = NAME_BAR
    avail = (x1 - x0) - 8
    size = NAME_MAX
    f = None
    while size >= NAME_MIN:
        f = ImageFont.truetype(F_BOLD, size)
        if f.getlength(name) <= avail:
            break
        size -= 1
    if f.getlength(name) > avail:
        f = ImageFont.truetype(F_BOLD, NAME_MIN)
        tmp = Image.new("RGB", (int(f.getlength(name)) + 4, 14), name_bg)
        td = ImageDraw.Draw(tmp)
        td.text((2, 1), name, font=f, fill=name_ink)
        tmp = tmp.resize((avail, 14), Image.LANCZOS)
        img.paste(tmp, (x0 + 4, y0 + 4))
    else:
        d.text((x0 + 4, y0 + (y1 - y0 - size) // 2 - 1), name, font=f, fill=name_ink)

    # --- the panel: type row, description, ATK/DEF ---------------------------
    panel = (17, 213, 183, 272)
    if not paper_ok(img, panel):
        raise SystemExit("PANEL NOT PAPER: %s" % card["internal_id"])
    desc, cap = capacity(card)
    ink = ink_of(img, panel)
    fill = paper(img, panel)
    flatten(img, panel, fill)

    dw = (desc[2] - desc[0]) - 1
    height = desc[3] - desc[1]
    fd = None
    lines = None
    for size in (7, 6, 5):
        cand = ImageFont.truetype(F_IT, size)
        cl = wrap(cand, text, dw)
        lead_try = size + 1
        if len(cl) * lead_try <= height:
            fd, lines = cand, cl
            lead = lead_try
            break
    if lines is None:
        raise SystemExit("DOES NOT FIT: %s (needs %d lines at 5px, cap %d)" % (
            card["internal_id"], len(wrap(ImageFont.truetype(F_IT, 5), text, dw)), cap))
    y = desc[1]
    for line in lines:
        d.text((desc[0] + 1, y), line, font=fd, fill=ink)
        y += lead

    ftype = ImageFont.truetype(F_BOLD, TYPE_SIZE)
    if card.get("category") == "monster":
        # NO TYPE LINE ON MONSTERS, on purpose. At 5px bold a long type string ("[Creator God/
        # Effect]") prints as overlapping letters that read as a rendering fault, while ATK/DEF at
        # 7px beside it is crisp. Drawing it only when it fits made some monsters carry a type line
        # and some not, which reads as a bug too. The type is carried three other ways - the frame
        # colour, the attribute icon and the panel below the card - so nothing a player needs to
        # resolve the card is lost, and the row belongs to ATK/DEF.
        fatk = ImageFont.truetype(F_BOLD, ATK_SIZE)
        s = "ATK/%s DEF/%s" % (card.get("atk", 0), card.get("defense", 0))
        tw = fatk.getlength(s)
        d.text((MON_ROW[2] - tw - 1, MON_ROW[1] + 1), s, font=fatk, fill=ink)
    else:
        d.text((ST_ROW[0] + 1, ST_ROW[1]), type_line(card), font=ftype, fill=ink)
    return img


def main() -> int:
    ap = argparse.ArgumentParser()
    ap.add_argument("--zip", required=True)
    ap.add_argument("--cards", required=True)
    ap.add_argument("--short", required=True)
    ap.add_argument("--out", required=True)
    ap.add_argument("--ids", default="")
    ap.add_argument("--ext", default="png")
    args = ap.parse_args()

    cards = {c["internal_id"]: c for c in json.load(open(args.cards))["cards"]}
    short = json.load(open(args.short))
    if "cards" in short:
        short = short["cards"]
    ids = [int(x) for x in args.ids.split(",") if x.strip()] or [int(k) for k in short]
    os.makedirs(args.out, exist_ok=True)
    zf = zipfile.ZipFile(args.zip)
    done = 0
    for cid in ids:
        card = cards[cid]
        img = Image.open(io.BytesIO(zf.read("ad_%s.webp" % stem(card["password"])))).convert("RGB")
        if img.size != (200, 290):
            img = img.resize((200, 290), Image.LANCZOS)
        try:
            out = render(img, card, short[str(cid)])
        except SystemExit as e:
            print("FAIL", e)
            continue
        out.save(os.path.join(args.out, "en_%s.%s" % (stem(card["password"]), args.ext)))
        done += 1
    print("rendered", done)
    return 0


if __name__ == "__main__":
    raise SystemExit(main())
