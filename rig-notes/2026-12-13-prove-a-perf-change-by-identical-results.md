# A performance change is proved by identical results, not by a smaller number, 2026-12-13

The fastest version of a broken filter is the one that returns nothing.

Adding a prefix shortcut to the card list's `_rebuild()` on 13 Dec, the first cut built its allow-set from
`_cards` **after** `_cards.clear()` at the top of the function. The set was therefore always empty, every
narrowed query matched zero cards, and it timed at 7.8 ms against 14.7 ms for the tree it was meant to
improve - a 47% win that would have shipped a search which silently returns nothing whenever the player types
forward.

What caught it was holding the **matched counts** against the baseline at every step: 606, 154, 130, 154, 1995
before and 606, 0, 0, 154, 1995 after. The timings looked like progress the whole time.

The rule: **a change made for speed is proved by the results being identical, and the number being smaller.**
A timing on its own cannot separate "faster" from "did less". Where the output has a shape a human can check -
a count, a list, a set of ids - that shape goes in the comparison, and it goes in at every step, not once at
the end.

This is the same family as the rest of the day's instrument notes: a number that looks like a measurement and
is not one.
