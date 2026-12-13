# The probe has to be subtracted from the number it reports, 2026-12-13

Three ways one perf probe lied in one afternoon, all found on b861312c. None of them was a bug in the game; all
three would have been reported as one.

## 1. The probe measured itself

The first version looked for the duel screen by walking the whole node tree, every frame. On the launcher that is
2,089 nodes. Its own cost came back as the game's: 14 to 66 ms a frame, and the 66 was exactly the launcher's
frame time, which made it look like a confirmed cause.

Moving the search to once a second, with the same screens and the same build, the same measurement read 2 to 5 ms.
A factor of ten, produced entirely by the instrument.

## 2. A box with no GPU reports the software rasteriser as the game's frame cost

With the render loop on, the same screens cost 14 to 65 ms a frame and the cost tracked draw calls (73 draws =
14 ms, 138 = 65 ms). With `--disable-render-loop` they cost 1.3 to 4.7 ms. Every per-frame number has to say
whether the render loop was on, or it is a measurement of llvmpipe.

## 3. A timing that lands on one control can be that control's own text shaping

The deck editor's 250 ms open is 199 ms of `_build_search_bar`, and 69 ms of that is one `LineEdit`. That number
is real, but it is not "the search bar is slow": it is one Arabic string being shaped in a fresh control.

Measured on the same build, per control creation, Arabic placeholder `ابحث عن بطاقة...` at size 13:

| variant | ms |
| --- | --- |
| Latin placeholder, same length | 0.17 |
| Arabic, no alignment, no direction | 23.8 |
| Arabic, right-aligned only | 44.8 |
| Arabic, `text_direction = RTL` only | 45.7 |
| Arabic, right-aligned and RTL (what the screen builds) | 68.1 |
| same, with Noto Naskh Arabic as the primary font instead of the fallback chain | 23.4 |

Two identical controls pay the same 68 ms, so nothing is shared and a boot-time warm-up cannot remove it. The
cost scales with the number of Arabic characters (5 characters 8.0 ms, 35 characters 62.1 ms), and a `Label` with
the same string pays it too (24.4 ms).

The lesson: before calling a per-screen number a cause, find which control it is inside. A screen-level timer says
"the search bar is slow"; a control-level timer says "one text field costs 69 ms and there are two settings adding
22 ms each".

## 4. A file-level effect does not license a per-cell claim

Same shape as the panel md5 pair, and the same afternoon. Two lines in the harness printed "== CELL BUDGET",
and a cell count is taken from lines beginning "== CELL", so the mechanism said every cell's budget
announcement and every file's trailer both inflate the count. The one run that exists says otherwise: a
two-cell fixture printed 3 lines beginning "== CELL" before the rename and 2 after, so the file inflated by
one, and the :3111 announcement never printed in that run at all. The mechanism was half right and the
conclusion drawn from it was wholly wrong.

Either measure the per-cell effect or write that it is unmeasured. A per-file observation is not evidence
about a per-cell one, however clearly the code seems to imply both.
