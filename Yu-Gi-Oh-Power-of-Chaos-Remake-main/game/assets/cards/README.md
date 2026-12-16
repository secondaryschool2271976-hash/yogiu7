# arabic_cards.zip

The faces in this pack are the Arabic-language card faces from arab-duelists.com,
`media/cards/<passcode>.jpg`, resized to exactly 200x290 and encoded as WebP quality 75
(`magick -resize 200x290! -quality 75`). They carry the Arab-Duelists watermark.

YGOPRODeck is an identity oracle only: it supplies passcodes and names to check a batch
against. An English face is packed only under the `en_<passcode>` stem, beside the Arabic
face and never in its place: no English face takes an `ad_` name and no English face
replaces an `ad_` entry. Two lanes in a row got this wrong by
looking at one recent file instead of the other 1,877, so open a few entries across the
range before deciding what a face here should look like.

## Every art commit states its source

Each batch, and the commit that lands it, names for every file: the source URL pattern, the
passcode, and whether the face is Arabic or English. An md5 and a byte-identity check prove
a file is the file; they say nothing about where it came from, and that gap is how an
English face passed a review that checked everything it was asked to check. A mixed batch
says which files are which, and why.

- **2026-12-15, eleven faces, the commit titled `cards: eleven card faces fetched from arab-duelists.com`**: `ad_59438930.webp`, `ad_81034083.webp`,
  `ad_25311006.webp`, `ad_24299458.webp`, `ad_48130397.webp`, `ad_64599569.webp`,
  `ad_87116928.webp`, `ad_62542673.webp`, `ad_13650422.webp`, `ad_76978105.webp`,
  `ad_59642500.webp`. All eleven are Arabic faces from arab-duelists.com,
  `media/cards/<passcode>.jpg` at 813x1185, scaled uncropped to 200x290 and encoded
  **lossless** rather than at the quality 75 above, so these eleven files are larger than
  the rest (79,144 to 93,698 bytes each). The site watermark is left in place because every
  other face here carries it. Verified with `verify_art.py` before packing (11/11, name,
  page name and pixels against each passcode's own art) and packed with `pack_art.py`.

- **2026-12-15, nine faces, the commit titled `cards: nine Earthbound and Unchained cards, rows and faces`**: `ad_69931927.webp`,
  `ad_53624265.webp`, `ad_33782437.webp`, `ad_27412542.webp`, `ad_33202303.webp`, `ad_45716579.webp`,
  `ad_50357013.webp`, `ad_80801743.webp`, `ad_70109009.webp`. **Arabic faces from arab-duelists.com**:
  the Arab-Duelists watermark is visible in every one of the nine, and the passcode printed on each
  face matches its filename - checked one by one by eye, not by filename alone. The requester did not
  state the URL or the encode settings, so this entry records what the files themselves show rather
  than a command nobody ran. `verify_art.py` was NOT run on this batch: it needs a batch.json of
  claimed names and a live pull from the art sites, and neither was available in the lane that packed
  it. Packed with `pack_art.py`: entries 2018 -> 2027, added 9, skipped 0, replaced 0, all ZIP_STORED.

## Known exceptions, so nobody "fixes" them by fetching an English face

- 267 Sectarian of Secrets (`ad_15507080.webp`) and 693 Resurrection of Chakra
  (`ad_39399168.webp`) are English faces. arab-duelists has neither a card page nor an
  image for those passcodes; both return 404 (checked 2026-12-07). No Arabic source is
  known for them.
- `ad_91691605.webp` (Destiny HERO - Drilldark) and `ad_62624486.webp` (Masked HERO Dian)
  were packed from YGOPRODeck on 2026-12-07 and were English. Arabic re-cuts from
  arab-duelists replace them in the same batch as this file. If either file is English,
  that replacement batch did not land.

## English faces: the en_ stem

An English face for a card is `en_<passcode>`: the same passcode as the card's `ad_<passcode>`
Arabic face, with the leading zero dropped the way the zip already does it (`ad_7373632.webp` for
passcode 07373632). Both live in `arabic_cards.zip`. The pack gains entries; it never loses one
and never rewrites one, so every Arabic face that shipped before still ships after.

The loader (`autoload/card_db.gd`, `_card_texture_raw`) tries `en_<passcode>` first when the text
language is English, and falls back to that card's own `ad_` face when the card has no English
face yet. The fallback is per card, not per build: a card whose English face has not been drawn
still shows its Arabic face rather than nothing. With the language on Arabic nothing changes, and
`card_style` still decides the order of the remaining faces.

`tests/pack_art.py` accepts both `ad_<digits>.webp` and `en_<digits>.webp` for a new entry, and
still refuses to rewrite an existing one. Same rules as every entry here: ZIP_STORED, a real WebP,
exactly 200x290. The loose faces under `assets/cards/faces/` are generated from this zip by
`tools/build_card_faces.py`, so an `en_` entry becomes a loose `en_<passcode>.webpbin` at build
time with no extra step.

The rule above was written the hard way - two lanes packed an English face where an Arabic one
belonged - so it said never. It says what it was always protecting now: the Arabic slot. The
`en_` stem is the way to add an English face without touching that slot, and it will still be
true when there are nine hundred of these.

## Rules the loader depends on

- Every entry is ZIP_STORED; the game's direct-offset path reads stored entries only.
- Every file is a real WebP, exactly 200x290.
- Every name is `ad_<passcode>.webp`.
- Pack only with `game/tests/pack_art.py`; it never rewrites or reorders an existing entry.
  Check a batch with `game/tests/verify_art.py` first: it compares the file against its own
  passcode's art and rejects rather than guessing.

## Adding a card has a budget: run the counter, do not count by hand

`index` in `extra_cards.json` is a slot in the duel's card table, not a position in this file
(`duel/core/card_tables.gd`: `ids[index] = internal_id`). The cap is `CardTables.MAX_INDEX`
(0xffe = 4094 since 2026-12-09, when the ceiling was widened from 0x7fe = 2046), and `prop()` reads
the index through `PROP_INDEX_MASK` (0xfff). The base `card_id.bin` table fills 1..1114; extra rows
live at 1115 and above.

Before you assign an index, ask the tree:

    python3 game/tests/check_pool_indices.py

It reads MAX_INDEX out of `card_tables.gd` instead of copying it here, so its number cannot go
stale, and it prints the counts and the gaps themselves:

    check_pool_indices: OK rows=883 index=1115..2046 internal_id=1924..3916 cap=4094
                        free_addable=2097 free_slots_incl_reserved=3211 reserved=1..1114
    check_pool_indices: free slots under the cap, inside 1115..4094: 1940-1941, 1943, ...

Use `free_addable`: cap minus the reserved 1..1114 range minus the rows present, which is how many
rows a lane can still add. `free_slots_incl_reserved` counts the reserved range too and overstates
it. The gap list answers "which index do I take", and reading it is cheaper than recomputing it.

A row whose slot is above the cap or already taken is REFUSED by `row_index_refusal()` and the card
does not load at all. That refusal is the safe path and must stay the only one: two rows on one index
overwrite each other, and the card that was there disappears with no error. A repeated `internal_id`
is the same trap one step quieter: CardDB keeps the first row, so the row you added is not the card
the engine plays (measured 2026-12-09: id 3901 is already in the pack at index 1925).
