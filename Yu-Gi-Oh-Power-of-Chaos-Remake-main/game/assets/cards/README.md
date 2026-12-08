# arabic_cards.zip

The faces in this pack are the Arabic-language card faces from arab-duelists.com,
`media/cards/<passcode>.jpg`, resized to exactly 200x290 and encoded as WebP quality 75
(`magick -resize 200x290! -quality 75`). They carry the Arab-Duelists watermark.

YGOPRODeck is an identity oracle only: it supplies passcodes and names to check a batch
against, and its English faces are never packed. Two lanes in a row got this wrong by
looking at one recent file instead of the other 1,877, so open a few entries across the
range before deciding what a face here should look like.

## Every art commit states its source

Each batch, and the commit that lands it, names for every file: the source URL pattern, the
passcode, and whether the face is Arabic or English. An md5 and a byte-identity check prove
a file is the file; they say nothing about where it came from, and that gap is how an
English face passed a review that checked everything it was asked to check. A mixed batch
says which files are which, and why.

## Known exceptions, so nobody "fixes" them by fetching an English face

- 267 Sectarian of Secrets (`ad_15507080.webp`) and 693 Resurrection of Chakra
  (`ad_39399168.webp`) are English faces. arab-duelists has neither a card page nor an
  image for those passcodes; both return 404 (checked 2026-12-07). No Arabic source is
  known for them.
- `ad_91691605.webp` (Destiny HERO - Drilldark) and `ad_62624486.webp` (Masked HERO Dian)
  were packed from YGOPRODeck on 2026-12-07 and were English. Arabic re-cuts from
  arab-duelists replace them in the same batch as this file. If either file is English,
  that replacement batch did not land.

## Rules the loader depends on

- Every entry is ZIP_STORED; the game's direct-offset path reads stored entries only.
- Every file is a real WebP, exactly 200x290.
- Every name is `ad_<passcode>.webp`.
- Pack only with `game/tests/pack_art.py`; it never rewrites or reorders an existing entry.
  Check a batch with `game/tests/verify_art.py` first: it compares the file against its own
  passcode's art and rejects rather than guessing.

## Adding a card has a budget: 76 slots left

`index` in `extra_cards.json` is a slot in the duel's card table, not a position in this file
(`duel/core/card_tables.gd`: `ids[index] = internal_id`, `MAX_INDEX` 0x7fe = 2046, base
`card_id.bin` table 1115 slots). The eight rows landed on 2026-12-08 took 1897-1904, which leaves
**76 free slots** between 1115 and 2046. When those are gone, adding a card means raising the
ceiling in code, not adding a row.

A row whose slot is above the ceiling or already taken is REFUSED by `row_index_refusal()` and
the card does not load at all. That refusal is the safe path and must stay the only one: two rows
on one index overwrite each other, and the card that was there disappears with no error.
