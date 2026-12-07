# Build line (build-100) - 2026-12-07, the .112 batch

Base of this batch: 03f70543 (the published .111, version 0.1.0-Abdo.111, code 96623269,
sha256 0a93fe831db6a73689e5c05a4f81fdd520f7b65134a50006ab7b054e75ef33b4).
Tip after this batch: 4de09a38, version bumped to 0.1.0-Abdo.112. No artifact cut yet for .112.

## What landed on build-100 since .111

1. Ritual name collision, four commits cherry-picked in order from ritual-name-collision
   (595c7b32, 862ba9c4, acd67d6e, 51a80c9d). A Ritual Spell now resolves the monster its own text
   names even when two cards share that name, and the row takes the printing that is in hand. The
   name-pick window the branch carried in its middle two commits is deleted by the last one, so the
   net change is extra_card_effects.gd +118, bls_collision.json +37, ui_ritual.gd +72, no deletions.
   Nothing new draws on a phone.
2. Arabic card descriptions, e9a57178, from arabic-descriptions-837ebda. One file,
   translations/arabic-cards.json, +1938/-0. Entries 1464 -> 1787, 323 added, none removed, no
   existing entry edited. All 323 added entries resolve to a real card by password or by English
   name, so there are no dead rows.
3. Arabic descriptions: the ffffffff no-password sentinel never resolves by password, 4de09a38,
   card_translations.gd +5/-1. See the defect below; this is the fix.
4. Version 0.1.0-Abdo.112, 77ed70ac.

The filter classification (e46e602 / landed 9383954f, cache 6 -> 7) was already in the tree before
.111; card_db.gd at e46e602 is byte-identical to what landed, so nothing was applied twice.

## Numbers measured on the merged tree

Ritual collision cells, tests/duel_harness/bls_collision.json on 51a80c9d:
declared=4 executed=4 failed=0 asserted=15, 0 RED, COVERAGE mismatched=0. The four cells cover 3129
only, 363 only (control), both printings with 363 first, both with 3129 first; in both orders the
card that leaves the hand is the card that lands.

Spell/trap sub filters, read through CardDB.card_subcategory on the merged table (1922 cards):
spell:ritual 22, spell:equip 76, spell:field 27, spell:continuous 51, spell:quickplay 36,
spell:normal 178, trap:continuous 61, trap:counter 17, trap:normal 142, and 0 spell/trap cards left
with no subtype. 22 is the figure for the release note, measured with 3611 in the tree.

Descriptions, read through CardDB.text(card,"descriptions") with language "ara", which is the exact
call card_list.gd:1385 draws the detail panel from:
- before the Arabic patch: 1610 cards Arabic, 308 English
- after the Arabic patch: 1917 Arabic, 1 English (267 Sectarian of Secrets), 4 with no description
- after the sentinel fix: 1911 Arabic, 2 English (267 and 693 Resurrection of Chakra), 9 with no
  description. The 6 that left "Arabic" are exactly the 6 that were reading another card's entry.

## The defect the Arabic patch exposed, and its fix

21 cards resolved to a DIFFERENT card's Arabic description, all of them to "Ojama Token". The list
included Obelisk the Tormentor (1910), Slifer the Sky Dragon (1911), The Winged Dragon of Ra (1912),
Black Luster Soldier (363), Thousand Dragon (2068), Sengenjin (702), Glory of the King's Hand (1903),
Resurrection of Chakra (693) and the four token cards (1920-1923).

Cause: 67 cards carry the password sentinel ffffffff (the table's "no password"). CardTranslations
._find_arabic_entry falls back to a password map that holds one entry per password, last write wins,
so any card on that sentinel that missed its own entry read whichever entry was written last for that
key. The other sentinel cards were fine only because the English-name map happened to name them.

Fix: the sentinel never resolves by password, so those cards fall through to the name map and stay
English when nothing names them. Measured after the fix: 0 cards resolve to another card's entry.
9 pairs still differ by English name and all 9 are the same card under this remake's Boss/God wording
(2519, 2539, 2549, 2554, 2590, 2652, 2653, 2658, 2664) - card password equals entry password on every
one. Of the 67 sentinel cards, 61 keep Arabic through the name map; the 6 that do not are 693 (now
English, as intended) and 1903 plus the four tokens, whose own description is empty in every language
in the table, so they now show an empty description box instead of Ojama Token's text.

No cache-version bump is needed for this fix: the Arabic pack cache is keyed on the pack's content and
stores the parsed pack, not a resolution, so an install that already cached the pack picks the fix up
on the next run.

## Screenshots (rendered card screen, build-100 at 4de09a38, language "a")

card_1910_post.png - Obelisk the Tormentor, its own Arabic name and Arabic description, RTL.
card_693_post.png - Resurrection of Chakra, English name and English description (as the note intends).
card_1921_post.png - Kuriboh Token, Arabic name, English card art text, and an EMPTY description box.

The empty box on the token cards is pre-existing: those cards have no description in the card table in
any language, and before the sentinel fix they were showing Ojama Token's text instead.

## Not in this batch, and why

- The ghost-card class (2870 / 2903 / 3141 defer_until_grave) is on card-fix-fusion-hook, tip
  981ba412, measured by its own lane only. Not in build-100.
- The traps pass and the remaining known reds: DS2 and HB1 are the known trap-to-GY reds, and SD1
  stays RED by decision - its cell declares a target-selection prompt and never answers it, the
  harness end-of-cell guard does not pump that window, and the general fix is register entry 12.
  A per-cell patch would fix SD1 and leave the next fifty cells doing the same thing.
- The picker's Android keyboard half is still unproven on device.

## Known and measured, not fixed (do not re-investigate)

Both found while checking the .112 screenshots, both pre-existing, neither touched by this batch.

Card faces with no art. 337 of the 1922 cards carry no `image` entry at all. The card-list detail
panel then draws the generated fallback face (card_db.gd `_fallback_face_texture`), whose art area is
filled with a near-black navy (0.08, 0.09, 0.14) inside a frame, so the card looks blank/black rather
than broken. It is not a loading race: the same card captured twice in one process seven seconds
apart is identical, and 123 Ancient Tool behaves the same as the three God cards. This explains the
class of "the card is blank" reports; about one card in six is in the group.

ATK/DEF on the panel comes straight from the card table. card_list.gd:1382 prints
`int(card.get("atk", 0))` and `int(card.get("defense", 0))`, so the three God cards (1910, 1911, 1912)
show ATK/0 DEF/0 in the collection because the table carries atk 0, def 0, level 0 for them and the
engine supplies their real numbers in code.
