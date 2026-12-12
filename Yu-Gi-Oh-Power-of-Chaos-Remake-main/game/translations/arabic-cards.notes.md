# arabic-cards.json - read this before editing the file

## Five rows are correct with no description. Do not fill them.

Ids 1903, 1920, 1921, 1922 and 1923 carry an Arabic name and no `description` key. That is the
finished state, not a gap:

- The pack carries no description for these five in any language. Their card record has
  `descriptions` with eng, fra, ger, ita, jpn and spa all empty, so there is no English line to
  translate. Anything written here would be our words on a card that has none.
- `CardDB.text()` falls back to `eng` when the language key is absent. With `eng` also empty the
  fallback returns nothing, so the panel draws the Arabic name, the type line and ATK/DEF with an
  empty body. No English leaks through.
- The comment above `CardDB.text()` asks for this shape: leave the key out when there is no text,
  never write null. These five already match it.

So: do not author text for these five, do not add a `description` key, and do not treat the empty
description panel as a bug. Measured on 3d72dd50 in an Arabic build, card 1920: 61 px of content in
the 143 px box, no scroll, name and type line only.

For contrast, 1924 (Ojama Token), the next token in this file, carries a full English and a full
Arabic line. That is what a filled token row looks like; these five have nothing in the source to
fill from.

## 1903 has no face

1903 (Glory of the King's Hand) is one of the cards with no card art at all: its face renders as the
empty framed rectangle with no name drawn on it. That is tracked on the art row, not here. Do not
source art from a translation file.
