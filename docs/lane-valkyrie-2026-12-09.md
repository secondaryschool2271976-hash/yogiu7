# Lane: Valkyrie rows 3901-3914 (2026-12-09)

Scope: NOTES.md section 4 (14 rows on `internal_ids` 3901-3914 / `indexes` 1925-1938).
Two questions: which of the 14 have effect code and harness cells, which are paper only and
what blocks them; and the card art the user asked for from arab-duelists.com.

Everything below is marked MEASURED (a command was run and its output is quoted) or READ
(code was read) or NOT FOUND (a source was asked and answered no). No claim here is a card
"fixed" without a green cell and a red control.

## 1. The 14 rows, as they stand in `extra_cards.json`

| internal_id | index | passcode | name | effect code | harness cell |
|---|---|---|---|---|---|
| 3901 | 1925 | 65687442 | Ride of the Valkyries | none | none |
| 3902 | 1926 | 99000003 | Rainbow Bridge Bifrost | `custom_effects_spells.gd` (IDS + can_activate + resolve) | `bifrost_cells.json` (3) |
| 3903 | 1927 | 44163252 | Valkyrie Sechste | none | none |
| 3904 | 1928 | 97854941 | Valkyrie Sigrun | none | none |
| 3905 | 1929 | 66809920 | Valkyrie Erste | none | none |
| 3906 | 1930 | 2204038 | Valkyrie Brunhilde | `custom_effects_monsters_2.gd` (IDS 3906, ATK row, attack trigger) + immunity flag in `custom_effects_monsters_1.gd` | `brunhilde_cells.json` (6), `zz_immunity_waiting_3906.json` (2) |
| 3907 | 1931 | 30411385 | Valkyrie Zweite | `custom_effects_monsters_2.gd` (IDS 3907, summon trigger + battle-end recovery) | `zweite_cells.json` (8) |
| 3908 | 1932 | 83705073 | Valkyrie Erda | none (name appears in comments only) | `erda_disc_cell.json` (1, guard) |
| 3909 | 1933 | 45584727 | Valkyrie's Embrace | none | none |
| 3910 | 1934 | 92182447 | Mischief of the Time Goddess | none | none |
| 3911 | 1935 | 17956906 | Final Light | none | none |
| 3912 | 1936 | 76610539 | Nibelung's Treasure | none | none |
| 3913 | 1937 | 99000001 | Nibelung's Ring | none | none |
| 3914 | 1938 | 99000002 | Wotan's Judgment | `custom_effects_traps.gd` (IDS 3914, can_activate + clause 1 resolve) | `wotan_cells.json` (2) |

Routing measured, not assumed: `handles(cid)` in `custom_card_effects.gd` is
`cid in IDS` (or `CONTACT_FUSION_RECIPES`) of six modules. Membership of 3901-3914 in those
`IDS` arrays was parsed out of the sources:

    routed: 3902 (spells), 3906 (monsters_2), 3907 (monsters_2), 3914 (traps)
    not routed: 3901 3903 3904 3905 3908 3909 3910 3911 3912 3913

A card that is not in any `IDS` is skipped by the router before `can_activate`/`resolve` is
asked, so its printed clause does nothing (the failure mode the module header records for
3249, 3212, 3214, 3227, 3612, 3613, 3625, 3695). Hook arms (`on_summon_or_flip`,
`on_damage_calc`, ...) are the exception: they dispatch by event. For these ten there is no
hook arm either: `grep -n '\b3901\b'` ... `3914` over `game/**/*.gd` returns nothing for them
except two comments about 3908 and one test cell that uses 3903 as a neighbour.

## 2. Art

`NOTES.md` section 4 says the art is missing. That is stale for ten of the fourteen.

MEASURED: `unzip -l game/assets/cards/arabic_cards.zip ad_<passcode>.webp` finds an entry for
3901, 3903, 3904, 3905, 3906, 3907, 3908, 3909, 3910, 3911 and finds none for 3902, 3912,
3913, 3914.

MEASURED, and the reason this still needed work: the ten entries that existed were **English
faces**, not Arabic ones (rendered the ten packed entries side by side and read them: the card
names are Latin script, no Arab-Duelists watermark). `assets/cards/README.md` is explicit that
the pack carries the Arabic faces and that an English face passing review is the mistake two
lanes made before.

Replaced those ten with the Arabic faces from arab-duelists.com:

    source page  https://arab-duelists.com/cards/<passcode>
    source image https://arab-duelists.com/media/cards/<passcode>.jpg
    conversion   magick <jpg> -resize 200x290! -quality 75 ad_<passcode>.webp

| internal_id | passcode | file | source page | md5 (in zip) |
|---|---|---|---|---|
| 3901 | 65687442 | ad_65687442.webp | https://arab-duelists.com/cards/65687442 | 9859c2faaaa793689dc10fddfbb2e89b |
| 3903 | 44163252 | ad_44163252.webp | https://arab-duelists.com/cards/44163252 | 4a27846dde7b3a0fb8260377dcd8a81e |
| 3904 | 97854941 | ad_97854941.webp | https://arab-duelists.com/cards/97854941 | 47704bab3b139181313f7e3915b0e955 |
| 3905 | 66809920 | ad_66809920.webp | https://arab-duelists.com/cards/66809920 | 581fcfa5eb891e6e6a40b80ae66ebb2c |
| 3906 | 2204038 | ad_2204038.webp | https://arab-duelists.com/cards/02204038 | db5bdd15ccdf80b03267711cbc1df29a |
| 3907 | 30411385 | ad_30411385.webp | https://arab-duelists.com/cards/30411385 | 0e4ea3e7098ff95d490e90053fa1400b |
| 3908 | 83705073 | ad_83705073.webp | https://arab-duelists.com/cards/83705073 | de58dabb00435bca80a28a3e1638225a |
| 3909 | 45584727 | ad_45584727.webp | https://arab-duelists.com/cards/45584727 | ad86abc790c8f9c00ce3bcdce9a329a1 |
| 3910 | 92182447 | ad_92182447.webp | https://arab-duelists.com/cards/92182447 | 29e2b4e1ff57ef5620a75468615f7a98 |
| 3911 | 17956906 | ad_17956906.webp | https://arab-duelists.com/cards/17956906 | 98f06482a128a42b996cbb73257032c7 |

Packed with the repo's own writer, not by hand:

    python3 game/tests/verify_art.py --batch /tmp/ad/batch     -> 10 pass, 0 fail (mad 2.99-3.40)
    python3 game/tests/pack_art.py --batch /tmp/ad/batch --replace
    zip before: entries=1962 bytes=24531454 md5=4b6581721caf4820cdab45716f7b35c0
    zip after:  entries=1962 bytes=24459874 md5=46e77e20363cae940f28511a2375d1dd

`--replace` is the tool's documented path for swapping one face for the same card's face; entry
count and order are unchanged. Visual check: the ten converted files were rendered side by side
and each Arabic name read off the face matches the row's `names.ara` (ركوب الفالكيري، الفالكيري
السادسة، الفالكيري سيغرون، الفالكيري الأولى، الفالكيري برونهيلد، الفالكيري الثانية، الفالكيري إردا،
احتضان الفالكيري، عبث سيدة الزمن، النور الأخير). The rows already point at `ad_<passcode>.webp`,
which is the stem the zip entry has, so no row needed changing.

NOT FOUND, with the evidence: 3902 Bifrost (99000003), 3912 Nibelung's Treasure (76610539),
3913 Nibelung's Ring (99000001), 3914 Wotan's Judgment (99000002).

- `https://arab-duelists.com/cards/<passcode>` returns HTTP 404 for all four.
- The site's own search returns 0 results for "Nibelung" (English) and "نيبيلونغ" (Arabic),
  while "Ride of the Valkyries" returns 1, so the search itself works.
- None of the four passcodes is in the YGOPRODeck database, which is consistent with them
  being anime-only cards that were never printed: the tree already carries 99000001-99000003
  as placeholder numbers (NOTES section 4 records the Bifrost correction from 32236916 to
  99000003 for the same reason).

So those four stay on the placeholder art until an Arabic source exists. The site needs no
account for a card page or an image; nothing here logged in or paid.
